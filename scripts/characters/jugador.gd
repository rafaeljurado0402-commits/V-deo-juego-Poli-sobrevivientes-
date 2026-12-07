class_name Jugador
extends CharacterBody2D
## Aurelio, visto desde arriba.
##
## WASD o flechas para caminar, E / Espacio para interactuar, Shift para
## correr (solo si puede_correr), C o Ctrl para agacharse, F linterna,
## 1 rosario, 2 agua bendita. Hace ruido al moverse (ver ruido()):
## la Dama lo oye.

## Se emite cuando cambia el objeto con el que se puede interactuar.
## Texto vacío significa que no hay nada cerca.
signal objetivo_cambiado(texto_accion: String)

const VELOCIDAD_CAMINAR: float = 75.0
const VELOCIDAD_CORRER: float = 130.0
const VELOCIDAD_AGACHADO: float = 38.0
const ACELERACION: float = 12.0
## Distancias en píxeles.
const DISTANCIA_PASO: float = 22.0
const DISTANCIA_ROSARIO: float = 300.0
const DISTANCIA_AGUA: float = 120.0
const RADIO_INTERACCION: float = 12.0

## Apariencia de Aurelio: sombrero de paja toquilla, abrigo marrón y bigote.
const APARIENCIA := {
	"ropa": Color("5a3d2b"), "pantalon": Color("2b2522"), "piel": Color("c99a76"),
	"pelo": Color("2a1d14"), "sombrero": true, "sombrero_color": Color("dccb94"), "bigote": true,
}

## Correr solo se habilita en la persecución final (Cap. VI).
@export var puede_correr: bool = false

## Dirección hacia donde mira (siempre una de las cuatro).
var direccion: Vector2 = Vector2.DOWN
## Agachado: se mueve lento y casi no hace ruido.
var agachado: bool = false
## Dentro de un escondite (ver Escondite): no se mueve ni hace ruido.
var escondido: bool = false:
	set(valor):
		escondido = valor
		visible = not valor
## Ruido suavizado de 0 a 1 (para la interfaz).
var ruido_visible: float = 0.0

var _fase: float = 0.0
var _recorrido: float = 0.0
var _caminando_solo: bool = false
var _objetivo_actual: Interactuable = null
var _temblor: float = 0.0
var _desplazamiento_camara: Vector2 = Vector2.ZERO
## Segundos que lleva metido dentro de algo sólido (ver _vigilar_atasco).
var _tiempo_atascado: float = 0.0

var _detector_luz: Area2D
var _interaccion: Area2D
var _linterna: PointLight2D

@onready var camara: Camera2D = $Camera2D


func _enter_tree() -> void:
	add_to_group("jugador")


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	GameState.latido.connect(_al_latir)
	_detector_luz = _crear_area(4, 6.0)
	_interaccion = _crear_area(8, RADIO_INTERACCION)
	_crear_linterna()


func _crear_area(mascara: int, radio: float) -> Area2D:
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = mascara
	area.monitorable = false
	var forma := CollisionShape2D.new()
	var circulo := CircleShape2D.new()
	circulo.radius = radio
	forma.shape = circulo
	area.add_child(forma)
	area.position = Vector2(0, -6)
	add_child(area)
	return area


## Linterna: alumbra hacia adelante, pero no es "luz segura": solo hace
## que la cordura baje a la mitad de rápido.
func _crear_linterna() -> void:
	_linterna = PointLight2D.new()
	_linterna.texture = Figura.textura_luz()
	_linterna.texture_scale = 1.3
	_linterna.color = Color(1.0, 0.93, 0.78)
	_linterna.energy = 0.9
	_linterna.visible = false
	add_child(_linterna)


func _unhandled_input(event: InputEvent) -> void:
	if GameState.control_bloqueado or escondido:
		return
	if event.is_action_pressed("interactuar"):
		if _objetivo_actual and is_instance_valid(_objetivo_actual):
			get_viewport().set_input_as_handled()
			_objetivo_actual.interactuar(self)
	elif event.is_action_pressed("usar_rosario"):
		_usar_rosario()
	elif event.is_action_pressed("usar_agua"):
		_usar_agua()
	elif event.is_action_pressed("linterna"):
		_alternar_linterna()


func _physics_process(delta: float) -> void:
	var entrada := Vector2.ZERO
	var libre := not GameState.control_bloqueado and not escondido
	if libre:
		entrada = Input.get_vector("mover_izquierda", "mover_derecha", "mover_adelante", "mover_atras")
	agachado = libre and Input.is_action_pressed("agacharse")
	var rapidez := VELOCIDAD_CAMINAR
	if agachado:
		rapidez = VELOCIDAD_AGACHADO
	elif puede_correr and Input.is_action_pressed("correr"):
		rapidez = VELOCIDAD_CORRER
	if not _caminando_solo:
		velocity = velocity.lerp(entrada * rapidez, minf(ACELERACION * delta, 1.0))
		if entrada.length() > 0.1:
			direccion = _cardinal(entrada)
		var antes := global_position
		move_and_slide()
		_avanzar_pasos(global_position.distance_to(antes), velocity.length())
		_vigilar_atasco(delta)
	ruido_visible = lerpf(ruido_visible, ruido(), minf(delta * 4.0, 1.0))
	_actualizar_objetivo()


