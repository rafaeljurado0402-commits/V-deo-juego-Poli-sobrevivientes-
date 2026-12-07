extends Escenario
## Capítulo IV: Las calles que no terminan.
##
## Una plaza con tres salidas marcadas por símbolos. Solo la salida con
## el símbolo correcto (cruz, ancla, llave y flor) hace avanzar;
## cualquier error devuelve a Aurelio al inicio del bucle.
## La Dama lo sigue: cada cierto tiempo se oyen pasos detrás, todo se
## oscurece y ella aparece al fondo de una calle y lo caza (oye el
## ruido, ve de cerca). Hay que esconderse en un ropero o agacharse en la
## sombra hasta que pierda el rastro. Si lo atrapa, la cordura cae a cero.

const RONDAS: int = 4
const SIMBOLOS_SENUELO := ["luna", "estrella"]
const TIEMPO_LIMITE_RECHAZO: float = 80.0
const TIEMPO_LIMITE_ACEPTO: float = 55.0
## 40 % de la cordura total por cada salida equivocada.
const PERDIDA_POR_ERROR: float = 40.0
## Color de la "niebla" cuando ella caza.
const COLOR_ACECHO := Color(0.42, 0.4, 0.55)

var _progreso: int = 0
var _errores: int = 0
var _tiempo_ronda: float = 0.0
var _acechando: bool = false
var _reiniciando: bool = false
## Segundos hasta el próximo acecho y cuánto lleva cazando.
var _hasta_acecho: float = 0.0
var _tiempo_cazando: float = 0.0
var _preparando: bool = false
var _color_base: Color

@onready var _dama: Dama = %Dama
@onready var _medidor: MedidorCordura = %MedidorCordura
@onready var _inicio: Marker2D = %Inicio
@onready var _salidas: Array[Disparador] = [%SalidaNorte, %SalidaOeste, %SalidaEste]
@onready var _simbolos: Array[Simbolo] = [%SimboloNorte, %SimboloOeste, %SimboloEste]
@onready var _apariciones: Array[Marker2D] = [%DamaNorte, %DamaOeste, %DamaEste]


func _ready() -> void:
	super()
	# Sustos sueltos de la Dama mientras se camina (ver sustos_dama.gd).
	var sustos := SustosDama.new()
	sustos.primer_susto = 25.0
	add_child(sustos)
	GameState.objetivo = "Romper el bucle: seguir los símbolos en el orden correcto"
	Audio.ambiente("ambiente_bucle", -17.0)
	for i in _salidas.size():
		_salidas[i].activado.connect(_al_tomar_salida.bind(i))
	_dama.alcanzo_jugador.connect(_al_ser_alcanzado)
	_dama.perdio_rastro.connect(_al_perder_rastro)
	_medidor.trance_terminado.connect(_reiniciar_acecho)
	_asignar_simbolos()
	_color_base = color_oscuridad()
	_hasta_acecho = randf_range(30.0, 42.0)
	jugador.direccion = Vector2.UP
	_intro()


func _intro() -> void:
	GameState.control_bloqueado = true
	await get_tree().create_timer(1.5).timeout
	_dama.aparecer(_apariciones[0].global_position)
	await Dialogo.iniciar("cap4_dama")
	await get_tree().create_timer(1.2).timeout
	_dama.desaparecer()


func _process(delta: float) -> void:
	if GameState.control_bloqueado or _reiniciando or _medidor.en_trance:
		return
	_tiempo_ronda += delta
	if _acechando:
		_tiempo_cazando += delta
		# Si no lo ve hace rato, se cansa de buscar.
		if _tiempo_cazando > 35.0 and not _dama.lo_ve:
			_dama.hablar("susurro_quedate", 0.0)
			_reiniciar_acecho()
		return
	if _preparando:
		return
	_hasta_acecho -= delta
	if _hasta_acecho <= 0.0 or _tiempo_ronda > _tiempo_limite():
		_acechar()


