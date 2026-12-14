extends Control
## Resolución y pantalla completa (del proyecto PyWeekend).
##
## INTEGRACIÓN: el juego se dibuja a 640x360 y se escala solo
## (stretch "canvas_items"), así que cambiar el tamaño de la ventana no
## descuadra nada. Las opciones las aplica y guarda el autoload Ajustes.
## En el navegador el tamaño lo decide la página: ahí solo se muestra
## "Pantalla completa". F11 también funciona. Esc vuelve atrás.

const RUTA_OPCIONES: String = "res://scenes/menu/Opciones.tscn"
const RESOLUCIONES: Array[Vector2i] = [
	Vector2i(1920, 1080), Vector2i(1600, 900), Vector2i(1366, 768),
	Vector2i(1280, 720), Vector2i(1024, 576), Vector2i(800, 450),
]

@onready var _lista: OptionButton = %Lista
@onready var _completa: CheckButton = %PantallaCompleta


func _ready() -> void:
	_lista.clear()
	for r in RESOLUCIONES:
		_lista.add_item("%d x %d" % [r.x, r.y])
	var actual := RESOLUCIONES.find(Ajustes.resolucion)
	if actual < 0:
		actual = RESOLUCIONES.find(get_window().size)
	_lista.select(actual)
	_lista.item_selected.connect(func(indice: int) -> void: Ajustes.poner_resolucion(RESOLUCIONES[indice]))
	_completa.set_pressed_no_signal(Ajustes.pantalla_completa)
	_completa.toggled.connect(Ajustes.poner_pantalla_completa)
	Ajustes.pantalla_completa_cambiada.connect(_completa.set_pressed_no_signal)
	%Atras.pressed.connect(_volver)
	var en_web := OS.has_feature("web")
	_lista.visible = not en_web
	%TituloLista.visible = not en_web
	_completa.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_volver()


func _volver() -> void:
	get_tree().change_scene_to_file(RUTA_OPCIONES)
