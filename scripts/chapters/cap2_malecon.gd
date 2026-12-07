extends Escenario
## Capítulo II: Una noche en el malecón.
##
## Exploración libre: calle del malecón, símbolos tallados en las
## fachadas y la puerta de la cantina. Hablar con Ramón (adentro)
## habilita la salida al fondo del malecón.

const RUTA_CANTINA: String = "res://scenes/chapters/Cap2_Cantina.tscn"
const VOLUMEN_RIO: float = -21.0

var _saliendo: bool = false

@onready var _entrada_cantina: Disparador = %EntradaCantina
@onready var _salida: Disparador = %SalidaMalecon


func _ready() -> void:
	super()
	if GameState.banderas.get("hablo_con_ramon", false):
		GameState.objetivo = "Volver a casa: seguir por el fondo del malecón (derecha)"
	else:
		GameState.objetivo = "Ir a la cantina de Ramón, al fondo del malecón"
	Audio.ambiente("ambiente_rio", VOLUMEN_RIO)
	_entrada_cantina.activado.connect(_al_entrar_cantina)
	_salida.activado.connect(_al_llegar_salida)
	if not GameState.banderas.get("vio_malecon", false):
		GameState.banderas["vio_malecon"] = true
		_intro()


func _intro() -> void:
	GameState.control_bloqueado = true
	await get_tree().create_timer(0.8).timeout
	await Dialogo.iniciar("cap2_inicio")


func _al_entrar_cantina() -> void:
	Audio.sfx("puerta", -8.0)
	GameState.cambiar_lugar(RUTA_CANTINA)


func _al_llegar_salida() -> void:
	if _saliendo:
		return
	if not GameState.banderas.get("hablo_con_ramon", false):
		GameState.mostrar_mensaje("Todavía no. Primero un trago con Ramón.")
		return
	_saliendo = true
	GameState.siguiente_capitulo()
