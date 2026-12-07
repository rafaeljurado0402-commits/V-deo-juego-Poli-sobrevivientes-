extends Node
## Prueba automática del ropero (Cap. IV): entra y sale de cada ropero y
## comprueba que Aurelio pueda volver a caminar en las cuatro direcciones.
##
## Uso:  godot --headless --path . res://tests/PruebaRopero.tscn
## Debe terminar con "== ROPEROS OK".

var _fallos: int = 0


func _ready() -> void:
	# Se muda a la raíz para sobrevivir al cambio de escena.
	_mudarse.call_deferred()


func _mudarse() -> void:
	reparent(get_tree().root)
	_correr()


func _correr() -> void:
	GameState.preparar_para_capitulo(3)
	get_tree().change_scene_to_file("res://scenes/chapters/Cap4_Bucle.tscn")
	await get_tree().create_timer(0.5).timeout
	var escena := get_tree().current_scene
	var jugador := escena.get_node("Jugador") as Jugador
	# Se pasa la intro con la Dama y se evita que ella cace durante la prueba.
	escena._hasta_acecho = 99999.0
	var limite := 0
	while limite < 400 and (GameState.control_bloqueado or Dialogo.activo or not _intro_lista(escena)):
		if Dialogo.activo and Dialogo._indicador.visible:
			_tocar("interactuar")
		await get_tree().create_timer(0.1).timeout
		limite += 1
	if GameState.control_bloqueado:
		printerr("   FALLO: no se pudo pasar la intro del Cap. IV")
		get_tree().quit(1)
		return
	for nombre in ["Ropero1", "Ropero2"]:
		var ropero := escena.get_node(nombre) as Escondite
		for lado in [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
			# Aurelio llega por cada lado del ropero, entra y sale.
			jugador.teletransportar(ropero.global_position + lado * 16.0 + Vector2(0, -4))
			await get_tree().physics_frame
			ropero.interactuar(jugador)
			await get_tree().create_timer(0.2).timeout
			ropero.salir()
			await get_tree().physics_frame
			await _comprobar_movimiento(nombre, lado, jugador)
	# Red de seguridad: si Aurelio quedara metido en una pared, al intentar
	# caminar debe salir solo.
	jugador.teletransportar(Vector2(500, 452))
	await get_tree().physics_frame
	Input.action_press("mover_atras")
	await get_tree().create_timer(0.8).timeout
	Input.action_release("mover_atras")
	if _dentro_de_pared(jugador):
		_fallos += 1
		printerr("   FALLO: Aurelio siguió atrapado dentro de una pared (anti-atasco)")
	else:
		print("   ok: anti-atasco")
	if _fallos == 0:
		print("== ROPEROS OK")
	else:
		printerr("== ROPEROS: %d fallos" % _fallos)
	get_tree().quit(_fallos)


## La intro termina cuando la Dama vuelve a esconderse.
func _intro_lista(escena: Node) -> bool:
	return escena.get_node("%Dama").visible == false and escena._tiempo_ronda >= 0.0 and Time.get_ticks_msec() > 4000


func _tocar(accion: String) -> void:
	var evento := InputEventAction.new()
	evento.action = accion
	evento.pressed = true
	Input.parse_input_event(evento)
	var suelta := InputEventAction.new()
	suelta.action = accion
	suelta.pressed = false
	Input.parse_input_event.call_deferred(suelta)


## true si los pies de Aurelio están metidos en una pared u objeto sólido.
func _dentro_de_pared(jugador: Jugador) -> bool:
	var consulta := PhysicsShapeQueryParameters2D.new()
	consulta.shape = (jugador.get_node("CollisionShape2D") as CollisionShape2D).shape
	consulta.transform = Transform2D(0.0, jugador.global_position + Vector2(0, -3))
	consulta.collision_mask = jugador.collision_mask
	consulta.exclude = [jugador.get_rid()]
	return not jugador.get_world_2d().direct_space_state.intersect_shape(consulta, 1).is_empty()


func _comprobar_movimiento(nombre: String, lado: Vector2, jugador: Jugador) -> void:
	if _dentro_de_pared(jugador):
		_fallos += 1
		printerr("   FALLO: %s (entrando por %s) Aurelio salió DENTRO de una pared en %s" % [nombre, lado, jugador.global_position])
		return
	var movio := false
	for accion in ["mover_adelante", "mover_atras", "mover_izquierda", "mover_derecha"]:
		var antes := jugador.global_position
		Input.action_press(accion)
		await get_tree().create_timer(0.5).timeout
		Input.action_release(accion)
		if jugador.global_position.distance_to(antes) > 3.0:
			movio = true
			break
	if not movio:
		_fallos += 1
		printerr("   FALLO: %s (entrando por %s) Aurelio quedó atascado en %s (bloqueado=%s, escondido=%s)" % [nombre, lado, jugador.global_position, GameState.control_bloqueado, jugador.escondido])
	else:
		print("   ok: %s (entrando por %s)" % [nombre, lado])
