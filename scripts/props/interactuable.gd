class_name Interactuable
extends Area2D
## Objeto con el que Aurelio puede interactuar al acercarse (tecla E).
##
## Base de puertas, cuentas del rosario, la jarra, los personajes, etc.
## Las subclases sobrescriben interactuar() para comportamientos propios.
## Si no tiene una forma de colisión hija, crea un círculo de "radio".

signal interactuado(jugador: Jugador)

const CAPA_INTERACTUABLES: int = 8  # capa física 4 "interactuables"

## Texto que aparece abajo de la pantalla, por ejemplo "Abrir puerta".
@export var texto_accion: String = "Examinar"
## Mensaje que se muestra al interactuar. Vacío para no mostrar nada.
@export_multiline var mensaje: String = ""
## Si es false, interactuar solo muestra mensaje_bloqueado.
@export var habilitado: bool = true
@export_multiline var mensaje_bloqueado: String = ""
## Si es true, el objeto desaparece al usarlo (p. ej. al recogerlo).
@export var desaparecer_al_usar: bool = false
## Qué tan cerca hay que estar para interactuar (px).
@export var radio: float = 14.0
## Si es mayor que cero, el objeto no deja pasar (caja sólida en la base).
@export var tamano_solido: Vector2 = Vector2.ZERO

var _solido: StaticBody2D = null


func _ready() -> void:
	collision_layer = CAPA_INTERACTUABLES
	collision_mask = 0
	monitoring = false
	if not _tiene_forma():
		var forma := CollisionShape2D.new()
		var circulo := CircleShape2D.new()
		circulo.radius = radio
		forma.shape = circulo
		add_child(forma)
	if tamano_solido != Vector2.ZERO:
		_solido = StaticBody2D.new()
		var forma_solida := CollisionShape2D.new()
		var caja := RectangleShape2D.new()
		caja.size = tamano_solido
		forma_solida.shape = caja
		forma_solida.position = Vector2(0, -tamano_solido.y * 0.5)
		_solido.add_child(forma_solida)
		add_child(_solido)


func _tiene_forma() -> bool:
	for hijo in get_children():
		if hijo is CollisionShape2D or hijo is CollisionPolygon2D:
			return true
	return false


func interactuar(jugador: Jugador) -> void:
	if not habilitado:
		if not mensaje_bloqueado.is_empty():
			GameState.mostrar_mensaje(mensaje_bloqueado)
		return
	if not mensaje.is_empty():
		GameState.mostrar_mensaje(mensaje)
	interactuado.emit(jugador)
	if desaparecer_al_usar:
		activar(false)


## Muestra u oculta el objeto y activa o desactiva sus colisiones.
func activar(valor: bool) -> void:
	visible = valor
	habilitado = valor
	for hijo in find_children("*", "CollisionShape2D", true, false):
		(hijo as CollisionShape2D).set_deferred("disabled", not valor)
