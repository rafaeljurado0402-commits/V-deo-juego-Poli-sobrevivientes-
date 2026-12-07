# La Dama Tapada: Tres golpes antes del alba

RPG de terror en 2D (vista desde arriba) con escenas de novela visual, hecho en **Godot 4.7 (GDScript)** para el **PyWeekend 19 de ESPOL**.

**Leyenda adaptada:** La Dama Tapada (Guayaquil, Ecuador).

**Jugar en el navegador:(https://rafaeljurado0402-commits.github.io/V-deo-juego-Poli-sobrevivientes-/)

## Historia

Guayaquil, alrededor de 1900. Don Aurelio promete a sus hijos Rosa y Tomás que estará en casa cuando despierten, y sale a escondidas a la cantina de Ramón, en el malecón. De regreso, una mujer vestida de negro con el rostro cubierto le pide que la acompañe. Para volver a casa antes del alba tendrá que escapar de calles que se repiten y recordar el llamado secreto en la puerta: tres golpes, una pausa y dos golpes.

Duración aproximada: 12 a 15 minutos. Tiene una decisión (aceptar o rechazar a la Dama) que cambia la dificultad y el epílogo.

**Mezcla de RPG y novela visual:** se explora el mapa con Aurelio (visto desde arriba) y las conversaciones, decisiones y momentos clave se muestran con caja de diálogo y primeros planos de la Dama a pantalla completa.

**Cordura y vidas:** en la oscuridad la cordura baja; con poca cordura se oyen susurros y el corazón de Aurelio late cada vez más fuerte. Si llega a cero hay que superar el trance. Hay 3 vidas por capítulo: se pierde una al fallar el trance, al ser alcanzado por la Dama o al equivocarse en el llamado de la puerta. Sin vidas, el capítulo vuelve a empezar.

## Capítulos

| Cap. | Lugar | Qué pasa |
|---|---|---|
| I | Cuarto de los niños y patio | El cuento, la promesa y la práctica del llamado. Alguien mira por la ventana. |
| II | Malecón y cantina de Ramón | Símbolos en las fachadas, conversaciones, la pista del viejo y la linterna. |
| III | Calle desierta | Pasos que siguen a Aurelio, el encuentro y la decisión. Se levanta el velo. |
| IV | La plaza que se repite | Seguir los símbolos en orden; esconderse de la Dama (roperos, sombra). |
| V | La iglesia | Armar el rosario y llenar la pila de agua bendita. |
| VI | Callejones | Persecución hasta el almendro viejo. |
| VII | Frente a la casa | El llamado secreto mientras ella se acerca. |
| Epílogo | El cuarto, al amanecer | ¿Realmente terminó? |

## Controles

| Acción | Tecla |
|---|---|
| Caminar | `W` `A` `S` `D` o flechas |
| Interactuar / avanzar diálogo / golpear la puerta | `E` o `Espacio` |
| Elegir opción en diálogos | `W`/`S`, flechas o `1`–`4`, y luego `E` |
| Correr (solo en el Cap. VI; hace mucho ruido) | `Shift` |
| Agacharse (casi no hace ruido; en la sombra cuesta más verte) | `C` o `Ctrl` |
| Esconderse en un ropero / salir (Cap. IV) | `E` junto al ropero |
| Usar el rosario (aleja a la Dama) | `1` |
| Usar agua bendita (enciende un farol apagado cercano) | `2` |
| Prender / apagar la linterna (se toma en la cantina) | `F` |
| Pausa | `Esc` |

## Cómo abrir y editar el proyecto

1. Descarga Godot 4.3 o superior (estándar, no .NET). Probado con Godot 4.7.2.
2. Abre Godot, pulsa **Importar** y elige el archivo `project.godot` de esta carpeta.
3. Pulsa **F5** para jugar desde el título, o abre un capítulo de `scenes/chapters/` y pulsa **F6** para probar solo ese capítulo.

Dónde cambiar cada cosa:

| Quiero cambiar... | Archivo |
|---|---|
| Textos y diálogos | `data/dialogos.json` (cada clave es una conversación; `opciones` crea una decisión) |
| Orden y nombres de capítulos, orden de los símbolos, usos del rosario/agua | `scripts/autoload/game_state.gd` |
| Lógica de cada capítulo | `scripts/chapters/capN_*.gd` (todos heredan de `escenario.gd`) |
| Mapa de cada lugar (posición de objetos, personajes, colisiones) | `scenes/chapters/*.tscn` (se editan en el Inspector) |
| Fondos | `assets/fondos/*.png` (640×360 o más grandes). Si se cambia un fondo, hay que mover las colisiones del nodo `Colisiones` |
| Fondos generados por código (malecón, calle, plaza, iglesia, persecución) | `herramientas/generar_fondos.py` (Python + Pillow) |
| Velocidad de Aurelio, ruido, linterna | `scripts/characters/jugador.gd` |
| Velocidad, vista y oído de la Dama | `scripts/characters/dama.gd` |
| Primer plano de la Dama (velo y calavera) | `scripts/characters/retrato_dama.gd` |
| Aspecto de los personajes | `scripts/characters/figura.gd` y el Inspector de cada `Npc` |
| Sustos de la Dama (de frente, detrás, al fondo) | `scripts/props/sustos_dama.gd` |
| Ritmo del llamado en la puerta | `scripts/ui/minijuego_golpes.gd` |
| Minijuego del trance | `scripts/ui/minijuego_trance.gd` |
| Vidas, pérdida de cordura, susurros, latido | `scripts/autoload/game_state.gd`, `scripts/characters/medidor_cordura.gd` |
| Persecución (velocidad de la Dama, ventaja) | constantes al inicio de `scripts/chapters/cap6_persecucion.gd` |
| Sonidos | `assets/audio/sfx/` y `assets/audio/ambiente/` (se pueden reemplazar por `.ogg` con el mismo nombre) |
| Créditos | nodo `Texto` de `scenes/ui/Creditos.tscn` |

Los personajes, la Dama, los faroles, los símbolos y los objetos se dibujan con código (`_draw()`), sin imágenes: se pueden cambiar colores y detalles desde el Inspector.

## Prueba automática

`tests/PruebaRecorrido.tscn` juega el juego completo solo (diálogos, golpes, acertijos, persecución) y avisa si algún capítulo se traba:

```powershell
godot --headless --path . res://tests/PruebaRecorrido.tscn
godot --headless --path . res://tests/PruebaRecorrido.tscn -- acepta
godot --headless --path . res://tests/PruebaRecorrido.tscn -- desde=5
```

Debe terminar con `== RECORRIDO COMPLETO SIN ERRORES`. `acepta` prueba la otra rama de la decisión y `desde=N` empieza en el capítulo N. La carpeta `tests/` no se incluye en las exportaciones.

## Exportar

1. En Godot: **Editor > Gestionar plantillas de exportación > Descargar e instalar**.
2. **Proyecto > Exportar > Web > Exportar proyecto** guarda en `docs/index.html` (Thread Support ya está desactivado).
3. **Windows Desktop** guarda en `build/windows/LaDamaTapada.exe`; comprimirlo en `.zip` para el release `v1.0-pyweekend`.

## Integrantes

| Nombre | Usuario de GitHub |
| Natasha Ortiz | @NatashaOrt |
| Jonathan Pico | @picoloco-xd | 
| Cristhian Jurado | @Cris_poli |
| Doménica Dávila| @domedavila |

## Créditos y licencias

- Código: desarrollado por el equipo con guía y ayuda de inteligencia artificial (Claude, de Anthropic).
- Imágenes: la mayoría de las imágenes del juego (fondos) fueron generadas con inteligencia artificial a partir de descripciones del equipo y texturas propias.
- Personajes, la Dama, faroles, símbolos y objetos: dibujados con código (`_draw()`).
- Sonidos y música: generados por el equipo con código (síntesis), originales.
- Susurros y voz de la Dama: texto a voz de Windows (voz «Microsoft Sabina», español de México) procesado por el equipo para sonar susurrado.
- Motor: Godot Engine (licencia MIT).
- Fuente de la interfaz: la predeterminada de Godot (Open Sans, licencia SIL OFL).
- Leyenda: La Dama Tapada, tradición oral de Guayaquil, Ecuador.
- Hecho para el PyWeekend 19, ESPOL.

## Estructura del proyecto

```
data/         diálogos (dialogos.json)
scenes/       escenas (.tscn): ui, chapters, characters
scripts/      código GDScript: autoload/ (estado global, audio, diálogos, transiciones),
			  characters/ (Aurelio, la Dama, personajes), props/ (faroles, velas, símbolos…),
			  chapters/ (un script por lugar), ui/ (interfaz y minijuegos)
assets/       fondos (.png), audio (.wav), shaders de efectos de pantalla
herramientas/ generador de fondos (Python) y sus texturas; Godot no lo importa
tests/        prueba automática del recorrido completo
docs/         exportación web publicada por GitHub Pages (no editar a mano)
```

El documento de diseño está en [DISENO.md](DISENO.md).
