class_name AlmohadaVacia
extends Node2D
## Epílogo: la cama de Tomás vacía y un velo negro de encaje sobre la
## almohada. Tapa la cabeza del niño en el fondo del cuarto.

@export var color_almohada: Color = Color(0.6, 0.63, 0.76)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.8))
	draw_circle(Vector2.ZERO, 9.0, color_almohada)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Velo de encaje.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-8, -4), Vector2(6, -6), Vector2(9, 3), Vector2(-5, 6)]), Color(0.05, 0.03, 0.07, 0.92))
	for p in [Vector2(-4, -2), Vector2(0, -3), Vector2(4, -2), Vector2(-2, 2), Vector2(3, 2)]:
		draw_rect(Rect2(p, Vector2(1, 1)), Color("5b3a7a"))
