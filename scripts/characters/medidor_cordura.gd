class_name MedidorCordura
extends Node
## Hace subir la cordura en la luz y bajar en la oscuridad.
##
## Con poca cordura se oyen susurros alrededor de Aurelio y su corazón
## late cada vez más fuerte y rápido. Si llega a 0 lanza el minijuego
## de trance: fallarlo cuesta una vida (ver GameState.perder_vida).
## Se agrega a los capítulos con peligro.

signal trance_iniciado
signal trance_terminado

const ESCENA_TRANCE: PackedScene = preload("res://scenes/ui/MinijuegoTrance.tscn")

@export var perdida_oscuridad: float = 2.3
@export var recuperacion_luz: float = 2.5
@export var cordura_tras_trance: float = 50.0
## Debajo de este valor empiezan los susurros.
@export var umbral_susurros: float = 65.0
## Debajo de este valor se oye el corazón.
@export var umbral_latido: float = 50.0

## Se puede subir para presionar al jugador (p. ej. si tarda demasiado).
var multiplicador_perdida: float = 1.0
var en_trance: bool = false

var _jugador: Jugador = null
var _hasta_susurro: float = 6.0
var _hasta_latido: float = 0.0
var _voz: AudioStreamPlayer2D
var _corazon: AudioStreamPlayer


func _ready() -> void:
	_jugador = get_tree().get_first_node_in_group("jugador") as Jugador
	GameState.cordura_visible = true
	GameState.vidas_visibles = true
	_voz = AudioStreamPlayer2D.new()
	_voz.bus = &"Efectos"
	_voz.max_distance = 600.0
	add_child(_voz)
	_corazon = AudioStreamPlayer.new()
	_corazon.bus = &"Efectos"
	add_child(_corazon)
	_corazon.stream = load("res://assets/audio/sfx/latido.wav") as AudioStream


func _exit_tree() -> void:
	GameState.cordura_visible = false
	GameState.vidas_visibles = false


func _process(delta: float) -> void:
	if GameState.control_bloqueado or _jugador == null:
		return
	if not en_trance:
		if _jugador.esta_en_luz():
			GameState.cordura += recuperacion_luz * delta
		else:
			var linterna := 0.5 if GameState.tiene_linterna and GameState.linterna_encendida else 1.0
			GameState.cordura -= perdida_oscuridad * multiplicador_perdida * linterna * delta
		if GameState.cordura <= 0.0:
			iniciar_trance()
			return
	_actualizar_susurros(delta)
	_actualizar_latido(delta)


## Susurros que vienen de cualquier lado (más seguidos cuanto menos cordura).
func _actualizar_susurros(delta: float) -> void:
	var cordura := GameState.cordura
	if cordura >= umbral_susurros:
		_hasta_susurro = minf(_hasta_susurro, 4.0)
		return
	var miedo := 1.0 - cordura / umbral_susurros
	_hasta_susurro -= delta
	if _hasta_susurro <= 0.0:
		# Pocos y espaciados: el silencio entre susurros da más miedo.
		_hasta_susurro = lerpf(16.0, 6.0, miedo) * randf_range(0.7, 1.3)
		var angulo := randf() * TAU
		_voz.global_position = _jugador.global_position + Vector2(cos(angulo), sin(angulo)) * randf_range(40.0, 90.0)
		var nombre: String = Audio.SUSURROS_CON_FRASE.pick_random() if randf() < 0.8 else "susurro_risa"
		_voz.stream = load("res://assets/audio/sfx/%s.wav" % nombre) as AudioStream
		_voz.volume_db = lerpf(-14.0, -2.0, miedo)
		_voz.pitch_scale = randf_range(0.9, 1.0)
		_voz.play()
		Audio.subtitular(nombre)


## Latido del corazón: más rápido y fuerte cuanto más baja la cordura.
func _actualizar_latido(delta: float) -> void:
	var cordura := GameState.cordura
	if cordura >= umbral_latido and not en_trance:
		return
	var miedo := 1.0 if en_trance else 1.0 - cordura / umbral_latido
	_hasta_latido -= delta
	if _hasta_latido > 0.0:
		return
	_hasta_latido = lerpf(1.15, 0.42, miedo)
	_corazon.volume_db = lerpf(-12.0, 3.0, miedo)
	_corazon.pitch_scale = lerpf(0.95, 1.12, miedo)
	_corazon.play()
	GameState.latido.emit(miedo)


func iniciar_trance() -> void:
	if en_trance:
		return
	en_trance = true
	trance_iniciado.emit()
	while true:
		var trance := ESCENA_TRANCE.instantiate() as MinijuegoTrance
		add_child(trance)
		var exito: bool = await trance.jugar()
		if exito:
			break
		if GameState.perder_vida():
			return  # sin vidas: el capítulo vuelve a empezar
		GameState.mostrar_mensaje("La mente se te nubla otra vez… Concéntrate.")
		await get_tree().create_timer(0.8).timeout
	GameState.cordura = cordura_tras_trance
	en_trance = false
	trance_terminado.emit()
