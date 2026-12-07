extends Escenario
## Capítulo VI: La última persecución.
##
## Una carrera contra la Dama. Ella aparece detrás de Aurelio y lo sigue
## por las calles (avanza por la misma ruta, nunca atraviesa casas). Una
## flecha arriba de la pantalla marca el camino hasta el almendro viejo.
## Si Aurelio se demora o se pierde, ella lo alcanza: susto en la cara y
## pierde una vida (vuelve a la última esquina). Al llegar al almendro,
## el capítulo termina.
##
## El rosario la hace retroceder unos metros. Para ajustar la dificultad
## cambia VELOCIDAD_INICIAL, VELOCIDAD_FINAL y VENTAJA (en píxeles).

## Esquinas del recorrido, en orden. La primera queda detrás del punto
## de partida: de ahí sale ella.
const RUTA: Array[Vector2] = [
	Vector2(150, 1180), Vector2(150, 200), Vector2(750, 200), Vector2(750, 1000), Vector2(1250, 1000),
]
## Píxeles por metro (para mostrar la distancia en metros).
const PIXELES_POR_METRO: float = 15.0
## Aurelio corre a 130 px/s; ella empieza más lenta y va acelerando.
const VELOCIDAD_INICIAL: float = 99.0
const VELOCIDAD_FINAL: float = 122.0
const SEGUNDOS_HASTA_MAXIMA: float = 50.0
## Píxeles que Aurelio le lleva de ventaja al reintentar.
const VENTAJA: float = 200.0
## Si se aleja demasiado, ella acorta distancia (nunca se pierde de vista).
const DISTANCIA_MAXIMA: float = 370.0
const DISTANCIA_ALCANCE: float = 20.0
const RETROCESO_ROSARIO: float = 140.0
const COLOR_NIEBLA := Color(0.45, 0.45, 0.6)
const COLOR_NIEBLA_CERCA := Color(0.32, 0.25, 0.38)

var _largos: Array[float] = []
var _total: float = 0.0
var _avance_dama: float = 0.0
var _avance_jugador: float = 0.0
var _tiempo: float = 0.0
var _corriendo: bool = false
var _terminado: bool = false
var _hasta_latido: float = 0.0
var _hasta_paso: float = 0.0
## Índice de la última esquina alcanzada (para reintentar desde ahí).
var _esquina: int = 0
var _flecha: Control
var _texto_distancia: Label
var _color_base: Color

@onready var _dama: Dama = %Dama
@onready var _medidor: MedidorCordura = %MedidorCordura
@onready var _almendro: Marker2D = %Almendro


func _ready() -> void:
	super()
	jugador.puede_correr = true
	jugador.direccion = Vector2.UP
	GameState.objetivo = "¡Corre al almendro viejo! No dejes que te alcance"
	Audio.ambiente("ambiente_persecucion", -17.0)
	_dama.repelida.connect(_al_ser_repelida)
	var acumulado := 0.0
	_largos.append(0.0)
	for i in range(1, RUTA.size()):
		acumulado += RUTA[i].distance_to(RUTA[i - 1])
		_largos.append(acumulado)
	_total = acumulado
	_color_base = color_oscuridad()
	_crear_flecha()
	_intro()


## Pasos detrás. Aurelio voltea: ella está al fondo de la calle.
func _intro() -> void:
	GameState.control_bloqueado = true
	_flecha.visible = false
	await get_tree().create_timer(1.2).timeout
	Audio.silencio(0.4)
	for i in 4:
		Audio.sfx("paso_dama", -4.0 + i * 2.0, 0.9)
		await get_tree().create_timer(0.55).timeout
	_dama.aparecer(_punto(0.0))
	await jugador.mirar_hacia(_dama.global_position, 0.2)
	await jugador.enfocar(_dama.global_position, 0.6)
	_dama.hablar("susurro_voy", 4.0)
	GameState.latido.emit(0.8)
	tenir(COLOR_NIEBLA, 2.0)
	await get_tree().create_timer(1.8).timeout
	Audio.sfx("golpe_susto", -6.0)
	await jugador.soltar_camara(0.3)
	jugador.direccion = Vector2.UP
	Audio.fin_silencio(0.5)
	GameState.mostrar_mensaje("¡CORRE! (Shift) Sigue la flecha hasta el almendro viejo.")
	_flecha.visible = true
	GameState.control_bloqueado = false
	_avance_dama = 0.0
	_corriendo = true


