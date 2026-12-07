class_name Disparador
extends Area2D
## Zona invisible que avisa cuando Aurelio entra en ella.
##
## Sirve para eventos de guion ("al llegar aquí, pasa esto") y para
## puertas que llevan a otro lugar. Si no tiene forma hija, crea un
## rectángulo de "tamano".

signal activado

const CAPA_JUGADOR: int = 2  # capa física 2 "jugador"

## Si es true, solo se activa la primera vez.
@export var una_vez: bool = true
## Si es false, se ignora hasta que el capítulo lo habilite.
@export var habilitado: bool = true
@export var tamano: Vector2 = Vector2(32, 16)

var _usado: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = CAPA_JUGADOR
	monitorable = false
	var tiene_forma := false
	for hijo in get_children():
		if hijo is CollisionShape2D:
			tiene_forma = true
	if not tiene_forma:
		var forma := CollisionShape2D.new()
		var caja := RectangleShape2D.new()
		caja.size = tamano
		forma.shape = caja
		add_child(forma)
	body_entered.connect(_al_entrar)


func _al_entrar(cuerpo: Node2D) -> void:
	if not habilitado or not cuerpo is Jugador:
		return
	if una_vez and _usado:
		return
	_usado = true
	activado.emit()


## Vuelve a armar el disparador (para usarlo otra vez).
func rearmar() -> void:
	_usado = false
