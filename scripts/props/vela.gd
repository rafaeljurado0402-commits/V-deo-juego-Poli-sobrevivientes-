class_name Vela
extends Node2D
## Vela con luz cálida y un poco de luz segura alrededor.
## Las "apagables" se apagan solas en la iglesia (Cap. V).

@export var encendida: bool = true:
	set(valor):
		encendida = valor
		_aplicar()
@export var apagable: bool = false
@export var radio_luz: float = 40.0
## Si es false no dibuja la vela (cuando el fondo ya la trae pintada).
@export var dibujar: bool = true

var _luz: PointLight2D
var _zona: ZonaLuz
var _tiempo: float = 0.0


func _enter_tree() -> void:
	add_to_group("velas")


func _ready() -> void:
	_luz = PointLight2D.new()
	_luz.texture = Figura.textura_luz()
	_luz.texture_scale = radio_luz / 30.0
	_luz.color = Color(1.0, 0.75, 0.42)
	_luz.position = Vector2(0, -9)
	add_child(_luz)
	_zona = ZonaLuz.new(radio_luz * 0.8)
	add_child(_zona)
	_tiempo = randf() * 10.0
	_aplicar()


func _process(delta: float) -> void:
	_tiempo += delta
	if encendida:
		_luz.energy = 1.4 + sin(_tiempo * 9.0) * 0.1 + randf_range(-0.08, 0.08)
		queue_redraw()


func apagar() -> void:
	if not encendida:
		return
	encendida = false
	Audio.sfx("vela", -6.0)


func _aplicar() -> void:
	if _luz == null:
		return
	_luz.visible = encendida
	_zona.activa = encendida
	queue_redraw()


func _draw() -> void:
	if not dibujar:
		return
	draw_rect(Rect2(-2, -7, 4, 7), Color("e9e2c8"))
	draw_rect(Rect2(-3, -1, 6, 1.5), Color("8a6a4f"))
	if encendida:
		var alto := 3.5 + sin(_tiempo * 12.0) * 0.6
		draw_colored_polygon(PackedVector2Array([Vector2(-1.5, -7), Vector2(1.5, -7), Vector2(0, -7 - alto)]), Color("ffcf5a"))
