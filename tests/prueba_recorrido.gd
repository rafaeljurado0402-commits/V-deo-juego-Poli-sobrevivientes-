extends Node
## Prueba automática: juega La Dama Tapada de principio a fin.
##
## Avanza los diálogos, toca el ritmo de los golpes, resuelve los
## acertijos y recorre todos los capítulos. Si algo se traba, avisa en
## qué capítulo y termina con error.
##
## Uso (desde la carpeta del proyecto):
##   godot --headless --path . res://tests/PruebaRecorrido.tscn
##   godot --headless --path . res://tests/PruebaRecorrido.tscn -- acepta
## Debe terminar con "== RECORRIDO COMPLETO SIN ERRORES".

const RITMO := [0.0, 0.4, 0.8, 2.0, 2.4]
const ORDEN_CUENTAS := ["blanca", "roja", "azul", "dorada", "negra"]

## 0 = aceptar a la Dama en el Cap. III, 1 = rechazarla.
var opcion_dama: int = 1
var _espera_dialogo: float = 0.0
var _tocando: bool = false
## En el Cap. VII se falla a propósito el primer intento.
var fallar_golpes: int = 0
var _fallo: bool = false


func _ready() -> void:
	# Se muda a la raíz para sobrevivir a los cambios de escena.
	_mudarse.call_deferred()


func _mudarse() -> void:
	reparent(get_tree().root)
	if "acepta" in OS.get_cmdline_user_args():
		opcion_dama = 0
	print("== Prueba de recorrido (", "acepta" if opcion_dama == 0 else "rechaza", ")")
	_correr()


func _process(delta: float) -> void:
	# Mantiene la cordura alta para no caer en el trance (no se prueba aquí).
	if GameState.cordura < 60.0:
		GameState.cordura = 100.0
	_espera_dialogo -= delta
	var dialogo := get_tree().root.get_node_or_null("Dialogo")
	if dialogo and dialogo.activo and _espera_dialogo <= 0.0:
		_espera_dialogo = 0.12
		if dialogo._eligiendo:
			_elegir(dialogo)
		elif dialogo._indicador.visible:
			# Solo cuando la línea terminó de escribirse y espera avanzar.
			_tocar("interactuar")
	var golpes := _buscar_golpes()
	if golpes and golpes._activo and not _tocando:
		_tocar_ritmo(golpes)


func _elegir(dialogo: Node) -> void:
	var opciones: PackedStringArray = dialogo._opciones
	var indice := 0
	var pregunta: String = dialogo._texto.text
	if pregunta.begins_with("¿Qué cuenta va ahora?"):
		var paso := int(pregunta.get_slice("(", 1).get_slice("/", 0)) - 1
		indice = opciones.find(ORDEN_CUENTAS[paso])
	elif get_tree().current_scene and get_tree().current_scene.name == "Cap3_Calle":
		indice = opcion_dama
	var tecla := InputEventKey.new()
	tecla.keycode = KEY_1 + indice
	tecla.pressed = true
	Input.parse_input_event(tecla)


func _tocar(accion: String) -> void:
	var evento := InputEventAction.new()
	evento.action = accion
	evento.pressed = true
	Input.parse_input_event(evento)
	var suelta := InputEventAction.new()
	suelta.action = accion
	suelta.pressed = false
	Input.parse_input_event.call_deferred(suelta)


func _buscar_golpes() -> MinijuegoGolpes:
	if get_tree().current_scene == null:
		return null
	for hijo in get_tree().current_scene.get_children():
		if hijo is MinijuegoGolpes:
			return hijo
	return null


func _tocar_ritmo(golpes: MinijuegoGolpes) -> void:
	_tocando = true
	var ritmo: Array = RITMO
	if fallar_golpes > 0 and not _fallo:
		_fallo = true
		ritmo = [0.0, 0.2, 0.4, 0.6, 0.8]  # sin pausa: mal a propósito
	var anterior := 0.0
	for momento: float in ritmo:
		await get_tree().create_timer(momento - anterior + 0.001).timeout
		anterior = momento
		if not is_instance_valid(golpes) or not golpes._activo:
			break
		_tocar("interactuar")
	await get_tree().create_timer(0.5).timeout
	_tocando = false


# ----------------------------------------------------------- recorrido

