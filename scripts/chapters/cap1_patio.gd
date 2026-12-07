extends Escenario
## Capítulo I (afuera): el patio de la casa. Aurelio cruza el patio en
## silencio y sale por el portón hacia el malecón.

@onready var _porton: Disparador = %Porton


func _ready() -> void:
	super()
	GameState.objetivo = "Salir por el portón hacia el malecón"
	Audio.ambiente("ambiente_noche", -16.0)
	_porton.activado.connect(_al_salir)


func _al_salir() -> void:
	Audio.sfx("puerta", -8.0, 1.2)
	GameState.siguiente_capitulo()
