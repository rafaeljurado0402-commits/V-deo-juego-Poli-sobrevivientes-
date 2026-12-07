class_name Dama
extends Node2D
## La Dama Tapada. No camina: se desliza, aparece y desaparece.
##
## Si "persiguiendo" es true, caza a Aurelio:
##  - Si lo VE (cerca, sin paredes en medio, no escondido) va rápido.
##  - Si lo OYE (correr se oye de lejos, agachado casi nada) va al
##    lugar del ruido.
##  - Si no sabe dónde está, deambula hacia él, despacio.
## Si llega a donde él se escondió y no lo encuentra, se queda un rato
## mirando… y emite perdio_rastro. Al tocarlo emite alcanzo_jugador.
## El rosario la repele. Las distancias están en píxeles.

signal alcanzo_jugador
signal repelida
signal perdio_rastro

## Velocidad cuando lo ve (caminando, Aurelio no se le escapa).
@export var velocidad: float = 105.0
## Velocidad cuando va hacia un ruido o deambula.
@export var velocidad_acecho: float = 48.0
@export var distancia_alcance: float = 18.0
@export var distancia_vista: float = 240.0
## Distancia a la que oye un ruido de 1.0 (correr).
@export var radio_oido: float = 380.0
@export var oculta_al_inicio: bool = true

var persiguiendo: bool = false:
	set(valor):
		persiguiendo = valor
		_tiene_pista = false
		_buscando = 0.0
## true mientras lo está viendo.
var lo_ve: bool = false

var _pista: Vector2 = Vector2.ZERO
var _tiene_pista: bool = false
var _buscando: float = 0.0
var _hasta_aviso: float = 0.0

var _jugador: Jugador = null
var _tiempo: float = 0.0
var _hasta_salto: float = 4.0
var _hasta_voz: float = 3.0
## 1 = velo puesto, 0 = velo levantado (se ve la calavera).
var _velo: float = 1.0
var _furia: float = 0.0
var _voz: AudioStreamPlayer2D
var _luz: PointLight2D

const VOCES := ["dama_respiro", "dama_lamento", "susurro_acompaname", "susurro_voy",
		"susurro_aurelio", "susurro_risa", "susurro_teveo", "susurro_quedate", "susurro_corres"]
const CAPA_MUNDO: int = 1


func _enter_tree() -> void:
	add_to_group("dama")


func _ready() -> void:
	_jugador = get_tree().get_first_node_in_group("jugador") as Jugador
	_voz = AudioStreamPlayer2D.new()
	_voz.max_distance = 900.0
	_voz.attenuation = 1.4
	add_child(_voz)
	# Una luz fría y débil: se la adivina en la oscuridad.
	_luz = PointLight2D.new()
	_luz.texture = Figura.textura_luz()
	_luz.texture_scale = 0.9
	_luz.color = Color(0.55, 0.45, 0.85)
	_luz.energy = 0.7
	_luz.position = Vector2(0, -18)
	add_child(_luz)
	if oculta_al_inicio:
		visible = false


func _process(delta: float) -> void:
	if not visible or _jugador == null:
		return
	_tiempo += delta
	_furia = maxf(_furia - delta * 0.5, 0.0)
	queue_redraw()
	_hasta_voz -= delta
	if _hasta_voz <= 0.0:
		_hasta_voz = randf_range(6.0, 11.0)
		hablar(VOCES.pick_random(), -4.0)
	if persiguiendo and not GameState.control_bloqueado:
		_cazar(delta)


func _cazar(delta: float) -> void:
	var distancia := global_position.distance_to(_jugador.global_position)
	var escondido := _jugador.escondido
	var vista := distancia_vista
	if _jugador.agachado and not _jugador.esta_en_luz():
		vista *= 0.5  # agachado en la sombra cuesta verlo
	var antes := lo_ve
	lo_ve = not escondido and distancia < vista and _linea_libre()
	var rapidez := velocidad_acecho
	if lo_ve:
		_pista = _jugador.global_position
		_tiene_pista = true
		_buscando = 0.0
		rapidez = velocidad
		_hasta_aviso -= delta
		if not antes and _hasta_aviso <= 0.0:
			_hasta_aviso = 6.0
			hablar(["susurro_teveo", "susurro_risa", "susurro_corres"].pick_random(), 2.0)
	elif distancia < _jugador.ruido() * radio_oido:
		_pista = _jugador.global_position
		_tiene_pista = true
		_buscando = 0.0
		rapidez = velocidad_acecho * 1.5

	var destino := _pista if _tiene_pista else _jugador.global_position
	if _tiene_pista and not lo_ve and global_position.distance_to(destino) < 6.0:
		# Llegó adonde lo oyó y no lo ve: se queda quieta, buscando.
		_buscando += delta
		if _buscando > 4.0:
			_buscando = 0.0
			_tiene_pista = false
			if escondido:
				perdio_rastro.emit()
		return
	global_position = global_position.move_toward(destino, rapidez * delta)
	# Cuando lo ve de lejos, a veces "salta" hacia adelante, como un corte de película.
	_hasta_salto -= delta
	if lo_ve and _hasta_salto <= 0.0:
		_hasta_salto = randf_range(4.0, 8.0)
		if distancia > 150.0:
			global_position = global_position.move_toward(destino, 45.0)
			hablar("dama_respiro", 2.0)
	if not escondido and distancia <= distancia_alcance:
		persiguiendo = false
		alcanzo_jugador.emit()


