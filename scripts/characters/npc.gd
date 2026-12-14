@tool
class_name Npc
extends Interactuable
## Personaje con el que se puede conversar.
##
## Los textos están en data/dialogos.json. La primera vez se usa
## clave_dialogo; las siguientes, clave_repetir (si existe).
## La apariencia se cambia desde el Inspector (ver Figura).
##
## Está "vivo": respira, parpadea, mira a Aurelio cuando se acerca (con
## una pequeña reacción), vuelve a su posición cuando él se va, echa
## miradas a su alrededor, mueve la boca y emite una vocecita al hablar,
## y muestra un "!" mientras no se le haya hablado.

signal conversacion_terminada(opcion: int)

enum Objeto { NINGUNO, JARRA, GUITARRA, BASTON, PIPA, TRAPO, DOMINO }

## Nombre tal como sale en los diálogos (p. ej. "Ramón"). Se usa en el
## texto "Hablar con…" y para mover la boca solo cuando le toca hablar.
@export var nombre: String = ""
@export var clave_dialogo: String = ""
@export var clave_repetir: String = ""
## Si es true, voltea a mirar a Aurelio cuando está cerca.
@export var mirar_al_jugador: bool = true
@export var direccion_inicial: String = "abajo"
## Distancia (px) a la que nota a Aurelio y lo mira.
@export var distancia_mirada: float = 70.0
## Muestra un "!" sobre su cabeza hasta que se le hable por primera vez.
@export var mostrar_aviso: bool = true
## Tono de su vocecita al hablar (1.0 normal; menos = más grave). 0 la apaga.
@export var tono_voz: float = 1.0
## Si no está vacío, el personaje se dibuja con esa hoja de sprites de
## assets/personajes/ (p. ej. "cantinero") en vez de con código. Los colores
## de Apariencia solo valen para los personajes dibujados con código.
@export var sprite: String = "":
	set(valor):
		sprite = valor
		queue_redraw()
## Lo que lleva en la mano (se dibuja sobre el personaje).
@export var objeto: Objeto = Objeto.NINGUNO:
	set(valor):
		objeto = valor
		queue_redraw()

@export_group("Apariencia")
@export var color_ropa: Color = Color("5c4033"):
	set(valor):
		color_ropa = valor
		queue_redraw()
@export var color_piel: Color = Color("b58a6a"):
	set(valor):
		color_piel = valor
		queue_redraw()
@export var color_pelo: Color = Color("1e1612"):
	set(valor):
		color_pelo = valor
		queue_redraw()
@export var color_pantalon: Color = Color("2e2a28"):
	set(valor):
		color_pantalon = valor
		queue_redraw()
@export var con_sombrero: bool = false:
	set(valor):
		con_sombrero = valor
		queue_redraw()
@export var color_sombrero: Color = Color("2b2420"):
	set(valor):
		color_sombrero = valor
		queue_redraw()
@export var con_bigote: bool = false:
	set(valor):
		con_bigote = valor
		queue_redraw()
@export var con_barba: bool = false:
	set(valor):
		con_barba = valor
		queue_redraw()
@export var con_pelo_largo: bool = false:
	set(valor):
		con_pelo_largo = valor
		queue_redraw()
@export var con_falda: bool = false:
	set(valor):
		con_falda = valor
		queue_redraw()
@export var con_delantal: bool = false:
	set(valor):
		con_delantal = valor
		queue_redraw()

var ya_hablo: bool = false
## true mientras está en una conversación con Aurelio.
var conversando: bool = false

var _jugador: Node2D = null
var _direccion: String = "abajo"
var _tiempo: float = 0.0
## Tiempo que lleva Aurelio en una dirección distinta a la que mira (reacción).
var _reaccion: float = 0.0
var _sin_jugador: float = 0.0
var _hasta_mirada: float = 6.0
var _mirando: float = 0.0
var _hasta_parpadeo: float = 3.0
var _parpadeo: float = 0.0
var _boca: float = 0.0
var _hasta_voz: float = 0.0
var _aviso: float = 0.0


func _ready() -> void:
	_direccion = direccion_inicial
	if Engine.is_editor_hint():
		return
	texto_accion = "Hablar con %s" % nombre if not nombre.is_empty() else "Conversar"
	radio = 18.0
	tamano_solido = Vector2(12, 6)
	super()
	_jugador = get_tree().get_first_node_in_group("jugador") as Node2D
	# Cada personaje arranca en un punto distinto de sus ciclos para no
	# moverse todos a la vez.
	_tiempo = randf() * 5.0
	_hasta_mirada = randf_range(3.0, 9.0)
	_hasta_parpadeo = randf_range(1.0, 4.0)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_tiempo += delta
	_actualizar_mirada(delta)
	_actualizar_parpadeo(delta)
	_actualizar_boca(delta)
	_actualizar_aviso(delta)
	queue_redraw()


