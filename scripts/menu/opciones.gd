extends Control
## Menú de opciones (del proyecto PyWeekend): volumen y resolución.
## Esc vuelve al menú de inicio.

const RUTA_MENU: String = "res://scenes/menu/Menu.tscn"
const RUTA_VOLUMEN: String = "res://scenes/menu/Volumen.tscn"
const RUTA_RESOLUCION: String = "res://scenes/menu/Resolucion.tscn"


func _ready() -> void:
	%Volumen.pressed.connect(get_tree().change_scene_to_file.bind(RUTA_VOLUMEN))
	%Resolucion.pressed.connect(get_tree().change_scene_to_file.bind(RUTA_RESOLUCION))
	%Atras.pressed.connect(get_tree().change_scene_to_file.bind(RUTA_MENU))
	%Volumen.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file(RUTA_MENU)
