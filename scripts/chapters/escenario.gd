class_name Escenario
extends Node2D
## Base de cada lugar del juego (cuarto, patio, cantina, calles…).
##
## Al empezar coloca a Aurelio en el marcador por donde llega
## (GameState.punto_llegada) o en "PuntoInicio", y ajusta los límites
## de la cámara al tamaño del fondo. Los capítulos heredan de aquí y
## llaman a super() en su _ready().

## Tamaño del mapa en píxeles. Si hay un nodo "Fondo" con imagen, se
## toma de la imagen.
@export var tamano: Vector2i = Vector2i(640, 360)

var jugador: Jugador = null


func _ready() -> void:
	jugador = get_node_or_null("Jugador") as Jugador
	var fondo := get_node_or_null("Fondo") as Sprite2D
	if fondo and fondo.texture:
		tamano = Vector2i(fondo.texture.get_size())
	if jugador == null:
		return
	var marcador: Node2D = null
	if not GameState.punto_llegada.is_empty():
		marcador = get_node_or_null(GameState.punto_llegada) as Node2D
	if marcador == null:
		marcador = get_node_or_null("PuntoInicio") as Node2D
	if marcador:
		jugador.teletransportar(marcador.global_position, Vector2.DOWN)
	GameState.punto_llegada = ""
	var camara := jugador.camara
	camara.limit_left = 0
	camara.limit_top = 0
	camara.limit_right = tamano.x
	camara.limit_bottom = tamano.y


## Cambia el color de la oscuridad general (niebla, amanecer…).
func tenir(color: Color, duracion: float = 1.0) -> void:
	var oscuridad := get_node_or_null("Oscuridad") as CanvasModulate
	if oscuridad == null:
		return
	var tween := create_tween()
	tween.tween_property(oscuridad, "color", color, maxf(duracion, 0.01))
	await tween.finished


func color_oscuridad() -> Color:
	var oscuridad := get_node_or_null("Oscuridad") as CanvasModulate
	return oscuridad.color if oscuridad else Color.WHITE