## Silencio. Pasos detrás. Ella al fondo de la calle, todo se oscurece…
## y sale a cazar.
func _acechar() -> void:
	_preparando = true
	Audio.silencio(0.6)
	await get_tree().create_timer(1.2).timeout
	for i in 3:
		Audio.sfx("paso_dama", -8.0 + i * 3.0, 0.9)
		await get_tree().create_timer(0.6).timeout
	if _reiniciando or GameState.control_bloqueado or _medidor.en_trance:
		_preparando = false
		_hasta_acecho = 5.0
		Audio.fin_silencio(1.0)
		return
	# Aparece en la salida que queda más a espaldas de Aurelio.
	var mejor := _apariciones[0]
	var menor := INF
	for marcador in _apariciones:
		var hacia := (marcador.global_position - jugador.global_position).normalized()
		var de_frente := hacia.dot(jugador.direccion)
		if de_frente < menor:
			menor = de_frente
			mejor = marcador
	_dama.aparecer(mejor.global_position)
	_dama.hablar("susurro_teveo", 2.0)
	GameState.latido.emit(0.9)
	tenir(COLOR_ACECHO, 2.5)
	GameState.mostrar_mensaje("¡Está aquí! Escóndete en un ropero (E) o agáchate en la sombra (C).")
	_medidor.multiplicador_perdida = 2.0
	await get_tree().create_timer(2.2).timeout
	_preparando = false
	if _reiniciando or not _dama.visible:
		return
	_acechando = true
	_tiempo_cazando = 0.0
	_dama.persiguiendo = true


func _al_perder_rastro() -> void:
	_dama.hablar("susurro_quedate", 0.0)
	await get_tree().create_timer(1.5).timeout
	_reiniciar_acecho()


func _tiempo_limite() -> float:
	if GameState.decision == GameState.Decision.ACEPTO:
		return TIEMPO_LIMITE_ACEPTO
	return TIEMPO_LIMITE_RECHAZO


func _asignar_simbolos() -> void:
	var correcto: String = GameState.ORDEN_SIMBOLOS[_progreso]
	var senuelos: Array = []
	for simbolo: String in GameState.ORDEN_SIMBOLOS + SIMBOLOS_SENUELO:
		if simbolo != correcto:
			senuelos.append(simbolo)
	senuelos.shuffle()
	var tipos: Array = [correcto, senuelos[0], senuelos[1]]
	tipos.shuffle()
	for i in _simbolos.size():
		_simbolos[i].tipo = tipos[i]


func _al_tomar_salida(indice: int) -> void:
	if _reiniciando:
		return
	var correcto: String = GameState.ORDEN_SIMBOLOS[_progreso]
	if _simbolos[indice].tipo == correcto:
		_progreso += 1
		Audio.sfx("exito", -4.0)
		if _progreso >= RONDAS:
			await _escapar()
			return
		await _reiniciar_ronda("Otra vez la misma plaza… pero algo cambió. Va por buen camino.")
	else:
		_progreso = 0
		_errores += 1
		GameState.cordura -= PERDIDA_POR_ERROR
		Audio.sfx("susurro")
		_apagar_un_farol()
		var mensaje := "El mismo farol. La misma puerta de madera. Está caminando en círculos."
		if _errores >= 2:
			mensaje = "Aurelio recuerda al viejo de la cantina: «La cruz te guarda, el ancla te sostiene, la llave te abre el camino y la flor te lleva a casa»."
		await _reiniciar_ronda(mensaje)


func _reiniciar_ronda(mensaje: String) -> void:
	_reiniciando = true
	_reiniciar_acecho()
	await Transicion.fundir_a_negro(0.35)
	jugador.teletransportar(_inicio.global_position, Vector2.UP)
	_asignar_simbolos()
	await Transicion.fundir_desde_negro(0.35)
	GameState.mostrar_mensaje(mensaje)
	_reiniciando = false


func _reiniciar_acecho() -> void:
	var habia_acecho := _acechando or _preparando or _dama.visible
	_dama.desaparecer()
	_acechando = false
	_preparando = false
	_medidor.multiplicador_perdida = 1.0
	_tiempo_ronda = 0.0
	if habia_acecho:
		_hasta_acecho = randf_range(40.0, 60.0)
	Audio.fin_silencio(2.5)
	tenir(_color_base, 3.0)


func _apagar_un_farol() -> void:
	var encendidos: Array[Farol] = []
	for nodo in get_tree().get_nodes_in_group("faroles"):
		var farol := nodo as Farol
		if farol.encendido:
			encendidos.append(farol)
	# Siempre quedan al menos dos faroles para no dejar la plaza a oscuras.
	if encendidos.size() > 2:
		encendidos.pick_random().encendido = false


func _al_ser_alcanzado() -> void:
	await _dama.atrapar(jugador)
	GameState.cordura = 0.0


func _escapar() -> void:
	GameState.control_bloqueado = true
	_dama.desaparecer()
	GameState.mostrar_mensaje("Las calles por fin se abren. Al fondo se ve el campanario de una iglesia.")
	Audio.sfx("campana", -6.0)
	await get_tree().create_timer(2.0).timeout
	GameState.siguiente_capitulo()
