extends Node
## Estado global de la partida (autoload "GameState").
##
## Guarda lo que debe sobrevivir entre escenas: cordura, la decisión del
## Cap. III, el inventario, los símbolos vistos y el capítulo actual.
## Las escenas y la interfaz se enteran de los cambios por señales.

signal cordura_cambiada(valor: float)
signal cordura_visible_cambiada(visible: bool)
signal mensaje_solicitado(texto: String)
## Subtítulo de una voz (susurros de la Dama). Lo muestra el HUD.
signal subtitulo_solicitado(texto: String)
signal objetivo_cambiado(texto: String)
signal inventario_cambiado
signal vidas_cambiadas(vidas: int)
signal vidas_visibles_cambiadas(visible: bool)
## Lo emite el medidor de cordura en cada latido (para la interfaz y la cámara).
signal latido(fuerza: float)

enum Decision { NINGUNA, ACEPTO, RECHAZO }

const CORDURA_MAXIMA: float = 100.0
## Vidas por capítulo. Se pierde una al fallar el trance, al ser
## alcanzado por la Dama o al equivocarse en el llamado de la puerta.
## Sin vidas, el capítulo vuelve a empezar.
const VIDAS_MAXIMAS: int = 3
const USOS_ROSARIO: int = 3
const USOS_AGUA: int = 2

## Orden correcto de los símbolos (pista del viejo de la cantina, Cap. II).
const ORDEN_SIMBOLOS := ["cruz", "ancla", "llave", "flor"]

## INTEGRACIÓN: la ventana de inicio ahora es el menú del proyecto PyWeekend.
const RUTA_TITULO: String = "res://scenes/menu/Menu.tscn"
const RUTA_CREDITOS: String = "res://scenes/ui/Creditos.tscn"

## Lista de capítulos en orden. Para agregar o reordenar capítulos,
## basta con editar esta lista.
const CAPITULOS := [
	{"ruta": "res://scenes/chapters/Cap1_Casa.tscn", "titulo": "Capítulo I", "subtitulo": "Una promesa antes de dormir", "hora": "Guayaquil, 1900 · 9:40 p. m."},
	{"ruta": "res://scenes/chapters/Cap2_Malecon.tscn", "titulo": "Capítulo II", "subtitulo": "Una noche en el malecón", "hora": "11:30 p. m."},
	{"ruta": "res://scenes/chapters/Cap3_Calle.tscn", "titulo": "Capítulo III", "subtitulo": "La mujer del velo", "hora": "2:00 a. m."},
	{"ruta": "res://scenes/chapters/Cap4_Bucle.tscn", "titulo": "Capítulo IV", "subtitulo": "Las calles que no terminan", "hora": "2:40 a. m."},
	{"ruta": "res://scenes/chapters/Cap5_Iglesia.tscn", "titulo": "Capítulo V", "subtitulo": "La iglesia de los faroles", "hora": "3:30 a. m."},
	{"ruta": "res://scenes/chapters/Cap6_Persecucion.tscn", "titulo": "Capítulo VI", "subtitulo": "La última persecución", "hora": "4:45 a. m."},
	{"ruta": "res://scenes/chapters/Cap7_Puerta.tscn", "titulo": "Capítulo VII", "subtitulo": "Tres golpes, una pausa y dos golpes", "hora": "5:20 a. m."},
	{"ruta": "res://scenes/chapters/Epilogo.tscn", "titulo": "Epílogo", "subtitulo": "¿Realmente terminó?", "hora": "5:50 a. m."},
]

## Marcador donde aparece Aurelio al entrar a un lugar (ver Escenario).
## Vacío significa "el punto de inicio del lugar".
var punto_llegada: String = ""
## Datos sueltos del capítulo actual que deben sobrevivir al pasar de un
## lugar a otro (p. ej. "hablo_con_ramon" al salir de la cantina).
## Se borran al empezar cada capítulo.
var banderas: Dictionary = {}

var decision: Decision = Decision.NINGUNA
var capitulo_actual: int = 0
## Mientras es true, el jugador no puede moverse ni interactuar
## (diálogos, cinemáticas, minijuegos).
var control_bloqueado: bool = false
var simbolos_vistos: Array[String] = []

var cordura: float = CORDURA_MAXIMA:
	set(valor):
		cordura = clampf(valor, 0.0, CORDURA_MAXIMA)
		cordura_cambiada.emit(cordura)

var vidas: int = VIDAS_MAXIMAS:
	set(valor):
		vidas = clampi(valor, 0, VIDAS_MAXIMAS)
		vidas_cambiadas.emit(vidas)

## Se muestran en la interfaz en los capítulos con peligro.
var vidas_visibles: bool = false:
	set(valor):
		vidas_visibles = valor
		vidas_visibles_cambiadas.emit(valor)

## Estado guardado al empezar cada capítulo (para reintentarlo).
var _al_inicio_capitulo: Dictionary = {}
var _reiniciando_capitulo: bool = false

var cordura_visible: bool = false:
	set(valor):
		cordura_visible = valor
		cordura_visible_cambiada.emit(valor)

var objetivo: String = "":
	set(valor):
		objetivo = valor
		objetivo_cambiado.emit(valor)

