class_name RetratoDama
extends CanvasLayer
## Primer plano de la Dama Tapada, estilo novela visual.
##
## Se usa en las cinemáticas: aparece de cuerpo entero hasta los
## hombros, con el velo puesto; el velo sube despacio y deja ver la
## calavera. También sirve para el susto cuando atrapa a Aurelio.
## El rostro es el sprite de la mujer (assets/personajes/dama_sin_capucha.png)
## agrandado; el velo, la capucha y la furia se dibujan por código.
##
## Uso:  var retrato := RetratoDama.en(get_tree())
##       await retrato.mostrar()
##       await retrato.levantar_velo(5.0)

const COLOR_VIOLETA := Color("5b3a7a")

## Parte del cuadro "abajo" de la hoja que se muestra: cabeza y hombros
## (x, y, ancho y alto en píxeles del cuadro de 64 px).
const RECORTE := Rect2(12, 8, 40, 48)
## Cada píxel del sprite se dibuja de este tamaño.
const ESCALA_SPRITE: float = 9.0
## Esquina de arriba a la izquierda del sprite (deja la cara en (0, -20)).
const RECORTE_DESTINO := Vector2(-180, -209)

## 1 = velo puesto, 0 = velo levantado.
var velo: float = 1.0
## 0..1: ojos rojos y temblor.
var furia: float = 0.0
## Tamaño (1 = normal; el susto lo agranda).
var acercamiento: float = 1.0

var _lienzo: Control
var _fondo: ColorRect
var _tiempo: float = 0.0


## Devuelve el retrato de la escena actual (lo crea si no existe).
static func en(arbol: SceneTree) -> RetratoDama:
	var escena := arbol.current_scene
	var existente := escena.get_node_or_null("RetratoDama") as RetratoDama
	if existente:
		return existente
	var nuevo := RetratoDama.new()
	nuevo.name = "RetratoDama"
	escena.add_child(nuevo)
	return nuevo


func _init() -> void:
	layer = 30
	visible = false
	_fondo = ColorRect.new()
	_fondo.color = Color(0.0, 0.0, 0.02, 0.92)
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fondo)
	_lienzo = Control.new()
	_lienzo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lienzo.draw.connect(_dibujar)
	add_child(_lienzo)


func _process(delta: float) -> void:
	if visible:
		_tiempo += delta
		_lienzo.queue_redraw()


func mostrar(duracion: float = 0.8) -> void:
	velo = 1.0
	furia = 0.0
	acercamiento = 1.0
	visible = true
	_lienzo.modulate.a = 0.0
	_fondo.modulate.a = 0.0
	var tween := create_tween().set_parallel()
	tween.tween_property(_lienzo, "modulate:a", 1.0, maxf(duracion, 0.01))
	tween.tween_property(_fondo, "modulate:a", 1.0, maxf(duracion, 0.01))
	await tween.finished


func ocultar(duracion: float = 0.4) -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(_lienzo, "modulate:a", 0.0, maxf(duracion, 0.01))
	tween.tween_property(_fondo, "modulate:a", 0.0, maxf(duracion, 0.01))
	await tween.finished
	visible = false


func levantar_velo(duracion: float = 5.0) -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "velo", 0.0, maxf(duracion, 0.01))
	await tween.finished


func mostrar_furia(duracion: float = 1.2) -> void:
	furia = 1.0
	var tween := create_tween()
	tween.tween_property(self, "acercamiento", 1.25, 0.12)
	await get_tree().create_timer(duracion).timeout


## Susto: su rostro salta a la pantalla con los ojos rojos y desaparece.
func susto(duracion: float = 1.0) -> void:
	velo = 0.0
	furia = 1.0
	acercamiento = 1.35
	visible = true
	_lienzo.modulate.a = 1.0
	_fondo.modulate.a = 1.0
	Audio.sfx("golpe_susto", 0.0)
	GameState.latido.emit(1.0)
	await get_tree().create_timer(duracion).timeout
	visible = false


func _dibujar() -> void:
	var tamano := _lienzo.size
	var temblor := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 3.0 * furia
	var escala := tamano.y / 360.0 * acercamiento
	var centro := Vector2(tamano.x * 0.5, tamano.y * 0.55) + temblor
	_lienzo.draw_set_transform(centro, 0.0, Vector2(escala, escala))
	var respira := sin(_tiempo * 1.4) * 2.0

	# Halo violeta: el aroma dulce de la leyenda.
	for i in 6:
		_lienzo.draw_circle(Vector2(0, -30), 200.0 - i * 22.0, Color(COLOR_VIOLETA, 0.05))

	# La mujer: cabeza y hombros del sprite, agrandados. Al subir el velo la
	# capucha se va desvaneciendo (igual que en el mapa, ver SpriteLpc).
	var sin_capucha := SpriteLpc.textura("dama_sin_capucha")
	var con_capucha := SpriteLpc.textura("dama_capucha")
	if sin_capucha != null and con_capucha != null:
		var fila: int = SpriteLpc.FILAS["abajo"]
		var origen := Vector2(RECORTE.position.x, fila * SpriteLpc.CUADRO + RECORTE.position.y)
		var fuente := Rect2(origen, RECORTE.size)
		var destino := Rect2(RECORTE_DESTINO + Vector2(0, respira), RECORTE.size * ESCALA_SPRITE)
		_lienzo.draw_texture_rect_region(sin_capucha, destino, fuente)
		var a_capucha := SpriteLpc.alpha_capucha(velo)
		if a_capucha > 0.0:
			_lienzo.draw_texture_rect_region(con_capucha, destino, fuente, Color(1, 1, 1, a_capucha))
		_dibujar_ojos_rojos()

	# El velo cubre desde arriba hasta una altura que baja con "velo".
	var arriba := -125.0
	var abajo := lerpf(-125.0, 90.0, velo)
	if abajo > arriba + 1.0:
		var forma := PackedVector2Array([
			Vector2(-72, arriba), Vector2(72, arriba), Vector2(76, abajo), Vector2(-76, abajo)])
		_lienzo.draw_colored_polygon(forma, Color(0.03, 0.02, 0.05, 0.97))
		# Encaje: puntitos y el borde ondulado.
		var y := arriba + 8.0
		while y < abajo - 4.0:
			var x := -64.0 + fmod(y, 16.0)
			while x < 64.0:
				_lienzo.draw_rect(Rect2(x, y, 2, 2), Color(COLOR_VIOLETA, 0.35))
				x += 16.0
			y += 12.0
		var borde := PackedVector2Array()
		for i in 17:
			var x := lerpf(-76.0, 76.0, i / 16.0)
			borde.append(Vector2(x, abajo + sin(i * 1.3 + _tiempo * 2.0) * 3.0))
		_lienzo.draw_polyline(borde, COLOR_VIOLETA, 2.0)
	_lienzo.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Ojos rojos brillantes cuando se ve el rostro y hay furia.
func _dibujar_ojos_rojos() -> void:
	if furia <= 0.0 or velo >= 0.5:
		return
	for x in [-34.0, 36.0]:
		_lienzo.draw_circle(Vector2(x, -20), 11.0, Color(0.9, 0.08, 0.05, 0.35 * furia))
		_lienzo.draw_circle(Vector2(x, -20), 6.0, Color(0.95, 0.12, 0.06, furia))
