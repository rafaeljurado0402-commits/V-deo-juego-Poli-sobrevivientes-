class_name ZonaLuz
extends Area2D
## Círculo donde hay "luz segura": ahí la cordura sube en vez de bajar.
## La crean los faroles y las velas.

const CAPA_ZONAS_LUZ: int = 4  # capa física 3 "zonas_luz"

var activa: bool = true


func _init(radio: float = 60.0) -> void:
	collision_layer = CAPA_ZONAS_LUZ
	collision_mask = 0
	monitoring = false
	var forma := CollisionShape2D.new()
	var circulo := CircleShape2D.new()
	circulo.radius = radio
	forma.shape = circulo
	add_child(forma)