func _correr() -> void:
	await get_tree().process_frame
	# "desde=N" empieza en el capítulo N (para probar más rápido).
	var desde := 1
	for argumento in OS.get_cmdline_user_args():
		if argumento.begins_with("desde="):
			desde = int(argumento.get_slice("=", 1))
	if desde > 1:
		GameState.preparar_para_capitulo(desde - 1)
		if desde > 3:
			GameState.decision = GameState.Decision.ACEPTO if opcion_dama == 0 else GameState.Decision.RECHAZO
		GameState.ir_a_capitulo(desde - 1)
	else:
		# Empieza como un jugador: en el menú de inicio, presionando "Jugar".
		get_tree().change_scene_to_file("res://scenes/menu/Menu.tscn")
		await _esperar_escena("Menu")
		(get_tree().current_scene.get_node("%Jugar") as Button).pressed.emit()
	if desde <= 1:
		await _cap1()
	if desde <= 2:
		await _cap2()
	if desde <= 3:
		await _cap3()
	if desde <= 4:
		await _cap4()
	if desde <= 5:
		await _cap5()
	if desde <= 6:
		await _cap6()
	await _cap7_y_final()
	print("== RECORRIDO COMPLETO SIN ERRORES")
	get_tree().quit(0)


## Cap. I: cuento, promesa, práctica de golpes. Luego al patio.
func _cap1() -> void:
	await _esperar_escena("Cap1_Casa")
	await _esperar_que(func() -> bool: return get_tree().current_scene.get_node("%Salida").habilitado, 90.0, "Cap. I (cinemática)")
	await _probar_movimiento()
	await _esperar(1.0)
	await _pisar("%Salida")
	await _esperar_escena("Cap1_Patio")
	await _pisar("%Porton")


## Cap. II: malecón, símbolos, cantina, Ramón y la salida.
func _cap2() -> void:
	await _esperar_escena("Cap2_Malecon")
	await _esperar_libre()
	for nodo in get_tree().current_scene.get_children():
		if nodo is Simbolo:
			nodo.interactuar(_jugador())
	await _pisar("%SalidaMalecon")
	await _esperar(0.5)
	_comprobar(get_tree().current_scene.name == "Cap2_Malecon", "No debía salir sin hablar con Ramón")
	await _pisar("%EntradaCantina")
	await _esperar_escena("Cap2_Cantina")
	await _esperar_libre()
	await _usar("%Linterna")
	_comprobar(GameState.tiene_linterna, "La linterna no se tomó")
	await _usar("Viejo")
	await _usar("%Ramon")
	_comprobar(GameState.banderas.get("hablo_con_ramon", false), "Ramón no habló")
	await _pisar("%Salida")
	await _esperar_escena("Cap2_Malecon")
	await _esperar_libre()
	await _pisar("%SalidaMalecon")


## Cap. III: pasos, la voz, la decisión y la revelación.
func _cap3() -> void:
	await _esperar_escena("Cap3_Calle", 30.0)
	await _esperar_libre()
	await _pisar("%InicioPasos")
	await _pisar("%Voltear")
	await _esperar_libre()
	await _pisar("%Encuentro")
	await _esperar(1.0)
	if opcion_dama == 1:
		await _esperar_libre(60.0)
		_jugador().global_position = Vector2(1560, 196)
	await _esperar_escena("Cap4_Bucle", 90.0)
	var esperada := GameState.Decision.ACEPTO if opcion_dama == 0 else GameState.Decision.RECHAZO
	_comprobar(GameState.decision == esperada, "La decisión del Cap. III no es la elegida")


## Cap. IV: primero una salida equivocada, luego las cuatro correctas.
func _cap4() -> void:
	await _esperar_escena("Cap4_Bucle", 30.0)
	await _esperar_libre()
	await _esperar(4.0)
	var escondite := get_tree().current_scene.get_node("Ropero1") as Escondite
	escondite.interactuar(_jugador())
	_comprobar(_jugador().escondido, "No se pudo esconder en el ropero")
	escondite.salir()
	await _tomar_salida(false)
	for ronda in 4:
		await _tomar_salida(true)


## Cap. V: cuentas, rosario, jarra, pozo, pila, cruz y salida.
func _cap5() -> void:
	await _esperar_escena("Cap5_Iglesia", 30.0)
	await _esperar_libre()
	await _usar("%PuertaSalida")
	for nodo in get_tree().get_nodes_in_group("cuentas"):
		nodo.interactuar(_jugador())
	await _usar("%Rosario")
	await _esperar_que(func() -> bool: return get_tree().current_scene._rosario_listo, 30.0, "armar el rosario")
	await _usar("%Jarra")
	await _usar("%Pozo")
	await _usar("%Pila")
	await _esperar_que(func() -> bool: return get_tree().current_scene.get_node("%Cruz").habilitado, 30.0, "que aparezca la cruz")
	await _usar("%Cruz")
	_comprobar(GameState.tiene_cruz and GameState.rosario_usos > 0 and GameState.agua_usos > 0, "Faltan objetos del Cap. V")
	await _usar("%PuertaSalida")


