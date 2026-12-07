class_name Figura
extends RefCounted
## Dibuja personajes pequeños vistos desde arriba (estilo RPG de 16 bits).
##
## No usa imágenes: todo se dibuja con formas en _draw(), así el equipo
## puede cambiar colores y detalles desde el Inspector. Los pies quedan
## en el origen (0, 0) y la figura mide unos 36 px de alto.
##
## Estilo "sprite retro": contorno oscuro alrededor de toda la silueta,
## luces y sombras en ropa, pelo y piel, cabeza grande, mejillas, y una
## caminata con rebote de cuerpo, brazos y piernas.
##
## "apariencia" es un diccionario con cualquiera de estas claves:
##   ropa, piel, pelo, pantalon, sombrero_color (Color)
##   sombrero, bigote, barba, pelo_largo, falda, delantal, camison,
##   agachado (bool)
##   respira (float, p. ej. 0.015: estira el cuerpo al respirar),
##   parpadeo (bool: ojos cerrados), boca (float 0 a 1: boca abierta al hablar)

const PIEL := Color("c99a76")
const ROPA := Color("5c4033")
const PELO := Color("1e1612")
const PANTALON := Color("2e2a28")
const CONTORNO := Color(0.07, 0.05, 0.05)
const ZAPATO := Color(0.16, 0.1, 0.07)


