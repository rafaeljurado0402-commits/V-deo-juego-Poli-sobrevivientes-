# La Dama Tapada: Tres golpes antes del alba
### Documento de diseño (GDD) · PyWeekend 19 · ESPOL · Versión 2D

> «Hay historias que se cuentan para dormir… y otras que nunca debieron despertar».

---

## Estado actual del proyecto (versión 2D, 3 dic 2026)

El juego se pasó de 3D en primera persona a **2D visto desde arriba con escenas de novela visual**. Se mantuvieron la historia, los 7 capítulos y el epílogo, los diálogos, los sonidos, la cordura, las vidas, los minijuegos (golpes y trance) y la decisión del Cap. III. Se puede jugar de principio a fin por las dos ramas; `tests/PruebaRecorrido.tscn` lo comprueba.

- **Vista:** RPG top-down (pixel art, 640×360). Aurelio, los personajes, la Dama, faroles, velas, símbolos y objetos se dibujan con código.
- **Novela visual:** caja de diálogo con opciones y primeros planos de la Dama a pantalla completa (`RetratoDama`): el velo sube despacio y aparece la calavera. También es el susto cuando la Dama atrapa a Aurelio.
- **Fondos:** cuarto, patio y cantina con imágenes generadas con IA a partir de descripciones del equipo *(pendiente: confirmar con la organización)*; malecón, calle, plaza, iglesia y persecución generados con código (`herramientas/generar_fondos.py`). Se pueden reemplazar por arte propio ajustando las colisiones.
- **Lugares por capítulo:** Cap. I cuarto → patio; Cap. II malecón ↔ cantina; Cap. VII vuelve al patio de la casa; el epílogo, al cuarto.
- **Sigilo y luz en 2D:** la Dama ve en línea recta (las casas la tapan), oye el ruido de los pasos; la luz de faroles y velas es "luz segura" para la cordura.
- **Pendiente del equipo:** nombres y usuarios de GitHub en `README.md` y `scenes/ui/Creditos.tscn`, enlace de GitHub Pages, exportación web y Windows, video de Instagram.

Las secciones 3.2, 3.4 y 3.8 de abajo describen el plan 3D original y quedan como referencia.

---

## 0. Reglas que mandan sobre todo el diseño

| Regla de las bases | Cómo la cumplimos |
|---|---|
| Godot 4.3+ estándar, solo GDScript (no .NET) | Godot 4.3/4.4 estándar. Cero C#. |
| RPG: explorar, interactuar, decidir, retos | Exploración top-down, diálogos con decisiones, inventario, medidor de **Cordura**, puzzles, persecución final. |
| 10–15 min de juego normal | Presupuesto de tiempo por capítulo (sección 4). Meta: **12–13 min**. |
| Leyenda reconocible y eje central | Dama Tapada en Guayaquil: aparece de noche a hombres que salen de la cantina, velo, aroma dulce que se vuelve hedor, revelación del rostro. |
| Recursos propios o Creative Commons, nada pagado | Arte y música propios (cuenta como criterio extra). Si se usa algo CC: anotar autor, licencia y enlace en `CREDITOS.md`. |
| Créditos al final: equipo, artistas, ESPOL, PyWeekend, leyenda | Escena `Creditos.tscn` obligatoria tras el epílogo. |
| Web en `/docs/index.html`, **Thread Support desactivado** | Preset Web configurado una vez y no se toca. |
| Ningún archivo > 100 MB | Pixel art PNG + audio `.ogg`. Meta total del repo **< 50 MB**. |
| Audio web solo tras primera interacción | Pantalla de título con botón **«Jugar»**. |
| README, release `v1.0-pyweekend` con .zip Windows, video IG ≤ 1 min | Checklist en sección 9. |

**Fechas críticas (hoy 2 dic 2026):**
- **6 dic 23:55**: prueba de despliegue en GitHub Pages (basta una escena). Sin esto, no hay entrega final.
- **13 dic 23:55**: entrega final y congelamiento del repo.

---

## 1. Concepto en una línea

