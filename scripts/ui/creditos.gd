extends Control
## Créditos finales. Suben solos; E, Espacio, Esc o clic para saltar.
## El texto se edita directamente en el nodo Texto de Creditos.tscn.

const DURACION: float = 40.0

var _terminando: bool = false

@onready var _texto: Label = %Texto


func _ready() -> void:
	Audio.ambiente("ambiente_cantina", -12.0)
	await get_tree().process_frame
	_texto.position.y = size.y
	var tween := create_tween()
	tween.tween_property(_texto, "position:y", -_texto.size.y, DURACION)
	tween.finished.connect(_terminar)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("interactuar") or event.is_action_pressed("ui_accept") \
			or event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		_terminar()


func _terminar() -> void:
	if _terminando:
		return
	_terminando = true
	GameState.volver_al_titulo()
