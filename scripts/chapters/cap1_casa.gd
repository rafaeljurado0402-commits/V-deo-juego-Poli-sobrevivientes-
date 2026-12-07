extends Escenario
## Capítulo I: Una promesa antes de dormir.
##
## Cinemática en el cuarto de los niños: el cuento de la Dama Tapada,
## la promesa y la práctica del llamado secreto. Luego Aurelio sale al
## patio. Afuera, detrás de la ventana, alguien espera…

const ESCENA_GOLPES: PackedScene = preload("res://scenes/ui/MinijuegoGolpes.tscn")
const RUTA_PATIO: String = "res://scenes/chapters/Cap1_Patio.tscn"
## Distancia a la que Aurelio "ve" la silueta de la ventana.
const DISTANCIA_VENTANA: float = 160.0

var _mirandola: float = 0.0
var _silueta_activa: bool = false

@onready var _vela: Vela = %VelaMesita
@onready var _salida: Disparador = %Salida
@onready var _silueta: SiluetaVentana = %DamaVentana
@onready var _ninos: Marker2D = %Ninos


func _ready() -> void:
	super()
	GameState.objetivo = ""
	_salida.habilitado = false
	_salida.activado.connect(_al_salir)
	_silueta.visible = false
	Audio.ambiente("ambiente_noche", -20.0)
	_secuencia_inicial()


func _secuencia_inicial() -> void:
	GameState.control_bloqueado = true
	await get_tree().create_timer(1.2).timeout
	await jugador.mirar_hacia(_ninos.global_position, 0.3)
	await Dialogo.iniciar("cap1_cuento", false)
	await Dialogo.iniciar("cap1_promesa", false)
	await _practicar_golpes()
	await Dialogo.iniciar("cap1_despedida", false)
	_vela.apagar()
	await get_tree().create_timer(1.0).timeout
	GameState.control_bloqueado = false
	GameState.objetivo = "Salir de la casa sin despertar a los niños"
	_salida.habilitado = true
	# Alguien espera afuera, frente a la ventana…
	_silueta.visible = true
	_silueta_activa = true


func _process(delta: float) -> void:
	if not _silueta_activa or GameState.control_bloqueado:
		return
	var hacia := _silueta.ventana.get_center() - jugador.global_position
	if hacia.length() < DISTANCIA_VENTANA and jugador.direccion.dot(hacia.normalized()) > 0.5:
		_mirandola += delta
		if _mirandola > 0.5:
			_desvanecer_en_ventana()
	else:
		_mirandola = 0.0


## Se la ve un instante y ya no está.
func _desvanecer_en_ventana() -> void:
	_silueta_activa = false
	Audio.sfx("dama_respiro", -8.0)
	await get_tree().create_timer(0.6).timeout
	_silueta.visible = false
	GameState.mostrar_mensaje("…¿Había alguien en la calle?")


func _practicar_golpes() -> void:
	var golpes := ESCENA_GOLPES.instantiate() as MinijuegoGolpes
	add_child(golpes)
	await golpes.demostrar()
	await golpes.jugar_practica()
	golpes.queue_free()


func _al_salir() -> void:
	_silueta_activa = false
	_silueta.visible = false
	Audio.sfx("puerta", -6.0)
	GameState.cambiar_lugar(RUTA_PATIO, "DesdeCasa")
