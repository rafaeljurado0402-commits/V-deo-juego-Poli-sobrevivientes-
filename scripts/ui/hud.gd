class_name Hud
extends CanvasLayer
## Interfaz en juego: acción disponible, objetivo, mensajes, cordura,
## inventario, viñetas (cordura y aroma de la Dama) y pausa (Esc).

const DURACION_MENSAJE: float = 3.5
const DISTANCIA_AROMA: float = 220.0  # píxeles
const COLOR_AROMA_DULCE := Color(0.357, 0.227, 0.478)
const COLOR_AROMA_HEDOR := Color(0.435, 0.541, 0.227)

var _tween_mensaje: Tween = null
var _subtitulo: Label
var _tween_subtitulo: Tween = null
var _jugador: Jugador = null

@onready var _texto_accion: Label = %TextoAccion
@onready var _mensaje: Label = %Mensaje
@onready var _aviso_pausa: Control = %AvisoPausa
@onready var _objetivo: Label = %Objetivo
@onready var _panel_cordura: Control = %PanelCordura
@onready var _barra_cordura: ProgressBar = %BarraCordura
@onready var _inventario: Label = %Inventario
@onready var _vineta: ColorRect = %Vineta
@onready var _aroma: ColorRect = %Aroma
@onready var _vidas: IconosVida = %Vidas
@onready var _distorsion: ColorRect = %Distorsion

var _pulso_latido: float = 0.0
## Indicador de ruido de los pasos (la Dama oye).
var _barra_ruido: ProgressBar
var _relleno_ruido: StyleBoxFlat


func _ready() -> void:
	# Sigue funcionando en pausa para poder mostrar el aviso y quitarla.
	process_mode = Node.PROCESS_MODE_ALWAYS
	$Raiz/Mira.visible = false
	_texto_accion.text = ""
	_mensaje.modulate.a = 0.0
	GameState.mensaje_solicitado.connect(mostrar_mensaje)
	_crear_subtitulo()
	GameState.subtitulo_solicitado.connect(mostrar_subtitulo)
	GameState.objetivo_cambiado.connect(_al_cambiar_objetivo)
	GameState.cordura_cambiada.connect(_al_cambiar_cordura)
	GameState.cordura_visible_cambiada.connect(_al_mostrar_cordura)
	GameState.inventario_cambiado.connect(_actualizar_inventario)
	GameState.vidas_cambiadas.connect(func(v: int) -> void: _vidas.vidas = v)
	GameState.vidas_visibles_cambiadas.connect(func(v: bool) -> void: _vidas.visible = v)
	GameState.latido.connect(_al_latir)
	_vidas.vidas = GameState.vidas
	_vidas.visible = GameState.vidas_visibles
	_jugador = get_tree().get_first_node_in_group("jugador") as Jugador
	if _jugador:
		_jugador.objetivo_cambiado.connect(actualizar_objetivo)
	_al_cambiar_objetivo(GameState.objetivo)
	_al_mostrar_cordura(GameState.cordura_visible)
	_al_cambiar_cordura(GameState.cordura)
	_actualizar_inventario()
	_crear_indicador_ruido()


func _crear_indicador_ruido() -> void:
	var etiqueta := Label.new()
	etiqueta.text = "  Ruido"
	etiqueta.add_theme_font_size_override("font_size", 10)
	etiqueta.add_theme_color_override("font_color", Color(0.85, 0.85, 0.8))
	_panel_cordura.add_child(etiqueta)
	_barra_ruido = ProgressBar.new()
	_barra_ruido.custom_minimum_size = Vector2(40, 6)
	_barra_ruido.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_barra_ruido.show_percentage = false
	_barra_ruido.max_value = 1.0
	_barra_ruido.step = 0.01
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.05, 0.05, 0.06, 0.8)
	_relleno_ruido = StyleBoxFlat.new()
	_relleno_ruido.bg_color = Color(0.6, 0.75, 0.55)
	_barra_ruido.add_theme_stylebox_override("background", fondo)
	_barra_ruido.add_theme_stylebox_override("fill", _relleno_ruido)
	_panel_cordura.add_child(_barra_ruido)


func _process(delta: float) -> void:
	if _barra_ruido and _jugador:
		_barra_ruido.value = _jugador.ruido_visible
		_relleno_ruido.bg_color = Color(0.6, 0.75, 0.55).lerp(Color(0.85, 0.2, 0.15), _jugador.ruido_visible)
	_aviso_pausa.visible = get_tree().paused
	_actualizar_aroma(delta)
	if _pulso_latido > 0.0:
		_pulso_latido = maxf(_pulso_latido - delta * 3.5, 0.0)
		_vidas.pulso = _pulso_latido
		_actualizar_vineta()


## Esc pone y quita la pausa (no durante diálogos ni cinemáticas).
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pausa"):
		return
	if get_tree().paused:
		get_tree().paused = false
	elif not GameState.control_bloqueado and not Dialogo.activo:
		get_tree().paused = true
	get_viewport().set_input_as_handled()