var rosario_usos: int = 0:
	set(valor):
		rosario_usos = maxi(valor, 0)
		inventario_cambiado.emit()

var agua_usos: int = 0:
	set(valor):
		agua_usos = maxi(valor, 0)
		inventario_cambiado.emit()

var tiene_cruz: bool = false:
	set(valor):
		tiene_cruz = valor
		inventario_cambiado.emit()

## Linterna de la cantina (Cap. II). Se prende y apaga con F.
var tiene_linterna: bool = false:
	set(valor):
		tiene_linterna = valor
		if not valor:
			linterna_encendida = false
		inventario_cambiado.emit()
var linterna_encendida: bool = false


## Pide a la interfaz que muestre un texto breve en pantalla.
func mostrar_mensaje(texto: String) -> void:
	mensaje_solicitado.emit(texto)


## Devuelve el estado a sus valores iniciales (nueva partida).
func reiniciar() -> void:
	decision = Decision.NINGUNA
	capitulo_actual = 0
	control_bloqueado = false
	simbolos_vistos.clear()
	cordura = CORDURA_MAXIMA
	cordura_visible = false
	objetivo = ""
	rosario_usos = 0
	agua_usos = 0
	tiene_cruz = false
	tiene_linterna = false
	vidas = VIDAS_MAXIMAS
	banderas.clear()
	punto_llegada = ""


## Prepara el inventario esperado al saltar directo a un capítulo
## desde el menú "Capítulos".
func preparar_para_capitulo(indice: int) -> void:
	reiniciar()
	if indice >= 2:
		tiene_linterna = true
	if indice >= 3:
		decision = Decision.RECHAZO
	if indice >= 5:
		rosario_usos = USOS_ROSARIO
		agua_usos = USOS_AGUA
		tiene_cruz = true


func registrar_simbolo(tipo: String) -> void:
	if tipo in simbolos_vistos:
		return
	simbolos_vistos.append(tipo)


## Quita una vida. Si no quedan, reinicia el capítulo y devuelve true.
func perder_vida() -> bool:
	if _reiniciando_capitulo:
		return true
	vidas -= 1
	Audio.sfx("golpe_susto", -8.0, 0.7)
	if vidas > 0:
		mostrar_mensaje("Te queda%s %d vida%s." % ["" if vidas == 1 else "n", vidas, "" if vidas == 1 else "s"])
		return false
	reiniciar_capitulo()
	return true


## Vuelve a empezar el capítulo actual con el estado que tenía al entrar.
func reiniciar_capitulo() -> void:
	if _reiniciando_capitulo:
		return
	_reiniciando_capitulo = true
	var indice := _indice_escena_actual()
	var datos: Dictionary = CAPITULOS[indice]
	if not _al_inicio_capitulo.is_empty():
		cordura = _al_inicio_capitulo["cordura"]
		rosario_usos = _al_inicio_capitulo["rosario"]
		agua_usos = _al_inicio_capitulo["agua"]
		tiene_cruz = _al_inicio_capitulo["cruz"]
		tiene_linterna = _al_inicio_capitulo.get("linterna", tiene_linterna)
	control_bloqueado = true
	banderas.clear()
	punto_llegada = ""
	await Transicion.cambiar_escena(datos["ruta"], "Perdiste el rumbo…", "La noche vuelve a empezar.", datos["titulo"])
	vidas = VIDAS_MAXIMAS
	_reiniciando_capitulo = false


func _indice_escena_actual() -> int:
	var escena := get_tree().current_scene
	if escena:
		for i in CAPITULOS.size():
			if CAPITULOS[i]["ruta"] == escena.scene_file_path:
				return i
	return capitulo_actual


func ir_a_capitulo(indice: int) -> void:
	capitulo_actual = indice
	vidas = VIDAS_MAXIMAS
	vidas_visibles = false
	banderas.clear()
	punto_llegada = ""
	_al_inicio_capitulo = {"cordura": maxf(cordura, 60.0), "rosario": rosario_usos, "agua": agua_usos, "cruz": tiene_cruz, "linterna": tiene_linterna}
	var datos: Dictionary = CAPITULOS[indice]
	Transicion.cambiar_escena(datos["ruta"], datos["titulo"], datos["subtitulo"], datos["hora"])


## Pasa a otro lugar del mismo capítulo (p. ej. del cuarto al patio)
## sin mostrar el título del capítulo. "punto" es el nombre del
## Marker2D donde aparece Aurelio en el lugar nuevo.
func cambiar_lugar(ruta: String, punto: String = "") -> void:
	punto_llegada = punto
	Transicion.cambiar_escena(ruta)


func siguiente_capitulo() -> void:
	# Si la escena se abrió directo desde el editor (F6), se deduce el
	# capítulo actual a partir de la ruta de la escena.
	capitulo_actual = _indice_escena_actual()
	if capitulo_actual + 1 < CAPITULOS.size():
		ir_a_capitulo(capitulo_actual + 1)
	else:
		Transicion.cambiar_escena(RUTA_CREDITOS)


func volver_al_titulo() -> void:
	reiniciar()
	Transicion.cambiar_escena(RUTA_TITULO)