func _process(delta: float) -> void:
	_actualizar_linterna(delta)
	# Temblor de cámara con el latido del corazón.
	_temblor = maxf(_temblor - delta * 2.5, 0.0)
	var sacudida := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _temblor * 2.5
	camara.offset = _limitar_desplazamiento(_desplazamiento_camara) + sacudida
	queue_redraw()


## La cámara nunca muestra lo que hay fuera del mapa, ni al enfocar.
func _limitar_desplazamiento(desplazamiento: Vector2) -> Vector2:
	var mitad := get_viewport_rect().size / (2.0 * camara.zoom)
	var minimo := Vector2(camara.limit_left, camara.limit_top) + mitad
	var maximo := Vector2(camara.limit_right, camara.limit_bottom) - mitad
	var base := Vector2(_acotar(global_position.x, minimo.x, maximo.x), _acotar(global_position.y, minimo.y, maximo.y))
	var deseado := global_position + desplazamiento
	deseado = Vector2(_acotar(deseado.x, minimo.x, maximo.x), _acotar(deseado.y, minimo.y, maximo.y))
	return deseado - base


func _acotar(valor: float, minimo: float, maximo: float) -> float:
	if minimo > maximo:
		return (minimo + maximo) * 0.5
	return clampf(valor, minimo, maximo)


func _draw() -> void:
	var apariencia := APARIENCIA.duplicate()
	apariencia["agachado"] = agachado
	Figura.dibujar(self, Figura.nombre_direccion(direccion), apariencia, _fase)


func _avanzar_pasos(distancia: float, rapidez: float) -> void:
	if distancia < 0.05:
		_fase = 0.0
		return
	_fase += distancia * 0.35
	_recorrido += distancia
	if _recorrido >= DISTANCIA_PASO:
		_recorrido = 0.0
		var volumen := -16.0
		if agachado:
			volumen = -26.0
		elif rapidez > VELOCIDAD_CAMINAR + 10.0:
			volumen = -10.0
		Audio.sfx("paso", volumen, randf_range(0.9, 1.1))


## Cuánto ruido hace ahora (0 = nada, 1 = corriendo). La Dama lo oye
## desde más lejos cuanto más alto sea.
func ruido() -> float:
	if escondido:
		return 0.0
	var rapidez := velocity.length()
	if rapidez < 8.0:
		return 0.03
	if agachado:
		return 0.1
	if rapidez > VELOCIDAD_CAMINAR + 10.0:
		return 1.0
	return 0.4


## true si está dentro de la luz de un farol o una vela encendidos.
func esta_en_luz() -> bool:
	for area in _detector_luz.get_overlapping_areas():
		if area is ZonaLuz and (area as ZonaLuz).activa:
			return true
	return false


## true si los pies de Aurelio, puestos en "punto", tocarían una pared u
## objeto sólido. Con "margen" se exige además algo de holgura.
func hay_colision_en(punto: Vector2, margen: float = 0.0) -> bool:
	var consulta := PhysicsShapeQueryParameters2D.new()
	consulta.shape = ($CollisionShape2D as CollisionShape2D).shape
	consulta.transform = Transform2D(0.0, punto + $CollisionShape2D.position)
	consulta.collision_mask = collision_mask
	consulta.exclude = [get_rid()]
	consulta.margin = margen
	return not get_world_2d().direct_space_state.intersect_shape(consulta, 1).is_empty()


## Devuelve el primer punto libre de la lista (o, si todos están ocupados,
## el libre más cercano al primero buscando en espiral).
func punto_libre(candidatos: Array[Vector2]) -> Vector2:
	for punto in candidatos:
		if not hay_colision_en(punto, 1.0):
			return punto
	var centro: Vector2 = candidatos[0] if not candidatos.is_empty() else global_position
	for radio in range(4, 100, 4):
		for paso in 16:
			var punto := centro + Vector2.from_angle(TAU * paso / 16.0) * radio
			if not hay_colision_en(punto, 1.0):
				return punto
	return centro


## Red de seguridad: si Aurelio queda metido DENTRO de una pared u objeto
## sólido (no solo pegado a él), no podría moverse nunca. Si pasa más de
## un instante, lo saca al punto libre más cercano.
func _vigilar_atasco(delta: float) -> void:
	if not hay_colision_en(global_position):
		_tiempo_atascado = 0.0
		return
	_tiempo_atascado += delta
	if _tiempo_atascado > 0.2:
		global_position = punto_libre([global_position])
		velocity = Vector2.ZERO
		_tiempo_atascado = 0.0


func teletransportar(posicion: Vector2, mirar: Vector2 = Vector2.ZERO) -> void:
	global_position = posicion
	velocity = Vector2.ZERO
	if mirar != Vector2.ZERO:
		direccion = _cardinal(mirar)
	camara.reset_smoothing()