**Terror en primera persona 3D con elementos de RPG.** Un padre guayaquileño de 1900 sale a escondidas a la cantina y debe volver a casa antes del alba mientras la Dama Tapada lo sigue por calles que se repiten. La única llave de su puerta es una promesa a sus hijos: **tres golpes, una pausa y dos golpes**.

**Pilares de diseño**
1. **La luz es seguridad.** Faroles y velas protegen; la oscuridad drena la cordura.
2. **La promesa es la mecánica.** Lo que Aurelio cuenta y promete en el Cap. I es lo que lo salva en el Cap. VII.
3. **Miedo sugerido, no gore.** La Dama casi nunca se ve de cerca. Se oye, se huele, se intuye.

---

## 2. Cambios que propongo al guion (y por qué)

1. **El hedor de la leyenda.** En la leyenda original el aroma dulce se vuelve hedor insoportable al revelar el rostro. Lo agrego: cuando la Dama está cerca, el «aroma» cambia (partículas violetas a verdosas). Aumenta la fidelidad a la leyenda (criterio 1).
2. **La decisión del Cap. III debe pesar más.** Hoy solo cambia dificultad. Propuesta:
   - **Aceptar**: Cordura inicial del Cap. IV baja (60/100) y el bucle tiene un símbolo extra. Pero Aurelio ve un detalle del rostro bajo el velo, que da una **línea de diálogo distinta** en el final.
   - **Rechazar**: Cordura 100, bucle más corto. La Dama dice «Nos veremos, caballero».
   - Así hay rejugabilidad sin crear dos juegos (criterio 3).
3. **Sembrar los símbolos antes.** El Cap. VI pide «seguir las señales que encontró durante la aventura». Esas señales deben aparecer en el Cap. II (una cruz tallada, un ancla, una flor de lis en fachadas) para que el puzzle del bucle sea justo.
4. **Medidor de Cordura (0–100).** Baja en la oscuridad, con susurros y si la Dama se acerca. Llega a 0: secuencia de trance, minijuego de concentración. Si falla, **reinicia el tramo actual**, no el juego.
5. **El rosario y el agua bendita como objetos de uso.** Rosario: la Dama retrocede 5 s (3 usos). Agua bendita: un farol apagado se reenciende (2 usos). La cruz es un objeto narrativo que habilita la puerta final.
6. **Iglesia más corta.** Dos puzzles más exploración pueden comerse 5 min. Rosario: **5 cuentas** (no 10). Agua: un solo viaje patio-pila.
7. **Golpes con ayuda visual.** El ritmo se ve en pantalla además de oírse, por accesibilidad y por si alguien juega sin audio.
8. **Revelación del rostro sin mostrarlo.** Corte a negro justo cuando el velo sube y solo se oye la voz. Más miedo y menos arte que dibujar.

---

## 3. Estética

### 3.1 Época y lugar
**Guayaquil, alrededor de 1900.** Casas de madera de dos pisos con **portales** (soportales) y balcones con celosía, al estilo de **Las Peñas**. Calles empedradas y de tierra, **faroles de gas**, el **malecón sobre el río Guayas** con canoas y balandras, y una iglesia pequeña de madera y cal.

