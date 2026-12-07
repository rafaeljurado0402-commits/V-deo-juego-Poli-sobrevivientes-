extends Escenario
## Epílogo: ¿realmente terminó?
##
## Desde la ventana del cuarto, la Dama levanta el velo (corte a negro).
## Amanece, conversación con los niños y una última figura en la ventana.

const COLOR_AMANECER := Color(1.0, 0.82, 0.68)

@onready var _silueta: SiluetaVentana = %DamaVentana
@onready var _vela: Vela = %VelaMesita
@onready var _ninos: Marker2D = %Ninos
@onready var _almohada: AlmohadaVacia = %AlmohadaVacia
@onready var _luz_amanecer: PointLight2D = %LuzAmanecer


func _ready() -> void:
	super()
	GameState.objetivo = ""
	Audio.ambiente("ambiente_noche", -18.0)
	_almohada.visible = false
	_luz_amanecer.visible = false
	jugador.direccion = Vector2.UP
	_secuencia()


func _secuencia() -> void:
	GameState.control_bloqueado = true
	_silueta.visible = true
	await get_tree().create_timer(1.0).timeout
	var ventana := _silueta.ventana.get_center()
	await jugador.mirar_hacia(ventana, 0.2)
	await jugador.enfocar(ventana, 1.2)
	await Dialogo.iniciar("epi_ventana", false)
	await jugador.cambiar_fov(30.0, 2.5)

	# El velo se levanta: corte seco a negro.
	Transicion.negro_instantaneo()
	Audio.sfx("golpe_susto")
	await Transicion.mostrar_texto("«Hasta la próxima, caballero…»", "", "", 2.6)
	_silueta.visible = false
	_vela.encendida = false
	jugador.cambiar_fov(70.0, 0.01)
	jugador.soltar_camara(0.01)
	_amanecer()
	jugador.teletransportar(Vector2(320, 214), Vector2.UP)
	await Transicion.fundir_desde_negro(2.0)

	await Dialogo.iniciar("epi_ninos", false)
	if GameState.decision == GameState.Decision.ACEPTO:
		await Dialogo.iniciar("epi_acepto", false)
	await Dialogo.iniciar("epi_final", false)

	# Una última mirada por la ventana.
	_silueta.visible = true
	await jugador.mirar_hacia(ventana, 0.2)
	await jugador.enfocar(ventana, 1.8)
	await get_tree().create_timer(2.0).timeout
	_silueta.visible = false
	# Vuelve la vista a la cama… la almohada de Tomás está vacía.
	Audio.silencio(0.5)
	_almohada.visible = true
	await jugador.mirar_hacia(_ninos.global_position, 0.2)
	await jugador.enfocar(_almohada.global_position, 1.6)
	await jugador.cambiar_fov(40.0, 1.0)
	await get_tree().create_timer(1.2).timeout
	Audio.sfx("susurro_risa", 0.0)
	await get_tree().create_timer(1.0).timeout
	Audio.sfx("susurro_hijos", 2.0)
	await get_tree().create_timer(1.6).timeout
	Transicion.negro_instantaneo()
	Audio.sfx("golpe_susto")
	await get_tree().create_timer(1.2).timeout
	await Transicion.mostrar_texto("Fin", "", "", 1.5)
	await Transicion.mostrar_texto("«Hay historias que se cuentan para dormir…", "…y otras que nunca debieron despertar».", "", 3.5)
	GameState.siguiente_capitulo()


func _amanecer() -> void:
	var oscuridad := get_node_or_null("Oscuridad") as CanvasModulate
	if oscuridad:
		oscuridad.color = COLOR_AMANECER
	_luz_amanecer.visible = true
	Audio.ambiente("", 0.0)
