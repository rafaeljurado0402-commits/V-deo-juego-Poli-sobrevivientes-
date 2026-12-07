class_name SiluetaVentana
extends Node2D
## La Dama vista desde adentro, a través de la ventana del cuarto:
## una silueta negra detrás de los barrotes. Se dibuja dentro del
## rectángulo "ventana" (coordenadas del mapa).

@export var ventana: Rect2 = Rect2(456, 40, 50, 36)
## Posición x de los barrotes (para volver a pintarlos delante).
@export var barrotes: PackedFloat32Array = PackedFloat32Array([467.0, 481.0, 495.0])

var _tiempo: float = 0.0


func _process(delta: float) -> void:
	if visible:
		_tiempo += delta
		queue_redraw()


func _draw() -> void:
	var base := Vector2(ventana.get_center().x, ventana.end.y)
	var sube := sin(_tiempo * 1.5) * 0.8
	var negro := Color(0.0, 0.0, 0.01, 0.95)
	# Hombros y cabeza con el tocado alto.
	draw_colored_polygon(PackedVector2Array([
		base + Vector2(-16, 0), base + Vector2(-11, -12 + sube), base + Vector2(11, -12 + sube), base + Vector2(16, 0)]), negro)
	draw_colored_polygon(PackedVector2Array([
		base + Vector2(-7, -11 + sube), base + Vector2(-6, -24 + sube), base + Vector2(0, -31 + sube),
		base + Vector2(6, -24 + sube), base + Vector2(7, -11 + sube)]), negro)
	draw_arc(base + Vector2(0, -19 + sube), 6.0, PI * 1.1, PI * 1.9, 8, Color("5b3a7a"), 1.0)
	for x in barrotes:
		draw_rect(Rect2(x - 1.0, ventana.position.y, 2.0, ventana.size.y), Color(0.12, 0.09, 0.08))