### 3.2 Estilo visual: 3D *low-poly* estilo PS1
- **3D *low-poly* retro (estética PS1)**: modelos de pocos polígonos, texturas pequeñas (64×64 a 256×256) con filtro *Nearest*, niebla densa. Es el estilo de terror indie actual: da miedo, perdona el arte imperfecto y pesa poco.
- **Renderizador obligatorio: Compatibility (WebGL 2).** Forward+ y Mobile **no exportan a web**. Configurarlo desde el día 1 (*Project Settings → Rendering → Renderer*). Todo se diseña y prueba con este renderizador.
- Resolución interna baja (**640×360**) escalada a pantalla completa (*stretch mode* `viewport`). Da el pixelado PS1 y mejora el rendimiento en navegador.
- **Cámara: primera persona, terror.** El jugador **es** Aurelio. Solo se ven sus manos (al tocar puertas, usar el rosario, golpear). Campo de visión ~70°, *head bob* suave al caminar (con opción para desactivarlo, por mareo).
- **Lo que no se ve da miedo**: la Dama aparece en la periferia, al final de la calle, detrás al girar. Mirar hacia atrás debe ser una decisión tensa.
- **Ratón en web**: el navegador solo captura el puntero tras un clic del jugador. El botón «Jugar» lo captura (`Input.mouse_mode = MOUSE_MODE_CAPTURED`). `Esc` siempre suelta el ratón en el navegador: tratarlo como «pausa» y pedir clic para volver.
- **Mantenerlo RPG** (no solo un *walking simulator*): diálogos con decisiones, inventario, Cordura, objetos con usos y puzzles deben ser visibles y frecuentes. Es lo que califican los jueces.
- **Iluminación**: `WorldEnvironment` casi negro con niebla azul. `OmniLight3D` en faroles y velas. En Compatibility hay **límite de luces por objeto** (8 por defecto): dividir las calles en tramos y apagar las luces lejanas.
- Sombras solo en 2–3 luces clave (la de Aurelio y las de la Dama). Son caras en web.
- **Sin**: SDFGI, volumetric fog, SSAO, SSR (no existen en Compatibility).
- Shader PS1 opcional: *vertex snapping* (temblor de vértices) y *dithering*. Un solo shader reutilizado en todo.

### 3.3 Paleta (16 colores)
| Uso | Colores |
|---|---|
| Noche, sombras | `#0b0e1a` `#141b2e` `#22304a` `#3a4e6b` |
| Madera, piedra | `#3b2a22` `#5c4033` `#8a6a4f` `#b39b7a` |
| Luz de farol y vela | `#f2c14e` `#e8873a` `#fff1c1` |
| Río y luna | `#2e6f8e` `#9fc5d6` |
| **La Dama** | `#000000` negro puro, brillo violeta `#5b3a7a` |
| Hedor y trance | `#6f8a3a` verde enfermizo |
| Sangre, peligro (mínimo) | `#8e2b2b` |

Regla: **solo la Dama usa negro puro `#000000`**. El ojo aprende que lo más oscuro es ella.

### 3.4 Personajes (siluetas legibles)

**Producción 3D de personajes (el mayor riesgo de tiempo):**
- Modelos de **300–1500 triángulos**, una textura cada uno.
- Animar en 3D es lo más caro. Opciones, de más barata a más cara:
  1. **Base CC0 de Quaternius o Kenney** (personajes ya rigueados y animados, licencia CC0), retexturizada y modificada en Blender (sombrero, abrigo, velo). Recomendada.
  2. Modelado propio en Blender con animaciones mínimas: *idle*, caminar, correr, golpear la puerta.
- **No usar Mixamo**: su licencia no es Creative Commons y las bases piden recursos propios o CC.
- **La Dama no necesita esqueleto**: es un vestido que se desliza (no camina). Un solo mesh estático con un leve balanceo por código.
- Rosa y Tomás solo aparecen en cinemáticas: poses estáticas bastan.
- **Aurelio no necesita modelo completo** (primera persona). Solo **brazos y manos** *low-poly* con 4 animaciones: interactuar, sostener el rosario, lanzar agua bendita, golpear la puerta. Su sombrero y bigote se ven en el retrato del diálogo y en el reflejo de la ventana del final.
- Ramón y los NPC se ven de cerca y de frente: priorizar sus caras y su animación *idle*.
- Formato: `.glb` exportado desde Blender.

- **Aurelio**: sombrero de paja toquilla (tipo «panamá»), abrigo marrón, bigote. Se lee desde lejos por el sombrero claro.
- **Rosa (8 años) y Tomás (6 años)**: camisones blancos.
- **Ramón**: cantinero con delantal y paño al hombro.
- **La Dama Tapada**: vestido negro largo hasta el suelo, sin pies visibles; velo oscuro y alto. Al moverse **no camina, se desliza**: se aparece entre parpadeos de luz.
- **NPC de la cantina (2–3)**: un marinero, un músico con guitarra, un viejo que juega dominó.

