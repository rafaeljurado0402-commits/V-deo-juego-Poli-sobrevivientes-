extends Escenario
## Capítulo VII: Tres golpes, una pausa y dos golpes.
##
## Frente a la puerta de casa (el mismo patio del Cap. I). La Dama se
## acerca desde el portón: cada intento fallido la trae más cerca y
## cuesta una vida. Sin vidas, el capítulo vuelve a empezar.

const ESCENA_GOLPES: PackedScene = preload("res://scenes/ui/MinijuegoGolpes.tscn")
const AVANCE_POR_FALLO: float = 40.0
const DISTANCIA_MINIMA: float = 40.0

var _fallos: int = 0

@onready var _dama: Dama = %Dama
@onready var _puerta: Marker2D = %Puerta
@onready var _inicio_dama: Marker2D = %InicioDama


func _ready() -> void:
	super()
	GameState.objetivo = "Llamar a la puerta: tres golpes, una pausa y dos golpes"
	GameState.vidas_visibles = true
	Audio.ambiente("ambiente_persecucion", -18.0)
	jugador.direccion = Vector2.UP
	_secuencia()


func _secuencia() -> void:
	GameState.control_bloqueado = true
	await get_tree().create_timer(0.6).timeout
	_dama.aparecer(_inicio_dama.global_position)
	await Dialogo.iniciar("cap7_puerta", false)
	await _mirar_a_la_dama()
	await jugador.mirar_hacia(_puerta.global_position, 0.3)

	var golpes := ESCENA_GOLPES.instantiate() as MinijuegoGolpes
	add_child(golpes)
	while true:
		golpes.iniciar_intento()
		var exito: bool = await golpes.intento_terminado
		if exito:
			break
		_fallos += 1
		await _acercar_dama()
		if GameState.perder_vida():
			return
	golpes.queue_free()

	Audio.sfx("puerta", -4.0)
	await Dialogo.iniciar("cap7_rosa", false)
	GameState.siguiente_capitulo()


func _mirar_a_la_dama() -> void:
	await jugador.mirar_hacia(_dama.global_position, 0.3)
	await jugador.enfocar(_dama.global_position, 0.8)
	await get_tree().create_timer(0.9).timeout
	await jugador.soltar_camara(0.5)


func _acercar_dama() -> void:
	var distancia := _dama.global_position.distance_to(jugador.global_position)
	var avance := minf(AVANCE_POR_FALLO, maxf(distancia - DISTANCIA_MINIMA, 0.0))
	var nueva_posicion := _dama.global_position.move_toward(jugador.global_position, avance)
	var tween := create_tween()
	tween.tween_property(_dama, "global_position", nueva_posicion, 0.8)
	Audio.sfx("susurro", -4.0)
	GameState.mostrar_mensaje("Nadie responde… La Dama está más cerca.")
	if _fallos == 1 or _fallos == 3:
		await _mirar_a_la_dama()
		await jugador.mirar_hacia(_puerta.global_position, 0.3)
	else:
		await tween.finished
