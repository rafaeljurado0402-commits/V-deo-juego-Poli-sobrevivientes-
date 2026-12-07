class_name LinternaObjeto
extends Interactuable
## Linterna de aceite sobre el mostrador de Ramón (Cap. II). Al tomarla,
## Aurelio puede prenderla y apagarla con F.

var _tiempo: float = 0.0


func _ready() -> void:
	texto_accion = "Tomar la linterna"
	super()


func interactuar(jugador: Jugador) -> void:
	if not habilitado:
		return
	GameState.tiene_linterna = true
	GameState.linterna_encendida = true
	Audio.sfx("exito", -10.0, 1.2)
	GameState.mostrar_mensaje("Tomas la linterna de Ramón. [F] para prenderla o apagarla.")
	interactuado.emit(jugador)
	activar(false)


func _process(delta: float) -> void:
	_tiempo += delta
	queue_redraw()


func _draw() -> void:
	var hierro := Color("2a2622")
	draw_circle(Vector2(0, -6), 9.0, Color(1.0, 0.8, 0.4, 0.15 + sin(_tiempo * 3.0) * 0.05))
	draw_rect(Rect2(-4, -2, 8, 2), hierro)
	draw_rect(Rect2(-3.5, -10, 7, 8), hierro)
	draw_rect(Rect2(-2.5, -9, 5, 6), Color("ffcf6a"))
	draw_arc(Vector2(0, -11), 2.5, PI, TAU, 8, hierro, 1.2)
