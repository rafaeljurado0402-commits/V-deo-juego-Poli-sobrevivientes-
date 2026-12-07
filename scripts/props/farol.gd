class_name Farol
extends Node2D
## Farol de calle. Da luz (y luz segura para la cordura) en un círculo.
## Puede parpadear, apagarse y reavivarse con agua bendita.
## El origen es la base del poste.

@export var encendido: bool = true:
	set(valor):
		encendido = valor
		_aplicar()
## Parpadeo nervioso de vez en cuando.
@export var parpadea: bool = false
## Radio de la luz segura (px).
@export var radio_luz: float = 62.0
## Si es false no dibuja el poste (cuando el fondo ya lo trae pintado).
@export var dibujar_poste: bool = true
## Altura de la lámpara sobre la base (px).
@export var altura_luz: float = 32.0

var _luz: PointLight2D
var _zona: ZonaLuz
var _tiempo: float = 0.0
var _apagado_temporal: float = 0.0


func _enter_tree() -> void:
	add_to_group("faroles")


func _ready() -> void:
	_luz = PointLight2D.new()
	_luz.texture = Figura.textura_luz()
	_luz.texture_scale = radio_luz / 30.0
	_luz.color = Color(1.0, 0.8, 0.48)
	_luz.position = Vector2(0, -altura_luz)
	add_child(_luz)
	_zona = ZonaLuz.new(radio_luz)
	_zona.position = Vector2(0, -4)
	add_child(_zona)
	_tiempo = randf() * 10.0
	_aplicar()


func _process(delta: float) -> void:
	_tiempo += delta
	if _apagado_temporal > 0.0:
		_apagado_temporal -= delta
		_luz.visible = randf() < 0.3
		if _apagado_temporal <= 0.0:
			_aplicar()
		return
	if not encendido:
		return
	var energia := 2.0 + sin(_tiempo * 6.0) * 0.08 + randf_range(-0.06, 0.06)
	if parpadea and fmod(_tiempo, 4.0) < 0.25:
		energia = 0.2 if randf() < 0.5 else 1.0
	_luz.energy = energia


## Parpadea muy fuerte un momento (cuando la Dama anda cerca).
func parpadear_por(segundos: float) -> void:
	_apagado_temporal = segundos


func _aplicar() -> void:
	if _luz == null:
		return
	_luz.visible = encendido
	_zona.activa = encendido
	queue_redraw()


func _draw() -> void:
	if encendido and dibujar_poste:
		# Charco de luz en el piso y halo alrededor del vidrio.
		draw_set_transform(Vector2(0, -2), 0.0, Vector2(1.0, 0.45))
		for i in 4:
			draw_circle(Vector2.ZERO, radio_luz * (1.0 - i * 0.22), Color(1.0, 0.78, 0.4, 0.06))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for i in 3:
			draw_circle(Vector2(0, -35), 16.0 - i * 4.5, Color(1.0, 0.85, 0.5, 0.12))
	if not dibujar_poste:
		return
	var hierro := Color("1c1a1f")
	draw_rect(Rect2(-3, -3, 6, 3), hierro)
	draw_rect(Rect2(-1.5, -30, 3, 28), hierro)
	draw_rect(Rect2(-5, -40, 10, 10), hierro)
	var vidrio := Color("ffd479") if encendido else Color("3a3a40")
	draw_rect(Rect2(-3.5, -38.5, 7, 7), vidrio)
	draw_rect(Rect2(-6, -42, 12, 2.5), hierro)