## Cap. VI: correr por la ruta hasta el almendro.
func _cap6() -> void:
	await _esperar_escena("Cap6_Persecucion", 30.0)
	await _esperar_libre(30.0)
	var escena := get_tree().current_scene
	var avance := 200.0
	while get_tree().current_scene == escena and avance < escena._total + 100.0:
		avance += 60.0
		_jugador().global_position = escena._punto(avance)
		await _esperar(0.2)
		if GameState.control_bloqueado and not escena._terminado:
			await _esperar_libre(20.0)


## Cap. VII: un intento fallido y luego el llamado correcto. Epílogo.
func _cap7_y_final() -> void:
	await _esperar_escena("Cap7_Puerta", 40.0)
	fallar_golpes = 1
	# El golpe fallido debe costar una vida (y acercar a la Dama).
	await _esperar_que(func() -> bool: return GameState.vidas < GameState.VIDAS_MAXIMAS, 60.0, "perder una vida en el Cap. VII")
	await _esperar_escena("Epilogo", 90.0)
	await _esperar_escena("Creditos", 120.0)
	await _esperar(2.0)
	_tocar("interactuar")
	await _esperar_escena("Menu", 20.0)


func _tomar_salida(correcta: bool) -> void:
	await _esperar_que(func() -> bool: return not get_tree().current_scene._reiniciando and not GameState.control_bloqueado, 30.0, "Cap. IV")
	var escena := get_tree().current_scene
	var objetivo: String = GameState.ORDEN_SIMBOLOS[escena._progreso]
	var nombres := ["Norte", "Oeste", "Este"]
	var elegida := -1
	for i in 3:
		var es_correcta: bool = escena._simbolos[i].tipo == objetivo
		if es_correcta == correcta:
			elegida = i
			break
	await _pisar("%Salida" + nombres[elegida])
	await _esperar(1.2)


# ------------------------------------------------------------ ayudas

func _jugador() -> Jugador:
	return get_tree().get_first_node_in_group("jugador") as Jugador


func _probar_movimiento() -> void:
	var jugador := _jugador()
	var antes := jugador.global_position
	Input.action_press("mover_derecha")
	for i in 20:
		await get_tree().physics_frame
	Input.action_release("mover_derecha")
	_comprobar(jugador.global_position.x > antes.x + 5.0, "Aurelio no camina")
	# Contra la pared de arriba no debe atravesarla.
	Input.action_press("mover_adelante")
	for i in 120:
		await get_tree().physics_frame
	Input.action_release("mover_adelante")
	_comprobar(jugador.global_position.y > 95.0, "Aurelio atravesó la pared")


## Pone a Aurelio encima de una zona (Disparador) para activarla.
func _pisar(ruta: String) -> void:
	await _esperar_libre()
	var zona := get_tree().current_scene.get_node(ruta) as Node2D
	var jugador := _jugador()
	jugador.global_position = zona.global_position + Vector2(0, 3)
	for i in 4:
		await get_tree().physics_frame
	await _esperar(0.3)


func _usar(ruta: String) -> void:
	await _esperar_libre()
	var objeto := get_tree().current_scene.get_node(ruta) as Interactuable
	objeto.interactuar(_jugador())
	await _esperar(0.4)
	await _esperar_libre(40.0)


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout


func _esperar_libre(limite: float = 40.0) -> void:
	await _esperar_que(_hay_control, limite, "esperando el control")


func _hay_control() -> bool:
	var dialogo := get_tree().root.get_node_or_null("Dialogo")
	return not GameState.control_bloqueado and not (dialogo and dialogo.activo)


func _esperar_escena(nombre: String, limite: float = 40.0) -> void:
	await _esperar_que(func() -> bool: return get_tree().current_scene != null and get_tree().current_scene.name == nombre, limite, "llegar a " + nombre)
	await _esperar(0.3)
	print("   ok: ", nombre)


func _esperar_que(condicion: Callable, limite: float, que: String) -> void:
	var tiempo := 0.0
	while not condicion.call():
		await get_tree().process_frame
		tiempo += get_tree().root.get_process_delta_time()
		if tiempo > limite:
			var escena: String = String(get_tree().current_scene.name) if get_tree().current_scene else "(ninguna)"
			push_error("TRABADO en %s: %s" % [escena, que])
			print("== FALLO: trabado en ", escena, " (", que, ")")
			get_tree().quit(1)
			await get_tree().create_timer(100.0).timeout


func _comprobar(condicion: bool, mensaje: String) -> void:
	if not condicion:
		push_error(mensaje)
		print("== FALLO: ", mensaje)
		get_tree().quit(1)
