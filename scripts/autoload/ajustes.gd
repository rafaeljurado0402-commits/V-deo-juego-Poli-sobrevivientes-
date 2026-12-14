extends Node
## Opciones del jugador: volumen, pantalla completa y resolución.
##
## INTEGRACIÓN: lo usan las pantallas del menú (Volumen y Resolución).
## Las opciones se guardan en user://ajustes.cfg y se aplican solas al
## abrir el juego. F11 pone o quita la pantalla completa en cualquier
## momento (menú o partida).

## Se emite cuando cambia la pantalla completa (p. ej. con F11), para que
## el menú de resolución actualice su casilla.
signal pantalla_completa_cambiada(activa: bool)

const ARCHIVO: String = "user://ajustes.cfg"
## Buses de default_bus_layout.tres que se pueden ajustar.
const BUSES: PackedStringArray = ["Menú", "Música Juego", "Efectos"]

## Volumen de cada bus, de 0 (silencio) a 1 (normal).
var volumenes: Dictionary = {"Menú": 1.0, "Música Juego": 1.0, "Efectos": 1.0}
var pantalla_completa: bool = false
## Tamaño de ventana elegido (0, 0 = el de por defecto).
var resolucion: Vector2i = Vector2i.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cargar()
	for bus in BUSES:
		_aplicar_volumen(bus)
	# El tamaño de ventana solo existe en escritorio (en la web lo decide la página).
	if resolucion != Vector2i.ZERO and not OS.has_feature("web"):
		_aplicar_resolucion.call_deferred()
	if pantalla_completa:
		_aplicar_pantalla_completa.call_deferred()


func _input(event: InputEvent) -> void:
	var tecla := event as InputEventKey
	if tecla and tecla.pressed and not tecla.echo and tecla.keycode == KEY_F11:
		poner_pantalla_completa(not _es_pantalla_completa())
		get_viewport().set_input_as_handled()


func volumen(bus: String) -> float:
	return volumenes.get(bus, 1.0)


func poner_volumen(bus: String, valor: float) -> void:
	volumenes[bus] = clampf(valor, 0.0, 1.0)
	_aplicar_volumen(bus)
	_guardar()


func poner_pantalla_completa(activa: bool) -> void:
	pantalla_completa = activa
	_aplicar_pantalla_completa()
	_guardar()
	pantalla_completa_cambiada.emit(activa)


func poner_resolucion(tamano: Vector2i) -> void:
	resolucion = tamano
	pantalla_completa = false
	_aplicar_resolucion()
	_guardar()
	pantalla_completa_cambiada.emit(false)


func _es_pantalla_completa() -> bool:
	var modo := DisplayServer.window_get_mode()
	return modo == DisplayServer.WINDOW_MODE_FULLSCREEN or modo == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


func _aplicar_volumen(bus: String) -> void:
	var indice := AudioServer.get_bus_index(bus)
	if indice < 0:
		return
	var valor: float = volumenes.get(bus, 1.0)
	AudioServer.set_bus_volume_db(indice, linear_to_db(maxf(valor, 0.0001)))
	AudioServer.set_bus_mute(indice, valor <= 0.001)


func _aplicar_pantalla_completa() -> void:
	if pantalla_completa:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		if resolucion != Vector2i.ZERO and not OS.has_feature("web"):
			_aplicar_resolucion()


func _aplicar_resolucion() -> void:
	if OS.has_feature("web"):
		return
	var ventana := get_window()
	ventana.mode = Window.MODE_WINDOWED
	ventana.size = resolucion
	ventana.move_to_center()


func _cargar() -> void:
	var archivo := ConfigFile.new()
	if archivo.load(ARCHIVO) != OK:
		return
	for bus in BUSES:
		volumenes[bus] = float(archivo.get_value("volumen", bus, 1.0))
	pantalla_completa = bool(archivo.get_value("pantalla", "completa", false))
	resolucion = archivo.get_value("pantalla", "resolucion", Vector2i.ZERO)


func _guardar() -> void:
	var archivo := ConfigFile.new()
	for bus in BUSES:
		archivo.set_value("volumen", bus, volumenes[bus])
	archivo.set_value("pantalla", "completa", pantalla_completa)
	archivo.set_value("pantalla", "resolucion", resolucion)
	archivo.save(ARCHIVO)