func _process(delta: float) -> void:
	if not _corriendo or _terminado:
		return
	_avance_jugador = _progreso_de(jugador.global_position)
	_actualizar_esquina()
	_actualizar_flecha()
	if _avance_jugador >= _total - 30.0:
		_llegar()
		return
	if GameState.control_bloqueado or _medidor.en_trance or not _dama.visible:
		return
	_tiempo += delta
	var t := clampf(_tiempo / SEGUNDOS_HASTA_MAXIMA, 0.0, 1.0)
	var velocidad := lerpf(VELOCIDAD_INICIAL, VELOCIDAD_FINAL, t)
	var distancia := _avance_jugador - _avance_dama
	if distancia > DISTANCIA_MAXIMA:
		velocidad += 40.0
	_avance_dama = minf(_avance_dama + velocidad * delta, _avance_jugador)
	_dama.global_position = _punto(_avance_dama)
	_efectos_cercania(distancia, delta)
	if distancia < DISTANCIA_ALCANCE or _dama.distancia_al_jugador() < DISTANCIA_ALCANCE:
		_atrapado()


## Cuanto más cerca, más fuerte el corazón, sus pasos y la oscuridad.
func _efectos_cercania(distancia: float, delta: float) -> void:
	var miedo := 1.0 - clampf((distancia - 30.0) / 210.0, 0.0, 1.0)
	var oscuridad := get_node_or_null("Oscuridad") as CanvasModulate
	if oscuridad:
		oscuridad.color = COLOR_NIEBLA.lerp(COLOR_NIEBLA_CERCA, miedo)
	_hasta_latido -= delta
	if miedo > 0.3 and _hasta_latido <= 0.0:
		_hasta_latido = lerpf(1.1, 0.4, miedo)
		GameState.latido.emit(miedo)
	_hasta_paso -= delta
	if _hasta_paso <= 0.0:
		_hasta_paso = 0.45
		Audio.sfx("paso_dama", lerpf(-16.0, -2.0, miedo), randf_range(0.85, 1.0))


func _atrapado() -> void:
	_corriendo = false
	_flecha.visible = false
	await _dama.atrapar(jugador)
	GameState.cordura -= 25.0
	if GameState.perder_vida():
		_terminado = true
		return
	# Otra vez desde la última esquina, con ella detrás.
	await Transicion.fundir_a_negro(0.3)
	var esquina := RUTA[_esquina]
	var siguiente := RUTA[mini(_esquina + 1, RUTA.size() - 1)]
	jugador.teletransportar(esquina, siguiente - esquina)
	_avance_dama = maxf(_largos[_esquina] - VENTAJA, 0.0)
	_dama.aparecer(_punto(_avance_dama))
	await Transicion.fundir_desde_negro(0.4)
	GameState.mostrar_mensaje("¡Corre!")
	_flecha.visible = true
	_corriendo = true


func _al_ser_repelida() -> void:
	_avance_dama = maxf(_avance_dama - RETROCESO_ROSARIO, 0.0)
	await get_tree().create_timer(1.2).timeout
	if _corriendo and not _terminado:
		_dama.aparecer(_punto(_avance_dama))


func _actualizar_esquina() -> void:
	for i in range(_esquina + 1, RUTA.size() - 1):
		if _avance_jugador >= _largos[i]:
			_esquina = i


