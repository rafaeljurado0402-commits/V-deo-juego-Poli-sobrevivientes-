class_name Escondite
extends Interactuable
## Ropero de madera con puertas de persiana donde Aurelio se esconde.
##
## Adentro no se mueve ni hace ruido y la Dama no lo ve (ver dama.gd).
## Se mira por entre las tablillas. E para salir. Si sale con la Dama
## al lado, lo atrapa. El origen es la base del ropero.

const ANCHO: float = 24.0
const ALTO: float = 34.0

var _ocupado: bool = false
var _jugador: Jugador = null
var _capa: CanvasLayer


func _ready() -> void:
	texto_accion = "Esconderse en el ropero"
	tamano_solido = Vector2(ANCHO, 10)
	radio = 18.0
	super()
	_crear_vista_persiana()


func interactuar(jugador: Jugador) -> void:
	if not habilitado or _ocupado:
		return
	_ocupado = true
	_jugador = jugador
	jugador.escondido = true
	jugador.velocity = Vector2.ZERO
	_capa.visible = true
	queue_redraw()
	Audio.sfx("puerta", -14.0, 1.4)
	GameState.mostrar_mensaje("Escondido. No hagas ruido… [E] para salir.")


func _unhandled_input(event: InputEvent) -> void:
	if not _ocupado:
		return
	if event.is_action_pressed("interactuar") and not GameState.control_bloqueado:
		get_viewport().set_input_as_handled()
		salir()


func salir() -> void:
	if not _ocupado:
		return
	_ocupado = false
	_capa.visible = false
	# Sale por el lado que esté libre: el ropero puede estar pegado a una
	# pared, y si Aurelio apareciera dentro de ella quedaría atrapado.
	var salida := _buscar_salida()
	_jugador.global_position = salida
	_jugador.velocity = Vector2.ZERO
	_jugador.direccion = _cardinal(salida - global_position)
	_jugador.camara.reset_smoothing()
	_jugador.escondido = false
	queue_redraw()
	Audio.sfx("puerta", -14.0, 1.3)


## Puntos por donde puede salir, del más natural (de frente) al menos
## natural (detrás del ropero). Devuelve el primero que está libre.
func _buscar_salida() -> Vector2:
	var lado: float = ANCHO * 0.5 + 8.0
	var candidatos: Array[Vector2] = []
	for distancia: float in [14.0, 22.0, 32.0]:
		candidatos.append(global_position + Vector2(0, distancia))
	for distancia: float in [lado, lado + 10.0]:
		candidatos.append(global_position + Vector2(distancia, 0))
		candidatos.append(global_position + Vector2(-distancia, 0))
	candidatos.append(global_position + Vector2(0, -(tamano_solido.y + 10.0)))
	return _jugador.punto_libre(candidatos)


func _cardinal(vector: Vector2) -> Vector2:
	if absf(vector.x) > absf(vector.y):
		return Vector2.RIGHT if vector.x > 0.0 else Vector2.LEFT
	return Vector2.DOWN if vector.y >= 0.0 else Vector2.UP


## Vista desde adentro: franjas oscuras, como mirar entre tablillas.
func _crear_vista_persiana() -> void:
	_capa = CanvasLayer.new()
	_capa.layer = 4
	_capa.visible = false
	add_child(_capa)
	var tablillas := Control.new()
	tablillas.set_anchors_preset(Control.PRESET_FULL_RECT)
	tablillas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tablillas.draw.connect(_dibujar_tablillas.bind(tablillas))
	_capa.add_child(tablillas)


func _dibujar_tablillas(tablillas: Control) -> void:
	var y := 0.0
	while y < tablillas.size.y:
		tablillas.draw_rect(Rect2(0, y, tablillas.size.x, 16), Color(0.03, 0.02, 0.02, 0.97))
		y += 22.0


func _draw() -> void:
	var madera := Color("4a3426")
	var cuerpo := Rect2(-ANCHO * 0.5, -ALTO, ANCHO, ALTO)
	draw_rect(cuerpo.grow(1.0), Color("1a120d"))
	draw_rect(cuerpo, madera)
	draw_line(Vector2(0, -ALTO), Vector2(0, 0), Color("1a120d"), 1.0)
	var y := -ALTO + 4.0
	while y < -3.0:
		draw_line(Vector2(-ANCHO * 0.5 + 2, y), Vector2(-1.5, y), Color("2c1f16"), 1.0)
		draw_line(Vector2(1.5, y), Vector2(ANCHO * 0.5 - 2, y), Color("2c1f16"), 1.0)
		y += 3.0
	draw_rect(Rect2(-3, -ALTO * 0.5, 1.5, 3), Color("b39b7a"))
	draw_rect(Rect2(1.5, -ALTO * 0.5, 1.5, 3), Color("b39b7a"))
	if _ocupado:
		# Se adivinan unos ojos entre las tablillas.
		draw_rect(Rect2(-3, -24, 1.5, 1), Color("c9b48a"))
		draw_rect(Rect2(1.5, -24, 1.5, 1), Color("c9b48a"))
