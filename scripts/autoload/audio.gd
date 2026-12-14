extends Node
## Reproductor de sonidos (autoload "Audio").
##
## Busca los sonidos por nombre en assets/audio. Si un archivo no existe,
## no falla: así el equipo puede reemplazar o agregar sonidos sin tocar
## el código. Se aceptan .ogg y .wav (se prefiere .ogg si existen ambos).

const CARPETA_SFX: String = "res://assets/audio/sfx/"
const CARPETA_AMBIENTE: String = "res://assets/audio/ambiente/"
const EXTENSIONES := ["ogg", "wav"]
const CANALES_SFX: int = 8

## Lo que dice cada voz de la Dama (se muestra como subtítulo).
const SUBTITULOS := {
	"susurro": "Ven… ven conmigo.",
	"susurro_aurelio": "Aurelio… Aurelio…",
	"susurro_acompaname": "Acompáñeme, caballero.",
	"susurro_caballero": "No tenga miedo, caballero.",
	"susurro_nollegaras": "No llegarás a casa.",
	"susurro_voy": "Ya voy por ti.",
	"susurro_detras": "Estoy detrás de ti.",
	"susurro_teveo": "Te estoy viendo.",
	"susurro_hijos": "Tus hijos están solos.",
	"susurro_vuelta": "Date la vuelta.",
	"susurro_corres": "¿Por qué corres?",
	"susurro_quedate": "Quédate conmigo.",
	"dama_mirame": "Ahora… mírame.",
	"dama_saludo": "Buenas noches, caballero.",
}
## Susurros con frase (para elegir uno al azar).
const SUSURROS_CON_FRASE := ["susurro", "susurro_aurelio", "susurro_acompaname", "susurro_caballero",
		"susurro_nollegaras", "susurro_voy", "susurro_detras", "susurro_teveo", "susurro_hijos",
		"susurro_vuelta", "susurro_corres", "susurro_quedate"]

var _canales: Array[AudioStreamPlayer] = []
var _siguiente_canal: int = 0
var _ambiente: AudioStreamPlayer
var _ambiente_actual: String = ""
var _tween_volumen: Tween = null
var _volumen_antes_silencio: float = 0.0
var _en_silencio: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in CANALES_SFX:
		var canal := AudioStreamPlayer.new()
		canal.bus = &"Efectos"  # INTEGRACIÓN: control de volumen del menú
		add_child(canal)
		_canales.append(canal)
	_ambiente = AudioStreamPlayer.new()
	_ambiente.bus = &"Música Juego"  # INTEGRACIÓN: control de volumen del menú
	add_child(_ambiente)


## Reproduce un efecto corto, por ejemplo Audio.sfx("toc").
func sfx(nombre: String, volumen_db: float = 0.0, tono: float = 1.0) -> void:
	var stream := _cargar(CARPETA_SFX, nombre)
	if stream == null:
		return
	var canal := _canales[_siguiente_canal]
	_siguiente_canal = (_siguiente_canal + 1) % CANALES_SFX
	canal.stream = stream
	canal.volume_db = volumen_db
	canal.pitch_scale = tono
	canal.play()
	subtitular(nombre)


## Si el sonido es una frase de la Dama, la muestra como subtítulo.
func subtitular(nombre: String) -> void:
	if SUBTITULOS.has(nombre):
		GameState.subtitulo_solicitado.emit(SUBTITULOS[nombre])


## Cambia el sonido de fondo en bucle. Un nombre vacío lo detiene.
func ambiente(nombre: String, volumen_db: float = -10.0) -> void:
	if _tween_volumen:
		_tween_volumen.kill()
	_en_silencio = false
	_ambiente.volume_db = volumen_db
	if nombre == _ambiente_actual and _ambiente.playing:
		return
	_ambiente_actual = nombre
	_ambiente.stop()
	if nombre.is_empty():
		return
	var stream := _cargar(CARPETA_AMBIENTE, nombre)
	if stream == null:
		return
	hacer_bucle(stream)
	_ambiente.stream = stream
	_ambiente.play()


## Sube o baja el volumen del sonido de fondo de forma gradual
## (p. ej. el río se oye más bajo dentro de la cantina).
func volumen_ambiente(volumen_db: float, duracion: float = 1.0) -> void:
	if _tween_volumen:
		_tween_volumen.kill()
	_tween_volumen = create_tween()
	_tween_volumen.tween_property(_ambiente, "volume_db", volumen_db, duracion)


## Baja el fondo hasta el silencio (antes de un susto: el silencio
## asusta más que el ruido). Se deshace con fin_silencio().
func silencio(duracion: float = 0.8) -> void:
	if not _en_silencio:
		_en_silencio = true
		_volumen_antes_silencio = _ambiente.volume_db
	volumen_ambiente(-60.0, duracion)


func fin_silencio(duracion: float = 1.5) -> void:
	if not _en_silencio:
		return
	_en_silencio = false
	volumen_ambiente(_volumen_antes_silencio, duracion)


## Marca un sonido para que se repita sin fin.
func hacer_bucle(stream: AudioStream) -> void:
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true


func _cargar(carpeta: String, nombre: String) -> AudioStream:
	for extension: String in EXTENSIONES:
		var ruta := "%s%s.%s" % [carpeta, nombre, extension]
		if ResourceLoader.exists(ruta):
			return load(ruta) as AudioStream
	return null
