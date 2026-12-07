extends Escenario
## Capítulo III: La mujer del velo.
##
## Calle desierta. Pasos que siguen a Aurelio y se detienen cuando él se
## detiene. Encuentro con la Dama y la decisión del jugador. Por los dos
## caminos termina igual: ella se levanta el velo, aparece la calavera
## y Aurelio huye (eso explica la persecución de los capítulos
## siguientes). Los primeros planos usan RetratoDama (novela visual).

## Tiempo que los pasos siguen sonando después de que Aurelio se detiene.
const RETRASO_PASOS: float = 0.7
const INTERVALO_PASOS: float = 0.55
## Si la rechazó, más allá de esta x ella lo espera.
const X_APAGON: float = 1500.0
const POSICION_ACEPTA := Vector2(1580, 196)
const POSICION_DAMA_ACEPTA := Vector2(1670, 190)
const POSICION_DAMA_FONDO := Vector2(1790, 172)

var _escuchando_pasos: bool = false
var _aviso_pasos_dado: bool = false
var _tiempo_quieto: float = 0.0
var _tiempo_paso: float = 0.0
var _revelada: bool = false

@onready var _dama: Dama = %Dama
@onready var _inicio_pasos: Disparador = %InicioPasos
@onready var _voltear: Disparador = %Voltear
@onready var _encuentro: Disparador = %Encuentro
@onready var _final: Disparador = %FinalCalle


func _ready() -> void:
	super()
	# Sustos sueltos de la Dama mientras se camina (ver sustos_dama.gd).
	var sustos := SustosDama.new()
	sustos.primer_susto = 14.0
	add_child(sustos)
	GameState.objetivo = "Caminar de regreso a casa"
	Audio.ambiente("ambiente_noche", -14.0)
	_final.habilitado = false
	_inicio_pasos.activado.connect(func() -> void: _escuchando_pasos = true)
	_voltear.activado.connect(_al_voltear)
	_encuentro.activado.connect(_al_encontrarla)
	_final.activado.connect(func() -> void: GameState.siguiente_capitulo())
	_intro()


func _intro() -> void:
	jugador.direccion = Vector2.RIGHT
	GameState.control_bloqueado = true
	await get_tree().create_timer(0.8).timeout
	await Dialogo.iniciar("cap3_inicio")


func _process(delta: float) -> void:
	# Si la rechazó, ella lo espera más adelante.
	if GameState.decision == GameState.Decision.RECHAZO and not _revelada \
			and not GameState.control_bloqueado and jugador.global_position.x > X_APAGON:
		_revelada = true
		_apagon_y_revelacion()
	if not _escuchando_pasos:
		return
	var moviendose := jugador.velocity.length() > 10.0
	_tiempo_quieto = 0.0 if moviendose else _tiempo_quieto + delta
	_tiempo_paso -= delta
	# Los pasos de atrás siguen un instante cuando Aurelio se detiene.
	if _tiempo_quieto < RETRASO_PASOS and _tiempo_paso <= 0.0:
		_tiempo_paso = INTERVALO_PASOS
		Audio.sfx("paso_dama", -8.0, randf_range(0.95, 1.05))
	if _tiempo_quieto > 1.2 and not _aviso_pasos_dado:
		_aviso_pasos_dado = true
		GameState.mostrar_mensaje("Aurelio se detiene. Los pasos también.")


func _al_voltear() -> void:
	GameState.control_bloqueado = true
	await jugador.mirar_hacia(jugador.global_position + Vector2.LEFT * 100.0, 0.5)
	await jugador.enfocar(jugador.global_position + Vector2.LEFT * 160.0, 0.8)
	_escuchando_pasos = false
	GameState.mostrar_mensaje("No hay nadie.")
	await get_tree().create_timer(1.4).timeout
	await jugador.soltar_camara(0.6)
	await jugador.mirar_hacia(jugador.global_position + Vector2.RIGHT * 100.0, 0.3)
	GameState.control_bloqueado = false


func _al_encontrarla() -> void:
	_escuchando_pasos = false
	GameState.control_bloqueado = true
	Audio.sfx("dama_saludo", -2.0)
	await Dialogo.iniciar("cap3_voz", false)
	_dama.aparecer(jugador.global_position + Vector2(-46, -14))
	await jugador.mirar_hacia(_dama.global_position, 0.6)
	# Primer plano, como en una novela visual.
	var retrato := RetratoDama.en(get_tree())
	await retrato.mostrar(0.8)
	var opcion: int = await Dialogo.iniciar("cap3_encuentro", false)
	await retrato.ocultar(0.5)
	if opcion == 0:
		await _aceptar()
	else:
		await _rechazar()


func _aceptar() -> void:
	GameState.decision = GameState.Decision.ACEPTO
	await Dialogo.iniciar("cap3_acepta", false)
	await Transicion.fundir_a_negro(1.5)
	# Caminaron juntos hasta el fondo de la calle.
	jugador.teletransportar(POSICION_ACEPTA, Vector2.RIGHT)
	_dama.aparecer(POSICION_DAMA_ACEPTA)
	await Transicion.fundir_desde_negro(1.2)
	_revelada = true
	await _revelacion("cap3_revela_acepta")


