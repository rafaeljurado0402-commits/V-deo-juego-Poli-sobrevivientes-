@tool
class_name IconosVida
extends Control
## Dibuja las vidas como corazones (llenos o vacíos). Late con el
## corazón de Aurelio cuando la cordura está baja.

@export var vidas: int = 3:
	set(valor):
		vidas = valor
		queue_redraw()
@export var maximo: int = 3:
	set(valor):
		maximo = valor
		queue_redraw()
@export var tamano: float = 11.0
@export var color_lleno: Color = Color(0.75, 0.1, 0.12)
@export var color_vacio: Color = Color(0.2, 0.18, 0.2, 0.8)

var pulso: float = 0.0:
	set(valor):
		pulso = valor
		queue_redraw()


func _draw() -> void:
	for i in maximo:
		var escala := tamano * (1.0 + (pulso * 0.25 if i < vidas else 0.0))
		var centro := Vector2(tamano * 0.6 + i * tamano * 1.4, size.y * 0.5)
		var color := color_lleno if i < vidas else color_vacio
		_corazon(centro, escala, Color(0, 0, 0, 0.8), 1.25)
		_corazon(centro, escala, color, 1.0)


func _corazon(centro: Vector2, ancho: float, color: Color, factor: float) -> void:
	var r := ancho * 0.27 * factor
	var puntos := PackedVector2Array()
	for k in 24:
		var t := TAU * k / 24.0
		# Curva clásica del corazón.
		var x := 16.0 * pow(sin(t), 3)
		var y := 13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t)
		puntos.append(centro + Vector2(x, -y) * (r / 16.0) * 1.9)
	draw_colored_polygon(puntos, color)
