class_name SustosDama
extends Node2D
## Sustos sueltos de la Dama mientras Aurelio camina:
##  - "de frente": aparece de golpe delante de él y se esfuma.
##  - "detrás": se oye su respiración en la nuca; si Aurelio voltea,
##    ahí está, y levanta el velo.
##  - "al fondo": se la ve quieta lejos, un farol parpadea y ya no está.
## Usa su propia Dama (no toca la del capítulo). Se agrega por código en
## los capítulos de regreso a casa: cap3, cap4 y cap6.

const ESCENA_DAMA: PackedScene = preload("res://scenes/characters/DamaTapada.tscn")
const CAPA_MUNDO: int = 1

## Segundos antes del primer susto.
@export var primer_susto: float = 20.0
@export var intervalo_min: float = 22.0
@export var intervalo_max: float = 40.0
## Cordura que quita cada susto.
@export var dano_cordura: float = 6.0
@export var activo: bool = true

var _dama: Dama
var _jugador: Jugador
var _espera: float = 0.0
var _ocupado: bool = false
var _corte: ColorRect


func _ready() -> void:
	_espera = primer_susto
	_jugador = get_tree().get_first_node_in_group("jugador") as Jugador
	_dama = ESCENA_DAMA.instantiate() as Dama
	add_child(_dama)
	# Que el rosario y el HUD sigan apuntando a la Dama del capítulo.
	_dama.remove_from_group("dama")
	# Corte a negro de un instante (como un parpadeo de película).
	var capa := CanvasLayer.new()
	capa.layer = 50
	add_child(capa)
	_corte = ColorRect.new()
	_corte.color = Color.BLACK
	_corte.set_anchors_preset(Control.PRESET_FULL_RECT)
	_corte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_corte.visible = false
	capa.add_child(_corte)


func _process(delta: float) -> void:
	if not activo or _ocupado or _jugador == null:
		return
	if GameState.control_bloqueado or Dialogo.activo or _jugador.escondido or _otra_dama_visible():
		return
	_espera -= delta
	if _espera > 0.0:
		return
	_asustar()


func _asustar() -> void:
	_ocupado = true
	# Primero se apaga todo el sonido… y recién ahí pasa algo.
	Audio.silencio(1.0)
	await _esperar(randf_range(1.4, 2.2))
	var tipos := ["de_frente", "de_frente", "detras", "al_fondo"]
	tipos.shuffle()
	var hecho := false
	for tipo: String in tipos:
		match tipo:
			"de_frente":
				hecho = await _susto_de_frente()
			"detras":
				hecho = await _susto_detras()
			_:
				hecho = await _susto_al_fondo()
		if hecho:
			break
	# Si no hubo lugar (pared delante, etc.), se intenta en unos segundos.
	_espera = randf_range(intervalo_min, intervalo_max) if hecho else 3.0
	Audio.fin_silencio(2.5)
	_ocupado = false


func _susto_de_frente() -> bool:
	var adelante := _jugador.direccion
	var distancia := randf_range(45.0, 60.0)
	if not _libre(adelante, distancia + 12.0):
		return false
	_corte.visible = true
	_dama.aparecer(_jugador.global_position + adelante * distancia)
	_dama.revelar(randf() < 0.5)
	_dama.hablar("susurro_risa", 0.0)
	await _esperar(0.05)
	_corte.visible = false
	Audio.sfx("golpe_susto", -2.0)
	_jugador.cambiar_fov(56.0, 0.08)
	GameState.latido.emit(0.8)
	GameState.cordura -= dano_cordura
	await _esperar(randf_range(0.45, 0.75))
	_jugador.cambiar_fov(70.0, 0.3)
	await _parpadeo_y_fuera()
	return true


func _susto_detras() -> bool:
	var atras := -_jugador.direccion
	if not _libre(atras, 40.0):
		return false
	_dama.aparecer(_jugador.global_position + atras * 30.0)
	_dama.hablar("dama_respiro", 6.0)
	GameState.mostrar_mensaje("Algo respira detrás de Aurelio…")
	var tiempo := 0.0
	while tiempo < 5.0:
		await get_tree().process_frame
		if not is_inside_tree():
			return true
		tiempo += get_process_delta_time()
		var hacia := (_dama.global_position - _jugador.global_position).normalized()
		if _jugador.direccion.dot(hacia) > 0.7:
			# Volteó: ahí está, y se levanta el velo.
			_dama.revelar(true)
			_dama.hablar("susurro_risa", 2.0)
			Audio.sfx("golpe_susto", -2.0)
			GameState.latido.emit(1.0)
			GameState.cordura -= dano_cordura * 1.5
			await _esperar(0.7)
			break
	await _parpadeo_y_fuera()
	return true


func _susto_al_fondo() -> bool:
	var adelante := _jugador.direccion
	if not _libre(adelante, 200.0):
		return false
	_dama.aparecer(_jugador.global_position + adelante * 190.0)
	_dama.hablar("dama_lamento", -6.0)
	await _esperar(2.2)
	var farol := _farol_cercano(_dama.global_position)
	if farol:
		farol.parpadear_por(0.8)
	GameState.cordura -= dano_cordura * 0.5
	await _parpadeo_y_fuera()
	return true


func _parpadeo_y_fuera() -> void:
	_corte.visible = true
	await _esperar(0.06)
	_dama.desaparecer()
	_corte.visible = false


func _libre(direccion: Vector2, distancia: float) -> bool:
	var desde := _jugador.global_position + Vector2(0, -8)
	var consulta := PhysicsRayQueryParameters2D.create(desde, desde + direccion * distancia, CAPA_MUNDO)
	consulta.exclude = [_jugador.get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(consulta).is_empty()


func _otra_dama_visible() -> bool:
	for nodo in get_tree().get_nodes_in_group("dama"):
		if (nodo as Node2D).visible:
			return true
	return false


func _farol_cercano(punto: Vector2) -> Farol:
	var mejor: Farol = null
	var menor := 260.0
	for nodo in get_tree().get_nodes_in_group("faroles"):
		var farol := nodo as Farol
		var distancia := farol.global_position.distance_to(punto)
		if distancia < menor:
			menor = distancia
			mejor = farol
	return mejor


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout
