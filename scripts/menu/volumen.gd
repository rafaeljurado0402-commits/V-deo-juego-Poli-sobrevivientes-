extends Control
## Volumen por canal de audio (del proyecto PyWeekend).
##
## INTEGRACIÓN: cada deslizador controla un bus de default_bus_layout.tres
## a través del autoload Ajustes, que además lo guarda para la próxima
## vez. "Menú" = música del menú; "Música" = sonidos de fondo del juego;
## "Efectos" = pasos, puertas, voces y susurros. Esc vuelve atrás.

const RUTA_OPCIONES: String = "res://scenes/menu/Opciones.tscn"
const BUSES := {"Menu": "Menú", "Musica": "Música Juego", "Efectos": "Efectos"}


func _ready() -> void:
	for nodo: String in BUSES:
		var deslizador := get_node("%" + nodo) as HSlider
		var bus: String = BUSES[nodo]
		deslizador.value = Ajustes.volumen(bus)
		deslizador.value_changed.connect(_al_mover.bind(bus))
	%Atras.pressed.connect(_volver)
	%Menu.grab_focus()


func _al_mover(valor: float, bus: String) -> void:
	Ajustes.poner_volumen(bus, valor)
	# Un sonido corto para escuchar el volumen de los efectos al moverlo.
	if bus == "Efectos":
		Audio.sfx("toc", -8.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_volver()


func _volver() -> void:
	get_tree().change_scene_to_file(RUTA_OPCIONES)