## Mira a Aurelio si está cerca (tras una pequeña reacción). Si no, vuelve
## a su posición y de vez en cuando echa un vistazo a su alrededor.
func _actualizar_mirada(delta: float) -> void:
	var cerca := _jugador != null and global_position.distance_to(_jugador.global_position) < distancia_mirada
	if (mirar_al_jugador and cerca) or conversando:
		_sin_jugador = 0.0
		_mirando = 0.0
		var hacia := Figura.nombre_direccion(_jugador.global_position - global_position)
		if hacia == _direccion:
			_reaccion = 0.0
		else:
			_reaccion += delta
			if _reaccion >= 0.2 or conversando:
				_direccion = hacia
				_reaccion = 0.0
		return
	_reaccion = 0.0
	_sin_jugador += delta
	if _sin_jugador < 0.8:
		return
	if _mirando > 0.0:
		_mirando -= delta
		if _mirando <= 0.0:
			_direccion = direccion_inicial
		return
	if _direccion != direccion_inicial:
		_direccion = direccion_inicial
	_hasta_mirada -= delta
	if _hasta_mirada <= 0.0:
		_hasta_mirada = randf_range(5.0, 11.0)
		_mirando = randf_range(1.0, 2.2)
		var opciones: Array[String] = []
		for lado: String in ["abajo", "izquierda", "derecha"]:
			if lado != direccion_inicial:
				opciones.append(lado)
		_direccion = opciones.pick_random()


func _actualizar_parpadeo(delta: float) -> void:
	_parpadeo = maxf(_parpadeo - delta, 0.0)
	_hasta_parpadeo -= delta
	if _hasta_parpadeo <= 0.0:
		_parpadeo = 0.12
		_hasta_parpadeo = randf_range(2.0, 5.5)


## La boca se mueve (y suena una vocecita) mientras se escribe una línea suya.
func _actualizar_boca(delta: float) -> void:
	var habla: bool = conversando and Dialogo.esta_escribiendo() and _es_mi_linea()
	if not habla:
		_boca = 0.0
		return
	_boca = 0.5 + 0.5 * sin(_tiempo * 16.0)
	_hasta_voz -= delta
	if _hasta_voz <= 0.0 and tono_voz > 0.0:
		_hasta_voz = randf_range(0.07, 0.12)
		Audio.sfx("toc", -30.0, tono_voz * randf_range(1.7, 2.3))


func _es_mi_linea() -> bool:
	var quien: String = Dialogo.quien_habla
	if nombre.is_empty():
		return not quien.is_empty() and quien != "Aurelio"
	return quien == nombre


## El "!" aparece suavemente al acercarse y se va tras hablarle.
func _actualizar_aviso(delta: float) -> void:
	var visible_aviso := mostrar_aviso and not ya_hablo and not conversando and _jugador != null \
			and global_position.distance_to(_jugador.global_position) < 170.0
	_aviso = move_toward(_aviso, 1.0 if visible_aviso else 0.0, delta * 3.0)


func interactuar(jugador: Jugador) -> void:
	if not habilitado or conversando:
		return
	conversando = true
	_direccion = Figura.nombre_direccion(jugador.global_position - global_position)
	jugador.mirar_hacia(global_position, 0.01)
	var clave := clave_repetir if ya_hablo and not clave_repetir.is_empty() else clave_dialogo
	ya_hablo = true
	var opcion: int = await Dialogo.iniciar(clave)
	conversando = false
	interactuado.emit(jugador)
	conversacion_terminada.emit(opcion)


func _draw() -> void:
	var respira := sin(_tiempo * 1.6) * 0.015
	if not sprite.is_empty():
		# Al hablar se mece un poquito (los sprites no mueven la boca).
		var meneo := Vector2(0.0, -absf(sin(_tiempo * 16.0)) * 0.7) if _boca > 0.0 else Vector2.ZERO
		SpriteLpc.dibujar(self, sprite, _direccion, 0.0, {"respira": respira, "desplazamiento": meneo})
		_dibujar_objeto()
		_dibujar_aviso()
		return
	Figura.dibujar(self, _direccion, {
		"ropa": color_ropa, "piel": color_piel, "pelo": color_pelo, "pantalon": color_pantalon,
		"sombrero": con_sombrero, "sombrero_color": color_sombrero, "bigote": con_bigote,
		"barba": con_barba, "pelo_largo": con_pelo_largo, "falda": con_falda, "delantal": con_delantal,
		"respira": respira, "parpadeo": _parpadeo > 0.0, "boca": _boca,
	})
	_dibujar_objeto()
	_dibujar_aviso()


## Lado hacia el que está la mano del personaje según adónde mira.
func _lado() -> float:
	return -1.0 if _direccion == "izquierda" else 1.0