### 3.5 Interfaz
- La interfaz es 2D (`CanvasLayer`) sobre el mundo 3D.
- Caja de diálogo en la parte inferior, marco de madera oscura, retrato 2D del que habla.
- Fuente pixel con licencia libre (OFL/CC0). Verificar licencia y anotarla en créditos.
- HUD mínimo: barra de Cordura con forma de **vela que se consume** (arriba a la izquierda) e inventario de 3 casillas (abajo a la derecha).
- Hora en pantalla al cambiar de capítulo: «2:07 a. m.», «4:51 a. m.».

### 3.6 Audio (todo `.ogg`)
- **Música**: un **pasillo** ecuatoriano original en guitarra para la cantina y el menú (identidad local y criterio extra). Para el terror: drones graves sin melodía.
- **Ambiente**: grillos, agua del Guayas, perros lejanos, viento entre balcones.
- **Efectos clave**: pasos de Aurelio (madera y piedra), **pasos que se detienen cuando él se detiene**, susurros en estéreo, chisporroteo de farol, golpes en la puerta (que deben sonar bien: son la mecánica final).
- La voz de la Dama: texto más un susurro procesado (sin doblaje completo).

### 3.7 Efectos de pantalla (shaders simples)
- Viñeta que se cierra cuando baja la Cordura (shader 2D sobre el viewport).
- Ondulación leve y aberración cromática en el bucle y el trance.
- Parpadeo de faroles sincronizado con la aparición de la Dama.
- La niebla se acerca a la cámara cuando baja la Cordura: barato y muy efectivo.
- Audio 3D: `AudioStreamPlayer3D` para los pasos de la Dama y los susurros, así el jugador oye de qué lado viene.

### 3.8 Kit modular de escenario (clave para llegar a tiempo)
Todo el Guayaquil se arma con **piezas modulares de 4×4 m** que se repiten:
- Casa de madera con portal (3 variantes de color de fachada), esquina, pared lisa.
- Calle empedrada, vereda, farol, balcón, puerta, ventana.
- Malecón: baranda, muelle, canoa. Plano de agua con shader simple.
- Iglesia: muro, banca, altar, pila, vela.
Usar `GridMap` o escenas instanciadas. El bucle del Cap. IV reutiliza exactamente las mismas piezas: el kit modular **es** la mecánica de «las calles se repiten».

---

## 4. Estructura y presupuesto de tiempo

| Cap. | Escena | Mecánicas | Tiempo |
|---|---|---|---|
| Título | Menú con botón «Jugar» | Activa audio web | 0:15 |
| I | Casa: la promesa | Cinemática interactiva; el jugador **escucha el código de golpes** por primera vez | 1:00 |
| II | Calles y cantina del malecón | Movimiento, hablar con 3–4 NPC, ver los **3 símbolos** en fachadas, diálogo con Ramón | 2:30 |
| III | La calle desierta | Pasos que se detienen; encuentro; **decisión A/B** | 1:00 |
| IV | Las calles que no terminan | Bucle de calles; seguir símbolos en el orden correcto; trance si tarda | 2:30 |
| V | La iglesia de los faroles | Puzzle del rosario (5 cuentas, pista en libro); puzzle del agua; velas apagándose | 2:30 |
| VI | La última persecución | Correr de farol a farol, usar objetos, acertijo final de ruta | 2:00 |
| VII | Tres golpes | Minijuego de ritmo con la Dama acercándose | 0:45 |
| Epílogo y créditos | Ventana, amanecer, figura en la calle | Cinemática | 1:00 |
| | | **Total estimado** | **~13:30** |

Probar con alguien que **no** sea del equipo y cronometrar. Si pasa de 15 min, recortar en el Cap. V primero.

---

## 5. Mecánicas en detalle

**Movimiento (primera persona)**: `CharacterBody3D` con `Camera3D` a la altura de los ojos. WASD para caminar, ratón para mirar. `Shift` para correr (solo desde el Cap. VI, con aliento limitado). `E` o clic izquierdo para interactuar: un `RayCast3D` desde la cámara detecta el objeto mirado y muestra un punto de mira con el nombre («Hablar con Ramón», «Recoger cuenta»). `1`/`2` para usar rosario y agua bendita. `Tab` para inventario. `Esc` para pausa.

