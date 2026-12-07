extends CanvasLayer
## Sistema de diálogos (autoload "Dialogo").
##
## Los textos viven en data/dialogos.json para poder editarlos sin tocar
## el código. Cada clave es una lista de entradas:
##   {"quien": "Ramón", "texto": "..."}           línea de un personaje
##   {"texto": "..."}                              narración (sin nombre)
##   {"quien": "...", "texto": "...", "opciones": ["A", "B"]}   decisión
##
## Uso:  var opcion: int = await Dialogo.iniciar("cap3_encuentro")
## Devuelve el índice de la opción elegida, o -1 si no hubo decisión.
## Controles: E, Espacio o clic para avanzar; W/S o 1-4 para elegir.

signal _avanzar
signal _opcion_confirmada(indice: int)

const RUTA_DIALOGOS: String = "res://data/dialogos.json"
const CARACTERES_POR_SEGUNDO: float = 45.0
const TIEMPO_GRACIA: float = 0.2
const COLOR_TEXTO := Color(1.0, 0.945, 0.757)
const COLOR_NARRACION := Color(0.624, 0.773, 0.839)
const COLOR_OPCION := Color(0.7, 0.66, 0.58)
const COLOR_OPCION_ELEGIDA := Color(0.949, 0.757, 0.306)

## true mientras hay un diálogo en pantalla.
var activo: bool = false
## Quién habla en la línea que se ve ("" si es narración). Los NPC lo usan
## para mover la boca solo cuando les toca hablar.
var quien_habla: String = ""

var _datos: Dictionary = {}
var _tween_texto: Tween = null
var _opciones: PackedStringArray = []
var _seleccion: int = 0
var _eligiendo: bool = false
var _gracia: float = 0.0

@onready var _nombre: Label = %Nombre
@onready var _texto: Label = %Texto
@onready var _lista_opciones: VBoxContainer = %ListaOpciones
@onready var _indicador: Label = %Indicador


func _ready() -> void:
	visible = false
	_cargar_datos()


func _process(delta: float) -> void:
	if _gracia > 0.0:
		_gracia -= delta


## true mientras el texto de la línea actual se está escribiendo.
func esta_escribiendo() -> bool:
	return activo and _texto.visible_ratio < 1.0


func existe(clave: String) -> bool:
	return _datos.has(clave)


func iniciar(clave: String, liberar_control: bool = true) -> int:
	if not _datos.has(clave):
		push_error("Diálogo no encontrado en dialogos.json: %s" % clave)
		return -1
	var entradas: Array = _datos[clave]
	var eleccion: int = -1
	_abrir()
	for entrada: Dictionary in entradas:
		var quien: String = entrada.get("quien", "")
		var texto: String = entrada.get("texto", "")
		if entrada.has("opciones"):
			await _mostrar_linea(quien, texto, false)
			eleccion = await _elegir(PackedStringArray(entrada["opciones"]))
		else:
			await _mostrar_linea(quien, texto, true)
	_cerrar(liberar_control)
	return eleccion


## Pregunta con opciones armadas desde el código (p. ej. el rosario).
func elegir(pregunta: String, opciones: PackedStringArray, liberar_control: bool = true) -> int:
	_abrir()
	await _mostrar_linea("", pregunta, false)
	var eleccion: int = await _elegir(opciones)
	_cerrar(liberar_control)
	return eleccion


func _cargar_datos() -> void:
	var archivo := FileAccess.open(RUTA_DIALOGOS, FileAccess.READ)
	if archivo == null:
		push_error("No se pudo abrir %s" % RUTA_DIALOGOS)
		return
	var resultado: Variant = JSON.parse_string(archivo.get_as_text())
	if resultado is Dictionary:
		_datos = resultado
	else:
		push_error("%s no es un JSON válido" % RUTA_DIALOGOS)


func _abrir() -> void:
	activo = true
	visible = true
	_gracia = TIEMPO_GRACIA
	GameState.control_bloqueado = true


func _cerrar(liberar_control: bool) -> void:
	activo = false
	quien_habla = ""
	visible = false
	_eligiendo = false
	_limpiar_opciones()
	if liberar_control:
		GameState.control_bloqueado = false


func _mostrar_linea(quien: String, texto: String, esperar: bool) -> void:
	quien_habla = quien
	_nombre.text = quien
	_nombre.visible = not quien.is_empty()
	_texto.text = texto
	_texto.add_theme_color_override("font_color", COLOR_TEXTO if not quien.is_empty() else COLOR_NARRACION)
	_indicador.visible = false
	_lista_opciones.visible = false
	if _tween_texto:
		_tween_texto.kill()
	_texto.visible_ratio = 0.0
	_tween_texto = create_tween()
	_tween_texto.tween_property(_texto, "visible_ratio", 1.0, maxf(texto.length() / CARACTERES_POR_SEGUNDO, 0.05))
	if not esperar:
		await _tween_texto.finished
		return
	_tween_texto.finished.connect(func() -> void: _indicador.visible = true)
	while true:
		await _avanzar
		if _texto.visible_ratio < 1.0:
			# Primer toque: completa el texto. Segundo toque: avanza.
			_tween_texto.kill()
			_texto.visible_ratio = 1.0
			_indicador.visible = true
		else:
			break


func _elegir(opciones: PackedStringArray) -> int:
	_texto.visible_ratio = 1.0
	_opciones = opciones
	_seleccion = 0
	_limpiar_opciones()
	for i in opciones.size():
		var etiqueta := Label.new()
		etiqueta.add_theme_font_size_override("font_size", 11)
		etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_lista_opciones.add_child(etiqueta)
	_refrescar_opciones()
	_lista_opciones.visible = true
	_eligiendo = true
	var indice: int = await _opcion_confirmada
	_eligiendo = false
	_lista_opciones.visible = false
	return indice


func _refrescar_opciones() -> void:
	for i in _lista_opciones.get_child_count():
		var etiqueta := _lista_opciones.get_child(i) as Label
		var elegida := i == _seleccion
		etiqueta.text = "%s %d. %s" % [">" if elegida else "  ", i + 1, _opciones[i]]
		etiqueta.add_theme_color_override("font_color", COLOR_OPCION_ELEGIDA if elegida else COLOR_OPCION)


func _limpiar_opciones() -> void:
	for hijo in _lista_opciones.get_children():
		hijo.queue_free()


func _input(event: InputEvent) -> void:
	if not activo or _gracia > 0.0:
		return
	if _eligiendo:
		_manejar_eleccion(event)
	elif event.is_action_pressed("interactuar") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_avanzar.emit()


func _manejar_eleccion(event: InputEvent) -> void:
	var total := _opciones.size()
	if event.is_action_pressed("mover_adelante") or event.is_action_pressed("ui_up"):
		_seleccion = posmod(_seleccion - 1, total)
		_refrescar_opciones()
	elif event.is_action_pressed("mover_atras") or event.is_action_pressed("ui_down"):
		_seleccion = posmod(_seleccion + 1, total)
		_refrescar_opciones()
	elif event is InputEventKey and event.pressed and not event.echo \
			and event.keycode >= KEY_1 and event.keycode < KEY_1 + total:
		_opcion_confirmada.emit(event.keycode - KEY_1)
	elif event.is_action_pressed("interactuar") or event.is_action_pressed("ui_accept"):
		_opcion_confirmada.emit(_seleccion)
	else:
		return
	get_viewport().set_input_as_handled()
