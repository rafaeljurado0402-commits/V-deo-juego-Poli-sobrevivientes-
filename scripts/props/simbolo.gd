@tool
class_name Simbolo
extends Interactuable
## Símbolo tallado en una tabla: cruz, ancla, llave, flor, luna o
## estrella. Va pintado en blanco sobre madera oscura para que se lea
## en la oscuridad.
##
## En el Cap. II Aurelio los memoriza al examinarlos. En el Cap. IV
## marcan las salidas del bucle.

const DESCRIPCIONES := {
	"cruz": "Una cruz tallada en la madera.",
	"ancla": "Un ancla tallada en la madera.",
	"flor": "Una flor tallada en la madera.",
	"llave": "Una llave tallada en la madera.",
	"luna": "Una luna tallada en la madera.",
	"estrella": "Una estrella tallada en la madera.",
}
const TAMANO: float = 18.0

@export_enum("cruz", "ancla", "llave", "flor", "luna", "estrella") var tipo: String = "cruz":
	set(valor):
		tipo = valor
		queue_redraw()
@export var color: Color = Color("e8e0c8"):
	set(valor):
		color = valor
		queue_redraw()
## Si es true, la tabla va sobre un poste (si no, pegada a la pared).
@export var con_poste: bool = false:
	set(valor):
		con_poste = valor
		queue_redraw()


func _ready() -> void:
	texto_accion = "Examinar símbolo"
	if Engine.is_editor_hint():
		return
	super()


func interactuar(jugador: Jugador) -> void:
	if not habilitado:
		return
	GameState.mostrar_mensaje(DESCRIPCIONES.get(tipo, ""))
	GameState.registrar_simbolo(tipo)
	interactuado.emit(jugador)


func _draw() -> void:
	var centro := Vector2(0, -TAMANO * 0.5 - (14.0 if con_poste else 4.0))
	if con_poste:
		draw_rect(Rect2(-1.5, -16, 3, 16), Color("2b1f17"))
	var tabla := Rect2(centro - Vector2(TAMANO, TAMANO) * 0.5, Vector2(TAMANO, TAMANO))
	draw_rect(tabla.grow(1.5), Color("1a120d"))
	draw_rect(tabla, Color("3b2a22"))
	var c := centro
	var g := 1.6  # grosor del trazo
	match tipo:
		"cruz":
			draw_rect(Rect2(c + Vector2(-1, -6.5), Vector2(2, 13)), color)
			draw_rect(Rect2(c + Vector2(-4.5, -3.5), Vector2(9, 2)), color)
		"ancla":
			draw_line(c + Vector2(0, -5), c + Vector2(0, 6), color, g)
			draw_line(c + Vector2(-3.5, -3), c + Vector2(3.5, -3), color, g)
			draw_arc(c + Vector2(0, -6.2), 1.6, 0, TAU, 10, color, 1.2)
			draw_arc(c + Vector2(0, 1.5), 5.0, 0.15, PI - 0.15, 12, color, g)
		"llave":
			draw_arc(c + Vector2(-4, 0), 2.8, 0, TAU, 12, color, g)
			draw_line(c + Vector2(-1.2, 0), c + Vector2(6, 0), color, g)
			draw_line(c + Vector2(3, 0), c + Vector2(3, 3), color, g)
			draw_line(c + Vector2(5.5, 0), c + Vector2(5.5, 2.5), color, g)
		"flor":
			for i in 5:
				var angulo := TAU * i / 5.0 - PI * 0.5
				draw_circle(c + Vector2(cos(angulo), sin(angulo)) * 3.6, 2.2, color)
			draw_circle(c, 1.8, Color("3b2a22"))
		"luna":
			draw_circle(c, 5.5, color)
			draw_circle(c + Vector2(2.6, -1.2), 4.8, Color("3b2a22"))
		"estrella":
			var puntos := PackedVector2Array()
			for i in 10:
				var angulo := TAU * i / 10.0 - PI * 0.5
				var r := 6.0 if i % 2 == 0 else 2.6
				puntos.append(c + Vector2(cos(angulo), sin(angulo)) * r)
			draw_colored_polygon(puntos, color)