func _rechazar() -> void:
	GameState.decision = GameState.Decision.RECHAZO
	await Dialogo.iniciar("cap3_rechaza", false)
	var farol := _farol_mas_cercano()
	if farol:
		farol.parpadear_por(1.2)
	await get_tree().create_timer(0.6).timeout
	_dama.desaparecer()
	await get_tree().create_timer(0.6).timeout
	await jugador.mirar_hacia(jugador.global_position + Vector2.RIGHT * 100.0, 0.3)
	GameState.control_bloqueado = false
	GameState.objetivo = "Seguir hacia casa"
	_final.habilitado = true


## Los faroles se apagan uno por uno, desde el fondo hacia Aurelio.
## Oscuridad. Se vuelve a encender el del fondo… y ella está debajo.
func _apagon_y_revelacion() -> void:
	GameState.control_bloqueado = true
	Audio.silencio(1.0)
	await jugador.mirar_hacia(jugador.global_position + Vector2.RIGHT * 100.0, 0.4)
	var faroles: Array[Farol] = []
	for nombre in ["Farol5", "Farol4", "Farol3", "Farol2"]:
		var farol := get_node_or_null(nombre) as Farol
		if farol and farol.encendido:
			faroles.append(farol)
	for farol in faroles:
		farol.encendido = false
		Audio.sfx("toc", -6.0, 0.6)
		await get_tree().create_timer(0.75).timeout
	GameState.latido.emit(0.8)
	await get_tree().create_timer(1.8).timeout
	_dama.aparecer(POSICION_DAMA_FONDO)
	_dama.hablar("dama_respiro", 4.0)
	if faroles.size() > 0:
		faroles[0].encendido = true
	await _revelacion("cap3_revela_rechaza")


## Cinemática: silencio, "Ahora… mírame", el velo sube despacio, aparece
## la calavera y Aurelio huye.
func _revelacion(clave: String) -> void:
	GameState.control_bloqueado = true
	_escuchando_pasos = false
	Audio.volumen_ambiente(-60.0, 2.5)
	await jugador.mirar_hacia(_dama.global_position, 0.2)
	await jugador.enfocar(_dama.global_position, 1.0)
	await Dialogo.iniciar(clave, false)
	# Silencio total un instante: solo el corazón.
	GameState.latido.emit(0.6)
	Audio.sfx("latido", -6.0)
	await get_tree().create_timer(1.3).timeout
	# Se acerca sin caminar, flotando, hasta quedar frente a él.
	var cerca := jugador.global_position + (_dama.global_position - jugador.global_position).normalized() * 26.0
	var acercar := create_tween()
	acercar.tween_property(_dama, "global_position", cerca, 2.2).set_trans(Tween.TRANS_SINE)
	jugador.enfocar(cerca, 2.2)
	await acercar.finished
	_dama.hablar("dama_mirame", 6.0)
	await get_tree().create_timer(1.6).timeout
	# Primer plano: el velo sube despacio.
	var retrato := RetratoDama.en(get_tree())
	await retrato.mostrar(0.6)
	Audio.sfx("trance", -6.0)
	await retrato.levantar_velo(5.5)
	Audio.sfx("golpe_susto", 2.0)
	_dama.hablar("susurro_risa", 8.0)
	retrato.mostrar_furia(1.2)
	for i in 5:
		GameState.latido.emit(1.0)
		await get_tree().create_timer(0.22).timeout
	GameState.cordura -= 25.0
	await retrato.ocultar(0.15)
	_dama.revelar(true)
	_dama.mostrar_furia()
	# Aurelio retrocede, tropieza… y corre.
	jugador.soltar_camara(0.2)
	GameState.mostrar_mensaje("¡Dios santo…! ¡CORRE!")
	var huida := (jugador.global_position - _dama.global_position).normalized()
	await jugador.caminar_a(jugador.global_position + huida * 60.0, 200.0)
	for i in 4:
		Audio.sfx("paso", -2.0, 1.3)
		await get_tree().create_timer(0.16).timeout
	await Transicion.fundir_a_negro(0.6)
	_dama.desaparecer()
	Audio.volumen_ambiente(-14.0, 0.1)
	GameState.cordura = maxf(GameState.cordura, 45.0)
	await Transicion.mostrar_texto("Aurelio corrió sin mirar atrás…", "pero las calles ya no lo llevaban a casa.")
	GameState.siguiente_capitulo()


func _farol_mas_cercano() -> Farol:
	var mejor: Farol = null
	var mejor_distancia := INF
	for nodo in get_tree().get_nodes_in_group("faroles"):
		var farol := nodo as Farol
		var distancia := farol.global_position.distance_to(_dama.global_position)
		if distancia < mejor_distancia:
			mejor_distancia = distancia
			mejor = farol
	return mejor
