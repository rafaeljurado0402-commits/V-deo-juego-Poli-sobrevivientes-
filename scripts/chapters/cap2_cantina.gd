extends Escenario
## Capítulo II (adentro): la cantina de Ramón.
##
## Se puede conversar con Ramón, el marinero, el músico y el viejo
## (el viejo da la pista del orden de los símbolos). La linterna está
## junto al mostrador. Hablar con Ramón cierra la cantina.

const RUTA_MALECON: String = "res://scenes/chapters/Cap2_Malecon.tscn"

@onready var _ramon: Npc = %Ramon
@onready var _salida: Disparador = %Salida
@onready var _linterna: LinternaObjeto = %Linterna


func _ready() -> void:
	super()
	var hablo: bool = GameState.banderas.get("hablo_con_ramon", false)
	if hablo:
		_ramon.ya_hablo = true
		Audio.ambiente("ambiente_rio", -30.0)
	else:
		GameState.objetivo = "Conversar con Ramón, el cantinero (y con quien quieras)"
		Audio.ambiente("ambiente_cantina", -12.0)
	if GameState.tiene_linterna:
		_linterna.activar(false)
	_ramon.conversacion_terminada.connect(_al_hablar_con_ramon)
	_salida.activado.connect(_al_salir)


func _al_hablar_con_ramon(_opcion: int) -> void:
	if GameState.banderas.get("hablo_con_ramon", false):
		return
	GameState.banderas["hablo_con_ramon"] = true
	# Ramón cierra: se apaga la música.
	Audio.ambiente("ambiente_rio", -30.0)
	GameState.objetivo = "Volver a casa: salir y seguir por el fondo del malecón"


func _al_salir() -> void:
	Audio.sfx("puerta", -8.0)
	GameState.cambiar_lugar(RUTA_MALECON, "DesdeCantina")
