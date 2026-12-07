extends Escenario
## Capítulo V: La iglesia de los faroles.
##
## Dos puzzles:
##  1. El rosario perdido: reunir 5 cuentas y ensartarlas en el orden
##     que indica el libro.
##  2. La pila vacía: jarra -> pozo del patio -> pila del altar.
## Mientras tanto, las velas se apagan una por una.
## Al terminar aparece una cruz en el altar y se habilita la salida.

const ORDEN_CUENTAS := ["blanca", "roja", "azul", "dorada", "negra"]
const INTERVALO_VELAS: float = 20.0
## Cuando Aurelio pasa esta altura, la puerta se cierra a sus espaldas.
const Y_PUERTA_SE_CIERRA: float = 440.0

var _cuentas: Array[String] = []
var _rosario_listo: bool = false
var _tiene_jarra: bool = false
var _jarra_llena: bool = false
var _agua_lista: bool = false
var _velas_apagadas: int = 0
var _saliendo: bool = false

@onready var _rosario: Interactuable = %Rosario
@onready var _libro: Interactuable = %Libro
@onready var _jarra: Interactuable = %Jarra
@onready var _pozo: Interactuable = %Pozo
@onready var _pila: Interactuable = %Pila
@onready var _cruz: Interactuable = %Cruz
@onready var _puerta_salida: Interactuable = %PuertaSalida


func _ready() -> void:
	super()
	Audio.ambiente("ambiente_iglesia", -15.0)
	for nodo in get_tree().get_nodes_in_group("cuentas"):
		var cuenta := nodo as ObjetoSimple
		cuenta.interactuado.connect(_al_recoger_cuenta.bind(cuenta))
	_rosario.interactuado.connect(_al_usar_rosario)
	_libro.interactuado.connect(func(_j: Jugador) -> void: Dialogo.iniciar("cap5_libro"))
	_jarra.interactuado.connect(_al_tomar_jarra)
	_pozo.interactuado.connect(_al_usar_pozo)
	_pila.interactuado.connect(_al_usar_pila)
	_cruz.interactuado.connect(_al_tomar_cruz)
	_puerta_salida.interactuado.connect(_al_salir)
	_cruz.activar(false)
	_puerta_salida.habilitado = false

	var temporizador := Timer.new()
	temporizador.wait_time = INTERVALO_VELAS
	temporizador.autostart = true
	temporizador.timeout.connect(_apagar_siguiente_vela)
	add_child(temporizador)

	jugador.direccion = Vector2.UP
	_actualizar_objetivo()
	_intro()


func _intro() -> void:
	GameState.control_bloqueado = true
	await get_tree().create_timer(0.8).timeout
	await Dialogo.iniciar("cap5_entrada")
	# Cuando Aurelio se adentra, la puerta se cierra de golpe a sus espaldas.
	while is_inside_tree() and is_instance_valid(jugador) and jugador.global_position.y > Y_PUERTA_SE_CIERRA:
		await get_tree().process_frame
	if not is_inside_tree():
		return
	Audio.silencio(0.3)
	await get_tree().create_timer(1.2).timeout
	Audio.sfx("puerta", 6.0, 0.55)
	Audio.sfx("golpe_susto", -6.0, 1.2)
	for i in 3:
		GameState.latido.emit(0.9)
		await get_tree().create_timer(0.25).timeout
	GameState.mostrar_mensaje("La puerta se cerró sola.")
	await get_tree().create_timer(1.5).timeout
	Audio.sfx("susurro_quedate", -4.0)
	Audio.fin_silencio(3.0)


func _actualizar_objetivo() -> void:
	var tareas: PackedStringArray = []
	if not _rosario_listo:
		tareas.append("reunir las cuentas del rosario (%d/5)" % _cuentas.size())
	if not _agua_lista:
		tareas.append("llenar la pila de agua bendita")
	if tareas.is_empty():
		return
	GameState.objetivo = "Explorar la iglesia: " + " y ".join(tareas)


# --- Puzzle 1: el rosario perdido -------------------------------------

