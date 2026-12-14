class_name SpriteLpc
extends RefCounted
## Dibuja los personajes hechos con el generador LPC (hojas de sprites).
##
## Las hojas están en assets/personajes/ y tienen 4 filas (arriba, izquierda,
## abajo, derecha) y 9 cuadros de 64 px cada una: el cuadro 0 es de pie
## y los cuadros 1 a 8 son el ciclo de caminar.
##
## Los pies quedan en el origen (0, 0), igual que en Figura, así que se
## puede cambiar un personaje por otro sin mover nada en los mapas.
##
## Para la Dama Tapada se usan dos hojas: "dama_capucha" (con capucha, velo
## puesto) y "dama_sin_capucha" (el rostro de la mujer). El velo se dibuja
## por código encima del rostro y sube despacio (ver dibujar_dama).

const CUADRO: int = 64
## Tamaño en el juego (los sprites miden ~48 px; así quedan como los de antes).
const ESCALA: float = 0.8
## Punto de los pies dentro del cuadro de 64 px.
const PIES := Vector2(32, 62)
const FILAS := {"arriba": 0, "izquierda": 1, "abajo": 2, "derecha": 3}
const CUADROS_CAMINATA: int = 8
## Cuánto vale "fase" (ver Jugador) para completar un ciclo de caminata.
const FASE_CICLO: float = 15.4

const COLOR_VELO := Color(0.03, 0.02, 0.05)
const COLOR_ENCAJE := Color("5b3a7a")

## Zona de la cara de la Dama en el cuadro, por dirección: [x0, x1].
const CARA_X := {"abajo": [25.0, 39.0], "izquierda": [23.5, 35.0], "derecha": [29.0, 40.5]}
const CARA_ARRIBA: float = 21.0
const CARA_ABAJO: float = 38.0
## Posición de los ojos (x del izquierdo y del derecho, y) para la furia.
const OJOS := {"abajo": [27.0, 34.8], "izquierda": [28.0, 28.0], "derecha": [34.0, 34.0]}
const OJOS_Y: float = 28.0


## Texturas ya cargadas. Hay que guardarlas aquí: si nadie las referencia,
## Godot las libera apenas termina el dibujo y los sprites salen en blanco.
static var _texturas: Dictionary = {}


static func textura(nombre: String) -> Texture2D:
	if not _texturas.has(nombre):
		_texturas[nombre] = load("res://assets/personajes/%s.png" % nombre) as Texture2D
	return _texturas[nombre]


## Cuadro de la hoja según la fase de caminata (0 = de pie).
static func cuadro_de_fase(fase: float) -> int:
	if fase <= 0.0:
		return 0
	return 1 + int(fmod(fase, FASE_CICLO) / FASE_CICLO * CUADROS_CAMINATA) % CUADROS_CAMINATA


## Dibuja un personaje en "lienzo" mirando hacia "direccion".
## opciones (todas opcionales):
##   agachado (bool), respira (float, p. ej. 0.015), alpha (float 0..1),
##   escala (float), desplazamiento (Vector2), sombra (bool, por defecto true)
static func dibujar(lienzo: CanvasItem, hoja: String, direccion: String, fase: float = 0.0, opciones: Dictionary = {}) -> void:
	var tex := textura(hoja)
	if tex == null:
		return
	var escala: float = opciones.get("escala", ESCALA)
	var desplazamiento: Vector2 = opciones.get("desplazamiento", Vector2.ZERO)
	if opciones.get("sombra", true):
		lienzo.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.35))
		lienzo.draw_circle(Vector2.ZERO, 8.5, Color(0, 0, 0, 0.4))
	var escala_y := escala * (0.82 if opciones.get("agachado", false) else 1.0)
	escala_y *= 1.0 + float(opciones.get("respira", 0.0))
	lienzo.draw_set_transform(desplazamiento, 0.0, Vector2(escala, escala_y))
	_cuadro(lienzo, tex, direccion, cuadro_de_fase(fase), float(opciones.get("alpha", 1.0)))
	lienzo.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _cuadro(lienzo: CanvasItem, tex: Texture2D, direccion: String, cuadro: int, alpha: float) -> void:
	var fila: int = FILAS.get(direccion, 2)
	lienzo.draw_texture_rect_region(tex, Rect2(-PIES.x, -PIES.y, CUADRO, CUADRO),
			Rect2(cuadro * CUADRO, fila * CUADRO, CUADRO, CUADRO), Color(1, 1, 1, alpha))