**Recursos de terror en primera persona**
- **Pasos que se detienen**: cuando Aurelio para, los pasos de atrás siguen un instante y luego paran.
- **Mirar atrás**: girar 180° puede mostrar a la Dama o nada. Al volver a mirar al frente, un farol se ha apagado.
- **Aroma**: partículas y un tinte en los bordes de la pantalla avisan que la Dama está cerca, aunque no se vea.
- **Sustos** (*jump scares*): máximo 2 en todo el juego (fin del Cap. IV y Cap. VII). El miedo se construye con tensión, no con gritos.

**Cordura (0–100)**
- −2/s en oscuridad total. +3/s bajo un farol.
- −15 cuando la Dama aparece cerca.
- En 0: trance.

**Minijuego de trance (concentración)**: un punto de luz oscila en un círculo; pulsar `Espacio` cuando pasa por la zona marcada, 3 aciertos seguidos. Sirve en los Cap. IV y VI.

**Bucle (Cap. IV)**: 4 cruces de calles reutilizando el mismo tileset. Solo la salida correcta, la que tiene el símbolo en el orden visto en el Cap. II (cruz, ancla, flor), avanza. Una salida equivocada vuelve al mismo cruce y algo cambia (un farol menos, la Dama más cerca).

**Persecución (Cap. VI)**: la Dama se teletransporta al farol que parpadea. Si el jugador está en ese farol, pierde Cordura. Rosario: la Dama retrocede. Agua bendita: reenciende un farol. Acertijo final: elegir entre 3 calles por una pista dada por Ramón en el Cap. II.

**Golpes (Cap. VII)**: frente a la puerta, se ve la mano de Aurelio golpeando y, al voltear, la Dama al final de la calle. Entrada: `Espacio` o clic. Patrón: 3 golpes a ~0,4 s, pausa de ~1,2 s, 2 golpes. Tolerancia ±0,15 s. Cada fallo acerca a la Dama un paso; con 3 fallos, trance y reintento. Nunca *game over* definitivo: el objetivo es la tensión, no castigar.

---

## 6. Arquitectura de código (los jueces la revisan)

```
res://
├── project.godot
├── .gitignore            # excluye .godot/
├── docs/                 # SOLO exportación web (+ .gdignore y .nojekyll)
├── scenes/
│   ├── ui/               # Titulo, HUD, CajaDialogo, Pausa, Creditos
│   ├── chapters/         # Cap1_Casa, Cap2_Malecon, Cap3_Calle, ...
│   ├── characters/       # Aurelio, Dama, NPC
│   └── props/            # Farol, Vela, Cuenta, Jarra, Puerta
├── scripts/
│   ├── autoload/         # GameState.gd, Dialogos.gd, Audio.gd, Transicion.gd
│   └── ...               # un script por escena, mismo nombre
├── data/dialogues/       # diálogos en JSON, no escritos dentro del código
└── assets/
    ├── models/           # .glb (personajes y kit modular)
    ├── textures/         # PNG pequeños, filtro Nearest
    ├── shaders/          # ps1.gdshader, vineta.gdshader
    ├── ui/  fonts/
    └── audio/music/  audio/sfx/   # todo .ogg
```

**Convenciones**
- Archivos y nodos en `PascalCase`. Variables y funciones en `snake_case`. Constantes en `MAYUSCULAS`.
- **Tipado estático** en GDScript (`var cordura: int = 100`).
- Comunicación por **señales**, no por rutas largas `get_node("../../..")`.
- `GameState` (autoload) guarda: decisión A/B, Cordura, inventario, símbolos vistos, capítulo actual.
- Diálogos en JSON y cargados por `Dialogos.gd`: separa contenido de lógica.
- Commits pequeños con mensajes claros. Cada integrante commitea su parte (el historial también se lee).

---

## 7. Presupuesto de peso

