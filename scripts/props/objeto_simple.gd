@tool
class_name ObjetoSimple
extends Interactuable
## Objeto interactuable dibujado con una forma simple (círculo o caja),
## p. ej. las cuentas del rosario, la jarra o el libro. Se edita desde el
## Inspector. El origen es la base del objeto.

@export_enum("circulo", "caja") var forma: String = "circulo":
	set(valor):
		forma = valor
		queue_redraw()
@export var tamano: Vector2 = Vector2(6, 6):
	set(valor):
		tamano = valor
		queue_redraw()
@export var color: Color = Color("8a6a4f"):
	set(valor):
		color = valor
		queue_redraw()
## Halo de luz propio para que se distinga en la oscuridad.
@export var brillo: bool = false:
	set(valor):
		brillo = valor
		queue_redraw()
## Identificador libre, p. ej. el color de una cuenta del rosario.
@export var clave: String = ""

var _tiempo: float = 0.0


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	super()


func _process(delta: float) -> void:
	if brillo and not Engine.is_editor_hint():
		_tiempo += delta
		queue_redraw()


func _draw() -> void:
	var centro := Vector2(0, -tamano.y * 0.5)
	if brillo:
		var pulso := 0.18 + sin(_tiempo * 3.0) * 0.06
		draw_circle(centro, maxf(tamano.x, tamano.y) * 1.3, Color(color.r, color.g, color.b, pulso))
	if forma == "circulo":
		draw_set_transform(centro, 0.0, Vector2(1.0, tamano.y / maxf(tamano.x, 0.1)))
		draw_circle(Vector2.ZERO, tamano.x * 0.5 + 0.8, Color(0, 0, 0, 0.6))
		draw_circle(Vector2.ZERO, tamano.x * 0.5, color)
		draw_circle(Vector2(-tamano.x * 0.15, -tamano.x * 0.15), tamano.x * 0.15, color.lightened(0.5))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		var caja := Rect2(centro - tamano * 0.5, tamano)
		draw_rect(caja.grow(0.8), Color(0, 0, 0, 0.6))
		draw_rect(caja, color)
		draw_rect(Rect2(caja.position, Vector2(caja.size.x, 1.5)), color.lightened(0.3))