## Cuánto se ve la capucha según el velo (1 = velo puesto, 0 = levantado).
## Al subir el velo la capucha se va desvaneciendo y queda el rostro.
static func alpha_capucha(velo: float) -> float:
	return clampf((velo - 0.05) / 0.4, 0.0, 1.0)


## Dibuja la Dama Tapada. "velo": 1 = cara tapada, 0 = velo levantado.
## "furia" (0..1) pone los ojos rojos cuando se ve el rostro.
static func dibujar_dama(lienzo: CanvasItem, direccion: String, velo: float, furia: float,
		desplazamiento: Vector2, tiempo: float, escala: float = 0.9) -> void:
	var sin_capucha := textura("dama_sin_capucha")
	var con_capucha := textura("dama_capucha")
	if sin_capucha == null or con_capucha == null:
		return
	# Sombra en el piso (la Dama flota y no la toca).
	lienzo.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.35))
	lienzo.draw_circle(Vector2.ZERO, 9.0, Color(0, 0, 0, 0.45))
	lienzo.draw_set_transform(desplazamiento, 0.0, Vector2(escala, escala))
	_cuadro(lienzo, sin_capucha, direccion, 0, 1.0)
	var a_capucha := alpha_capucha(velo)
	if a_capucha > 0.0:
		_cuadro(lienzo, con_capucha, direccion, 0, a_capucha)
	if furia > 0.0 and velo < 0.5 and direccion != "arriba":
		var xs: Array = OJOS[direccion]
		for x: float in xs:
			lienzo.draw_rect(Rect2(x - PIES.x, OJOS_Y - PIES.y, 2.4, 2.0), Color(0.9, 0.08, 0.05, furia))
	_dibujar_velo(lienzo, direccion, velo, tiempo)
	lienzo.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Velo de encaje negro sobre el rostro. Al subir, el borde de abajo sube
## hasta la frente y el velo se desvanece.
static func _dibujar_velo(lienzo: CanvasItem, direccion: String, velo: float, tiempo: float) -> void:
	if direccion == "arriba" or velo <= 0.02:
		return
	var alpha := clampf(velo * 4.0, 0.0, 1.0)
	var rango: Array = CARA_X.get(direccion, CARA_X["abajo"])
	var x0: float = rango[0]
	var x1: float = rango[1]
	var abajo := lerpf(CARA_ARRIBA + 2.0, CARA_ABAJO, velo)
	var ox := -PIES.x
	var oy := -PIES.y
	var negro := Color(COLOR_VELO, 0.96 * alpha)
	var violeta := Color(COLOR_ENCAJE, alpha)
	var violeta_suave := Color(COLOR_ENCAJE, 0.45 * alpha)
	# Una columna de píxeles por vez: el borde de abajo queda ondulado.
	var x := floorf(x0)
	while x < x1:
		var onda := 0.6 * sin(x * 1.7 + tiempo * 2.2) * velo
		var y_fin := abajo + (1.0 if int(x) % 2 == 0 else 0.0) + onda
		lienzo.draw_rect(Rect2(x + ox, CARA_ARRIBA + oy, 1.0, y_fin - CARA_ARRIBA), negro)
		lienzo.draw_rect(Rect2(x + ox, y_fin - 1.0 + oy, 1.0, 1.0), violeta)
		x += 1.0
	# Puntos de encaje.
	var y := CARA_ARRIBA + 2.0
	while y < abajo - 1.0:
		var fila := int(y)
		var xp := floorf(x0) + (1.0 if fila % 2 == 0 else 3.0)
		while xp < x1:
			lienzo.draw_rect(Rect2(xp + ox, y + oy, 1.0, 1.0), violeta_suave)
			xp += 4.0
		y += 3.0
	# Cinta que sujeta el velo en la frente.
	lienzo.draw_rect(Rect2(floorf(x0) - 1.0 + ox, CARA_ARRIBA - 1.0 + oy, ceilf(x1) - floorf(x0) + 2.0, 1.6), Color(COLOR_VELO, alpha))
	lienzo.draw_rect(Rect2(floorf(x0) - 1.0 + ox, CARA_ARRIBA - 1.0 + oy, ceilf(x1) - floorf(x0) + 2.0, 0.6), violeta)
