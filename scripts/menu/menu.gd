extends Control
## Ventana de inicio (traída del proyecto PyWeekend): video de fondo en
## bucle, música y los botones Jugar, Opciones y Salir.
##
## INTEGRACIÓN: esta escena reemplaza a la antigua pantalla de título del
## juego final. "Jugar" ya no abre las escenas del proyecto PyWeekend:
## reinicia el estado y arranca el juego final desde el Capítulo I.
## Al terminar los créditos, GameState.volver_al_titulo() regresa aquí.

const RUTA_OPCIONES: String = "res://scenes/menu/Opciones.tscn"

@onready var _boton_jugar: Button = %Jugar
@onready var _boton_opciones: Button = %Opciones
@onready var _boton_salir: Button = %Salir


func _ready() -> void:
	# INTEGRACIÓN: se deja el juego en un estado limpio (por si se vuelve
	# aquí desde los créditos o desde una partida en pausa).
	get_tree().paused = false
	GameState.control_bloqueado = false
	Audio.ambiente("")  # el menú usa su propia música
	_boton_jugar.pressed.connect(_al_presionar_jugar)
	_boton_opciones.pressed.connect(_al_presionar_opciones)
	_boton_salir.pressed.connect(_al_presionar_salir)
	# En el navegador no se puede cerrar la pestaña desde el juego.
	_boton_salir.visible = not OS.has_feature("web")
	_boton_jugar.grab_focus()


## INTEGRACIÓN: punto de entrada al juego final.
func _al_presionar_jugar() -> void:
	_boton_jugar.disabled = true
	GameState.reiniciar()
	GameState.ir_a_capitulo(0)


func _al_presionar_opciones() -> void:
	get_tree().change_scene_to_file(RUTA_OPCIONES)


func _al_presionar_salir() -> void:
	get_tree().quit()