## Dibuja la figura en "lienzo" mirando hacia "direccion"
## ("abajo", "arriba", "izquierda" o "derecha"). "fase" anima los pasos.
static func dibujar(lienzo: CanvasItem, direccion: String, apariencia: Dictionary, fase: float = 0.0) -> void:
	var ropa: Color = apariencia.get("ropa", ROPA)
	var piel: Color = apariencia.get("piel", PIEL)
	var pelo: Color = apariencia.get("pelo", PELO)
	var pantalon: Color = apariencia.get("pantalon", PANTALON)
	var ropa_osc := ropa.darkened(0.3)
	var ropa_luz := ropa.lightened(0.2)
	var piel_osc := piel.darkened(0.16)
	var camison: bool = apariencia.get("camison", false)
	var falda: bool = apariencia.get("falda", false)
	var vestido := camison or falda
	var lateral := direccion == "izquierda" or direccion == "derecha"
	var de_frente := direccion == "abajo"
	var de_espaldas := direccion == "arriba"
	var s := -1.0 if direccion == "izquierda" else 1.0  # hacia dónde mira de lado

	# Sombra en el piso.
	lienzo.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.35))
	lienzo.draw_circle(Vector2.ZERO, 8.5, Color(0, 0, 0, 0.4))
	var escala_y := 0.78 if apariencia.get("agachado", false) else 1.0
	# Respirar: estira el cuerpo desde los pies (la sombra no se mueve).
	escala_y *= 1.0 + float(apariencia.get("respira", 0.0))
	lienzo.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, escala_y))

	var ops: Array = []
	var paso := sin(fase)
	# Al caminar el cuerpo rebota un píxel en cada paso.
	var u := -roundf(absf(paso) * 1.0)

	# ---- Piernas ----
	if camison:
		_r(ops, Rect2(-6, -15, 12, 14), Color("e8e2d0"))
		_r(ops, Rect2(3, -15, 3, 14), Color("cfc8b3"), false)
		_r(ops, Rect2(-6, -3, 12, 2), Color("d6cfba"), false)
		_r(ops, Rect2(-3, -1, 2.5, 1.5), piel)
		_r(ops, Rect2(0.5, -1, 2.5, 1.5), piel)
	elif falda:
		_p(ops, PackedVector2Array([Vector2(-6, -16 + u), Vector2(6, -16 + u), Vector2(10, -1), Vector2(-10, -1)]), ropa)
		_p(ops, PackedVector2Array([Vector2(2, -16 + u), Vector2(6, -16 + u), Vector2(10, -1), Vector2(4, -1)]), ropa_osc, false)
		_r(ops, Rect2(-1, -14, 1, 12), ropa_osc, false)
		_r(ops, Rect2(-10, -2.5, 20, 1.5), ropa_luz, false)
		_r(ops, Rect2(-3.5, -1.5, 3, 2), ZAPATO)
		_r(ops, Rect2(0.5, -1.5, 3, 2), ZAPATO)
	else:
		var sube_i := maxf(paso, 0.0) * 2.0
		var sube_d := maxf(-paso, 0.0) * 2.0
		var xi := -5.0
		var xd := 1.0
		if lateral:
			xi = -2.0 - paso * 2.5
			xd = -2.0 + paso * 2.5
		_r(ops, Rect2(xi, -10, 4, 8 - sube_i), pantalon)
		_r(ops, Rect2(xd, -10, 4, 8 - sube_d), pantalon)
		_r(ops, Rect2(xi + 2.5, -10, 1.5, 8 - sube_i), pantalon.darkened(0.25), false)
		_r(ops, Rect2(xd + 2.5, -10, 1.5, 8 - sube_d), pantalon.darkened(0.25), false)
		_r(ops, Rect2(xi - 0.5, -2.5 - sube_i, 5, 3), ZAPATO)
		_r(ops, Rect2(xd - 0.5, -2.5 - sube_d, 5, 3), ZAPATO)
		_r(ops, Rect2(xi - 0.5, -2.5 - sube_i, 5, 1), ZAPATO.lightened(0.3), false)
		_r(ops, Rect2(xd - 0.5, -2.5 - sube_d, 5, 1), ZAPATO.lightened(0.3), false)

	# ---- Torso ----
	if not camison:
		_r(ops, Rect2(-6, -21 + u, 12, 12), ropa)
		var x_sombra := 3.0 if (not lateral or s < 0.0) else -6.0
		_r(ops, Rect2(x_sombra, -21 + u, 3, 12), ropa_osc, false)
		_r(ops, Rect2(-6, -21 + u, 12, 1.5), ropa_luz, false)
		if not vestido:
			_r(ops, Rect2(-6, -10 + u, 12, 1.6), Color(0.14, 0.09, 0.06), false)
			_r(ops, Rect2(-1, -10 + u, 2, 1.6), Color(0.78, 0.66, 0.3), false)  # hebilla
		if de_frente:
			_r(ops, Rect2(-0.5, -19 + u, 1, 9), ropa_osc, false)
			_r(ops, Rect2(1.2, -16.5 + u, 1.2, 1.2), Color(0.88, 0.82, 0.6), false)
			_r(ops, Rect2(1.2, -13.0 + u, 1.2, 1.2), Color(0.88, 0.82, 0.6), false)
	else:
		_r(ops, Rect2(-6, -21 + u, 12, 7), Color("e8e2d0"))
		_r(ops, Rect2(-6, -21 + u, 12, 1.5), Color("fffbe9"), false)
	if apariencia.get("delantal", false) and de_frente:
		_p(ops, PackedVector2Array([Vector2(-3.5, -19 + u), Vector2(3.5, -19 + u), Vector2(5.5, -3), Vector2(-5.5, -3)]), Color("e2dccb"))
		_r(ops, Rect2(2, -17 + u, 3, 14), Color("c9c2ae"), false)
		_r(ops, Rect2(-3.5, -19 + u, 7, 1), Color("f3efe0"), false)

	# ---- Cuello ----
	if not de_espaldas:
		_r(ops, Rect2(-2, -22 + u, 4, 2.5), piel_osc, false)
	if de_frente and not vestido:
		_p(ops, PackedVector2Array([Vector2(-3, -21 + u), Vector2(3, -21 + u), Vector2(0, -17.5 + u)]), piel_osc, false)

	var largo: bool = apariencia.get("pelo_largo", false)

	# ---- Brazos ----
	var swing := paso * 1.6
	if lateral:
		_r(ops, Rect2(-1.5 + paso * 2.0, -20 + u, 3.5, 9), ropa_osc)
		_r(ops, Rect2(-1.5 + paso * 2.0, -11.5 + u, 3.5, 2.5), piel)
	else:
		_r(ops, Rect2(-9, -20 + u + swing * 0.4, 3, 9), ropa_osc)
		_r(ops, Rect2(6, -20 + u - swing * 0.4, 3, 9), ropa_osc)
		_r(ops, Rect2(-9, -11.5 + u + swing * 0.4, 3, 2.5), piel)
		_r(ops, Rect2(6, -11.5 + u - swing * 0.4, 3, 2.5), piel)
		_r(ops, Rect2(-9, -20 + u + swing * 0.4, 3, 1.5), ropa, false)
		_r(ops, Rect2(6, -20 + u - swing * 0.4, 3, 1.5), ropa, false)
	if largo:
		if de_frente:
			_r(ops, Rect2(-7.5, -23 + u, 3, 11), pelo)
			_r(ops, Rect2(4.5, -23 + u, 3, 11), pelo)
		elif de_espaldas:
			_r(ops, Rect2(-6, -23 + u, 12, 12), pelo)
			_r(ops, Rect2(-6, -23 + u, 12, 1.5), pelo.lightened(0.2), false)
		else:
			_r(ops, Rect2(-7.5 if s > 0.0 else 3.5, -23 + u, 4, 11), pelo)

	# ---- Cabeza ----
	var cabeza := Vector2(0, -27 + u)
	var barba: bool = apariencia.get("barba", false)
	if barba and not de_espaldas:
		var pts := PackedVector2Array([Vector2(-5, 2), Vector2(5, 2), Vector2(4.5, 6.5), Vector2(0, 9), Vector2(-4.5, 6.5)])
		if lateral:
			pts = PackedVector2Array([Vector2(-2 * s, 2), Vector2(5.8 * s, 2), Vector2(4.8 * s, 6.5), Vector2(0, 8.5), Vector2(-3 * s, 6)])
		_c(ops, cabeza, 6.0, piel)
		_p(ops, _mover(pts, cabeza), pelo)
	else:
		_c(ops, cabeza, 6.0, piel)
	# Sombra de la cara (lado derecho) para dar volumen.
	if de_frente:
		_r(ops, Rect2(cabeza + Vector2(4, -2), Vector2(2, 6)), piel_osc, false)
	if de_espaldas:
		_c(ops, cabeza, 6.0, pelo)
		_r(ops, Rect2(cabeza + Vector2(-3, -6), Vector2(5, 1.2)), pelo.lightened(0.25), false)
	elif lateral:
		var pelo_lado := PackedVector2Array([
			Vector2(5.5, -3.5), Vector2(3, -6.5), Vector2(-1, -7.8), Vector2(-5, -6), Vector2(-6.5, -1),
			Vector2(-6, 3.5), Vector2(-3.5, 3.5), Vector2(-3, 0.5), Vector2(0, -1.5), Vector2(3.5, -2.2)])
		for i in pelo_lado.size():
			pelo_lado[i] = Vector2(pelo_lado[i].x * s, pelo_lado[i].y) + cabeza
		_p(ops, pelo_lado, pelo, false)
		_r(ops, Rect2(cabeza + Vector2(-1 * s - 2.0, -7), Vector2(4, 1.2)), pelo.lightened(0.25), false)
		_c(ops, cabeza + Vector2(-1.5 * s, 1.2), 1.1, piel_osc, false)  # oreja
	else:
		var flequillo := PackedVector2Array([
			Vector2(-6, 1), Vector2(-6.5, -3), Vector2(-4, -6.5), Vector2(0, -7.6), Vector2(4, -6.5),
			Vector2(6.5, -3), Vector2(6, 1), Vector2(4.5, -1.5), Vector2(1, -3.4), Vector2(-2.5, -2.6), Vector2(-4.5, -1)])
		_p(ops, _mover(flequillo, cabeza), pelo, false)
		_r(ops, Rect2(cabeza + Vector2(-3, -6.8), Vector2(4.5, 1.2)), pelo.lightened(0.25), false)
	_pintar(lienzo, ops)

	# ---- Cara (sin contorno: detalles) ----
	var detalles: Array = []
	if not de_espaldas:
		var cerrados: bool = apariencia.get("parpadeo", false)
		var alto_ojo := 0.7 if cerrados else 2.4
		var arriba_ojo := 0.6 if cerrados else -1.0
		var rubor := piel.lerp(Color(0.85, 0.35, 0.3), 0.4)
		var boca_abierta: bool = float(apariencia.get("boca", 0.0)) > 0.3
		if lateral:
			_r(detalles, Rect2(cabeza + Vector2(3.0 * s - 0.75, arriba_ojo), Vector2(1.5, alto_ojo)), Color("120c0a"), false)
			_r(detalles, Rect2(cabeza + Vector2((5.6 if s > 0.0 else -6.8), 0.8), Vector2(1.2, 1.6)), piel_osc, false)
			_r(detalles, Rect2(cabeza + Vector2(1.5 * s - 0.75, 2.2), Vector2(1.5, 1.2)), rubor, false)
			var bx := 3.6 if s > 0.0 else -5.2
			if boca_abierta:
				_r(detalles, Rect2(cabeza + Vector2(bx, 3.6), Vector2(1.6, 1.8)), Color(0.35, 0.07, 0.07), false)
			elif not barba:
				_r(detalles, Rect2(cabeza + Vector2(bx, 4.0), Vector2(1.6, 0.8)), piel_osc.darkened(0.3), false)
			if apariencia.get("bigote", false):
				_r(detalles, Rect2(cabeza + Vector2((3.2 if s > 0.0 else -6.4), 2.6), Vector2(3.2, 1.3)), pelo, false)
		else:
			_r(detalles, Rect2(cabeza + Vector2(-3.2, arriba_ojo), Vector2(1.6, alto_ojo)), Color("120c0a"), false)
			_r(detalles, Rect2(cabeza + Vector2(1.6, arriba_ojo), Vector2(1.6, alto_ojo)), Color("120c0a"), false)
			if not cerrados:
				_r(detalles, Rect2(cabeza + Vector2(-3.2, arriba_ojo), Vector2(0.8, 0.8)), Color(1, 1, 1, 0.8), false)
				_r(detalles, Rect2(cabeza + Vector2(1.6, arriba_ojo), Vector2(0.8, 0.8)), Color(1, 1, 1, 0.8), false)
			_r(detalles, Rect2(cabeza + Vector2(-5, 1.8), Vector2(2, 1.3)), rubor, false)
			_r(detalles, Rect2(cabeza + Vector2(3, 1.8), Vector2(2, 1.3)), rubor, false)
			_r(detalles, Rect2(cabeza + Vector2(-0.5, 1.2), Vector2(1, 1.2)), piel_osc, false)
			if boca_abierta:
				_r(detalles, Rect2(cabeza + Vector2(-1.3, 3.6), Vector2(2.6, 2.0)), Color(0.35, 0.07, 0.07), false)
			elif not barba:
				_r(detalles, Rect2(cabeza + Vector2(-1.2, 4.0), Vector2(2.4, 0.8)), piel_osc.darkened(0.3), false)
			if apariencia.get("bigote", false):
				_r(detalles, Rect2(cabeza + Vector2(-3.4, 2.5), Vector2(6.8, 1.5)), pelo, false)
	# ---- Sombrero de paja / gorra ----
	if apariencia.get("sombrero", false):
		var sc: Color = apariencia.get("sombrero_color", Color("d8c48c"))
		var sh: Array = []
		_r(sh, Rect2(cabeza + Vector2(-9.5, -5), Vector2(19, 3.2)), sc)
		_r(sh, Rect2(cabeza + Vector2(-9.5, -2.8), Vector2(19, 1)), sc.darkened(0.3), false)
		_r(sh, Rect2(cabeza + Vector2(-5.5, -11), Vector2(11, 7)), sc)
		_r(sh, Rect2(cabeza + Vector2(-4, -12.5), Vector2(8, 2)), sc)
		_r(sh, Rect2(cabeza + Vector2(-5.5, -7.2), Vector2(11, 1.8)), Color(0.2, 0.13, 0.1), false)
		_r(sh, Rect2(cabeza + Vector2(2, -11), Vector2(3.5, 6)), sc.darkened(0.18), false)
		_r(sh, Rect2(cabeza + Vector2(-9.5, -5), Vector2(19, 1)), sc.lightened(0.3), false)
		_pintar(lienzo, sh)
		_pintar(lienzo, detalles)
	else:
		_pintar(lienzo, detalles)
	lienzo.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Pinta las formas en dos pasadas: primero el contorno oscuro de toda la
