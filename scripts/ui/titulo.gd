extends Control
## Pantalla de título.
##
## En web el audio solo funciona después de una interacción del
## jugador: el botón "Jugar" la provee.
## "Capítulos" permite saltar a cualquier capítulo (útil para probar).

@onready var _boton_jugar: Button = %BotonJugar
@onready var _boton_capitulos: Button = %BotonCapitulos
@onready var _lista_capitulos: GridContainer = %ListaCapitulos
@onready var _boton_calidad: Button = %BotonCalidad


func _ready() -> void:
	get_tree().paused = false
	GameState.control_bloqueado = false
	Audio.ambiente("ambiente_noche", -14.0)
	_boton_jugar.pressed.connect(_al_presionar_jugar)
	_boton_capitulos.pressed.connect(_al_presionar_capitulos)
	# El juego 2D no necesita ajustes de calidad gráfica.
	_boton_calidad.visible = false
	_construir_lista_capitulos()
	_lista_capitulos.visible = false
	_boton_jugar.grab_focus()


func _construir_lista_capitulos() -> void:
	for i in GameState.CAPITULOS.size():
		var datos: Dictionary = GameState.CAPITULOS[i]
		var boton := Button.new()
		boton.text = "%s: %s" % [datos["titulo"], datos["subtitulo"]]
		boton.add_theme_font_size_override("font_size", 8)
		boton.pressed.connect(_al_elegir_capitulo.bind(i))
		_lista_capitulos.add_child(boton)


func _al_presionar_jugar() -> void:
	GameState.reiniciar()
	GameState.ir_a_capitulo(0)


func _al_presionar_capitulos() -> void:
	_lista_capitulos.visible = not _lista_capitulos.visible


func _al_elegir_capitulo(indice: int) -> void:
	GameState.preparar_para_capitulo(indice)
	GameState.ir_a_capitulo(indice)