## Llega al almendro: ella grita y se desvanece entre la niebla.
func _llegar() -> void:
	_terminado = true
	_corriendo = false
	_flecha.visible = false
	GameState.control_bloqueado = true
	await jugador.mirar_hacia(_almendro.global_position, 0.3)
	await jugador.enfocar(_almendro.global_position, 0.8)
	await Dialogo.iniciar("cap6_almendro", false)
	await jugador.enfocar(_dama.global_position, 0.6)
	_dama.hablar("dama_lamento", 6.0)
	_dama.revelar(true)
	GameState.latido.emit(1.0)
	await get_tree().create_timer(1.4).timeout
	_dama.desaparecer()
	tenir(_color_base, 2.0)
	await jugador.soltar_camara(0.6)
	await get_tree().create_timer(0.6).timeout
	GameState.control_bloqueado = false
	GameState.siguiente_capitulo()


# ------------------------------------------------------------ recorrido

## Punto de la ruta a "avance" píxeles del inicio.
func _punto(avance: float) -> Vector2:
	avance = clampf(avance, 0.0, _total)
	for i in range(1, RUTA.size()):
		if avance <= _largos[i]:
			var tramo := _largos[i] - _largos[i - 1]
			return RUTA[i - 1].lerp(RUTA[i], (avance - _largos[i - 1]) / maxf(tramo, 0.001))
	return RUTA[RUTA.size() - 1]


## Cuántos píxeles de la ruta lleva recorridos alguien en esa posición.
func _progreso_de(posicion: Vector2) -> float:
	var mejor := 0.0
	var menor := INF
	for i in range(1, RUTA.size()):
		var a := RUTA[i - 1]
		var b := RUTA[i]
		var ab := b - a
		var t := clampf((posicion - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var distancia := posicion.distance_to(a + ab * t)
		# Pequeña preferencia por tramos más adelantados en las esquinas.
		if distancia < menor - 0.01:
			menor = distancia
			mejor = _largos[i - 1] + ab.length() * t
	return mejor


# ------------------------------------------------------------ flecha

func _crear_flecha() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 6
	add_child(capa)
	_flecha = Control.new()
	capa.add_child(_flecha)
	var forma := Polygon2D.new()
	forma.polygon = PackedVector2Array([
		Vector2(0, -16), Vector2(11, 3), Vector2(4, 3), Vector2(4, 14),
		Vector2(-4, 14), Vector2(-4, 3), Vector2(-11, 3),
	])
	forma.color = Color(0.95, 0.85, 0.6, 0.85)
	_flecha.add_child(forma)
	var borde := Line2D.new()
	borde.points = forma.polygon
	borde.closed = true
	borde.width = 1.5
	borde.default_color = Color(0.1, 0.05, 0.03, 0.9)
	_flecha.add_child(borde)
	_texto_distancia = Label.new()
	_texto_distancia.add_theme_font_size_override("font_size", 10)
	_texto_distancia.add_theme_color_override("font_color", Color(0.95, 0.85, 0.6))
	_texto_distancia.add_theme_constant_override("outline_size", 4)
	_texto_distancia.add_theme_color_override("font_outline_color", Color.BLACK)
	_texto_distancia.size = Vector2(120, 16)
	_texto_distancia.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	capa.add_child(_texto_distancia)


func _actualizar_flecha() -> void:
	var centro := get_viewport().get_visible_rect().size.x * 0.5
	_flecha.position = Vector2(centro, 48)
	_texto_distancia.position = Vector2(centro - 60, 64)
	var objetivo := _punto(_avance_jugador + 100.0)
	var hacia := objetivo - jugador.global_position
	_flecha.rotation = hacia.angle() + PI * 0.5
	_texto_distancia.visible = _flecha.visible
	_texto_distancia.text = "Almendro: %d m" % int(maxf(_total - _avance_jugador, 0.0) / PIXELES_POR_METRO)