func _dibujar_objeto() -> void:
	if objeto == Objeto.NINGUNO:
		return
	var lado := _lado()
	var de_espaldas := _direccion == "arriba"
	var respira := sin(_tiempo * 1.6) * 0.015
	var y := -respira * 20.0  # sube y baja junto con el pecho
	match objeto:
		Objeto.JARRA:
			if de_espaldas:
				return
			var x := 7.5 * lado
			draw_rect(Rect2(x - 2.5, y - 14.5, 5, 5.5), Color(0.55, 0.36, 0.14))
			draw_rect(Rect2(x - 2.5, y - 15.5, 5, 1.5), Color(0.95, 0.92, 0.8))  # espuma
			draw_rect(Rect2(x + 2.5 * lado - (0.0 if lado > 0.0 else 1.5), y - 13.5, 1.5, 3), Color(0.4, 0.26, 0.1))  # asa
		Objeto.GUITARRA:
			if de_espaldas:
				return
			# Rasguea de vez en cuando: el cuerpo se mece un poco.
			var rasgueo := sin(_tiempo * 7.0) * 0.7 if fmod(_tiempo, 6.0) < 2.0 and not conversando else 0.0
			var madera := Color(0.64, 0.38, 0.16)
			draw_circle(Vector2(3.0 * lado, y - 8.0 + rasgueo), 5.0, madera)
			draw_circle(Vector2(1.0 * lado, y - 13.5 + rasgueo), 3.4, madera)
			draw_circle(Vector2(3.0 * lado, y - 8.0 + rasgueo), 1.4, Color(0.1, 0.06, 0.04))
			draw_line(Vector2(2.0 * lado, y - 14.0), Vector2(11.0 * lado, y - 25.0), Color(0.28, 0.17, 0.09), 1.6)
			draw_rect(Rect2(11.0 * lado - 1.5, y - 27.0, 3, 3), Color(0.2, 0.12, 0.07))
		Objeto.BASTON:
			var x := 9.0 * lado
			draw_line(Vector2(x, y - 12.0), Vector2(x, 0.0), Color(0.36, 0.24, 0.13), 1.6)
			draw_circle(Vector2(x, y - 12.5), 1.8, Color(0.5, 0.35, 0.18))
		Objeto.PIPA:
			if de_espaldas:
				return
			var cabeza := Vector2(0, -27 + y)
			var boca := cabeza + Vector2(0, 3.6)
			if _direccion == "izquierda":
				boca.x = -6.0
			elif _direccion == "derecha":
				boca.x = 6.0
			else:
				boca.x = 3.0
			var cazo := boca + Vector2(3.0 * lado, 1.0)
			draw_line(boca, cazo, Color(0.25, 0.16, 0.1), 1.2)
			draw_rect(Rect2(cazo.x - 1.5, cazo.y - 2.5, 3, 3), Color(0.2, 0.12, 0.07))
			for i in 3:
				var t := fmod(_tiempo * 0.5 + i / 3.0, 1.0)
				var humo := cazo + Vector2(sin(t * 6.0 + i) * 2.0, -3.0 - t * 14.0)
				draw_circle(humo, 1.0 + t * 2.5, Color(0.75, 0.75, 0.78, (1.0 - t) * 0.3))
		Objeto.TRAPO:
			draw_rect(Rect2(-8.0, y - 21.0, 3.5, 9.0), Color(0.86, 0.84, 0.74))
			draw_rect(Rect2(-8.0, y - 13.0, 3.5, 1.0), Color(0.6, 0.58, 0.5))
		Objeto.DOMINO:
			if de_espaldas:
				return
			var x := 7.0 * lado
			draw_rect(Rect2(x - 2.0, y - 14.0, 4, 6.5), Color(0.92, 0.9, 0.82))
			draw_line(Vector2(x - 2.0, y - 10.8), Vector2(x + 2.0, y - 10.8), Color(0.2, 0.2, 0.2), 0.8)
			draw_rect(Rect2(x - 0.5, y - 13.0, 1, 1), Color(0.1, 0.1, 0.1))
			draw_rect(Rect2(x - 0.5, y - 9.5, 1, 1), Color(0.1, 0.1, 0.1))


## Signo de admiración que sube y baja sobre la cabeza.
func _dibujar_aviso() -> void:
	if _aviso <= 0.01:
		return
	var fuente := ThemeDB.fallback_font
	var altura := -46.0 if con_sombrero else -41.0
	var base := Vector2(-6.0, altura + sin(_tiempo * 4.0) * 1.5)
	draw_string_outline(fuente, base, "!", HORIZONTAL_ALIGNMENT_CENTER, 12.0, 14, 3, Color(0.1, 0.07, 0.03, _aviso))
	draw_string(fuente, base, "!", HORIZONTAL_ALIGNMENT_CENTER, 12.0, 14, Color(1.0, 0.85, 0.35, _aviso))