## Gira hacia un punto (para cinemáticas). Se puede esperar con await.
func mirar_hacia(punto: Vector2, duracion: float = 0.3) -> void:
	var hacia := punto - global_position
	if hacia.length() > 0.5:
		direccion = _cardinal(hacia)
	await get_tree().create_timer(maxf(duracion, 0.01)).timeout


## Camina solo hasta un punto (para cinemáticas).
func caminar_a(punto: Vector2, rapidez: float = VELOCIDAD_CAMINAR) -> void:
	_caminando_solo = true
	direccion = _cardinal(punto - global_position)
	var duracion := global_position.distance_to(punto) / maxf(rapidez, 1.0)
	var tween := create_tween()
	tween.tween_method(_mover_solo, global_position, punto, duracion)
	await tween.finished
	_fase = 0.0
	_caminando_solo = false


func _mover_solo(punto: Vector2) -> void:
	var antes := global_position
	global_position = punto
	_avanzar_pasos(global_position.distance_to(antes), VELOCIDAD_CAMINAR)


## Acercamiento dramático. fov 70 es la vista normal; menos es más cerca.
func cambiar_fov(fov: float, duracion: float) -> void:
	var zoom := 70.0 / maxf(fov, 1.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(camara, "zoom", Vector2(zoom, zoom), maxf(duracion, 0.01))
	await tween.finished


## Mueve la cámara para mirar un punto del mapa (cinemáticas).
func enfocar(punto: Vector2, duracion: float = 0.8) -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "_desplazamiento_camara", punto - global_position, maxf(duracion, 0.01))
	await tween.finished


## Devuelve la cámara a Aurelio.
func soltar_camara(duracion: float = 0.6) -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "_desplazamiento_camara", Vector2.ZERO, maxf(duracion, 0.01))
	await tween.finished


func _cardinal(vector: Vector2) -> Vector2:
	if absf(vector.x) > absf(vector.y):
		return Vector2.RIGHT if vector.x > 0.0 else Vector2.LEFT
	return Vector2.DOWN if vector.y >= 0.0 else Vector2.UP


func _al_latir(fuerza: float) -> void:
	_temblor = maxf(_temblor, 0.3 + fuerza * 0.7)


func _actualizar_objetivo() -> void:
	_interaccion.position = Vector2(0, -6) + direccion * 10.0
	var nuevo: Interactuable = null
	if not GameState.control_bloqueado and not escondido:
		var menor := INF
		for area in _interaccion.get_overlapping_areas():
			var objeto := area as Interactuable
			if objeto == null or not objeto.visible:
				continue
			var distancia := objeto.global_position.distance_to(_interaccion.global_position)
			if distancia < menor:
				menor = distancia
				nuevo = objeto
	if nuevo == _objetivo_actual and is_instance_valid(_objetivo_actual):
		return
	_objetivo_actual = nuevo
	objetivo_cambiado.emit(nuevo.texto_accion if nuevo else "")


func _alternar_linterna() -> void:
	if not GameState.tiene_linterna:
		return
	GameState.linterna_encendida = not GameState.linterna_encendida
	Audio.sfx("toc", -18.0, 1.8)


func _actualizar_linterna(_delta: float) -> void:
	var encendida := GameState.tiene_linterna and GameState.linterna_encendida and not escondido
	_linterna.visible = encendida
	if not encendida:
		return
	_linterna.position = Vector2(0, -10) + direccion * 46.0
	# Con poca cordura la linterna titila.
	var falla := GameState.cordura < 35.0 and randf() < 0.04
	_linterna.energy = 0.15 if falla else 0.9


func _usar_rosario() -> void:
	if GameState.rosario_usos <= 0:
		GameState.mostrar_mensaje("No tienes el rosario.")
		return
	var dama := get_tree().get_first_node_in_group("dama") as Dama
	if dama and dama.visible and dama.distancia_al_jugador() < DISTANCIA_ROSARIO:
		dama.repeler()
		GameState.rosario_usos -= 1
		Audio.sfx("campana", -4.0)
		GameState.mostrar_mensaje("La Dama retrocede ante el rosario. (Quedan %d usos)" % GameState.rosario_usos)
	else:
		GameState.mostrar_mensaje("Aprietas el rosario. Por ahora no hay nada de qué protegerse.")


func _usar_agua() -> void:
	if GameState.agua_usos <= 0:
		GameState.mostrar_mensaje("No tienes agua bendita.")
		return
	var mas_cercano: Farol = null
	var mejor_distancia := DISTANCIA_AGUA
	for nodo in get_tree().get_nodes_in_group("faroles"):
		var farol := nodo as Farol
		if farol == null or farol.encendido:
			continue
		var distancia := farol.global_position.distance_to(global_position)
		if distancia < mejor_distancia:
			mejor_distancia = distancia
			mas_cercano = farol
	if mas_cercano == null:
		GameState.mostrar_mensaje("No hay ningún farol apagado cerca.")
		return
	mas_cercano.encendido = true
	mas_cercano.parpadea = false
	GameState.agua_usos -= 1
	Audio.sfx("agua", -6.0)
	GameState.mostrar_mensaje("El agua bendita reaviva el farol. (Quedan %d usos)" % GameState.agua_usos)
