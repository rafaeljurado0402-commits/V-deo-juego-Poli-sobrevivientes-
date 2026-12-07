class_name MinijuegoGolpes
extends CanvasLayer
## Minijuego de ritmo: tres golpes, una pausa y dos golpes.
##
## Se practica en el Cap. I y se usa de verdad en el Cap. VII.
## Se golpea con E o Espacio. Hay ayuda visual además del sonido.

signal intento_terminado(exito: bool)

const GOLPES: int = 5
const INDICE_PAUSA: int = 3  # la pausa larga va antes del 4.º golpe
const PAUSA_CORTA_MIN: float = 0.08
const PAUSA_CORTA_MAX: float = 0.8
const PAUSA_LARGA_MIN: float = 0.85
const PAUSA_LARGA_MAX: float = 3.0
const ESPERA_MAXIMA: float = 3.2
## Momentos (en segundos) de cada golpe en la demostración.
const RITMO_DEMOSTRACION := [0.0, 0.4, 0.8, 2.0, 2.4]
const COLOR_VACIO := Color(0.2, 0.17, 0.15)
const COLOR_GOLPE := Color(0.949, 0.757, 0.306)

var _tiempos: Array[float] = []
var _activo: bool = false
var _reloj: float = 0.0

@onready var _marcas: Array[ColorRect] = [%Golpe1, %Golpe2, %Golpe3, %Golpe4, %Golpe5]
@onready var _estado: Label = %Estado


func _ready() -> void:
	_refrescar()


func _process(delta: float) -> void:
	_reloj += delta
	if _activo and not _tiempos.is_empty() and _reloj - _tiempos.back() > ESPERA_MAXIMA:
		_terminar(false)


## Reproduce el ritmo correcto con sonido y luces.
func demostrar() -> void:
	_activo = false
	_tiempos.clear()
	_refrescar()
	_estado.text = "Escucha…"
	var anterior := 0.0
	for i in RITMO_DEMOSTRACION.size():
		var momento: float = RITMO_DEMOSTRACION[i]
		await get_tree().create_timer(momento - anterior + 0.001).timeout
		anterior = momento
		Audio.sfx("toc")
		_marcas[i].color = COLOR_GOLPE
	await get_tree().create_timer(1.0).timeout
	_estado.text = ""
	_refrescar()


func iniciar_intento() -> void:
	_tiempos.clear()
	_activo = true
	_estado.text = "Tu turno: golpea con E o Espacio."
	_refrescar()


## Modo práctica (Cap. I): hasta acertar o hasta agotar los intentos.
func jugar_practica(intentos: int = 3) -> bool:
	for intento in intentos:
		iniciar_intento()
		var exito: bool = await intento_terminado
		if exito:
			_estado.text = "¡Así es!"
			await get_tree().create_timer(1.2).timeout
			return true
		_estado.text = "No es así. Tres golpes… una pausa… dos golpes."
		await get_tree().create_timer(1.6).timeout
	return false


func _input(event: InputEvent) -> void:
	if not _activo:
		return
	if not (event.is_action_pressed("interactuar") or event.is_action_pressed("ui_accept")):
		return
	get_viewport().set_input_as_handled()
	_tiempos.append(_reloj)
	Audio.sfx("toc", 0.0, randf_range(0.95, 1.05))
	_refrescar()
	if _tiempos.size() >= GOLPES:
		_terminar(_ritmo_correcto())


func _ritmo_correcto() -> bool:
	for i in range(1, GOLPES):
		var pausa := _tiempos[i] - _tiempos[i - 1]
		if i == INDICE_PAUSA:
			if pausa < PAUSA_LARGA_MIN or pausa > PAUSA_LARGA_MAX:
				return false
		elif pausa < PAUSA_CORTA_MIN or pausa > PAUSA_CORTA_MAX:
			return false
	return true


func _terminar(exito: bool) -> void:
	_activo = false
	if not exito:
		_estado.text = "No es el ritmo…"
	intento_terminado.emit(exito)


func _refrescar() -> void:
	for i in _marcas.size():
		_marcas[i].color = COLOR_GOLPE if i < _tiempos.size() else COLOR_VACIO