## Conectada a la señal objetivo_cambiado del jugador.
func actualizar_objetivo(texto_accion: String) -> void:
	_texto_accion.text = ("[E] " + texto_accion) if not texto_accion.is_empty() else ""


## Subtítulos de las voces: cursiva pálida, abajo al centro.
func _crear_subtitulo() -> void:
	_subtitulo = Label.new()
	_subtitulo.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_subtitulo.offset_left = -300.0
	_subtitulo.offset_right = 300.0
	_subtitulo.offset_top = -108.0
	_subtitulo.offset_bottom = -84.0
	_subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitulo.add_theme_color_override("font_color", Color(0.78, 0.82, 0.9))
	_subtitulo.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_subtitulo.add_theme_constant_override("outline_size", 4)
	_subtitulo.add_theme_font_size_override("font_size", 12)
	_subtitulo.modulate.a = 0.0
	_mensaje.get_parent().add_child(_subtitulo)


func mostrar_subtitulo(texto: String) -> void:
	_subtitulo.text = "«%s»" % texto
	if _tween_subtitulo:
		_tween_subtitulo.kill()
	_tween_subtitulo = create_tween()
	_tween_subtitulo.tween_property(_subtitulo, "modulate:a", 1.0, 0.25)
	_tween_subtitulo.tween_interval(2.6)
	_tween_subtitulo.tween_property(_subtitulo, "modulate:a", 0.0, 0.8)


func mostrar_mensaje(texto: String) -> void:
	_mensaje.text = texto
	if _tween_mensaje:
		_tween_mensaje.kill()
	_tween_mensaje = create_tween()
	_tween_mensaje.tween_property(_mensaje, "modulate:a", 1.0, 0.3)
	_tween_mensaje.tween_interval(DURACION_MENSAJE + texto.length() * 0.03)
	_tween_mensaje.tween_property(_mensaje, "modulate:a", 0.0, 0.8)


func _al_cambiar_objetivo(texto: String) -> void:
	_objetivo.text = ("Objetivo: " + texto) if not texto.is_empty() else ""


func _al_cambiar_cordura(valor: float) -> void:
	_barra_cordura.value = valor
	_actualizar_vineta()


func _al_mostrar_cordura(visible_cordura: bool) -> void:
	_panel_cordura.visible = visible_cordura
	_actualizar_vineta()


func _actualizar_vineta() -> void:
	var intensidad := 0.0
	if GameState.cordura_visible:
		intensidad = (1.0 - GameState.cordura / GameState.CORDURA_MAXIMA) * 0.95
	intensidad += _pulso_latido * 0.25
	var material := _vineta.material as ShaderMaterial
	material.set_shader_parameter("intensidad", intensidad)
	var miedo := 0.0
	if GameState.cordura_visible:
		miedo = clampf(1.0 - GameState.cordura / 55.0, 0.0, 1.0)
	# La distorsión copia la pantalla (cuesta rendimiento): solo se
	# activa con poca cordura.
	_distorsion.visible = miedo > 0.02
	(_distorsion.material as ShaderMaterial).set_shader_parameter("miedo", miedo)
	# Con el corazón acelerado, los bordes se tiñen de rojo oscuro.
	material.set_shader_parameter("color", Color(0, 0, 0).lerp(Color(0.35, 0.0, 0.02), _pulso_latido))


func _al_latir(fuerza: float) -> void:
	_pulso_latido = 0.4 + fuerza * 0.6


func _actualizar_inventario() -> void:
	var partes: PackedStringArray = []
	if GameState.rosario_usos > 0:
		partes.append("[1] Rosario x%d" % GameState.rosario_usos)
	if GameState.agua_usos > 0:
		partes.append("[2] Agua bendita x%d" % GameState.agua_usos)
	if GameState.tiene_cruz:
		partes.append("Cruz")
	if GameState.tiene_linterna:
		partes.append("[F] Linterna")
	_inventario.text = "   ".join(partes)


## El aroma de la Dama tiñe los bordes: dulce (violeta) de lejos,
## hedor (verde) cuando está muy cerca.
func _actualizar_aroma(delta: float) -> void:
	var objetivo := 0.0
	var dama := get_tree().get_first_node_in_group("dama") as Dama
	if dama and dama.visible and _jugador:
		objetivo = clampf(1.0 - dama.distancia_al_jugador() / DISTANCIA_AROMA, 0.0, 1.0)
	var material := _aroma.material as ShaderMaterial
	var actual: float = material.get_shader_parameter("intensidad")
	var nuevo := lerpf(actual, objetivo * 0.85, minf(delta * 3.0, 1.0))
	material.set_shader_parameter("intensidad", nuevo)
	material.set_shader_parameter("color", COLOR_AROMA_DULCE.lerp(COLOR_AROMA_HEDOR, clampf(nuevo * 1.6 - 0.5, 0.0, 1.0)))