## silueta (1 px alrededor) y luego los rellenos.
static func _pintar(lienzo: CanvasItem, ops: Array) -> void:
	for op: Array in ops:
		if not op[3]:
			continue
		match op[0]:
			0:
				lienzo.draw_rect((op[1] as Rect2).grow(1.0), CONTORNO)
			1:
				lienzo.draw_circle(op[1], float(op[4]) + 1.0, CONTORNO)
			2:
				var puntos: PackedVector2Array = op[1]
				var cerrado := puntos.duplicate()
				cerrado.append(puntos[0])
				lienzo.draw_polyline(cerrado, CONTORNO, 2.0)
	for op: Array in ops:
		match op[0]:
			0:
				lienzo.draw_rect(op[1], op[2])
			1:
				lienzo.draw_circle(op[1], op[4], op[2])
			2:
				lienzo.draw_colored_polygon(op[1], op[2])


static func _r(ops: Array, rect: Rect2, color: Color, borde: bool = true) -> void:
	ops.append([0, rect, color, borde])


static func _c(ops: Array, centro: Vector2, radio: float, color: Color, borde: bool = true) -> void:
	ops.append([1, centro, color, borde, radio])


static func _p(ops: Array, puntos: PackedVector2Array, color: Color, borde: bool = true) -> void:
	ops.append([2, puntos, color, borde])


static func _mover(puntos: PackedVector2Array, desplazamiento: Vector2) -> PackedVector2Array:
	var resultado := PackedVector2Array()
	for punto in puntos:
		resultado.append(punto + desplazamiento)
	return resultado


## Convierte un vector en el nombre de la dirección más cercana.
static func nombre_direccion(direccion: Vector2) -> String:
	if absf(direccion.x) > absf(direccion.y):
		return "derecha" if direccion.x > 0.0 else "izquierda"
	return "abajo" if direccion.y >= 0.0 else "arriba"


static var _textura_luz: GradientTexture2D = null


## Textura radial compartida para todas las luces (blanco al centro,
## transparente en el borde).
static func textura_luz() -> GradientTexture2D:
	if _textura_luz:
		return _textura_luz
	var gradiente := Gradient.new()
	gradiente.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var textura := GradientTexture2D.new()
	textura.gradient = gradiente
	textura.width = 128
	textura.height = 128
	textura.fill = GradientTexture2D.FILL_RADIAL
	textura.fill_from = Vector2(0.5, 0.5)
	textura.fill_to = Vector2(0.5, 0.0)
	_textura_luz = textura
	return textura
