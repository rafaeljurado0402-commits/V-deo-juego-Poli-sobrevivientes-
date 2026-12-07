class_name MinijuegoTrance
extends CanvasLayer
## Minijuego de concentración para salir del trance de la Dama.
##
## Una luz oscila sobre una barra: hay que pulsar E o Espacio cuando
## pasa por la zona dorada. Cada acierto achica la zona. Tres aciertos
## lo superan; tres errores lo pierden (y cuestan una vida, ver
## MedidorCordura).

signal completado(exito: bool)

const ACIERTOS_NECESARIOS: int = 3
const ERRORES_PERMITIDOS: int = 3
const VELOCIDAD_INICIAL: float = 2.0
const AUMENTO_VELOCIDAD: float = 0.3
## Ancho de la zona dorada al empezar (px de la barra de 300).
const ANCHO_ZONA_INICIAL: float = 64.0
## Cada acierto multiplica el ancho de la zona por este valor.
const ENCOGIMIENTO_ZONA: float = 0.68
const ANCHO_ZONA_MINIMO: float = 18.0
## Margen para que cuente lo que el jugador VIO en pantalla: la imagen
## llega con algo de retraso, sobre todo en computadoras lentas.
const TOLERANCIA_SEGUNDOS: float = 0.09

var _tiempo: float = 0.0
var _velocidad: float = VELOCIDAD_INICIAL
var _aciertos: int = 0
var _errores: int = 0
var _activo: bool = false
## Posiciones recientes del marcador: [tiempo_ms, izquierda, derecha].
var _historial: Array[Vector3] = []
## Evita que una misma pulsación cuente dos veces.
var _bloqueo: float = 0.0

@onready var _barra: Control = %Barra
@onready var _zona: ColorRect = %Zona
@onready var _marcador: ColorRect = %Marcador
@onready var _contador: Label = %Contador


## Devuelve true si se superó el trance.
func jugar() -> bool:
	GameState.control_bloqueado = true
	# Esperar a que la barra tenga su tamaño real antes de ubicar la zona.
	await get_tree().process_frame
	_zona.size.x = ANCHO_ZONA_INICIAL
	_mover_zona()
	_actualizar_contador()
	_activo = true
	Audio.sfx("trance", -4.0)
	var exito: bool = await completado
	GameState.control_bloqueado = false
	queue_free()
	return exito


func _process(delta: float) -> void:
	if not _activo:
		return
	_bloqueo -= delta
	_tiempo += delta * _velocidad
	var recorrido := _barra.size.x - _marcador.size.x
	_marcador.position.x = (sin(_tiempo) * 0.5 + 0.5) * recorrido
	var ahora := float(Time.get_ticks_msec())
	_historial.append(Vector3(ahora, _marcador.position.x, _marcador.position.x + _marcador.size.x))
	while _historial.size() > 1 and ahora - _historial[0].x > TOLERANCIA_SEGUNDOS * 1000.0:
		_historial.pop_front()


func _input(event: InputEvent) -> void:
	if not _activo or event.is_echo():
		return
	if not (event.is_action_pressed("interactuar") or event.is_action_pressed("ui_accept")):
		return
	get_viewport().set_input_as_handled()
	if _bloqueo > 0.0:
		return
	_bloqueo = 0.15
	if _toco_la_zona():
		_aciertos += 1
		_velocidad += AUMENTO_VELOCIDAD
		Audio.sfx("latido")
		_destello(Color(1, 1, 0.7))
		if _aciertos >= ACIERTOS_NECESARIOS:
			_activo = false
			completado.emit(true)
			return
		_zona.size.x = maxf(_zona.size.x * ENCOGIMIENTO_ZONA, ANCHO_ZONA_MINIMO)
		_mover_zona()
	else:
		_errores += 1
		Audio.sfx("susurro_risa", -4.0)
		_destello(Color(1, 0.3, 0.3))
		if _errores >= ERRORES_PERMITIDOS:
			_activo = false
			completado.emit(false)
			return
	_actualizar_contador()


## True si el marcador tocó la zona en este momento o en lo que se vio
## en pantalla hace un instante.
func _toco_la_zona() -> bool:
	var izquierda := _zona.position.x
	var derecha := izquierda + _zona.size.x
	for muestra in _historial:
		if muestra.z >= izquierda and muestra.y <= derecha:
			return true
	return _marcador.position.x + _marcador.size.x >= izquierda and _marcador.position.x <= derecha


func _mover_zona() -> void:
	var maximo := maxf(_barra.size.x - _zona.size.x, 0.0)
	_zona.position.x = randf_range(0.1, 0.9) * maximo
	_historial.clear()


func _destello(color: Color) -> void:
	_marcador.modulate = color * 1.6
	var tween := create_tween()
	tween.tween_property(_marcador, "modulate", Color.WHITE, 0.25)


func _actualizar_contador() -> void:
	_contador.text = "Aciertos %d / %d    Errores %d / %d" % [_aciertos, ACIERTOS_NECESARIOS, _errores, ERRORES_PERMITIDOS]
