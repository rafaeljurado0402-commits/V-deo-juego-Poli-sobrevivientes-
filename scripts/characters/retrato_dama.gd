class_name RetratoDama
extends CanvasLayer
## Primer plano de la Dama Tapada, estilo novela visual.
##
## Se usa en las cinemáticas: aparece de cuerpo entero hasta los
## hombros, con el velo puesto; el velo sube despacio y deja ver la
## calavera. También sirve para el susto cuando atrapa a Aurelio.
## Todo se dibuja con código (no usa imágenes).
##
## Uso:  var retrato := RetratoDama.en(get_tree())
##       await retrato.mostrar()
##       await retrato.levantar_velo(5.0)

const COLOR_HUESO := Color("ddd5c0")
const COLOR_VIOLETA := Color("5b3a7a")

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


## Susto: la calavera salta a la pantalla y desaparece.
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

	# Hombros y vestido negro.
	_lienzo.draw_colored_polygon(PackedVector2Array([
		Vector2(-170, 200), Vector2(-120, 95 + respira), Vector2(-40, 70), Vector2(40, 70),
		Vector2(120, 95 + respira), Vector2(170, 200)]), Color.BLACK)
	_lienzo.draw_polyline(PackedVector2Array([
		Vector2(-170, 200), Vector2(-120, 95 + respira), Vector2(-40, 70), Vector2(40, 70),
		Vector2(120, 95 + respira), Vector2(170, 200)]), COLOR_VIOLETA, 2.0)

	# Tocado alto (mantilla) detrás de la cabeza.
	_lienzo.draw_colored_polygon(PackedVector2Array([
		Vector2(-80, 40), Vector2(-75, -90), Vector2(-40, -150), Vector2(0, -170),
		Vector2(40, -150), Vector2(75, -90), Vector2(80, 40)]), Color(0.02, 0.01, 0.03))

	# Cuello y rostro: siempre la calavera debajo del velo.
	_lienzo.draw_rect(Rect2(-20, 30, 40, 45), COLOR_HUESO.darkened(0.35))
	_dibujar_calavera()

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


func _dibujar_calavera() -> void:
	var hueso := COLOR_HUESO
	var sombra := hueso.darkened(0.45)
	# Cráneo y mandíbula.
	_elipse(Vector2(0, -20), Vector2(62, 78), hueso)
	_elipse(Vector2(0, 48), Vector2(38, 24), hueso)
	_elipse(Vector2(-44, 8), Vector2(10, 22), sombra)
	_elipse(Vector2(44, 8), Vector2(10, 22), sombra)
	# Cuencas de los ojos.
	var ojo := Color.BLACK
	_elipse(Vector2(-25, -8), Vector2(17, 20), ojo)
	_elipse(Vector2(25, -8), Vector2(17, 20), ojo)
	if furia > 0.0:
		_lienzo.draw_circle(Vector2(-25, -6), 5.0, Color(0.9, 0.08, 0.05, furia))
		_lienzo.draw_circle(Vector2(25, -6), 5.0, Color(0.9, 0.08, 0.05, furia))
	else:
		_lienzo.draw_circle(Vector2(-25, -6), 2.0, Color(0.85, 0.8, 0.95, 0.6))
		_lienzo.draw_circle(Vector2(25, -6), 2.0, Color(0.85, 0.8, 0.95, 0.6))
	# Nariz.
	_lienzo.draw_colored_polygon(PackedVector2Array([Vector2(0, 8), Vector2(-8, 26), Vector2(8, 26)]), ojo)
	# Dientes.
	_lienzo.draw_rect(Rect2(-30, 36, 60, 18), Color(0.05, 0.03, 0.03))
	for i in 8:
		_lienzo.draw_rect(Rect2(-29 + i * 7.4, 37, 6, 7), hueso)
		_lienzo.draw_rect(Rect2(-29 + i * 7.4, 46, 6, 7), hueso.darkened(0.1))
	# Grietas.
	_lienzo.draw_polyline(PackedVector2Array([Vector2(10, -95), Vector2(16, -75), Vector2(9, -60), Vector2(18, -42)]), sombra, 2.0)


func _elipse(centro: Vector2, radios: Vector2, color: Color) -> void:
	var puntos := PackedVector2Array()
	for i in 24:
		var angulo := TAU * i / 24.0
		puntos.append(centro + Vector2(cos(angulo) * radios.x, sin(angulo) * radios.y))
	_lienzo.draw_colored_polygon(puntos, color)