| Elemento | Estimado |
|---|---|
| Exportación web de Godot (`.wasm` + `.js`) | ~35–40 MB (el `.wasm` es el archivo más grande; ok, < 100 MB) |
| `.pck` (modelos + texturas + audio) | 10–20 MB |
| Proyecto fuente | 10–20 MB |
| **Total repo** | **~60–80 MB** |

Reglas:
- Texturas de 256×256 como máximo. Sin texturas 4K ni mapas normales.
- No subir los `.blend` pesados: solo los `.glb` exportados (o los `.blend` en un ZIP si pesan poco).
- Comprobar que la exportación no incluya archivos sin uso (*Export → Resources → export selected scenes*).
- Música en `.ogg` a 96–128 kbps, mono para efectos.
- No subir `.wav` ni archivos `.psd`/`.aseprite` gigantes. Si se suben fuentes de arte, comprimidas.
- No subir el `.zip` de Windows al repo: va adjunto **en el release**, no commiteado.
- Antes de cada push: `git count-objects -vH` y revisar que nada pese > 50 MB.

---

## 8. Plan de producción (11 días)

**Prioridad MVP (juego completo pero sencillo) antes que pulido.**

| Fecha | Meta |
|---|---|
| 2–3 dic | Repo, estructura, renderizador **Compatibility**, preset Web y Windows. Controlador en primera persona caminando en una calle 3D con un farol y niebla. |
| **4–5 dic** | **Desplegar en GitHub Pages esa escena** y probar en Chrome/Edge en incógnito. Medir FPS en una laptop modesta. |
| **6 dic** | **Registrar la prueba de despliegue** (no dejarlo para la noche). |
| 6–8 dic | Caps. I–IV jugables con arte provisional (*placeholder*). Sistema de diálogos y Cordura. |
| 9–10 dic | Caps. V–VII, epílogo y créditos. **Juego completo de principio a fin.** |
| 11 dic | Arte y audio finales, cronometrar con jugadores externos, corregir bugs. |
| 12 dic | Exportación final web y Windows, README, video de Instagram. |
| **13 dic** (antes de mediodía) | Release `v1.0-pyweekend` con .zip, hash del commit y formulario. No esperar a las 23:55. |

**Roles sugeridos (3–4 personas)**
- **Programación del núcleo**: movimiento, GameState, diálogos, Cordura.
- **Programación de capítulos y puzzles**: bucle, iglesia, persecución, ritmo.
- **Arte 3D**: kit modular, personajes en Blender, texturas, retratos y UI. En 3D conviene que lo hagan **2 personas** si el equipo es de 4.
- **Audio, narrativa y QA**: música, efectos, textos, cronometraje, README, video.

**Si falta tiempo, recortar en este orden**: shader PS1 → sombras → animaciones de NPC (dejarlos quietos) → segundo NPC de la cantina → puzzle del agua (dejar solo el rosario) → variantes de la decisión A/B. **Nunca recortar** los golpes finales ni los créditos.

---

## 9. Checklist de entrega

- [ ] Repo público creado por el capitán, todos como colaboradores
- [ ] `.gitignore` con `.godot/`
- [ ] `docs/.gdignore` y `docs/.nojekyll`
- [ ] Renderizador **Compatibility** (sin esto el 3D no corre en web)
- [ ] Export Web → `docs/index.html`, **Thread Support desactivado**, sin depuración
- [ ] Pages: rama `main`, carpeta `/docs`; probado en Chrome/Edge en incógnito
- [ ] Pantalla de título con botón «Jugar»
- [ ] Créditos finales: equipo, artistas, ESPOL, PyWeekend, leyenda La Dama Tapada
- [ ] `README.md`: nombre, leyenda, enlace jugable, integrantes y usuarios de GitHub, controles, créditos y licencias
- [ ] Duración cronometrada entre 10 y 15 min
- [ ] Ningún archivo > 100 MB
- [ ] Release `v1.0-pyweekend` con .zip de Windows adjunto
- [ ] Hash del commit del release copiado
- [ ] Video de Instagram ≤ 1 min etiquetando a @pyweekend_fdp
- [ ] Formulario final enviado
