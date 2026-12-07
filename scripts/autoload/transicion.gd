extends CanvasLayer
## Fundidos a negro y tarjetas de capítulo (autoload "Transicion").

const DURACION_FUNDIDO: float = 0.8
const DURACION_TEXTO: float = 2.8

var _ocupado: bool = false

@onready var _negro: ColorRect = %Negro
@onready var _textos: Control = %Textos
@onready var _titulo: Label = %Titulo
@onready var _subtitulo: Label = %Subtitulo
@onready var _detalle: Label = %Detalle


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_negro.modulate.a = 0.0
	_textos.modulate.a = 0.0


func fundir_a_negro(duracion: float = DURACION_FUNDIDO) -> void:
	var tween := create_tween()
	tween.tween_property(_negro, "modulate:a", 1.0, duracion)
	await tween.finished


func fundir_desde_negro(duracion: float = DURACION_FUNDIDO) -> void:
	var tween := create_tween()
	tween.tween_property(_negro, "modulate:a", 0.0, duracion)
	await tween.finished


## Corte seco a negro (para sustos).
func negro_instantaneo() -> void:
	_negro.modulate.a = 1.0


## Muestra texto centrado sobre la pantalla (normalmente en negro).
func mostrar_texto(titulo: String, subtitulo: String = "", detalle: String = "", duracion: float = DURACION_TEXTO) -> void:
	_titulo.text = titulo
	_subtitulo.text = subtitulo
	_detalle.text = detalle
	var tween := create_tween()
	tween.tween_property(_textos, "modulate:a", 1.0, 0.6)
	tween.tween_interval(duracion)
	tween.tween_property(_textos, "modulate:a", 0.0, 0.6)
	await tween.finished


## Funde a negro, muestra una tarjeta opcional, cambia de escena y vuelve.
func cambiar_escena(ruta: String, titulo: String = "", subtitulo: String = "", detalle: String = "") -> void:
	if _ocupado:
		return
	_ocupado = true
	GameState.control_bloqueado = true
	await fundir_a_negro()
	if not titulo.is_empty():
		await mostrar_texto(titulo, subtitulo, detalle)
	# Se libera el control antes del cambio: la escena nueva puede
	# volver a bloquearlo en su _ready() si empieza con una cinemática.
	GameState.control_bloqueado = false
	get_tree().change_scene_to_file(ruta)
	await get_tree().process_frame
	await get_tree().process_frame
	_ocupado = false
	await fundir_desde_negro()