## true si no hay paredes entre ella y Aurelio.
func _linea_libre() -> bool:
	var consulta := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -10),
			_jugador.global_position + Vector2(0, -10), CAPA_MUNDO)
	consulta.exclude = [_jugador.get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(consulta).is_empty()


func aparecer(posicion: Vector2) -> void:
	global_position = posicion
	visible = true
	revelar(false)
	_hasta_voz = randf_range(4.0, 7.0)
	hablar("dama_lamento", -2.0)


## Reproduce un sonido de sfx/ desde la posición de la Dama.
func hablar(nombre: String, volumen_db: float = 0.0) -> void:
	if _voz == null:
		return
	_voz.stream = load("res://assets/audio/sfx/%s.wav" % nombre) as AudioStream
	_voz.volume_db = volumen_db
	_voz.pitch_scale = randf_range(0.95, 1.02)
	_voz.play()
	Audio.subtitular(nombre)


func desaparecer() -> void:
	visible = false
	if _voz:
		_voz.stop()
	persiguiendo = false
	lo_ve = false


## Muestra (o tapa) su verdadero rostro en el mapa.
func revelar(mostrar: bool = true) -> void:
	_velo = 0.0 if mostrar else 1.0
	queue_redraw()


## Levanta el velo despacio en el mapa. Para el primer plano de la
## cinemática se usa RetratoDama.
func levantar_velo(duracion: float = 2.6) -> void:
	var tween := create_tween()
	tween.tween_property(self, "_velo", 0.0, maxf(duracion, 0.01))
	await tween.finished


func mostrar_furia() -> void:
	_furia = 1.0
	await get_tree().create_timer(0.6).timeout


## Susto cuando lo atrapa: le salta a la cara sin velo (primer plano).
## Al terminar desaparece. El capítulo decide el castigo.
func atrapar(jugador: Jugador) -> void:
	persiguiendo = false
	GameState.control_bloqueado = true
	global_position = jugador.global_position + Vector2(0, 2)
	revelar(true)
	hablar("susurro_risa", 4.0)
	await RetratoDama.en(get_tree()).susto(1.0)
	desaparecer()
	GameState.control_bloqueado = false


func repeler() -> void:
	desaparecer()
	repelida.emit()


func distancia_al_jugador() -> float:
	if _jugador == null:
		return INF
	return global_position.distance_to(_jugador.global_position)


func _draw() -> void:
	var flota := sin(_tiempo * 1.6) * 1.5
	# Sombra (no toca el piso: flota).
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 9.0, Color(0, 0, 0, 0.45))
	draw_set_transform(Vector2(0, flota - 2.0), 0.0, Vector2.ONE)
	var negro := Color(0.0, 0.0, 0.0)
	var violeta := Color("5b3a7a")
	# Vestido largo hasta el piso, sin pies.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-5, -24), Vector2(5, -24), Vector2(11, 0), Vector2(-11, 0)]), negro)
	draw_polyline(PackedVector2Array([Vector2(-11, 0), Vector2(-5, -24), Vector2(5, -24), Vector2(11, 0)]), violeta, 1.0)
	# Brazos pegados al cuerpo.
	draw_rect(Rect2(-8, -22, 3, 12), negro)
	draw_rect(Rect2(5, -22, 3, 12), negro)
	# Cabeza y tocado alto.
	var cabeza := Vector2(0, -29)
	draw_colored_polygon(PackedVector2Array([
		cabeza + Vector2(-6, 4), cabeza + Vector2(-5, -6), cabeza + Vector2(0, -12),
		cabeza + Vector2(5, -6), cabeza + Vector2(6, 4)]), negro)
	if _velo < 0.5:
		# Sin velo: la calavera.
		draw_circle(cabeza, 5.0, Color("ddd5c0"))
		var ojos := Color(0.75, 0.05, 0.05) if _furia > 0.0 else Color.BLACK
		draw_rect(Rect2(cabeza + Vector2(-3, -1.5), Vector2(2, 2.2)), ojos)
		draw_rect(Rect2(cabeza + Vector2(1, -1.5), Vector2(2, 2.2)), ojos)
		draw_rect(Rect2(cabeza + Vector2(-0.5, 1.2), Vector2(1, 1)), Color.BLACK)
		draw_line(cabeza + Vector2(-2.5, 3.3), cabeza + Vector2(2.5, 3.3), Color.BLACK, 1.0)
	else:
		draw_circle(cabeza, 5.0, Color(0.06, 0.04, 0.08))
		draw_arc(cabeza, 5.0, PI * 1.1, PI * 1.9, 8, violeta, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