func _al_recoger_cuenta(_jugador: Jugador, cuenta: ObjetoSimple) -> void:
	_cuentas.append(cuenta.clave)
	Audio.sfx("exito", -12.0, 1.4)
	GameState.mostrar_mensaje("Una cuenta %s del rosario (%d/5)." % [cuenta.clave, _cuentas.size()])
	_actualizar_objetivo()


func _al_usar_rosario(_jugador: Jugador) -> void:
	if _rosario_listo:
		return
	if _cuentas.size() < ORDEN_CUENTAS.size():
		GameState.mostrar_mensaje("Un rosario roto. Faltan cuentas: tienes %d de 5." % _cuentas.size())
		return
	var disponibles: Array = ORDEN_CUENTAS.duplicate()
	disponibles.shuffle()
	for paso in ORDEN_CUENTAS.size():
		var opciones := PackedStringArray(disponibles)
		var eleccion: int = await Dialogo.elegir("¿Qué cuenta va ahora? (%d/5)" % (paso + 1), opciones)
		if disponibles[eleccion] != ORDEN_CUENTAS[paso]:
			Audio.sfx("susurro", -6.0)
			GameState.mostrar_mensaje("Las cuentas se sueltan del hilo. Quizás el libro diga algo.")
			return
		disponibles.remove_at(eleccion)
	_rosario_listo = true
	_rosario.activar(false)
	GameState.rosario_usos = GameState.USOS_ROSARIO
	Audio.sfx("campana", -6.0)
	GameState.mostrar_mensaje("El rosario está completo. (Tecla 1 para usarlo)")
	_comprobar_final()


# --- Puzzle 2: la pila vacía --------------------------------------------

func _al_tomar_jarra(_jugador: Jugador) -> void:
	_tiene_jarra = true
	_jarra.activar(false)
	GameState.mostrar_mensaje("Una jarra de barro. En el patio hay un pozo.")


func _al_usar_pozo(_jugador: Jugador) -> void:
	if not _tiene_jarra:
		GameState.mostrar_mensaje("Un pozo de agua. Necesitas algo para cargarla.")
	elif _jarra_llena:
		GameState.mostrar_mensaje("La jarra ya está llena.")
	else:
		_jarra_llena = true
		Audio.sfx("agua", -4.0)
		GameState.mostrar_mensaje("Jarra llena. Hay que volver con cuidado hasta la pila, junto al altar.")


func _al_usar_pila(_jugador: Jugador) -> void:
	if _agua_lista:
		GameState.mostrar_mensaje("La pila ya tiene agua bendita.")
	elif not _jarra_llena:
		GameState.mostrar_mensaje("La pila de agua bendita está vacía.")
	else:
		_agua_lista = true
		_jarra_llena = false
		GameState.agua_usos = GameState.USOS_AGUA
		Audio.sfx("agua", -4.0)
		GameState.mostrar_mensaje("La pila se llena. Recoges un poco de agua bendita. (Tecla 2 para usarla junto a un farol apagado)")
		_comprobar_final()
	_actualizar_objetivo()


# --- Final -------------------------------------------------------------

func _comprobar_final() -> void:
	_actualizar_objetivo()
	if not (_rosario_listo and _agua_lista):
		return
	await get_tree().create_timer(1.0).timeout
	_cruz.activar(true)
	await Dialogo.iniciar("cap5_cruz")
	GameState.objetivo = "Tomar la cruz del altar"


func _al_tomar_cruz(_jugador: Jugador) -> void:
	GameState.tiene_cruz = true
	_cruz.activar(false)
	await Dialogo.iniciar("cap5_salida")
	GameState.objetivo = "Salir de la iglesia y correr a casa"
	_puerta_salida.habilitado = true


func _al_salir(_jugador: Jugador) -> void:
	if _saliendo:
		return
	_saliendo = true
	Audio.sfx("puerta", -6.0)
	GameState.siguiente_capitulo()


func _apagar_siguiente_vela() -> void:
	for nodo in get_tree().get_nodes_in_group("velas"):
		var vela := nodo as Vela
		if vela.apagable and vela.encendida:
			vela.apagar()
			_velas_apagadas += 1
			if _velas_apagadas == 2:
				GameState.mostrar_mensaje("Una voz susurra desde afuera: «No puede esconderse de mí para siempre».")
				Audio.sfx("susurro", -4.0)
			return
