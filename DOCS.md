# Take Up Space — Referencia del proyecto

Juego 2D pixel art en **Godot 4.7**. Alice sale de su apartamento a comprar
comida para su gato Wilson, coge el metro y se queda dormida.

- **Nombre:** *Take Up Space* (`config/name` en `project.godot`). La carpeta y el
  repo siguen llamándose `testing-dual`: renombrarlos no afecta al juego, las
  rutas internas son `res://` y UIDs.
- **Escena principal:** `scenes/prologue_scene/scenes/apartment.tscn` (el apartamento)
- **Idioma:** código y comentarios en **inglés**; texto que ve el jugador en **español**

---

## 1. Estructura de carpetas

```
autoload/      Singletons (GameManager, FadeTransition)
global/        Piezas reutilizables en cualquier escena
  npcs/        NPC base (sprite sheet por columnas)
player/        Alice
scenes/
  prologue_scene/
    scenes/    Las escenas jugables
    script/    basic_door.gd
    wilson/    El gato
dialogic/      Personajes (.dch) y diálogos (.dtl)
fonts/         m3x6.ttf, BitMap.ttf
addons/        Dialogic, AsepriteWizard, TileMapDual
```

---

## 2. Flujo del juego

El juego arranca en la pantalla de idioma (`scenes/language_select/`, §12),
que pasa al apartamento.

**Midgame (en construcción):** `scenes/plaza_scene/scenes/plaza.tscn` + `plaza.gd`.
La plaza al atardecer, después de la tienda de Leo (salto de tiempo en el
interludio): Lía busca a su madre, Alice pierde el último tren por ayudarla y,
de noche, Clara. La secuencia de Lía está en la sección 15.
Mismas capas y tilesets que `street_zone_1`. El mapa: plaza cuadrada con
cuatro jardines vallados, una plazoleta central con la fuente, calles arriba y
abajo, y la boca del metro en la esquina inferior derecha. Alice entra por el
hueco del muro de abajo (626, 1291); cámara de 0–1280 × 0–1308.
- **Calzadas** (`SuperiorLayer/StreetRoadColisions`, oculta): la de abajo
  bloqueada salvo los tres pasos de cebra (columnas 1–2, 19–20 y 37–38); la de
  arriba, entera.
- **Boca del metro** (esquina inferior derecha): una sola pieza de escalera
  (`Buildings2`, atlas `buildings` 1–3 × 6–9; la copia apilada en `Buildings`
  se quitó porque se leía como dos entradas), con sombra proyectada abajo a la
  derecha en `Shadow` (como en la zona 1) y el recinto abierto hacia la acera
  y hacia la izquierda: solo quedan la valla del borde derecho y la de abajo.
- **Bordes** (`MapBoundaries`): izquierda y derecha ("No hace falta alejarme.
  El metro está aquí...") y el hueco de entrada ("Por ahí vine...").
  `push_direction` siempre hacia dentro: `BoundaryLeft` RIGHT,
  `BoundaryRight` LEFT (estaba en RIGHT y sacaba a Alice del mapa; corregido
  el 2026-12-14), `BoundaryEntry` UP.
`SunFilter` en tono de atardecer y el ambiente de la calle. La tienda de Leo
lleva aquí (interludio con el salto de tiempo); la noche lleva a `demo_end`
hasta que exista Clara.

**Las líneas al salir del edificio** están en `apartment.gd` (`LEAVING_LINES`),
que las pone en la escalera al cargar, y no en la escena: un editor con una
copia vieja de `apartment.tscn` las borró varias veces al guardar (Godot guarda
las escenas abiertas al darle a Ejecutar). Para cambiar el texto, edita ese
array (y su fila en `game_text.csv`).

**La portada** (`ui/cover.aseprite`, la ilustración del título) aparece a
pantalla completa al salir del edificio: la escalera del apartamento tiene
`interlude_image` y `interlude_image_before_line = 2`, así que
`FadeTransition.transition_with_interlude()` la muestra entre "El aire de la
mañana..." y "Camina rápido..." (1,4 s de fundido, 3,5 s quieta, se salta con
Espacio). Cubre la pantalla recortando un poco arriba y abajo, y se filtra en
lineal porque es ilustración, no pixel art. Vuelve, oscurecida, de fondo en
`demo_end`.

```
apartment.tscn ──global/stairs/stairs.gd──►  metro_stations.tscn  ──metro_train.gd──►  metro_train_interior.tscn
(apartamento,                  (andén de                                  (vagón: se sienta → se duerme →
 bloqueado hasta                salida)                                    el trabajador la despierta)
 tener los 4 objetos)
                                                                                        │
                                                                              ExitDoorArea (target_scene_path)
                                                                                        ▼
                                                                          unknown_station.tscn
                                                                          (tren se va → pierde el teléfono →
                                                                           trabajador la ignora → interactuables
                                                                           ambientales opcionales → ExitArea)
                                                                                        │
                                                                                        ▼
                                                                        apartment.tscn (PLACEHOLDER)
```

**El prólogo, de principio a fin, es jugable** — pero la salida de `unknown_station.tscn`
(`ExitToStreet`/`ExitToStreet2`, ambas en `ExitAreas`) apunta de vuelta a `apartment.tscn`
a propósito, como placeholder: la escena de la calle todavía no existe. Cuando la crees,
solo hay que cambiar `next_scene_path` en esos dos nodos.

**La mochila se lleva al revisarla.** La primera vez que Alice la mira
(`apartment/alice_backpack`, con `quest_step == 3`) cuenta lo que falta, da
la pista de los zapatos ("alguien de por aquí siempre se los lleva al baño
cuando se aburre") y se la cuelga: emite `prep_items_unlocked` y
`item_picked:alice_backpack`. Antes había que volver al cuarto a buscarla
después de juntar todo, y los playtests 6 y 8 lo marcaron como un rodeo
artificial.

**El tercer objeto cierra la preparación.** `alice_wallet`,
`alice_headphones` y `alice_shoes` llevan, justo después de su
`item_picked`, una rama `if GameManager.has_all_prep_items()` con la
despedida ("Ojalá me emocionara... No. Wilson me necesita. Lo voy a
hacer."), la decisión de ensayar ("Pero antes... un par de frases frente al
espejo del baño.") y la señal `step_4`. Como la señal se procesa antes que la
condición, solo la dice el último objeto, sea cual sea el orden.

**La puerta del departamento** (`outside_door.gd`) se abre con
`quest_step >= 4` **y** `GameManager.mirror_practice_done`. Mientras no,
`alice_cant_leave_yet` dice lo que toca según el paso:
- paso 0 (aún no sabe que Wilson tiene hambre): "Wilson está maullando...
  Debería ver qué le pasa." (con maullido);
- pasos 1–2: "Tengo que conseguir comida para Wilson.";
- paso 3: "Todavía no puedo. Aún necesito {GameManager.missing_prep_text}."
  `missing_prep_text` (GameManager) da "la mochila" si aún no la abrió, y si
  no, lo que falte de verdad ("la cartera y los zapatos"), ya traducido
  (`tr()`, filas en `game_text.csv`);
- paso 4 sin ensayar: "Todavía no. Primero el espejo." El
espejo (`apartment/bathroom_glass`) tiene tres estados: antes de la
preparación, las ojeras de siempre; con todo listo, el ensayo (ver
`AnxietyPuzzle`); después, "Ya. Basta de practicar.", para que no se repita.

Después de la despedida de Wilson, la puerta funciona como una puerta
automática **solo para Alice** (Wilson no la mueve), y se abre y se cierra
cada vez que ella pasa, en los dos sentidos. Antes se cerraba para siempre
con el primer cuerpo que salía de su área, Wilson incluido: si Alice volvía
a entrar al piso, quedaba atrapada en el pasillo negro detrás de la puerta
cerrada (bloqueo del playtest 8).

Todos los cambios de escena pasan por **`FadeTransition.transition_to_scene()`**
(directo, o vía `SceneTransitionArea`/`ExitArea`, que lo llaman por dentro).
Nunca uses `get_tree().change_scene_to_file()` a mano: te saltas el fundido.

---

## 3. Autoloads

### `GameManager`
Estado que sobrevive entre escenas.

| Cosa | Para qué |
|---|---|
| `quest_step` | Fase de la misión (0-4) |
| `collected_items` | IDs de objetos recogidos |
| `missing_prep_items` | Cartera, auriculares, zapatos |
| `prep_items_unlocked` | Alice ya miró la mochila. `apartment/alice_backpack` lo usa para no repetir el monólogo largo: las siguientes veces solo nombra lo que falta |
| `target_door_id` | Por qué puerta subió al tren → dónde aparece dentro |
| `has_phone` | Se pone en `false` vía `[signal arg="no_phone"]` en `unknown_station_lost_phone` |
| `mirror_seen` | Ya se miró al espejo del baño ("Tienes ojeras"), señal `mirror_seen`. El ensayo la saluda con "Hola otra vez, Alice." |
| `mirror_practice_done` | Ya ensayó frente al espejo, señal `mirror_practice_done`. La puerta del departamento no se abre sin esto |
| `wilson` | Referencia al gato |

Escucha `Dialogic.signal_event` y avanza `quest_step` con las señales
`step_1`…`step_4`.

### `AppExit` (`autoload/AppExit.gd`) — cerrar el juego
`AppExit.quit_game()` es la única forma de cerrar el juego desde código. En
macOS y Windows se salta el cierre normal de Godot para evitar un crash del addon
TileMapDual, y también atiende Cmd+Q, Alt+F4 y el botón de cerrar la ventana. Detalles
en "Cosas pendientes". Por eso, en macOS, "Salir" termina con código 137
(`OS.kill`): es a propósito, no un fallo (en Windows, con 0; lo vio el playtest del 2026-11-14).

### `ThoughtBox` (`autoload/ThoughtBox.gd`) — la mente de Alice
El juego tiene **dos lenguajes visuales**, los dos con Dialogic:

| Style | Dónde | Para qué | Cómo se cierra |
|---|---|---|---|
| `dialogue` (`dialogic/styles/dialogue_style.tres`) | Caja abajo, con nombre, retrato y ▼ | Conversaciones y monólogos de los `.dtl` | Espacio. Frena a Alice |
| `thought` (`dialogic/styles/thought_style.tres`) | Nube arriba, lila translúcida, sin nombre ni ▼ | Pensamientos: los del suelo, los bordes del mapa y las líneas de objetos inertes | Sola (auto-avance nativo), con Espacio, o al caminar si es de un objeto. No frena a Alice |

- **`thought` hereda de `dialogue`**, que a su vez hereda del estilo VN de
  Dialogic. Comparten raíz, así que cambiar de uno a otro solo reaplica
  ajustes sobre la misma caja: no se reconstruye nada y no hay parpadeo.
  `thought` solo cambia la capa `"13"` (textbox): tamaño 640×96, a 24 px del
  borde de arriba (`box_margin_bottom` 648), panel propio (la nube), texto
  centrado, sin ▼, sin barra de auto-avance, sin sonido de tipeo y sin las
  animaciones de Dialogic (las hace `ThoughtBox`).
- Están registrados en `dialogic/layout/style_list`, y `dialogue` es el
  `default_style`. Se editan en la pestaña **Styles** de Dialogic.
- **`ThoughtBox.say(lines, close_on_move, hold_base)`** es la única entrada
  (se puede esperar con `await`). Arma un timeline en memoria que empieza con
  `[style name="Thought"]`, más una línea de texto instantáneo por cada
  pensamiento, sin hablante. Le pone el meta `thought` y activa el
  **auto-avance nativo** de Dialogic (`auto_advance.enabled_forced`, con
  `fixed_delay` = `hold_base`, 2 s por defecto, + 0,03 s por letra). Al
  terminar, devuelve el auto-avance a como estaba, así que `dialogue` nunca lo
  hereda.
- **`await say()` deja la pantalla libre:** se puede llamar a
  `Dialogic.start()` justo después, en el mismo frame. Cuando el pensamiento
  acaba, Dialogic corre su timeline de cierre (`[clear]`,
  `dialog_ending_timeline`) sobre el mismo layout y lo libera al terminar.
  Antes, `say()` volvía en mitad de ese cierre: el `start()` siguiente
  reutilizaba el layout condenado y su timeline moría con él (un menú de
  Clara justo después de un pensamiento no salía). Ahora `say()` espera a que
  acabe el cierre (`_wait_closing_timeline()`, 2026-12-14). No espera si otro
  pensamiento o una conversación ya ocupó la pantalla.
  Ojo con `_reset_cloud()`: siempre borra la posición guardada de la nube,
  aunque ya no haya layout. Al principio salía sin borrarla, y la
  conversación siguiente, con un layout nuevo, recibía esa posición y su caja
  salía arriba, donde va la nube (regresión del mismo día, corregida).
- **Por qué el estilo va dentro del timeline y no por código:**
  `Dialogic.start()` borra el estilo base, y cada línea de texto vuelve al
  estilo base si el actual es otro. Con el evento `[style]`, `thought` pasa a
  ser el base mientras dura el pensamiento. La primera línea de la siguiente
  conversación devuelve `dialogue` sola.
- **Conversación que arranca encima de un pensamiento** (por ejemplo, el tren
  llega mientras hay una nube): `Dialogic.start()` solo limpia su estado si no
  hay un layout activo, así que el estilo base seguía siendo `Thought` y la
  conversación salía en la nube, con la etiqueta del nombre cortada arriba.
  `ThoughtBox._on_timeline_started` lo corrige: si empieza algo que no es un
  pensamiento y el estilo es `Thought`, vuelve al estilo por defecto
  (`change_style("")`) antes de la primera línea.
- Si llega un pensamiento con una conversación en pantalla, espera a que
  termine. Si ya había otro pensamiento, lo reemplaza.
- **Arrancan de a uno** (`_starting`). Si dos llegan en el mismo paso (un NPC
  de ambiente y un `ThoughtTrigger` del suelo, por ejemplo), el segundo espera
  a que el primero esté en pantalla y recién entonces lo reemplaza. Antes los
  dos arrancaban mientras subían las burbujitas: Dialogic iniciaba el segundo
  cuando el primero todavía no se veía, `_on_timeline_started` lo tomaba por
  una conversación, apagaba el avance automático y la nube no se cerraba nunca.
- `ThoughtBox.is_showing()` dice si lo que está en pantalla es un pensamiento.
  El `Player` lo usa para no frenarse y para poder interactuar igual (Espacio
  sigue siendo de las conversaciones, no de los pensamientos).
- **Dialogic corre un solo timeline a la vez:** mientras hay una nube, ocupa
  Dialogic. Por eso los pensamientos tienen que ser cortos.

**El toque maestro (juice).** Todo con `Tween`, sin tocar `addons/dialogic`:
- **Burbujitas desde la cabeza:** antes de la nube, 3 burbujas lila (radios
  4, 6 y 9 px, borde claro, sin antialiasing) aparecen una tras otra
  (0,06 s) en el camino de la cabeza de Alice a la nube (al 16 %, 36 % y
  62 %). Se desvanecen cuando la nube terminó de entrar. Se dibujan en una
  `CanvasLayer` propia de `ThoughtBox` (clase interna `ThoughtBubble`).
  **Burbujas pegadas** (playtest 2026-12-22, reproducido en tiempo real): si
  una conversación empezaba mientras la nube aún entraba (Espacio en un
  estante de Leo justo tras un pensamiento, ~0,25–0,35 s), `_reset_cloud`
  mataba el tween de entrada, y un tween matado nunca emite `finished`:
  `say()` se quedaba esperando para siempre y las 3 burbujas quedaban fijas en
  pantalla, incluso en la escena siguiente (la capa es del autoload). Ahora
  las esperas usan `_tween_done()` (espera mientras el tween siga vivo) y al
  empezar una conversación se desvanecen todas las burbujas que queden
  (`_fade_all_bubbles`).
- **Cerrar sin colgar el juego (2026-12-24):** `ThoughtBox` termina siempre
  las timelines con `end_timeline_safely()`, nunca con
  `Dialogic.end_timeline()` a secas. Este vacía la lista de eventos al
  momento, pero libera la capa un fotograma después (`timeline.clean()`
  espera un `process_frame`). Si en ese fotograma una línea terminaba de
  aparecer, su evento de texto despertaba, se buscaba en la lista vacía y
  daba `Out of bounds get index '-1'` en `subsystem_choices.gd`
  (`is_question`), lo que para el juego. Un pensamiento revela su texto en el
  fotograma siguiente a empezar, así que cerrarlo o sustituirlo justo
  entonces lo provocaba (hablar con el niño del globo, 2026-12-23;
  reproducido a propósito con el mismo backtrace). `end_timeline_safely()`
  acaba antes cualquier texto que se esté revelando, con la timeline aún
  viva. `playtest_tools.gd` lo usa también.
- **Entrada con escala y deriva:** la nube (el nodo `Sizer` de la capa de
  texto) entra desde 0,92 de escala, 4 px más abajo y transparente, en 0,22 s
  con *ease out back*. Sube flotando, al revés que la caja de abajo, que
  entra desde abajo. Por eso `thought_style.tres` pone las animaciones propias
  de Dialogic en `NONE`.
- **Salida hacia arriba:** cada pensamiento termina con
  `[signal arg="thought_out"]` + `[wait time="0.22" hide_text="false"]`.
  La señal dispara un fundido de 0,22 s mientras la nube sube 6 px, y el wait
  le da tiempo en pantalla. Si se cierra al caminar, se anima igual antes de
  terminar el timeline.
- **La nube es una nube de verdad (nine-slice):** `thought_panel.tres` es un
  `StyleBoxTexture` de `dialogic/styles/thought_cloud.aseprite`. Es arte de
  44×32 px, importado por AsepriteWizard como textura con `sheet/scale = 3`,
  así que queda en 132×96. Los cortes son de 36 px por lado (12 de arte): las
  esquinas son fijas, y el tramo del medio es un lóbulo grande (arriba y
  abajo) o uno chico (a los costados) que se **repite** con `TILE_FIT`. Así la
  nube suma lóbulos al crecer en vez de estirarse. Las esquinas no invaden el
  tramo que se repite, y por eso las uniones no se notan. El script que la
  generó (lóbulos = círculos, contorno = borde del relleno) se puede editar a
  mano en Aseprite sin problema.
  - Si cambias el tamaño del arte, actualiza `texture_margin_*` y que la
    altura de la caja (96) siga siendo esquinas + un número entero de
    repeticiones.
  - Se probó antes un arte de 24×24 con bultos de 6 px: en 640 px de ancho
    parecía un ribete festoneado, no una nube.
- **La nube se evapora:** cada frame, la opacidad del panel
  (`modulate_color`) baja de 1 a 0,55 con `auto_advance.get_progress()`, y
  vuelve entera con la línea siguiente. El texto queda nítido. El jugador ve
  cuánto le queda a la línea sin una barra.
- **Los dos estilos comparten caja:** al terminar un pensamiento, y al
  empezar cualquier conversación, `_reset_cloud()` devuelve escala, posición,
  opacidad y borde a la normalidad.
- **Retrato que se apaga:** `leave` usa por defecto la animación **"recede
  out"** (`dialogic/animations/leave_default`). El retrato se enfría a gris,
  se encoge al 96 % hacia sus pies, baja 6 px y se desvanece. Pasar de hablar
  a pensar se siente como un cambio de foco, no un corte. Vive en
  `addons/dialogic_additions/TakeUpSpace/` (la carpeta oficial de extensiones
  de Dialogic, `index.gd` + `Animations/recede_out.gd`), que es **nuestra**,
  no del addon.
- Sin sonido por ahora: falta el `.wav` de respiro.

### `FadeTransition`
`CanvasLayer` en la capa 100 con un `ColorRect` negro encima de todo.

```gdscript
await FadeTransition.fade_out(1.0)
await FadeTransition.fade_in(1.0)
await FadeTransition.transition_to_scene("res://ruta.tscn")
await FadeTransition.transition_with_interlude("res://ruta.tscn", ["Línea 1", "Línea 2"])
```

`transition_with_interlude` muestra unas líneas (m3x6, centradas) con la
pantalla en negro antes de cargar la escena. **Espacio adelanta línea a
línea** (2026-11-14, playtest: las cartelas tras la tienda y tras el metro
cerrado no se podían saltar): pulsado durante el fundido de entrada, la línea
se completa al instante; pulsado mientras está en pantalla, se va con un
fundido rápido (`INTERLUDE_SKIP_FADE`, 0,2 s). Cada línea limpia la pulsación,
así que una pulsación salta una sola línea (`_show_interlude_item`,
`_fade_item`; vale también para la ilustración). Antes, una pulsación durante
el fundido de entrada se perdía. La
narración sale en lila; lo que Alice piensa se escribe entre «» y sale en
blanco (p. ej. «Le di mi número. ¿Qué hice?»). Es
un puente entre dos lugares para que Alice no parezca teletransportarse. La
escalera del edificio (`Staircase` en `apartment.tscn`, propiedad
`interlude_lines` de `stairs.gd`) lo usa para ir al metro: "La calle estaba
más ruidosa de lo que recordaba." / "Solo hasta el metro. Nada más." Antes se
pasaba del edificio directo al andén y el tester creyó que Alice vivía dentro
del metro.

---

## 4. El jugador (`player/player.gd`)

`class_name Player`, grupo `"player"`.

**Animaciones** — el nombre se arma solo: `idle_`/`walk_` + `front`/`back`/`side`
(`side` usa `flip_h`). Sentada: `sit_down`, `sit_sleepy`, `sit_asleep`.

**API para cutscenes** — úsala siempre, no toques el `AnimatedSprite2D` por fuera:

```gdscript
player.lock_control()                       # bloquea movimiento E interacción
player.unlock_control()
player.play_animation("sit_down", "idle_front")   # el 2º es fallback si no existe
```

`lock_control()` sobrevive a un diálogo que ocurra dentro de la cutscene: al
terminar el diálogo, Alice sigue bloqueada hasta que llames `unlock_control()`.

**Silueta** (2026-11-15): con `xray_silhouette` (export, activado) el Player
crea un `CharacterXray` (sección 5) al empezar cada escena. En todo el juego,
cuando algo alto la tapa, se ve su silueta lila justo en la parte tapada.
(Sustituye a `set_silhouette` y `SilhouetteZone`, que solo servían en la
torre de cristal.)
`set_xray_active(on)` la apaga mientras un movimiento guionizado la mete
detrás del arte a propósito (playtest 2026-12-22): al subir al tren
(`train_door_area.gd`; antes su silueta se quedaba en el andén mientras el tren
se iba), al bajar una escalera (`stairs.gd`; se vuelve a encender solo si la
escalera no cambia de escena) y al salir andando de pantalla
(`walk_off_screen`, p. ej. las escaleras de la estación desconocida, donde
flotaba sobre el hueco negro). `walk_in_from_off_screen` la apaga mientras
entra. Cada escena nueva crea un Player nuevo, con la silueta encendida.

**Interacción: un solo objetivo** (playtest 2026-12-22): el
`InteractionDetector` es un cuadrado de 14×14 a 14 px delante de Alice (antes
8×8 a 16 px): alcanza de ~7 a ~21 px delante y 7 px a cada lado, porque había
que ponerse en un punto exacto (mochila, señor del maletín, músico). Cada
frame, `_update_target()` elige el área que usaría Espacio (la más cercana al
detector, con `monitoring`) y le llama `set_targeted(true)`; solo esa muestra
su cartel. Sin control (`can_move` falso) o con una conversación abierta no
hay objetivo ni cartel. Antes cada área mostraba su cartel al entrar el
detector: dos vecinas lo mostraban a la vez, salía «[Espacio]» durante la
llegada del tren y el asiento del vagón podía no mostrarlo aunque Espacio
funcionara.

**Sprite por capas (2026-10-25).** Alice se dibuja desde un solo archivo,
`player/alice.aseprite`, con cinco capas: `body` (Alice descalza), `backpack`,
`shoes`, `headphones_neck` y `headphones_head`. Se importa con
"Aseprite SpriteFrames (Split By Layer)" (`aseprite_wizard.plugin.spriteframes-split`),
que genera un `.ase_layer` por capa en `player/alice_layers/`, cada uno un
`SpriteFrames` con las mismas 9 animaciones.
- En `player.tscn`, `AnimatedSprite2D` es el cuerpo, y tiene cuatro hijos
  (`Backpack`, `Shoes`, `HeadphonesNeck`, `HeadphonesHead`) con el mismo
  `offset`. El código solo maneja el cuerpo; `_sync_outfit()` copia
  animación, frame y `flip_h` a cada capa visible. Se engancha a
  `frame_changed`/`animation_changed` del cuerpo (en `_process` iban un frame
  atrasadas y parpadeaban) y también corre en `_process` por el `flip_h`, que
  no tiene señal.
- **Qué lleva puesto** (`_refresh_outfit()`, con `GameManager.outfit_changed`):
  cada pieza se ve cuando la recogió (`alice_backpack`, `alice_shoes`,
  `alice_headphones` en `GameManager.collected_items`). Los auriculares van al
  cuello, y en la cabeza solo si `GameManager.headphones_on_head`. Salen todas
  las combinaciones, también las que no tenían versión dibujada (zapatos sin
  mochila, etc.).
- **Auriculares en la cabeza, en momentos concretos:** se los pone al sentarse
  en el tren, después del pensamiento del asiento y antes de cabecear
  (`metro_train_interior.gd::_fall_asleep`, `set_headphones_on_head(true)`), y
  se los quita al bajarse perdida (`unknown_station_lost_phone.dtl`, `[signal
  arg="headphones_off"]`, "(se quita los auriculares y mira a su alrededor)").
  Desde Dialogic: `[signal arg="headphones_on"]` / `"headphones_off"`.
- Para retocar a Alice se edita una sola capa. La capa de un accesorio solo
  tiene sus píxeles (salen de comparar las versiones que se dibujaron
  completas): nunca borra nada del cuerpo, solo pinta encima. El orden de
  capas importa: `shoes` va sobre `backpack`.
- `metro_train_interior.tscn` tenía su propia copia vieja de las animaciones
  de Alice incrustada en la escena; se quitó para que use la del jugador.
- **Los tiempos de cada frame viven en `alice.aseprite`**, no en Godot: la
  importación los copia. `sit_sleepy` y `sit_asleep` van a 1/3 s por frame
  (3 fps, la respiración lenta al dormirse). **Las tres animaciones de caminar
  duran lo mismo por vuelta: 0,8 s** (`walk_front` 0,12/0,16/0,08/0,16/0,16/0,12;
  `walk_back` 0,16/0,16/0,08/0,08/0,16/0,16; `walk_side` 6 × 0,133). Alice
  avanza siempre a la misma velocidad, así que si una vuelta dura más que otra
  las piernas (y los pasos, que suenan en `step_frames`) cambian de ritmo al
  girar; antes `walk_side` duraba 0,6 s y las otras 1 s. Si retocas una,
  mantén el total en 0,8 s. Antes estaban ajustados a mano en el
  `SpriteFrames` incrustado en `player.tscn`; al pasar a capas se perdieron y
  Alice "dormía" a 10 fps. `alice.aseprite.import` tiene
  `animation/round_fps=false`: con el redondeo, 3 fps se volvían 4.
- Si se abre una escena suelta (la calle, por ejemplo) sin pasar por el
  apartamento, Alice sale descalza y sin mochila: no recogió nada.

---

## 5. Piezas reutilizables (`global/`)

### `InteractableArea` — la base de todo
`Area2D` en la **capa/máscara 4**, con un `Label` que aparece cuando es el
objetivo de Alice: el Player le llama `set_targeted()` (sección 4,
«Interacción: un solo objetivo»), y no se muestra durante un diálogo.
`_on_area_entered`/`_on_area_exited` ya no muestran nada; quedan como ganchos.

```gdscript
@export timeline_name   # si tiene valor, interactuar lanza ese diálogo
@export prompt_text     # texto del cartel, sin necesitar script propio
signal interacted
```

Para especializarla: `extends "res://global/interactable_area.gd"` y sobrescribe
`update_label_text()`, `interact()` o `_collect_item()`.

**Hijas que ya existen:**

| Script | Qué hace |
|---|---|
| `pickable_item.gd` | Objeto recogible; se borra si ya está en `GameManager`. La mochila solo muestra "[Recoger]" cuando ya están los otros tres objetos; antes muestra "[Espacio]". Su `AreaDetector` tiene que ser bastante más grande que su colisión: el de los auriculares de la cama (16×11, casi como el objeto) apenas se alcanzaba y se amplió a 40×34 (2026-11-14) |
| `lamp_interactable.gd` | Sincroniza un `PointLight2D` con `Dialogic.VAR.lamp_is_on` |
| `seat_interactable.gd` | Sienta a Alice y emite `player_sat_down` |
| `train_door_area.gd` | Secuencia de subir al tren |
| `scene_transition_area.gd` | Cambia de escena; se puede bloquear |

### `SceneTransitionArea`
Cambia de escena cuando el jugador **interactúa** (hereda de `InteractableArea`,
necesita `[Espacio]`).

```gdscript
@export_file target_scene_path
@export spawn_point              # opcional: Marker2D de SpawnPoints en la escena destino
var is_locked                    # si está bloqueada emite blocked_interaction
signal blocked_interaction       # ...para que la escena reaccione (diálogo, pensamiento)
signal transition_started
```

**Punto de aparición** (2026-11-14): `spawn_point` se guarda en
`GameManager.spawn_point` antes del fundido. La escena destino lo lee una vez
con `GameManager.take_spawn_point()` y pone a Alice en `SpawnPoints/<nombre>`
(solo la calle lo hace, `_place_at_spawn_point()` en `street_zone_1.gd`). La
salida de la tienda de Leo tiene `spawn_point = "LeoStore"`: antes, al salir
sin comprar, Alice aparecía en la salida del metro, en la otra punta del
mapa. Desde el 2026-11-14 esa salida ya no deja ir a la calle (sin pagar,
Alice se niega; pagado, va a la plaza), pero el punto se queda por si algún
día vuelve a llevar a la calle.
Para otra puerta: un `Marker2D` en `SpawnPoints` de la escena destino, el
nombre en la `SceneTransitionArea`, y que la escena destino llame a
`take_spawn_point()` en su `_ready`.

### `PassageArea` (`global/passage_area.gd` + `.tscn`)
Paso sin arte entre dos habitaciones de la misma escena (2026-11-14). Al
pisarla (cuerpo de Alice, `collision_mask = 2`) Alice sigue andando hacia el
hueco mientras se oscurece (`fade_time`, 0,35 s; como mucho `walk_distance`,
28 px, y menos si anda más despacio, para acabar antes del negro), aparece
`walk_distance` antes de `exit_point` (un `Marker2D`) y sale andando hasta él
mientras aclara (`exit_facing`, que también es el sentido de entrada en la
otra punta). Así se lee como cruzar una puerta; antes era un corte de 0,2 s
con un salto de 70–106 px que parecía un teletransporte (playtest
2026-12-23). Mientras Alice está bloqueada no se dispara, porque al salir por
una punta cruza el área de la otra. Va una en cada extremo, y el `exit_point`
de cada una tiene que quedar fuera del área de la otra.

**Sin uso desde el 2026-12-23.** Se usaba en la puerta del salón al baño del
piso (`BathroomPassage` en `apartment.tscn`), porque el hueco entre las dos
habitaciones es una franja de baldosas negras de `SuperiorLayer`. El usuario
prefirió que Alice entre y salga andando, igual que del dormitorio al salón,
así que se quitó `BathroomPassage` y el baño quedó como estaba antes del
2026-11-14, idéntico al paso del dormitorio: suelo pintado en `InferiorLayer`
bajo la franja negra (cerámica en la columna 32, madera en la 25 del
dormitorio), la franja en `SuperiorLayer` (z 1) que tapa a Alice al cruzar,
la puerta animada (`BathroomDoor`, `basic_door.tscn`) en la pared del salón y
las colisiones de `ColisonesDual` dejando libre solo esa columna (al cruzar,
Alice no se sale de x 1032–1047). Mientras cruza la franja se ve su silueta
lila, igual que en el dormitorio. Wilson la sigue dentro del baño con su
navegación normal y llega a la despedida después. La pieza se conserva por si
otra escena la necesita.

### `CharacterXray` (`global/character_xray.gd`) — silueta tipo Diablo
(2026-11-15; sustituye a `SilhouetteZone`, que solo servía detrás de la
torre de cristal. Hasta el 2026-11-23 se llamaba `AliceXray` y solo servía
para Alice).

**Una instancia por personaje** (2026-11-23):
- La de Alice la crea el Player (`xray_silhouette`), en lila.
- Un `WalkingNPC` con el export `xray_silhouette` activado crea la suya al
  arrancar, con `xray_color` y `xray_min_coverage` (grupo «X-ray
  silhouette» del inspector). Hoy solo Lía: amarillo pastel
  `Color(1, 0.88, 0.5, 0.7)`, sacado del amarillo de su vestido (`#f4c224`)
  y aclarado para que sea igual de suave que el lila de Alice. Umbral 0,85:
  es más bajita, y con 0,7 un seto le tapaba lo bastante como para sacar la
  silueta. Toby no la lleva: su ruta nunca queda tapada.
- Cada instancia tiene sus dos `SubViewport` de 96×96, y las dos siluetas
  conviven sin molestarse (probado: Lía tras el camión de helados y Alice
  tras un edificio a la vez).
- La de Lía no se dibuja mientras ella está oculta o inactiva
  (`_set_npc_active`), porque cuelga de ella.
- Para apagarla en una cutscene: `lia.xray.active = false`. Hoy no hace
  falta en ninguna.
- Probado en la plaza: tras los árboles y tras el camión sale; tras un seto
  y en la banca del principio, no.

Lo que sigue explica Alice, pero vale igual para cualquiera. Cuando algo alto tapa a Alice (edificios, paredes,
árboles, la torre), su silueta lila semitransparente sale **solo en la parte
tapada**, en cualquier escena, sin zonas. Lo crea el Player
(`xray_silhouette`). Cómo funciona:
- **¿Qué píxeles están tapados?** Un `SubViewport` que comparte el mundo
  (`world_2d`) renderiza la zona alrededor de Alice (96×96 px de mundo, al
  zoom de la cámara y alineada píxel a píxel con la pantalla) **sin ella y sin
  los personajes**: `canvas_cull_mask` se salta la capa de visibilidad 20
  (`HIDDEN_LAYER_BIT`), donde se ponen Alice, la propia silueta y los
  personajes. Donde la pantalla es igual a ese render, Alice no se ve ahí:
  algo la tapa. Tintes (`CanvasModulate`, atardecer, noche) y luces
  (`PointLight2D`, también de color) son iguales en los dos renders y se
  anulan. Antes se probó a comparar con el color que debería tener (con el
  tinte aplicado), pero las luces de color la daban por tapada.
- **Personajes:** NPCs, Lía, Toby, Wilson y palomas (`CharacterBody2D` que no
  sean el Player, y `PigeonFlock`) van a la capa excluida, también los que
  aparecen después (`node_added`). Así, uno delante de Alice nunca cuenta como
  algo que la tapa.
- **Solo lo alto:** la silueta sale si al menos el 70 % de Alice está tapado
  (`MIN_COVERAGE`). Cada píxel muestrea una rejilla de 6×8 puntos sobre su
  dibujo (sus límites, cacheados por frame de animación) y cuenta los tapados.
  Barandillas, setos, bancos, torniquetes o papeleras le tapan como mucho las
  piernas y parte del cuerpo (la mitad, más o menos) y no la disparan;
  árboles, edificios y la torre pasan de sobra. **Limitación:** no clasifica
  por tipo de objeto (las capas mezclan árboles y farolas con setos y bancos,
  y clasificar baldosa a baldosa obligaría a listar cada una de cada
  tileset), así que algo alto que la tape menos del 70 % (asoma más de un
  30 %) no la muestra, y algo bajo que la tapara más (no pasa con el arte
  actual) sí.
- **Su forma:** otra `SubViewport` dibuja sin luz una copia de todas sus capas
  (cuerpo, mochila, zapatos, auriculares), sincronizada cada frame.
- **El dibujo:** un `Sprite2D` encima de todo el mundo (`z_index` 4000), justo
  después de un `BackBufferCopy`, con su textura en blanco (si el shader
  fallara no se pinta nada) y un shader que compara cada píxel.
  `debug_mask` (uniform) pinta rojo = silueta, amarillo = tapada por algo bajo
  y verde = visible.
- **Coste:** prácticamente nulo en las pruebas (~0,1 ms; a 99–100 fps igual,
  con y sin). Optimización: si ni Alice ni la cámara se mueven, el render sin
  ella se actualiza cada 2 frames (`STILL_UPDATE_EVERY`); al moverse, cada
  frame (si no, la silueta parpadearía).
- La torre de cristal se sigue dibujando encima de la calzada: es perspectiva
  (un edificio alto delante de la calle), no un error.

### `ExitArea` (`global/exit_area.gd`)
Cambia de escena **sola**, al entrar en su radio — sin `[Espacio]`, sin depender
de ningún asset propio (es un `Area2D` invisible). Pensada para salidas genéricas
(puertas, escaleras sin arte interactivo propio) que no necesitan la coreografía
completa de `stairs.gd`.

```gdscript
@export exit_direction        # UP/DOWN/LEFT/RIGHT — dirección fija del paso
@export walk_forward_distance # en píxeles; 0 = no camina, solo funde
@export fade_start_delay      # el fundido arranca A MITAD del paso, no al final
@export_file next_scene_path  # vacío = solo juega el paso, sin cambiar de escena
```

El paso (`Tween` sobre `global_position`) **no se espera** (`await`) antes de
lanzar el fundido — por eso el corte cae mientras Alice todavía se está moviendo,
no cuando termina.

Además tiene `spawn_point` (el `Marker2D` de `SpawnPoints` donde aparece en
la escena siguiente, como `SceneTransitionArea`) y, desde 2026-11-18,
**`walk_off_screen`** (apagado por defecto). Si está encendido, en vez del
paso, Alice camina sola en `exit_direction` hasta salir del encuadre: va con
el control bloqueado y sin física, así que cruza el borde del mapa, y la
cámara se queda quieta. Solo entonces se emite `walked_out` y empieza el
fundido. Sin `next_scene_path`, la escena hace su propio final al recibir
`walked_out`. La caminata es `Player.walk_off_screen(direction)`, a la
velocidad normal de Alice. Al llegar fuera de cuadro se queda quieta (idle)
antes de emitir `walked_out`. Además, **los pasos de Alice nunca suenan
mientras el negro de `FadeTransition` tapa más de la mitad**
(`Player.FOOTSTEP_MAX_FADE`): antes se oían en bucle durante el interludio
final del andén, porque seguía «andando» fuera de cuadro (2026-11-23). Úsalo en salidas que se leen como «irse del
sitio» (a la calle, por el borde del mapa), **no en puertas**, donde
funciona el paso con fundido.

### `SpawnPoint` (`global/spawn_point.gd`)
Un `Marker2D` de `SpawnPoints` con dos opciones: `walk_in` y `direction`
(UP/DOWN/LEFT/RIGHT). La escena que llega lo usa con
`SpawnPoint.arrive(player, marcador, mirada_por_defecto)`, sin `await`, desde
su `_place_at_spawn_point()`.
- Con `walk_in`, la cámara ya está en el punto y Alice empieza fuera de
  pantalla, por el lado contrario a `direction`. Entra caminando hasta el
  punto (`Player.walk_in_from_off_screen`), mira hacia `direction` y
  recupera el control. Si llega de otra escena, espera fuera de pantalla a
  que el negro del fundido se aclare (`FadeTransition.is_covering()`), para
  que la entrada se vea.
- Sin `walk_in`, aparece directamente en el punto mirando hacia `direction`.
  Un `Marker2D` normal también vale: aparece ahí, mirando hacia la dirección
  por defecto que pase la escena.

**Dónde está activado (2026-11-18):**
- `unknown_station.tscn`: `ExitToStreet` y `ExitToStreet2` tienen
  `walk_off_screen` y salen hacia arriba, a la calle. Sus
  `walk_forward_*` / `fade_start_delay` ya no se usan.
- `plaza.tscn`: `SpawnPoints/FromStreet` (635, 1274) tiene `walk_in` y
  entra hacia arriba. `leo_store.gd` lo pide al ir a la plaza
  (`GameManager.spawn_point = "FromStreet"` antes del interludio).
- `plaza_metro.tscn`: `SpawnPoints/FromPlaza` tiene `walk_in` (entra
  escalera abajo, hacia la derecha) y `ExitToPlaza` tiene `walk_off_screen`
  hacia la izquierda, sin `next_scene_path`: el final de la demo lo hace la
  escena al recibir `walked_out`.
- Sin activar, porque son puertas o escaleras: la tienda de Leo, el tren,
  el apartamento, la salida del metro a la calle y `MetroExit` (la subida
  del andén a la plaza).

### `BoundaryArea` (`global/boundary_area.gd` + `.tscn`)
Límite del mapa. Hereda de `InteractableArea`, pero **se dispara al pisarla**,
sin `[Espacio]` y sin mostrar etiqueta, como `ThoughtTrigger`. La escena la deja
en `collision_layer = 0` y `collision_mask = 2`, así que solo la ve el cuerpo de
Alice (`body_entered`) e ignora su `InteractionDetector`.

1. `lock_control()`. Si tiene `timeline_name`, lanza ese diálogo y espera a
   que termine. Si tiene `thought_lines`, muestra la **nube de pensamiento**
   (`ThoughtBox.say`) sin esperarla: se dispara al caminar, así que por
   la regla de la sección 6 no debe frenar con una caja de diálogo.
2. La hace caminar `push_distance` px en `push_direction`
   (UP/DOWN/LEFT/RIGHT, siempre **hacia dentro** del mapa) con un `Tween`.
3. La deja mirando hacia dentro y le devuelve el control. El empujón tiene que
   sacar su cuerpo del área para que vuelva a dispararse la próxima vez.

Se repite cada vez que vuelve al borde, salvo que `one_time_interaction` esté
activo. Emite `interacted` al empezar y `pushed_back` al terminar, por si la
escena quiere cambiar el `timeline_name` (por ejemplo, otro texto la segunda vez).
Las señales corren al instante, así que la escena puede cambiar
`thought_lines` en `interacted` y Alice ya piensa el texto nuevo (la entrada
de la plaza lo hace según la etapa, sección 15).
Uso: instanciar `boundary_area.tscn`, darle un `RectangleShape2D` propio a su
`CollisionShape2D` y fijar `thought_lines` (o `timeline_name`) y
`push_direction`. En la calle usan la línea "Mejor no me alejo más. Si me
pierdo más, no sabré volver." (antes era el timeline `street_boundary`, que se
borró).

**Sin acotaciones en la nube.** "(se detiene y mira hacia atrás)", "(mira las
vidrieras)" o "(mira a su alrededor)" funcionan en la caja de abajo, que es
una escena, pero en la nube se leen como si Alice pensara la acotación. Lo que
va en la nube es solo lo que piensa.

### `CharacterShadow` (`global/character_shadow.tscn`)
La sombra bajo los pies de cada personaje (2026-10-25): una elipse plana del
mismo color que las sombras de la calle (`shadow-tile`: negro al 29 %), para
que los personajes se apoyen en el suelo.
- Dos tamaños dibujados en Aseprite: `character_shadow.aseprite` (14×7,
  personas) y `character_shadow_small.aseprite` (10×6, gatos; `small = true`).
  No va centrada (`centered = false` + `offset` redondeado): con un tamaño
  impar (como el 7 de 14×7) caería en medio píxel y se vería borrosa.
- Va **como hija del sprite** del personaje, no del personaje, con
  `show_behind_parent`: así siempre se dibuja justo debajo del sprite (si fuera
  hermana, el y-sort podía ponerla encima). Se coloca sola al arrancar en la
  línea de los pies: el borde inferior del frame del sprite (contando su
  `offset`, que cambia por instancia) menos `feet_margin` (2 px), centrada ahí
  para que asome alrededor del calzado. Es `@tool`, así que se ve en el editor.
- Ya está en las plantillas, así que la tienen todos: Alice (`player.tscn`),
  `base_npc.tscn` (todos los de la hoja), `walking_npc.tscn` (peatones,
  trabajador del metro) y Wilson (`small`). El gato de la calle la tiene
  `small` como override de su instancia.
- Leo no la lleva: está detrás del mostrador, no se le ven los pies, y la
  sombra se dibujaría sobre el mostrador.

### `NpcTalkArea` (`global/npcs/scenes/npc_talk_area.tscn`)
`InteractableArea` para **cualquier personaje con el que Alice puede hablar**.
Es una escena heredada de `interactable_area.tscn` que ya trae el globito "..."
(`InteractionHint`), así ningún NPC que habla se queda sin él y no hay que
colocarlo a mano.

- **Dónde flota el globito:** es la posición del propio nodo `InteractionHint`.
  Se coloca arrastrándolo en el editor (la instancia tiene **Hijos editables**
  activado) y eso es lo que se ve en el juego. Antes había un export
  `hint_position` que pisaba esa posición al arrancar, así que mover el
  globito en el editor no servía de nada; los valores que tenía cada escena se
  pasaron a la posición del nodo (2026-10-25). Casi siempre el área está
  corrida respecto del NPC (está donde se para Alice para hablar), así que se
  ajusta por instancia para que quede 2 px sobre la cabeza.
- **El globito y el "[Espacio]" se turnan:** el globito avisa de lejos que se
  puede hablar; cuando Alice se acerca y aparece el cartel, el globito se
  esconde (`InteractionHint.set_suppressed`, conectado al
  `visibility_changed` del `Label`) y vuelve al alejarse. Antes salían los dos,
  uno encima del otro.
- Si la charla es de una sola vez (`one_time_interaction`), al usarla el
  globito se retira (`InteractionHint.retire()`) y no vuelve.
- **Personajes que se mueven:** si el área es hija de un nodo con
  `y_sort_enabled` (Wilson, el trabajador de la terminal, el gato de la
  calle), el globito entra en ese y-sort (`InteractionHint.use_depth_sorting`):
  baja a `z_index` 0, se ordena a la altura de los pies del personaje y se
  dibuja sobre su cabeza con `offset`. Así, si una pared o un árbol tapa al
  personaje, también tapa el globito. Antes tenía `z_index` 10 siempre y
  flotaba solo cuando Wilson pasaba por detrás de algo (en el baño, por
  ejemplo). Los NPCs quietos, cuya área cuelga de `InteractableDetectors`,
  siguen con el globito por encima de todo.
- **`set_hint_position()`** mueve el globito en tiempo de juego. Wilson lo usa
  porque su sprite cambia de alto: mientras maúlla, el globito va sobre el
  texto "MEOW!" (-26); sentado o caminando, justo sobre su cabeza (-21). Con
  una sola altura, el globito quedaba flotando lejos de él.
- La usan: los 8 NPCs de la calle, Leo, el oficinista y los dos chicos del
  metro, el trabajador, la chica sentada y el chico de auriculares de la
  terminal, y Wilson. La ventanilla de tickets no, porque es un objeto.
- Ojo con los `BaseNPC`: el dibujo está centrado en el nodo (no en los pies),
  así que la cabeza queda unos 15 px más arriba del origen, no 30.

### Orden de profundidad de los NPCs (y-sort)
Todos los NPCs se ordenan con faroles, bancos y árboles **por el mismo punto
que Alice: 7 px por encima de la base del dibujo** (sus pies). Alice lo
consigue con `offset (0, -9)` en su sprite de 32 px. En `base_npc.tscn` y
`walking_npc.tscn` el nodo raíz tiene `y_sort_enabled` y el sprite está en
`position (0, 9)` con `offset (0, -9)`: el dibujo queda donde siempre, pero
Godot ordena por la posición del sprite (porque el padre tiene y-sort), que
ahora cae en los pies. Antes ordenaban por el centro del dibujo, 9 px más
arriba que Alice, y un farol los tapaba antes de tiempo.

**Regla para subir o bajar un NPC dentro de su nodo** (sentados, la calle):
deja siempre `offset (0, -9)` y mueve el `position` del sprite:
`position.y = centro del dibujo + 9`. Por ejemplo, los de la calle tienen el
centro en -16 → `position (0, -7)`; los sentados en -20 → `(0, -11)`.
**No cambies solo el `offset`**: movería el dibujo sin mover el punto de
orden. Las sombras se recolocan solas.

**Excepción: sentado en una banca frontal.** La banca (tiles de
`AddonsSuperior`) se ordena por debajo de las patas, así que con el punto de
orden normal la banca tapa a quien está sentado. Ahí se baja el punto de orden
sin mover el dibujo, con el export **`sort_lower`** del `BaseNPC` (en la
raíz): suma esos píxeles al `position` del sprite y los resta al `offset`, y
recoloca la sombra. En la plaza, el chico de auriculares (`Teen`) y el del
periódico (`NewspaperReader`) tienen `sort_lower = 11`: raíz a y=502, punto
de orden a 522, por delante de la banca (512) y del seto (520). Antes se hacía
con un override de `position`/`offset` en el `Sprite2D` hijo, pero el editor
lo borró al guardar la plaza y los dos quedaron detrás de la banca.
Fuera de la plaza (2026-12-23, playtest «se ven por debajo del banco»), medido
quitando el sprite y contando cuánto se ve con cada valor: `sort_lower = 11`
en `ReadingSitDownNPC` (`metro_stations`), `SittingBoyNPC` y `SittingGirlNPC`
(`unknown_station`) y `BenchNewspaperNPC` (calle; con 8 ya bastaba), y `14` en
`BenchSittingNPC` (calle, banco de lado: hasta 13 lo tapa). La abuela de la
parada (`BusStopGrandmaNPC`) y los del vagón no lo necesitan.

### `RemarkInteractable` (`global/remark_interactable.tscn`)
Para lo que **parece interactivo pero tiene poco que contar**: NPCs
ambientales, puertas cerradas, la segunda máquina expendedora. Usa el mismo
"[Espacio]" de `InteractableArea`, y al pulsar muestra **una línea de Alice en
la nube de pensamiento** (`ThoughtBox.say(..., close_on_move = true)`). La
línea se escribe en la escena, sin `.dtl` propio.
- Cuesta una sola pulsación: el texto sale entero, Alice sigue caminando, y la
  nube se va sola, con Espacio, o en cuanto ella camina.
- El mismo Espacio que la cierra no la vuelve a abrir (250 ms de espera).
- Lo que tiene contenido de verdad (`first_timeline`, `timeline_name`) abre la
  caja de abajo, como cualquier `.dtl`.
- Historia: antes se llamaba `ThoughtInteractable` y mostraba el globo sobre
  la cabeza. Después usó la caja de abajo "aligerada" en tiempo real. Ambas
  versiones se reemplazaron por la nube (`ThoughtBox`).

- `lines`: las líneas propias, en orden y en bucle. Con `loop_lines = false`
  se queda en la última.
- `pool`: un `RemarkPool` compartido (`global/remarks/ambient_npc_pool.tres`,
  8 frases de los NPCs). Elige al azar y nunca repite la misma dos veces
  seguidas. Si hay pool, `lines` se ignora.
- `group_id` + `first_timeline`: **coherencia por tipo.** Objetos que se ven
  iguales comparten id (`vending`, `station_map`, `ad_column`). El primero
  que Alice prueba, sea cual sea y **en cualquier escena**, abre
  `first_timeline` (o dice `first_line`); los demás dicen sus `lines`
  ("Otra máquina..."). Lo recuerda `GameManager.seen_object_groups`.
- `timeline_name` (heredado) sigue funcionando: si la escena lo pone desde
  `interacted`, Espacio abre ese diálogo en vez de la línea.
- `speaker`: quién dice la línea (id del `.dch`, por defecto `alice`).
- **La gente de fondo no es `RemarkInteractable`:** usa `AmbientThought`
  (abajo). `RemarkInteractable` queda para objetos y puertas, donde es Alice
  la que decide mirar.

### `AmbientThought` (`global/npcs/scenes/ambient_thought.tscn`)
Para la **gente de fondo**, la que Alice no se anima a hablarle. Es un
`RemarkInteractable` (Espacio = una línea en la nube, rotando entre `lines`, o
una del `pool`), con dos diferencias:
- **Nada flota sobre el NPC.** Ni globito "..." ni "[Espacio]": el cartel del
  área base sigue mostrándose y escondiéndose en los momentos de siempre, pero
  invisible (`self_modulate.a = 0`), y su visibilidad maneja el aviso de Alice.
- **El aviso va sobre Alice:** una nubecita lavanda arriba a la derecha de su
  cabeza (`ThoughtNotice`, ver abajo). Dicen "a Alice se le pasa algo por la cabeza",
  no "esta persona habla". El jugador decide si lo lee.
- Alcance: círculo de 16 px alrededor del NPC, que toca el `InteractionDetector`
  de Alice (16 px delante de ella).
- Líneas: **1 o 2 cortas** por NPC. Cuatro seguidas ya es un monólogo.
- En un `WalkingNPC` va como hijo, así se mueve con él. Se llama
  `AmbientThought`, no `InteractableArea`, para que `street_zone_1.gd` no lo
  congele al pulsar (no hay conversación que esperar).
- **Historia:** primero la gente de fondo tuvo globito "..." (prometía una
  charla que no llegaba). Después, pensamientos automáticos al pasar cerca, sin
  Espacio: sumados a los avisos del suelo, la torre y los bordes, había nube
  todo el tiempo y era abrumador. Lo que funcionaba era que el jugador decida
  cuándo leer; solo faltaba que el aviso no prometiera nada.

### `ThoughtNotice` (`global/thought_notice.gd`, `global/thought_notice.aseprite`)
La nubecita de pensamiento sobre Alice. La crea y maneja `ThoughtBox`:
`ThoughtBox.set_notice(fuente, true/false)`. Varias fuentes pueden pedirla a la
vez y se ve mientras al menos una la pida.
- **Dibujo (15×13):** de la misma familia que el globito "..." de los NPCs
  (tamaño y contorno casi negro `121214`), pero es una nube con bultitos, en
  el lavanda de la nube grande (`d1b8ff`, con luz `efe6ff` y sombra `a58cd8`),
  y en vez de la colita de diálogo tiene dos burbujitas que bajan hacia su
  cabeza. Se lee como "es de ella", no del NPC. (Antes eran tres puntitos
  dibujados por código; se veían raros.)
- **Se dibuja en pantalla, no en el mundo:** vive en la capa de las burbujas de
  `ThoughtBox` y copia cada frame la transformación de Alice en pantalla (zoom
  incluido). En el mundo, el `CanvasModulate` de la calle (`SunFilter`, cálido)
  la teñía de rosa, y paredes y techos la podían tapar.
- Arriba a la derecha de la cabeza (`BASE_POSITION` = (10, −24)), no encima:
  encima suele estar la persona a la que Alice mira.
- Aparece con un pop, flota 2 px, y se apaga con un fundido. Desde el
  2026-11-14 (playtest) el pop es un pulso claro (crece hasta 1,6× y vuelve
  a 1, `POP_SCALE`) y, mientras siga visible, da un pulso suave (1,25×,
  `PULSE_SCALE`) cada 3,5 s (`PULSE_EVERY`). Solo escala, nunca color. Al pulsar Espacio
  se apaga y suben las burbujas de verdad hacia la nube.
- **Nunca mientras se prepara o se muestra un pensamiento** (`_refresh_notice`
  mira `_starting` e `is_showing()`, y se vuelve a evaluar al empezar y al
  terminar cada `say()`). Al pulsar Espacio con una nube en pantalla, entre el
  pensamiento viejo y el nuevo hay ~0,2 s sin timeline (suben las burbujas), y
  el área volvía a pedir el aviso: la nubecita asomaba un instante. Además
  espera 0,12 s (`SHOW_DELAY`) antes de aparecer, para no parpadear nunca.
- **Playtest (2026-11-14):** el tester dijo que la gente de fondo de la plaza
  (guitarrista, señora de las palomas, pareja, lector) "no respondía".
  Comprobado en el juego: con Alice al lado, la nubecita sale y Espacio
  muestra su línea, desde abajo y desde los lados. El problema es que es
  discreta (15×13, 1 px de vaivén) y, si el NPC está justo encima, se
  confunde con su cabeza. Se resolvió con el pulso y el vaivén de 2 px
  (arriba); el "[Espacio]" la primera vez se descartó.

**Regla de coherencia:** si un tipo de objeto responde en algún lugar,
responden todos los que se ven igual. Si un tipo no tiene contenido en ningún
lado (bancos, papeleras, plantas, farolas, grafitis, buzones, hidrantes), no
responde ninguno.

### `AnxietyPuzzle` (`global/anxiety_puzzle/`) — el Rompecabezas de la Ansiedad
Minijuego para los momentos en que Alice se bloquea: tiene que armar su
respuesta eligiendo palabras desordenadas antes de quedarse en blanco.

- **Datos:** cada puzzle es un `AnxietyPuzzleData` (`.tres`): `phrases`
  (clave del resultado → palabras en orden), `extra_words` (distractores que
  no llevan a ningún lado), `prompt`, `time_limit` (20 s) y
  `mistake_penalty` (1,5 s).
- **Idiomas:** las palabras *son* el puzzle, así que no se traducen una a una
  (en inglés la frase tiene otro orden y otro número de palabras). Cada
  `.tres` en español tiene su versión `*_en.tres` al lado, enlazada en
  `translations` (`{"en": ...}`); `run()` elige la del idioma actual con
  `for_current_language()`. Las claves de `phrases` tienen que ser las mismas
  en las dos versiones, porque el timeline ramifica por ellas. Ver §12.
- **Cómo se juega:** las palabras de todas las respuestas, los distractores y
  "(...)" flotan mezclados (`ThoughtWord`: texto m3x6 sin caja, flota a su
  ritmo y tiembla más cuanto menos tiempo queda; la que tiene el foco se
  pinta amarilla y se queda quieta). Flechas para moverse, Espacio o clic
  para elegir. Cada palabra elegida va a la frase de abajo. Si ninguna
  respuesta empieza así, la frase tiembla en rojo, se desarma, todas las
  palabras se vuelven a mezclar en sitios nuevos y se pierde
  `mistake_penalty`. "(...)" o quedarse sin tiempo devuelven `"silence"`.
- **Pistas** (con 12 s y sin ayuda era casi imposible adivinar la frase):
  arriba se muestra `prompt`, un pensamiento de Alice que dice *qué* podría
  decir pero no *cómo* ("¿Le digo la verdad... o que estoy bien?"). Y
  después de cada error, la primera palabra de cada respuesta parpadea en
  amarillo mientras las palabras se reacomodan.
- **El reloj corre desde que aparecen las palabras** en los puzzles reales
  (estación y Leo). Abajo sigue la línea fija con los controles ("Flechas:
  elegir · Espacio: decir · (...): callarse"). Antes esperaba a la primera
  tecla, porque en el tercer playtest el tiempo se acababa antes de entender
  cómo se jugaba; ahora eso lo enseña el ensayo del espejo (`relaxed`, sin
  reloj), así que la presión empieza en el acto.
- **Pensamientos que cambian** (feedback de un comentario en YouTube): en los
  puzzles reales (no en el espejo), cada 1,4–3,2 s (más rápido cuanto menos
  tiempo queda, con un margen al azar para que no tenga ritmo) un distractor
  se desvanece y vuelve como otro pensamiento en casillas libres donde quepa
  con su margen (desde 2026-12-23; si ningún texto cabe, vuelve el mismo donde
  estaba). Ninguna otra palabra se mueve y el foco no cambia. Solo cambian los
  distractores: las palabras de las respuestas y "(...)" nunca cambian, así
  que el puzzle siempre se puede resolver. La palabra con el foco tampoco
  cambia (es la que Alice está agarrando). Los pensamientos salen de los
  `extra_words` del puzzle más `INTRUSIVE_THOUGHTS` en `anxiety_puzzle.gd`
  ("¿Me puedo ir a casa?", "Me tengo que ir.", "Todos me miran."...), que
  pasan por `tr()` y están traducidos en `game_text.csv`. Uno de ellos ya
  está en la nube al abrir (`INTRUSIVE_AT_START`). Elegir uno es un error
  como cualquier distractor.
- **Dónde cae cada palabra: cuadrícula invisible** (2026-12-23, decisión del
  usuario tras el playtest; antes `_place_word` las tiraba en sitios libres al
  azar y las flechas no tenían orden: desde «metro», derecha iba a «mañana»,
  más arriba, y no a «número?», en su fila). La nube es una cuadrícula de
  `GRID_COLUMNS` × `GRID_ROWS` (12 × 4, casillas de ~87 × 85 px).
  `_scatter_words` coloca primero las palabras más anchas: cada una ocupa
  tantas casillas seguidas de una fila como necesite para su anchura más
  `WORD_MARGIN` (32 px, medio a cada lado), en un tramo libre al azar
  (`_drop_in_free_cells`), con un sitio al azar dentro del tramo y un pequeño
  desnivel vertical que nunca deja menos de `MIN_ROW_GAP` (20 px) entre filas.
  Así el margen se cuenta desde el borde de la palabra y nunca quedan dos
  pegadas. Siempre sobran casillas vacías (el puzzle más cargado, `plaza_lia`,
  usa como mucho 36 de 48). `_grid` dice qué palabra tiene cada casilla y
  `_cells_of` las casillas de cada palabra. Comprobado en los 24 puzzles
  (español e inglés), 200 colocaciones cada uno más 20 cambios de pensamiento
  cada 10: hueco mínimo 32 px en horizontal y 20 px en vertical, ninguna
  palabra sin sitio ni fuera de la nube, y desde cualquier palabra se llega a
  todas con las flechas. Tras un error se vuelve a colocar todo. Si una
  palabra no encontrara sitio, `_unplaced` lo cuenta y sale un aviso.
- **Aviso sin distractores:** si un puzzle real llega sin `extra_words`,
  `run()` lo avisa con `push_warning`. El editor se los borró más de una vez
  (la última, en el commit del espejo).
- **Ojo con el editor:** al guardar los `.tres` de los puzzles desde Godot se
  perdieron una vez los `extra_words` (y el commit los llevó así). Si en el
  juego no aparecen los distractores, revisa que la línea siga en el
  archivo.
  Los bordes se cierran con una viñeta pixelada (`anxiety_vignette.gdshader`).
- **Desde Dialogic:** la timeline emite `[signal arg="anxiety_puzzle:<id>"]`
  y después ramifica con `if {anxiety_result} == "<clave>":`. La escena decide
  qué puzzle es cada id (un diccionario `ANXIETY_PUZZLES` en `leo_store.gd` y
  en `unknown_station.gd`) y llama a
  `AnxietyPuzzle.play_from_dialogic(self, data)`. Esa función pone
  `Dialogic.paused = true` dentro del handler de la señal: Dialogic no pasa al
  siguiente evento hasta que vuelve a `false` (`DialogicGameHandler.handle_event`
  hace `await dialogic_resumed`). Instancia el puzzle, hace `await
  puzzle.run(data)`, guarda el resultado con
  `Dialogic.VAR.set_variable("anxiety_result", ...)` y reanuda.
- **`hint_from_start`** (tutorial): la primera palabra de cada respuesta
  parpadea apenas abre el puzzle, no solo después de un error. Lo usa el
  primer ensayo del espejo (`practice_store`).
  `anxiety_result` está declarada en las variables de Dialogic
  (`project.godot`).
- Es una `CanvasLayer` en la capa 2: por encima de la caja de Dialogic (capa
  1, así el clic no lo atrapa su capa de input) y por debajo del fundido.
- **Frase que no lleva a ningún lado:** la frase tiembla en rojo,
  "No... así no." sale **arriba, en lugar de la consigna**, durante 1,2 s
  (`_show_stumble_line`) y las palabras se reacomodan enseguida, sin dejar
  de poder elegir. Entre el 2026-11-15 y el 2026-11-17 salía grande en el
  centro y tapaba la selección, y al usuario le pareció injusto tras un
  error. Si llegan dos errores seguidos, la consigna vuelve solo cuando acaba
  el último (`_stumble_token`). **Solo cuando se acaba el tiempo** sale la
  frase grande en el centro (`_show_center_line`, 72 px).
- **Al abrir ya hay una palabra elegida** (2026-11-14, playtest: "al empezar
  no hay ninguna palabra seleccionada"): la primera de la fila de arriba,
  nunca "(...)" (`_focus_first_word`). Lo mismo tras un error. Tras elegir una
  palabra, el foco pasa a la más cercana a la elegida (`_focus_after_pick`):
  en su fila si queda alguna, si no en la fila con palabras más cercana
  (abajo primero si empatan); "(...)" solo si es la última.
  Para que el Espacio de cerrar el diálogo anterior no la diga sin querer,
  Espacio no hace nada los primeros `OPEN_GRACE` (0,5 s) tras el fundido.
  Antes no había foco hasta la primera flecha.
- **Flechas predecibles** (2026-12-22): `_input` intercepta las flechas antes
  que la GUI (la navegación de foco de Godot saltaba a palabras inesperadas)
  y `_word_towards` decide con la cuadrícula: izquierda/derecha recorren
  **solo su fila**;
  arriba/abajo van a la siguiente fila con palabras en esa dirección, a la más
  cercana en horizontal. La flecha contraria a la última vuelve a la palabra
  de la que venías si sigue ahí (`_came_from`/`_came_to`). Al final de una
  fila, o arriba del todo y abajo del todo, el foco no se mueve. Todo usa
  `base_position`, así que el balanceo y el temblor no cambian la elección.
  (Antes, una puntuación por distancia en cualquier dirección, primero entre
  centros y luego entre bordes, que seguía eligiendo palabras de otra fila.)
- **El tiempo se nota sin reloj** (2026-11-14): además de la viñeta que se
  cierra y los pensamientos que cambian más rápido, la viñeta **late** como
  un corazón (doble golpe, `_heartbeat_pulse`): de 1 a 2,1 latidos por
  segundo (`BEAT_RATE`) y más hondo cuanto menos tiempo queda (`BEAT_DEPTH`,
  uniform `beat` del shader). Las palabras tiemblan hasta 2 píxeles de arte al
  final (`MAX_JITTER` 6 px de pantalla en `thought_word.gd`; antes 3).
- **Cuando se acaba el tiempo** (2026-11-14): `_run_out_of_time()` hace que
  las palabras bajen y se desvanezcan (0,5 s) y luego muestra **en el centro**,
  igual que la de fallo (desde el 2026-11-15), una frase de `TIME_OUT_LINES`
  (8 de Guion: "(Se queda en blanco.)", "(Un nudo en la garganta. Nada.)"...),
  al azar y nunca la misma que la vez anterior en cualquier puzzle
  (`_next_time_out_line`, con una `static var`). Tras `TIME_OUT_HOLD` (1,4 s)
  devuelve `"silence"`. Antes el puzzle se cerraba de
  golpe y el tester creyó que el juego no registraba sus pulsaciones. Elegir
  "(...)" sigue cerrando directamente.
- **"Bueno... gracias." con Leo es a propósito:** es la respuesta `"leave"` de
  `leo_number` (dos palabras: Alice se despide sin pedirle el número), con su
  rama en `leo_store_checkout.dtl`. No es un fallo.
- **`relaxed`** (ensayo): sin reloj, sin viñeta que se cierra y sin perder
  tiempo por error. Solo se sale eligiendo una frase o "(...)". Lo usan los
  tres ensayos del espejo.
- **El ensayo del espejo es el tutorial.** Antes de salir, Alice practica
  frente al espejo del baño (`apartment/bathroom_glass`), con tres puzzles
  `relaxed` en `scenes/prologue_scene/puzzles/practice_*.tres` que lanza
  `apartment.gd`. Cada uno enseña una cosa y sube un poco la dificultad:
  1. `practice_store`: "¿Tienen comida para gatos?". Tres palabras, sin
     distractores, con `hint_from_start`. Enseña a armar una frase.
  2. `practice_directions`: "Perdone, ¿dónde está el metro?", con
     distractores y una respuesta torpe, `fumble` = "¿Dónde estoy yo?", a la
     que Alice se ríe de sí misma. Enseña que equivocarse tiene respuesta.
  3. `practice_are_you_ok`: "¿Estás bien?", con `truth` ("No mucho, la
     verdad."), `lie` ("Sí, estoy bien.") y el silencio, que tiene su propia
     respuesta ("Callarse también es una respuesta. Supongo."). Enseña que
     callarse es una opción real, y anticipa la pregunta de Leo.
- **Los puzzles reales son más difíciles** porque el espejo ya enseñó la
  mecánica: el trabajador tiene 18 s, "¿Estás bien?" de Leo 15 s y el del
  número 14 s, los tres con 2 s por error y dos distractores más que antes.
  Si resultan demasiado duros, se ajustan en sus `.tres` (`time_limit`,
  `mistake_penalty`, `extra_words`).
- **Guiños al ensayo:** si falla con el trabajador, Alice piensa "En el
  espejo era más fácil...". Cuando Leo pregunta "¿Estás bien?", antes del
  puzzle: "(la pregunta del espejo... pero el espejo no la miraba así)".
- **Cuándo usarlo** (regla de diseño): la primera interacción importante con
  cada personaje, las confesiones (pedir un número, admitir que no sabe su
  dirección) y la respuesta siguiente a un error social (si en un menú
  normal eligió mentir o callarse). El resto son menús normales, para no
  gastar la mecánica.

### `ThoughtTrigger`
Pensamiento espontáneo de Alice. Se dispara al pisar el área, o desde código
con `show_thought(player)`, que se puede esperar:

```gdscript
await thought_trigger.show_thought(player)
```

Muestra sus líneas (`thought_lines`, o `thought_text` si no hay) en la **nube
de arriba**, con `ThoughtBox.say`. `display_duration` es la base en segundos de
cada línea, a la que se suma un poco por letra. Con `monitoring = false` solo
se dispara desde código. Con `wait_for_current` espera a que termine la nube
que esté en pantalla, en vez de reemplazarla. Con `skip_visits` ignora las
primeras entradas: con 1, solo salta la segunda vez que Alice pasa ("Ya pasé
por aquí. Creo.").
- Antes dibujaba un globo de texto sobre la cabeza de Alice, en una
  `CanvasLayer` propia. Se quitó para que el juego tenga solo dos lenguajes:
  abajo conversación, arriba mente.

### `LightsContainer`
Parpadeo aleatorio de luces + `fade_out_lights(duración)` y `turn_off_lights()`.
Hoy solo lo usa el vagón (`metro_train_interior`), con parpadeo real y la
cutscene del sueño. Las estaciones ya no lo llevan (tenían la lista vacía).

### `PassingTraffic` (`global/traffic/`) — coches que pasan
Pieza reutilizable (2026-12-25, de momento solo en la calle de Rosa): de vez en
cuando un vehículo cruza la calle por uno de sus carriles.
- **Carriles:** cada `Path2D` hijo de la instancia es un carril, y se recorre
  del primer punto al último (el sentido es el del dibujo). Se dibujan en la
  escena con los dos extremos fuera de los límites de la cámara, con sitio
  para medio coche y sus faros (unos 110 px), para que nunca aparezca ni
  desaparezca a la vista. El código no tiene ninguna coordenada.
- **Exports:** `vehicles` (lista de `SpriteFrames`; la escena trae los nueve),
  `min_gap`/`max_gap` (8 y 20 s entre pases), `first_gap_max` (6 s hasta el
  primero), `speed` (150 px/s) y `speed_variation` (±20 % en cada pase),
  `lane_gap` (40 px mínimos entre parachoques) y `running` (apagarlo para un
  momento sin tráfico). Señal `vehicle_started(vehicle, lane)`.
- **Reglas:** un pase cada vez; nunca el mismo vehículo dos veces seguidas;
  dentro de un carril un coche nunca alcanza al de delante (si con su
  velocidad lo alcanzaría, va más despacio o prueba el otro carril; si no cabe
  en ninguno, lo intenta 1,5 s después). Probado a ritmo forzado (un pase cada
  1–2,5 s, 27 pases): sentidos correctos, ninguna repetición, distancia mínima
  entre parachoques 38–43 px.
- **Orden y colisión:** los coches son hijos con y-sort de la pieza (su origen
  es el centro de abajo del dibujo, donde las ruedas tocan el suelo), así que
  la instancia va donde se ordenan los personajes (`MiddleLayer`). No tienen
  colisión: solo para calzadas que Alice no pisa. No usan la capa de
  visibilidad 20.
- **Vehículo** (`passing_vehicle.tscn`/`.gd`, `PassingVehicle`): un
  `AnimatedSprite2D` con la animación `west` o `east` según el sentido, un
  halo cálido en el faro y uno rojo en la luz trasera, y dos `PointLight2D`
  que solo alumbran la capa de luz 2 (el suelo, como `RoadLight`): una mancha
  suave delante (energía 0,7) y un brillo rojo discreto detrás (0,45). No
  alumbran ni a Alice ni los objetos de la acera.
- **Sonido** (2026-12-28): cada coche lleva un `AudioStreamPlayer2D`
  (`Engine`, bus `SFX`) con un bucle de ruedas. Se oye desde el centro de la
  pantalla: sube al acercarse, baja al alejarse y pasa de un lado a otro.
  Grupo **Sound** de exports de la pieza:
  - `sounds`: un bucle por vehículo, en el mismo orden que `vehicles`
    (`sounds[i]` va con `vehicles[i]`); un hueco vacío o una lista más corta
    usa `default_sound`. Sin ninguno, el coche pasa en silencio. Los bucles
    necesitan **Loop** en su importación.
  - `sound_volumes_db`: el volumen de cada bucle con el coche en el centro,
    en el mismo orden (si falta, `default_sound_volume_db`, −12).
    `sound_volume_db` (0) se suma a todos: un solo mando para subir o bajar
    todo el tráfico de oído.
  - Curva de distancia de Sonido, calculada en `passing_vehicle.gd` (la de
    Godot está apagada con `attenuation` 0): ganancia
    1 / (1 + (d / `sound_half_distance`)²) × el fundido a silencio de los
    últimos `sound_fade_width` px antes de `sound_max_distance` (230, 500 y
    900 px: −6 dB a 230 px, −12 a 400, silencio a 900). d es la distancia al
    centro de la pantalla, vertical incluida.
  - `sound_panning` (0,6): cuánto se va a un lado.
  - `AudioStreamPlayer2D` reparte un mono centrado a partes iguales entre
    los dos canales, y cada uno queda 6 dB por debajo del archivo (medido en
    4.7). `CENTRE_PAN_DB` (+6,02) lo compensa: centrado, cada canal suena al
    volumen pedido.
  - `pitch_variation` (±5 % de tono por pase, para que no suenen iguales) y
    `pass_pitch_drop` (6 %: el tono baja un poco al pasar de largo; la
    muestra aprobada no lo tenía, se quita con 0).
  - `sound_fade_distance` (100 px): en los primeros y últimos 100 px del
    carril el bucle entra y sale con un fundido, así que nunca empieza ni
    acaba de golpe. Cada coche empieza el bucle en un punto al azar.
  - El volumen también baja con el negro de `FadeTransition` (su nueva
    `coverage()`), así que al cambiar de escena se apaga con la imagen en vez
    de cortarse. Con el árbol en pausa, coche y bucle se paran y siguen
    después.
  Bucles (Sonido, `audio/sfx/`): `car_tyres_1` a −12 dB (sedán, taxi, SUV,
  ranchera, monovolumen), `car_tyres_2` a −13 (hatchback, micro) y
  `car_tyres_heavy` a −11 (furgoneta, pickup). Medido en la calle de Rosa
  (RMS en ventanas de 0,5 s, Master silenciado), el máximo de cada pase
  respecto a los grillos (−36,3 dB): junto al café, carril de arriba +0,8 /
  0 / +1,8 dB (la muestra aprobada tenía +1,7 / +0,6 / +2,8 en el centro
  exacto) y carril de abajo −0,1 / −1,1 / +0,5; en la acera alta −1 y −2,4;
  en el mirador −9 y −10. Al aparecer y al irse, 20 dB o más por debajo del
  máximo. Pausa: silencio y vuelve. Al cambiar de escena baja a silencio en
  0,9 s, y no queda ningún reproductor sonando.
- **Arte:** `global/traffic/assets/*.aseprite` (sedán azul, taxi, hatchback
  rojo, SUV negro, furgoneta blanca, micro verde, pickup marrón, ranchera
  blanca y monovolumen verde), del pack *TopDown Vehicles* de MinZiin (CC BY
  4.0, ver `CREDITS.md`). Cada archivo tiene los 12 fotogramas a 12 fps de cada
  sentido en dos tags, `west` y `east` (el pack dibuja los dos lados aparte, no
  son espejo), recortados al contenido. Se importan con el importador
  SpriteFrames de AsepriteWizard. Para añadir otro: su `.aseprite` con esos dos
  tags y añadirlo a `vehicles`.

### Iluminación estándar del metro (`global/lights/`)
Desde el 2026-11-18, todas las estaciones de metro usan la misma luz
(variante «A′» del andén de la plaza, elegida por el usuario): luz pareja y
legible, sin puntos quemados por solapamiento ni agujeros negros. La usan
`metro_stations`, `unknown_station` y `plaza_metro`. **El vagón
(`metro_train_interior`) no**: sus luces son la del túnel por las ventanas
y las anima la cutscene del sueño.

- **`global/lights/metro_lamp.tscn`**: una `PointLight2D` con
  `light_fluorescent.tres` (degradado radial de caída rápida), color
  (0.85, 1, 0.97), energía 0.45, escala (2, 1.6). **Una instancia por lámpara
  pintada** (el tile de lámpara de `metro_assets_sheet`, atlas (14..17, 1)),
  dentro de `LightsContainer`. En la instancia solo se cambian `position`,
  `scale` y `energy` (son de la raíz: no hace falta Editable Children).
- **Posición:** centro de la lámpara + 38 px hacia abajo, para que el charco
  caiga en el suelo. Excepción: las lámparas de la pared alta sobre las vías
  (andén de la plaza) van casi en la lámpara (+13 px).
- **Tamaño según la vecina:** el radio visible es ≈ 38,4 px por unidad de
  escala. Con `d` = distancia a la lámpara más cercana:
  - si `d` ≥ 140 px: escala x = clamp(0,45 × d / 38,4, 2, 4);
  - si `d` < 140 px (lámparas muy juntas): escala x = 0,45 × d / 38,4, sin
    mínimo, para que no se solapen;
  - escala y = 0,8 × x (en la pared alta sobre las vías, ≈ 0,6 × x);
  - energía 0.45 si la escala x ≤ 2,5; 0.4 si es mayor.
- **Relleno base:** el `DarkFilter` (`CanvasModulate`) de cada estación en
  azul pizarra **(0.6, 0.65, 0.74)**. El relleno viene de ahí, no de sumar
  halos grandes.
- `light_soft_wide.tres`: versión ancha y suave para luces que no son
  lámparas (la del tren y la de la escalera en `plaza_metro`).
- **No son lámparas y no siguen la regla:** `SignLight` (el resplandor del
  cartel) y `GreenTurnstileLight` (la usa `turnstiles.gd`: no cambiarle el
  nombre ni sacarla de `LightsContainer`).
- Para una estación nueva: una `MetroLamp` por lámpara pintada, con la
  regla de arriba, y el `DarkFilter` con el color estándar.


### `WalkingNPC` (`global/npcs/scripts/walking_npc.gd`)
`CharacterBody2D` para un NPC que camina de un punto A a un punto B en una
cutscene. Misma lógica de animación por dirección que `Player`
(`idle_`/`walk_` + `front`/`back`/`side`), pero **sin** input ni física propia
— el movimiento lo decide quien lo controla.

```gdscript
npc.face_direction(direction)         # gira y aplica el idle correspondiente
await npc.walk_to(target_position)    # Tween en línea recta + animación walk_*

# El propio NPC decide a dónde ir — la escena solo le pasa "el objetivo".
npc.resolve_approach_point(target_position)

npc.start_patrol()        # ronda por patrol_points (se coloca en el primero)
npc.stop_patrol()         # se para donde está, también a mitad de tramo
npc.start_patrol(true)    # vuelve a la ronda andando desde donde está
```

**`pause_near_player`** (px, 0 = nunca): si Alice se acerca a esa distancia
mientras camina, el NPC pausa su tween, la mira, y sigue cuando ella se aleja
`PAUSE_HYSTERESIS` (12 px) más. Lo usan el gato de la calle (20 px) y, en la
plaza, el guardia, la corredora y los dos paseantes (24–44 px): los peatones
de la calle no se paran por cercanía, solo cuando Alice pulsa Espacio (ver
la calle).

**Después de hablar sigue su camino (2026-12-24):** antes, al acabar la
charla, `pause_near_player` lo volvía a parar porque Alice seguía al lado, y
parecía que esperaba algo más. Ahora cada `InteractableArea` hija del NPC (su
`AmbientThought`, su zona de conversación) cuenta como hablarle: cuando acaba
(`remark_finished` en un comentario, `Dialogic.timeline_ended` en una
conversación) el NPC llama a `ignore_player_for(ignore_player_after_talk)`
(export, 4 s por defecto; 0 = como antes). Durante ese tiempo, y después
hasta que Alice se aleja más de `pause_near_player + PAUSE_HYSTERESIS`, no se
para por ella. El paso se reanuda en el siguiente tick de física, así que la
calle, que lo congela durante la charla, devuelve antes su animación. Aun
ignorándola no la atraviesa: si Alice está justo delante en su camino
(menos de 16 px por delante y 9 px a los lados), espera mirando hacia donde
va y sigue en cuanto ella se aparta. Una escena puede llamar a
`ignore_player_for(segundos)` por su cuenta.

**Reposo lateral:** los peatones y el gato tienen un tag `idle_side` de un solo
frame en su `.aseprite` (el frame 5, el paso con las piernas juntas del
`walk_side`). Mientras está detenido, el NPC sigue mirando a Alice si ella lo
rodea. Si un sprite no tiene el reposo de esa dirección, `face_direction` usa
`idle_front`, y si tampoco existe, detiene el sprite, para que nunca quede
caminando en el lugar.

`resolve_approach_point()` es lo que hace configurable el destino **desde el
NPC**, no desde la escena que lo llama:

```gdscript
@export use_fixed_approach_point   # true: ignora el target y usa su propio marcador
@export approach_offset            # false (por defecto): target + este offset
```

Si añades un hijo `Marker2D` llamado **`ApproachPoint`** al NPC, ese es el punto
fijo que se usa con `use_fixed_approach_point = true` — colócalo donde quieras
en el editor, relativo a dónde arranca el NPC. Es opcional: si no existe, el
switch simplemente no hace nada (`get_node_or_null`, mismo patrón defensivo que
`has_animation()`).

Para un NPC simple, instáncialo directo (como hace `worker_npc.tscn`) y ponle
su propio `SpriteFrames` + opcionalmente su `ApproachPoint`. Para uno con
comportamiento extra, haz `extends "res://global/npcs/scripts/walking_npc.gd"`
— mismo patrón que `InteractableArea`.

> **No es para todo movimiento de NPC.** Wilson (`scenes/prologue_scene/wilson/wilson.gd`)
> usa `NavigationAgent2D` para perseguir a Alice esquivando obstáculos — un
> mecanismo distinto (pathfinding, no un punto fijo). No lo fuerces dentro de
> `WalkingNPC`; si aparece un tercer NPC con pathfinding, esa lógica se
> extrae aparte, no aquí.
>
> La animación `meowing` de Wilson lleva el texto "MEOW!" dibujado en los
> cuadros, así que `wilson.gd` pone `flip_h = false` al entrar en ese estado.
> Si no, heredaba el volteo del último paso de lado y el texto salía espejado.

---

## 6. Diálogos (Dialogic)

### ¿Caja o nube?
**Abajo, conversación; arriba, la mente de Alice.**
- **Caja de abajo** (style `dialogue`): todo lo que viene de un `.dtl`, es
  decir conversaciones y monólogos (los íntimos, sin retrato). Frena a Alice y
  pide Espacio. Las ilustraciones aparecen solo acá.
- **Nube de arriba** (style `thought`, `ThoughtBox`): los pensamientos del
  suelo (`ThoughtTrigger`), los bordes del mapa (`BoundaryArea`) y las líneas
  de objetos inertes y NPCs de fondo (`RemarkInteractable`). Nunca frena y se
  va sola.
- **Interludio en negro** (`FadeTransition.transition_with_interlude`): solo
  para saltos de lugar o de tiempo.
- No se cambia de layout a mitad de una conversación: un pensamiento de Alice
  dentro de una escena va en la caja de abajo, como monólogo. Si alguna vez
  hace falta, en un `.dtl` existe `[style name="Thought"]` ...
  `[style name="Dialogue"]`.
- Reglas descartadas, para no repetirlas: "si aporta a la historia, caja; si
  es suelto, globo" (parecía arbitrario y el globo se leía peor) y "todo lo de
  Espacio en la caja de abajo" (demasiadas pulsaciones para objetos inertes).

- Personajes en `dialogic/characters/*.dch`, diálogos en `dialogic/timeline/**/*.dtl`

### Colores de personaje (2026-12-18)
El nombre sale en la caja con el campo `color` de su `.dch` (Dialogic lo hace
solo: `name_label_use_character_color`). Los subtítulos de la canción de Clara
leen ese mismo campo, así que **el `.dch` es la única fuente**: no copies el
color a otro sitio.

| Personaje | Color | Por qué |
|---|---|---|
| Alice | `#C18AEB` lavanda | Solo suyo: nadie más usa tonos lila |
| Leo | `#F0974A` naranja | Su delantal |
| Clara | `#FF6461` coral | Su cinta; cálido sin confundirse con Leo |
| Lía | `#F7CF3E` amarillo | Su chubasquero |
| Mamá de Lía | `#E58FB4` malva rosado | Su ropa |
| Trabajador del metro | `#5FB8D4` azul | Su uniforme |
| Wilson | `#E9E2D0` crema | |
| Rosa (aún sin `.dch`) | `#FFB3D9` rosa claro | Distinto del malva de la madre de Lía y del coral de Clara |
| Todos los secundarios | `#BDBDBD` gris neutro | Uno solo para todos: el color marca a los importantes |

Todos tienen al menos 6,5:1 de contraste sobre la caja (Clara es el más justo),
y los protagonistas se distinguen entre sí también con daltonismo rojo-verde.
Un personaje nuevo con nombre propio necesita un color nuevo que cumpla eso; uno
de fondo usa el gris. Clara muestra `{ClaraName}`: «Chica de la guitarra»
(traducida con `tr()`) hasta que se presenta, en su coral en ambos casos.
- Se lanzan con `Dialogic.start("identificador")`
- **Formato de línea:** siempre `personaje: texto`, con el identificador del
  `.dch` (`alice`, `metro_worker`, `wilson`). Las acciones van igual, entre
  paréntesis: `alice: (suspira)`. Sin los `:`, Dialogic muestra la línea entera
  como narración (literalmente "alice (suspira)"); con un nombre que no existe
  (`Guardia:`) se inventa un personaje temporal en vez de usar el real.
- **Acotaciones de otros = narración.** Lo que hacen Wilson u otras personas no
  lleva nombre: la línea va sin `personaje:`, entre paréntesis y con mayúscula,
  `(Wilson maúlla, impaciente.)`. Dialogic la muestra sin la etiqueta de
  nombre. Antes iban como `wilson: maúlla...` y parecía que hablaba el gato.
  Ojo: en una línea de narración **no uses `:`**, porque Dialogic tomaría lo que
  hay antes como nombre de un personaje temporal.
- **Cada pulsación tiene que aportar algo.** Una acción de Alice no va sola en
  su línea: va delante de lo que dice (`alice: (revisa el interior) Auriculares...
  no están.`). Las pausas que importan se mantienen sin pedir otra pulsación,
  con `[pause=0.8]` dentro de la línea (`alice: ...[pause=0.8] No. Mejor no.`).
  Si el jugador pulsa durante la pausa, se salta como el resto del texto. Así el
  ordenador pasó de 18 a 12 pulsaciones, la mochila de 13 a 8, y el resto en
  proporción, sin perder ningún silencio con función.
- Mantener Espacio pulsado no avanza más de una línea, porque Dialogic usa
  `is_action_just_pressed`.

> **⚠️ El identificador lo decide Dialogic, no tú.** Al reescanear, registra el
> nombre del archivo pelado (`unknown_station_worker`) y solo añade el prefijo de
> carpeta si hay colisión (`metro/ticket_store`). Mira siempre `dtl_directory`
> en `project.godot` para saber el nombre real.
> Si borras un `.dtl` y lo vuelves a crear o restaurar, Dialogic lo registra
> de nuevo **con el nombre corto** (`test_tv` en vez de `apartment/test_tv`), y
> la escena que lo llamaba por el nombre viejo da "There was an error loading
> this timeline". Después de restaurar, revisa `dtl_directory` y **cambia la
> escena al nombre nuevo**. No corrijas `project.godot` a mano con el editor
> abierto: el editor guarda su copia en memoria y lo vuelve a pisar. Así
> quedaron `test_tv`, `rotten_food` y `elevator` en la casa.

**Comunicación diálogo → juego:** el evento `[signal arg="lo_que_sea"]` llega a
`Dialogic.signal_event`. `GameManager`, `pickable_item`, `lamp_interactable` y
`wilson` están escuchando.

> **⚠️ `Dialogic.timeline_ended` es global**, no por diálogo. Conéctate siempre
> con `CONNECT_ONE_SHOT` o comprobando cuál terminó, o cualquier diálogo
> disparará tu callback.

### Ilustraciones de Alice (retratos)

Las ilustraciones de Alice son retratos de Dialogic en `alice.dch`. **Solo se
muestran en momentos de quiebre emocional**, no en cada línea: como mucho una por
escena y dos o tres cambios de expresión por conversación. Dentro de los
pensamientos (la nube de arriba, `ThoughtBox`) y de los interludios en negro de
`FadeTransition` no van.

- **Archivos:** `dialogic/portraits/alice/alice_<expresión>.png`. Es la única
  excepción a la regla "todo en `.aseprite`", porque son ilustraciones en alta
  resolución, no pixel art. Los originales (2000×3000) no entran en el proyecto:
  se recortan de la cabeza a un poco más arriba de las rodillas y se reducen a
  **unos 640 px de alto**. La imagen queda casi a tamaño real en pantalla y el
  filtro nearest del proyecto no la deforma.
- **En `alice.dch`** cada retrato tiene `scale: 0.832` (640/768 de alto de
  pantalla, porque el contenedor escala por altura) y `offset: (40, 0)`.
- **En el timeline:** `join alice (nervous) leftmost` antes de la línea, y
  `leave alice` cuando pasa el momento. Para cambiar de expresión sin salir,
  usa `update alice (worried)`. Siempre en `leftmost`: en otras posiciones la
  ilustración tapa el cuadro de texto. Un `join alice` sin expresión usa
  `default_portrait` (`nervous`), así que no dejes joins sueltos.
- **Expresiones** (archivo original → id): Nervious → `nervous`, Neutral →
  `neutral`, Worried → `worried`, Scare → `scared`, Shocked → `shocked`,
  Chill_Relax → `relaxed`.
- **Dónde aparecen hoy:**

  | Timeline | Momento | Expresión |
  |---|---|---|
  | `apartment/room_desk` (sin quest) | la mañana, el café | `relaxed` |
  | `apartment/wilson_plate` (paso 0) | el plato vacío: molestia, no pánico | `worried` |
  | `apartment/kitchen` (paso 1) | la nevera vacía | `nervous` |
  | `apartment/room_desk` (paso 2) | no hay delivery → tiene que salir → "Por ti lo haré" | `shocked` → `worried` → `neutral` |
  | `apartment/alice_backpack` | le faltan auriculares, cartera, zapatos | `nervous` |
  | | ya tiene todo: "Ojalá me emocionara" → "Lo voy a hacer" | `worried` → `neutral` |
  | `apartment/alice_headphones` | los encuentra | `neutral` |
  | `apartment/alice_shoes` | "sonríe a pesar de todo" | `relaxed` |
  | `apartment/bathroom_glass` | las ojeras → "Nadie va a mirarte tan de cerca" | `scared` → `nervous` |
  | `apartment/bathtub` | el patito de hule | `relaxed` |
  | `apartment/wilson_stay_home` | en la puerta, deja a Wilson | `worried` |
  | `unknown_station_worker` | se despierta sobresaltada ("¡Ah!") | `shocked` |
  | `unknown_station_lost_phone` | "Esta no es mi parada" → "No, no, no..." → "Genial, Alice" | `worried` → `scared` → `worried` |
  | `unknown_station_worker_dismissive` | rama `ask`: "Lo dije. Le pregunté a alguien." / si no: "Qué vergüenza" | `relaxed` / `nervous` |
  | `leo_store_greeting` | se queda paralizada en la puerta | `nervous` |
  | `leo_store_checkout` | "E-eh... hola" (sale antes del rompecabezas) | `nervous` |
  | | rama verdad: "Para mi gato. Wilson." | `neutral` |
  | | rama mentira: "se queda en blanco" → "me perdí" | `shocked` → `nervous` |
  | | alivio por el camino → "no sabe el nombre de su calle" | `relaxed` → `nervous` |
  | | Leo le da el número sin que ella lo pida: "¿En serio?" | `shocked` |
  | | le da su número habiéndolo pedido: "con número incluido. Me gusta." | `relaxed` |

  Antes de cada `[signal arg="anxiety_puzzle:..."]` va un `leave alice`: el
  rompecabezas es un `CanvasLayer` (capa 2) encima de Dialogic (capa 1), y la
  ilustración quedaría debajo de la nube de palabras.

### Ilustraciones de Leo

Igual que las de Alice, pero **siempre en `rightmost`**, enfrente de ella, con
`offset: (-40, 0)` y `scale: 0.832` en `leo.dch`. Archivos:
`dialogic/portraits/leo/leo_<expresión>.png` (340×640, recortadas de las
originales de 1333×2000 con el mismo marco para las tres: de la cabeza hasta
y=1300 del original, un poco más arriba de las rodillas como Alice, así los
dos se ven a la misma escala y no saltan al cambiar de expresión).

- **Expresiones:** `friendly` (la mano abierta, por defecto), `thinking` (la
  mano en la barbilla) y `laughing` (se ríe con la mano en la nuca).
- **A diferencia de Alice**, Leo se queda en pantalla durante toda su
  conversación: entra en su primera línea, cambia de expresión con
  `update leo (...)` y sale con `leave leo` antes de cada rompecabezas y al
  final de cada timeline.
- **Dónde:** `leo_store_greeting` ("¡Bienvenida!", `friendly`),
  `leo_store_checkout` (`friendly` al presentarse; `laughing` en "Buen plan",
  "Es broma", "Me pasa a veces", "¿No sabes el nombre de tu calle?", "Buena
  excusa" y "Alice-sin-nombre-de-calle"; `thinking` en "¿Se te escapó la
  voz?", "¿sabes bien la dirección?", "¿Mi número?" y "Bueno..."), y
  `leo_store_farewell` (`friendly`).

### Ilustraciones de Lía

Como Leo: **siempre en `rightmost`**, enfrente de Alice, se queda en pantalla
toda la conversación (`join` en su primera línea, `update lia (...)` para
cambiar de expresión, `leave lia` antes de que se vaya o termine el timeline).

- **Archivos:** `dialogic/portraits/lia/lia_<expresión>.png` (332×480). Las
  originales son de 2000×3000 y Lía ocupa x 674–1403, y 74–1550. Se recortan
  las tres con el mismo marco (x 650–1430, y 54–1180: de la cabeza a un poco
  más arriba de las rodillas, como Alice y Leo) y se reducen a 480 px de alto.
- **Volteadas en el juego, no en el archivo:** en los dibujos Lía mira a la
  derecha, así que cada retrato de `lia.dch` lleva `mirror: true` para que mire
  hacia Alice. Si llegan ilustraciones nuevas, se guardan tal cual y se activa
  `mirror`.
- **Más pequeña que los adultos:** `scale: 0.625` (480/768 de alto de pantalla)
  en vez del 0.832 de Alice y Leo, porque es una niña de siete años; la cabeza
  le queda más abajo que la de ellos. `offset: (-40, 0)` como Leo.
- **Expresiones** (archivo original → id): HiPaint_…186581 (boca abierta, mano
  en la boca, mira arriba) → `surprised`; HiPaint_…200362 (llora) → `crying`,
  por defecto; HiPaint_…207882 (sonríe con la mano abierta) → `happy`;
  HiPaint_…832529 (risa abierta, manos en la barriga; 2026-12-29) →
  `laughing`.
- **Dónde:** `plaza_lia_meet` (`crying` cuando pide ayuda, `surprised` en
  "¿En serio?", las preguntas y cuando ve a Alice bloqueada, `happy` al
  ponerse en marcha, al respirar con Alice y al reírse "¡Qué tonta!") y
  `plaza_lia_fountain` (`crying` en "¿Y si no aparece?" y "¿Te vas a ir?",
  `surprised` en "¿Eso es un gato?" y "¡MAMÁ!", `happy` al dibujar y al darle
  el dibujo). Sale con `leave lia` justo antes de `lia_leaves`. También sale
  en `plaza_lia_pigeons` y con los ayudantes (`plaza_ice_cream`,
  `plaza_dog_lady`, `plaza_teen`).
- **`laughing` es para pocas veces**, solo donde de verdad se ríe: «¡Qué
  tonta!» (2b8) y «Yo me reí» (37a) en `plaza_lia_meet`, con Toby (33b) en
  `plaza_dog_lady`, la paloma (3a1) en `plaza_lia_pigeons` y «Está feo» (2f9)
  en `plaza_lia_fountain`. Después vuelve a otra expresión.

### Ilustraciones de Clara

Como Leo: **siempre en `rightmost`**, enfrente de Alice (2026-12-29).

- **Archivos:** `dialogic/portraits/clara/clara_<expresión>.png` (450×640).
  Originales de 2000×3000, las dos recortadas con el mismo marco (x 555–1820,
  y 0–1800: de la cabeza a un poco más arriba de las rodillas), así no salta
  al cambiar de cara. Tenían un punto suelto junto al mástil (1771, 1190) que
  se borra al recortar. Si llega otra expresión, usa el mismo marco.
- **`scale: 0.832` y `offset: (-28, 0)`** en `clara.dch`, iguales en las dos
  caras y sin `mirror`. El cuerpo (la manga) queda a unos 60 px del borde
  derecho, como Alice del izquierdo. **El mástil se sale de la pantalla a
  propósito** (decisión del usuario, 2026-12-29). Empieza en x≈905 de 1280 (la
  guitarra); el pelo, en x≈997.
- **Expresiones:** HiPaint_…842103 (sonrisa de lado) → `smile`, por defecto;
  HiPaint_…853004 (boca abierta, ceja levantada) → `surprised`. Falta la risa:
  hasta que exista, esas líneas usan `smile` (irá en 927, 8a6, 923, 909 y
  8ba).
- **Dónde:** en `timeline/clara/*.dtl`, desde su primera línea en cada uno.
  `surprised` en «¿Te sabes esa parte?», «(levanta una ceja, divertida)»,
  «¿Eh? ¡No, no!», «¡No, tranquila!»,
  los dos «¿Sí?», «¿Todo eso hoy?» y «¡Ah! Es verdad.»; `smile` en el resto.
- **Sale (`leave clara`)** antes del rompecabezas, del clic de la foto,
  mientras escribe por detrás, al dar la foto o el número y antes de irse: ahí
  hay que ver a los sprites.
- **Sitio para los sprites:** en las cuatro bancas la pareja, la foto, la funda
  y la moneda se ven enteras con los dos retratos (probado el 2026-12-29). La
  más justa es la del extremo este (`SeatEastOuter`): la cámara topa con el
  borde del mapa y la funda acaba en x≈997, justo donde empieza el pelo. Si el
  retrato se mueve a la izquierda o crece, mira esa banca primero.

---

## 7. Convenciones

**Nada de `AnimationPlayer`.** Todo lo temporal se hace con `Tween` + `await`.

**Cabeceras de sección** en todos los scripts:
```gdscript
# =========================
# Nombre de la sección
# =========================
```

**Las escenas dirigen, las piezas avisan.** Un `InteractableArea` no debe buscar
nodos hermanos con `get_parent().get_parent()...` — emite una señal y que la
escena decida. Así la pieza sigue funcionando cuando reorganizas el árbol.

**Ocultar un nodo no lo desactiva.** `hide()` no apaga colisiones ni `monitoring`:
tendrás muros invisibles y carteles fantasma. Apágalo todo junto:

```gdscript
npc.visible = activo
npc.process_mode = Node.PROCESS_MODE_INHERIT if activo else Node.PROCESS_MODE_DISABLED
colision.set_deferred("disabled", not activo)
area.set_deferred("monitoring", activo)
```

**La visibilidad es jerárquica.** `hijo.visible = true` no sirve de nada si el
padre está oculto. Al ocultar un contenedor te llevas por delante todo lo de
dentro.

**Los `.uid` se commitean** junto a su `.gd`/`.dtl`/`.dch`. Si faltan, salen
warnings de *invalid UID*. Si creas archivos con el editor abierto, los warnings
desaparecen con **Project → Reload Current Project**.

---

## 8. El vagón del metro (la escena más compleja)

### Antes de subir: la llegada del tren (`metro_stations.gd`)
El tren entra en la estación por dos caminos, el primero que ocurra
(`_call_train()` solo actúa una vez):
- **`TrainTriggerArea`**: la franja de 20 px junto a las vías. Si Alice se
  acerca al borde, el tren llega en el acto.
- **`PlatformArea`**: cubre todo el andén. Al entrar, el tren llega a los
  `platform_wait` segundos (5 por defecto), aunque Alice no se mueva. Antes
  solo existía la franja, y un jugador que esperaba quieto en el andén se
  quedaba sin tren.

**La llegada se ve.** `_call_train()` espera a que termine cualquier diálogo
abierto, bloquea a Alice, hace entrar el tren y lleva la cámara hasta donde
va a frenar (`station_position_x` + `train_view_offset`, 1 s). Se queda hasta
que el tren para y abre las puertas (1,6 s más), vuelve a Alice (0,8 s), la
desbloquea y recién ahí lanza `metro_is_entering_station` ("Ahí viene").
Usa `Player.pan_camera_to()` / `reset_camera()`, igual que la torre de la
calle.

**Al subir**, `metro_train.gd` cierra las puertas (1 s) y, apenas el tren
arranca, funde al vagón tras `fade_after_leaving` (1,2 s). Antes esperaba a
que el tren saliera del todo (`arrival_time × 1,5`) y quedaban unos 10 s de
andén vacío, con Alice ya dentro, que parecían un cuelgue. El tren de la
terminal, sin `next_scene_path`, sigue saliendo entero.

Al entrar al vagón, el primer pensamiento empuja a sentarse: "Ya estoy
dentro... Ahora no puedo echarme atrás." / "Me tiemblan las piernas. Mejor
me siento." Antes nada indicaba que había que buscar un asiento.

`metro_train_interior.tscn` se usa **dos veces sin recargarse**: el mismo nodo se
transforma en sitio, así Alice nunca se mueve del asiento.

**Alice vive en `Train/NPCS`**, el contenedor con y-sort de los pasajeros y
el trabajador, para ordenarse contra ellos. Antes era hija directa de la raíz,
que no tiene y-sort, y como el tren se dibuja antes, el trabajador siempre
quedaba debajo de ella aunque pasara por delante. `_empty_the_car()` salta a
Alice igual que al trabajador. El trabajador llega con `approach_offset =
(-26, 6)`: se frena un poco más allá de Alice (antes −14, se le encimaba) y
6 px más abajo, en el pasillo, para dibujarse delante de ella sentada.

**Los pasajeros piensan** (`AmbientThought` como hijo de cada uno, así se van
con ellos cuando `_empty_the_car()` los oculta y desactiva). Son la misma gente
del andén, y lo dicen: el lector ("Sigue con su periódico. Ni levantó la
vista."), el de auriculares ("El chico de los auriculares. Subimos en la misma
estación." / "Ni me ha visto. Mejor.") y el de la ventana ("Mira por la ventana
como si fuera la primera vez." / "...O como si no quisiera mirar a nadie.").
Ojo: los pasajeros están sentados en la fila de asientos. Desde el pasillo
(mirando hacia arriba) gana el pasajero, que está a ~14 px; pegada a la fila
puede ganar un asiento, y sentarse dispara el viaje.

```
_setup_boarding_mode()      tren en marcha, pasajeros, asientos activos,
                            trabajador y puerta ocultos
        │
   se sienta → SeatInteractable emite player_sat_down
        │
_fall_asleep()              pensamiento → auriculares puestos + su canción
                            («Otra vez esta.» / «...Siempre esta.») →
                            sit_sleepy → sit_asleep → oscurece + para el
                            traqueteo + baja el audio (tren y canción)
        │
_setup_awakening_mode()     (con la pantalla a oscuras) vacía el vagón,
                            apaga luces, saca al trabajador y abre la puerta
        │
_wake_up()                  el vagón se aclara + se enciende ExitLight
                            → el trabajador CAMINA hasta el asiento (WalkingNPC.walk_to)
                            → se gira hacia Alice
                            → Dialogic.start(worker_timeline), Alice sigue en
                              sit_asleep hasta que el diálogo lo cambie
                            → a mitad del diálogo, [signal arg="alice_wakes_up"]
                              dispara awakening_animation (sin thought bubble)
                            → sigue el resto de la conversación
                            → Alice mira al frente y recupera el control
```

El trabajador **no** es un `InteractableArea`: es una instancia de
`WalkingNPC` (ver sección 5), con su propio `SpriteFrames` en
`scenes/prologue_scene/worker/worker_npc.tscn`. El diálogo ya no depende de
que el jugador interactúe: se dispara solo dentro de `_wake_up()`, así que
siempre ocurre antes de devolver el control.

**Todo el despertar lo cuenta Dialogic, no pensamientos flotantes.** El
timeline (`dialogic/timeline/metro/unknown_station_worker.dtl`) lleva un
`[signal arg="alice_wakes_up"]` justo en la línea donde Alice abre los ojos.
El script espera exactamente ese evento (`Dialogic.signal_event`, no un
`ThoughtTrigger`) antes de cambiar su animación:

```gdscript
Dialogic.start(worker_timeline)
await _wait_for_signal("alice_wakes_up")
sleeping_player.play_animation_backwards(awakening_animation)
await Dialogic.timeline_ended
```

`_wait_for_signal()` ignora cualquier otro `[signal]` que se dispare mientras
tanto — recuerda que `Dialogic.signal_event` es global (sección 6), así que
sin ese filtro un evento de OTRO diálogo activaría esto por error.

> **Nota de arte:** el `SpriteFrames` del trabajador es un placeholder (un
> único frame estático repetido en las 6 animaciones). Cuando dibujes su
> spritesheet de caminar en Aseprite con esos mismos nombres, sustituye ese
> recurso vía AsepriteWizard — el código ya funciona con `has_animation()`
> guardado, igual que `Player`.

Todo se ajusta desde el inspector del nodo raíz: grupos **Falling Asleep** y
**Awakening**.

**La canción de los auriculares** (2026-12-16): al ponérselos suena un trozo de
la canción que Clara toca después en la plaza (guitarra con la melodía del
estribillo, sin voz), para que el jugador la reconozca allí. `_listen_to_song()` lanza el nodo `HeadphonesSong`
(`metro_headphones_song.ogg`, bus Music, −20 dB: flojo a propósito, son unos
auriculares con el tren alrededor) y luego muestra `song_thoughts`, una nube
por línea. Tiempos desde que se pone los auriculares: pensamientos en ~1,8 y
~4,8 s, cabeceo en ~7,5, fundido de 8,5 a 12 s junto con la pantalla y el tren,
y `stop()`. El fundido no debe empezar antes de 6,1 s, donde acaba la melodía de
«Pero hoy voy a ocupar espacio». Se ajusta en el grupo **Headphones Song**; el volumen,
en el nodo. Sin stream en el nodo se salta todo el momento.

Usa un reproductor propio de la escena, no `SoundManager.set_music()`: ese
fundiría la entrada (1,5 s) y taparía el principio, y además seguiría sonando
al cambiar de escena.

**Cabecear y dormirse:** después de `sleepy_delay`, Alice hace `sit_sleepy`
durante `sleepy_loops` vueltas completas (1 en la escena; el script trae 2 por defecto) y recién ahí pasa a
`sit_asleep`, que queda en bucle. Se cuentan vueltas con
`Player.wait_animation_loops()` (que calcula lo que dura una vuelta con los tiempos de sus frames), no con un tiempo fijo: con un tiempo fijo
(`asleep_delay`, 1,5 s) el cabeceo, que dura 1 s por vuelta, se cortaba a la
mitad de la segunda.

**Despertar:** con la señal `alice_wakes_up`, `_come_to()` reproduce
`awakening_animation` (`sit_sleepy`) al revés **una sola vez** y luego deja a
Alice quieta en `awake_animation` (`sit_down`), sentada y despierta. Antes la
reproducía al revés en bucle, sin fin. No se espera: el diálogo sigue mientras
tanto, y si la escena ya la movió, no pisa su pose.

**Salida y asientos se apagan del todo** (`_set_area_active`: visibilidad,
`monitoring` y `monitorable`). Antes la salida se ocultaba y se le apagaba
solo `monitoring` mientras Alice subía: seguía siendo detectable, el
`InteractionDetector` de Alice la encontraba igual y con Espacio en la puerta
se saltaba toda la secuencia de dormirse. Lo mismo pasaba con los asientos
después de despertar (podía volver a sentarse y dormirse). Regla: para que
Alice no pueda usar un área, también `monitorable = false`.

---

## 9. La estación desconocida (`unknown_station.tscn` + `.gd`)

Alice llega aquí dormida-recién-despierta, y se va sola (a pie) por las
escaleras. Todo el guion pasa por Dialogic, sin `ThoughtTrigger` para los
beats principales — **excepto** un pensamiento espontáneo puntual que sí usa
`ThoughtTrigger` a propósito (ver más abajo).

```
_on_train_trigger_area_body_entered()   Alice camina unos pasos
  o _depart_after_fallback()            o pasan `departure_fallback_time` (3 s) sin moverse
        │                               (lo primero que ocurra; `_start_departure()` lo hace una vez)
_depart_train()      metro_train.leave_station() (sin await, corre de fondo)
                      → pausa de `wait_time_for_phone_missing` (1s) para que se
                        sienta la desorientación
                      → si hay un diálogo abierto, espera a que termine
                      → Dialogic.start("unknown_station_lost_phone")
                        (incluye [signal arg="no_phone"] → GameManager.has_phone = false)
        │
[jugador libre — puede hablar con el trabajador y/o los interactuables ambientales]
        │
_on_worker_area_entered()     el InteractableArea del trabajador se dispara SOLO
                              (al entrar en rango, sin `[Espacio]`) — ver nota abajo
        │
InteractableArea.interact()   lanza su timeline_name ("unknown_station_worker_dismissive");
                               one_time_interaction = true → solo ocurre una vez.
                               Él levanta la vista ("¿Sí?") y sale el primer
                               Rompecabezas de la Ansiedad del juego (ver abajo).
                               "Irse" es simplemente que el jugador recupera el
                               control cuando el diálogo termina (Player ya hace
                               lock/unlock solo con Dialogic.timeline_started/ended)
        │
[jugador camina solo hasta ExitToStreet/ExitToStreet2 → ExitArea]
```

**El trabajador (`WorkerNPC`) dispara su diálogo por proximidad, no por botón.**
Es una excepción deliberada a la regla de siempre (`[Espacio]` para todo) —
`unknown_station.gd` escucha el `area_entered` que el propio `InteractableArea`
ya usa para mostrar el cartel, y llama `.interact()` él mismo en cuanto detecta
el `InteractionDetector` de Alice. La conexión vive en la escena, **no** en la
clase base — así el resto del juego sigue siendo siempre por botón.

```gdscript
worker_interactable.area_entered.connect(_on_worker_area_entered)

func _on_worker_area_entered(area: Area2D) -> void:
    if area.get_parent() is Player:
        worker_interactable.interact()
```

### Torniquetes (2026-11-14, playtest)
Son baldosas de `AssetsLayerSuperior` (atlas 8×8): tres torniquetes con poste
(columnas 2/6) y brazo; los dos rojos (brazo `3:8`/`4:8`) bloquean y el verde
(brazo `7:8`/`8:8`, sin colisión) deja pasar. El tester solo podía cruzar por
una franja de unos 12 px y no entendía por qué no pasaba por los rojos:
- **Paso más ancho:** la reja del trabajador (celdas `15–18`/`14` × filas
  44–47) se movió dos celdas a la derecha y el `WorkerNPC` con ella. El hueco
  entre el poste verde y la reja pasó de 24 a 40 px (Alice mide 17).
  **Ojo (2026-11-14):** después, en el editor, la reja se alargó hacia la
  izquierda (piezas 16 y 17 repetidas, desde la celda 92) y el trabajador
  volvió a x 753, así que el hueco vuelve a ser de 24 px. Lo cambió el
  usuario a propósito: no tocar.
- **Los rojos dicen algo:** `RedTurnstiles/RedTurnstileLeft` y `...Right`
  (`BoundaryArea`, 20×8 justo debajo del brazo, x 660 y 692, y 376) la
  devuelven 14 px hacia abajo con un pensamiento. Lo lleva la pieza
  `Turnstiles` (abajo).
- **El verde se distingue:** `LightsContainer/GreenTurnstileLight`, una
  `PointLight2D` verde pequeña sobre la luz del torniquete, que respira.

**`Turnstiles` (`global/turnstiles.gd`)** (2026-11-14): va en el nodo
`RedTurnstiles` de las dos estaciones, cuyos hijos son los `BoundaryArea`
de los torniquetes rojos. Al chocar con uno (en `interacted`, antes de que
lea sus líneas) le pone el pensamiento: la primera vez "Este no
funciona..." y las siguientes "Este tampoco." / "Tiene que haber uno que
funcione." (`FIRST_LINES`/`AGAIN_LINES`, cuenta compartida entre los rojos
de la escena). Si vuelve a chocar antes de 3 s (`QUIET_TIME`, p. ej. con la
flecha mantenida, que la hace rebotar cada medio segundo), la devuelve sin
pensamiento nuevo, para no tapar el que está en pantalla. También hace
respirar su `green_light` (energía 0,7–1,4 en 1,6 s). Pasar por debajo de
los torniquetes no dispara los rojos.

**En `metro_stations`** (la primera estación): un torniquete rojo (poste en
la celda 72, brazo 73–74) y uno verde (poste 76, brazo 77–78), en la fila
81. La valla de la derecha (celdas 80–83) no podía moverse porque al lado
hay una estructura: se acortó a sus dos extremos (`15` en la 82, `18` en la
83), así el paso verde pasó de 24 a 40 px (el centro de Alice cruza entre
x 626 y 646). `RedTurnstiles/RedTurnstile` (x 596, y 668, empuja hacia
abajo: Alice viene de la entrada de abajo) y `GreenTurnstileLight`
(612, 644). Mismo `y_sort_origin` de vallas y torniquetes que en la
terminal. Alice ya tiene billete (la taquilla lo explica): el verde la deja
pasar sin más.

**Orden de dibujado de vallas y torniquetes** (2026-11-14): cada baldosa se
ordenaba por su propia altura y solo la fila de abajo tiene colisión, así
que Alice, al norte de una valla, quedaba entre las filas (pintada encima de
la de arriba). Ahora todas las baldosas de esas piezas (`2:7–9`, `3:8–9`,
`4:8`, `6:7–9`, `7:8–9`, `8:8`, `14:7–9`, `15–18:8–9`) tienen
`y_sort_origin` hasta su fila de abajo (fila 10): si está al norte, queda
detrás de toda la pieza.

**Pilares negros** (2026-11-14): los dos pilares (`WallBorders`, TileMapDual)
solo tenían colisión en su mitad de abajo (`ColisonesDual`, fila 15) y Alice
se metía en la de arriba y desaparecía. Se añadieron las celdas
`(17,14)`, `(18,14)`, `(24,14)` y `(25,14)` a `ColisonesDual`.

### El primer Rompecabezas de la Ansiedad de verdad (el trabajador)
Es el **primer contacto de Alice con un desconocido** (regla 1 del puzzle).
Ya no hace de tutorial: eso lo hace el ensayo frente al espejo del
apartamento (sección 5, `AnxietyPuzzle`). Por eso ya tiene reloj y
distractores: `scenes/prologue_scene/puzzles/station_worker.tres`.
- Pista: "¿Le pregunto dónde estoy... o lo dejo estar?"
- Respuestas: `ask` = "¿Qué estación es esta?" y `leave` = "Nada... perdón.",
  más cuatro distractores ("tren", "casa", "salida" y "perdón" sin punto, que
  se confunde con el de la respuesta) y "(...)".
- 18 s y 2 s por error, sin `hint_from_start`.
- Si falla, además de "Qué vergüenza" piensa "En el espejo era más fácil...".
- `ask`: él contesta sin dejar sus papeles ("Terminal. Fin de línea." / "La
  salida, por las escaleras.") y ella, aliviada (`relaxed`): "Lo dije. Le
  pregunté a alguien." `leave` o silencio: el final de siempre, "Qué
  vergüenza" (`nervous`). Con silencio, ella abre la boca y no le sale nada.
- Lo conecta `unknown_station.gd` (`ANXIETY_PUZZLES` + `_on_dialogic_signal`).

### Interactuables ambientales (`InteractableDetectors`)
Mismo patrón que la estación de salida (`TicketStore`/`ImportantMan` en
`metro_stations.tscn`): instancias sueltas de `interactable_area.tscn` con
`timeline_name`, sin script propio. Cada uno es una línea o dos de Alice sola,
tono bajo, nada de escena. Con Dialogic: `SittingGirl`, `ListeningGuy` y
`Tracks`. Con `RemarkInteractable` (ver sección 5):
- **Máquinas** `VendingMachine` (roja y azul) y `VendingMachine2` (verde y
  azul), grupo `vending`. **Mapas** `StationMap` y `StationMap2`, grupo
  `station_map`. Las áreas de los mapas bajan hasta y≈592: el mapa está
  encerrado por bancos y antes no se podía alcanzar.
- `TicketWindows`, `StaffDoorLeft`/`StaffDoorRight` y `NoticeBoards`.
- **NPCs sin diálogo** (`AmbientThought`, sin globito; la nubecita aparece
  sobre Alice): `OfficeWorker` y `VendingGuy` con línea propia; `SittingBoy`,
  `LeaningBoy` y `CapGuy` con el pool.
- **Los bancos no responden**, en ninguna escena. Se quitó `Bench` y su
  timeline `unknown_station_bench`.

### El `ThoughtTrigger` "Metro"
Sigue existiendo un `ThoughtTrigger` en esta escena (grupo `ThoughtTriggers`),
añadido a propósito para un pensamiento espontáneo de ambiente ("Todos están
en lo suyo... Mejor así."). No contradice la regla de la sección 8 (esa regla
es para los *beats principales* de una secuencia guionada) — para un
pensamiento suelto y puntual, `ThoughtTrigger` sigue siendo la herramienta
correcta.

---

## 10. La calle (`scenes/street_scenes/scenes/street_zone_1.tscn` + `.gd`)

Escena en construcción. Todavía **no está conectada**: las salidas de la
estación desconocida siguen apuntando al apartamento (ver pendientes).

### Capas
Mismo patrón que el metro:
`InferiorLayer` (suelo, sombras) → `MiddleLayer` (y-sort: `Walls`,
`Graffities`, `Addons`, `AddonsSuperior`, `Buildings2`, `Buildings`, `NPCS`,
`Player`) → `SuperiorLayer` (`z_index` 2: `Rooftops` y `ColisonesDual`).

- **`ColisonesDual`** solo bloquea la calzada, para que Alice cruce por los
  pasos de cebra. Las colisiones de los objetos van en los tiles.
- **Cada tile tiene `y_sort_origin` apuntando a la línea donde termina su
  objeto**, no al borde del tile. Regla: la línea de orden tiene que quedar por
  encima del punto más cercano al que Alice puede llegar. Las colisiones a
  medida suelen dejarla pasar más allá del borde del tile, como en la torre de
  vidrio o la puerta de la tienda.
- Los objetos con **caras en diagonal** (el edificio gris, la torre) tienen sus
  columnas laterales ordenadas más arriba que el centro.
- Las paredes y rejas **verticales** no llevan `y_sort_origin`: se ordenan tile
  por tile. Godot no guarda los valores 0, así que un tile "sin valor" puede
  estar en 0 a propósito, como la punta del toldo del edificio gris.
- **Al pintar un edificio nuevo, revisa que sus tiles tengan origen y
  colisión.** Si no tienen, Alice atraviesa la fachada y lo que está detrás
  (por ejemplo la reja) se dibuja encima. Los locales de 3×6 tiles (la
  panadería en el atlas 12–14:6–11 y la tienda de vinilos en 16–18:22–27)
  llevan los mismos valores. El origen va de 176 en la fila de arriba a 16 en
  la base, bajando 32 por fila. Las 3 filas de abajo llevan colisión completa
  de 32×32. Los dos locales de arriba de la panadería (atlas 7–9:21–26 y
  10–12:21–26) usan los mismos orígenes.
  - Las **casas de 3×7 tiles** (arriba a la derecha, atlas 1–3:14–20, 4–6:14–20,
    26–28:0–6 y 7–9:15–20) van de 178 a -14, todas ordenadas en y=66. Llevan
    colisión completa en las filas 4–6 y media colisión arriba en la planta
    baja. La de techo oscuro no tiene la fila de la punta del techo, así que
    empieza en 146.
  - Si un edificio no tiene origen, cada fila se ordena por su cuenta y la
    pared de ladrillo de atrás le pasa por encima.
- **La torre de vidrio** (atlas 25–27:13–19) tiene colisión solo en las dos
  filas de la base, con su forma diagonal. Su parte alta tapa la vereda de la
  manzana de Leo, así que Alice puede pasar por detrás y queda oculta unos
  100 px. Es a propósito: un edificio alto tapa a quien camina detrás.
- **La colisión de un objeto no puede ser más ancha que su dibujo.** El cuerpo
  de Alice mide 17×10, así que cada píxel de colisión invisible se nota. En el
  segundo playtest, casi todos los movimientos perdidos fueron por chocar con
  bordes de macetas, bancos, mesas y rejas. Muchos de esos tiles tenían la
  colisión de 8×8 (o 16×16) completa, aunque el dibujo ocupa solo una mitad.
  Se angostaron 70 tiles al ancho real del dibujo, conservando su alto:
  - 44 en `street _addons_minies` (`TileSetAtlasSource_cmax7`);
  - 26 en `street_addons` (`TileSetAtlasSource_6tevs`).
  Las colisiones con forma a medida no se tocaron.
- **Corrección de esquinas** (`Player._apply_corner_correction`). Si Alice
  camina recto contra el borde de algo y hay lugar libre a menos de 8 px a un
  costado, se desliza sola hacia ese lado. Así no hace falta alinearse al
  píxel con los pasos de cebra: el cruce junto a `FirstCrossing` deja solo
  14 px de margen para el centro de Alice. Tampoco hace falta para rodear
  postes. Contra una pared larga no hace nada, porque no hay hueco cerca.
- **Ojo con los empates.** Si un objeto y un edificio se ordenan en la misma
  línea, gana el edificio. El farol de la esquina del edificio amarillo y el
  edificio estaban los dos en y=96, y el farol quedaba detrás de la cara
  lateral. La columna derecha del edificio (atlas 10:1–7) se bajó a y=88.

### Ambientación
`LightsContainer/SunFilter` es un `CanvasModulate` cálido (`Color(1, 0.9, 0.76)`)
que tiñe toda la escena como luz de sol de tarde. Es el equivalente al
`DarkFilter` azulado del apartamento y el metro. No afecta a la UI ni a Dialogic,
porque esos van en su propio `CanvasLayer`.

### Límites del mapa (`MapBoundaries`)
Cinco `BoundaryArea` en franjas pegadas al borde del mapa (1280×768), por
dentro, todas con el mismo pensamiento (ver `BoundaryArea`): `BoundaryLeft`, `BoundaryRight`,
`BoundaryTop`, `BoundaryBottomLeft` y `BoundaryBottomRight`. Las de abajo están
separadas porque Alice se para en y=744 a la izquierda de la calzada y en y=760
a la derecha. Cada franja cubre el punto donde se para Alice, para que su cuerpo
la pise, y es más estrecha que el empujón de 24 px, para que el empujón la saque.
Si se mueve un área, mantener las dos reglas.

### NPCs
- **Fijos:** instancias de `base_npc.tscn` en `MiddleLayer/NPCS`, como en el
  metro, con su diálogo en `InteractableDetectors`. **En la calle el origen está
  en los pies:** cada instancia sube el dibujo 16 px (`Sprite2D` en
  `position (0, -7)` con `offset (0, -9)`, ver "Orden de profundidad de los
  NPCs") y usa una colisión de pies de 14×8.
- **Ambientales (solo visuales):** también son `base_npc.tscn`, pero no tienen
  área en `InteractableDetectors`, así que no tienen diálogo.
  - `BenchNewspaperNPC` (columna 0, lee el diario) está en la banca de frente
    junto al teléfono. `BenchSittingNPC` (columna 9, sentado de costado
    mirando a la derecha) está en la banca lateral del borde del parque.
  - **Para sentar a uno, su origen va 1 px por debajo de la línea de orden de
    la banca.** Si eso lo deja más abajo de lo que se ve bien, se compensa
    subiendo el `offset` del `Sprite2D`. El NPC queda en el mismo lugar en
    pantalla, pero se ordena en la línea correcta.
    - **Banca de frente:** ordena en y=680, el NPC está en y=681 con offset -16.
      Alice, a la que la banca frena en y≈683, queda delante de él.
    - **Banca lateral:** ordena en y=320, que es el final del tile de abajo
      (y=316) más su origen 4. El NPC está en y=321 con offset -23, para que se
      vea igual que antes (pies en y=314). Con y=314 la banca lo tapaba.
  - Los sentados tienen la colisión desactivada, porque ya bloquea la banca.
  - `VinylWindowNPC` (columna 13, de espaldas con mochila) está parado mirando
    la vidriera de vinilos, con la colisión de pies normal.
  - **Columnas nuevas en `npcs_sprite_sheet.aseprite`**, todavía sin colocar en
    ninguna escena: 14 repartidor con caja, 15 abuela con bastón, 16 guitarrista,
    17 corredora, 18 chica con su perro, 19 niño con globo y 20 grandullón. Las
    columnas 21–29 están libres. El perro y el globo están dentro de la celda de
    32×32, así que la colisión de pies de 14×8 solo cubre a la persona.
- **Peatones:** instancias de `walking_npc.tscn` con su área de interacción
  como hija (`InteractableArea` o `AmbientThought`), para que se mueva con
  ellos. **El recorrido se configura en el propio NPC** (grupo "Patrol" del
  inspector, 2026-10-25): `patrol_points` (se arrastran los `Marker2D`, dos o
  más, en orden), `patrol_speed` (28 px/s) y `patrol_pause` (2,5 s en cada
  extremo, de frente). `street_zone_1.gd` llama `start_patrol()` a cada
  `WalkingNPC` de `NPCS` que tenga al menos dos puntos: va de ida por todos,
  descansa, vuelve al revés, y así siempre. Cada tramo es una línea recta, así
  que para doblar una esquina se agrega un punto.
  - Los marcadores siguen en la carpeta `PedestrianRoutes`, pero los nombres ya
    no importan (antes la ruta se buscaba por el nombre del peatón). No van
    dentro del NPC: se moverían con él.
  - Antes había un export `route_waypoints` con `walk_route()`, que nadie
    llamaba; se reemplazó por esto.
  - Ojo con el editor: si tiene cargada la versión vieja del script, al guardar
    la escena descarta `patrol_points` (pasó una vez). Recargar el proyecto
    después de cambiar exports de un script.
  - **`frames`** (2026-11-05): las animaciones de cada `WalkingNPC` se ponen
    en este export del propio NPC, **no** en `sprite_frames` de su
    `AnimatedSprite2D`. El script es `@tool`: en el editor se ve el sprite de
    verdad (quieto en `idle_front` o `idle_side`). En la plaza, el editor
    borraba al guardar el `sprite_frames` puesto en el hijo y volvía el
    placeholder de la plantilla (pasó tres veces); en la raíz no pasa. Ya lo
    usan Lía, la corredora, Toby, los paseantes de la plaza y los peatones y
    el gato de la calle. En el editor solo corre la vista previa (sin
    `_physics_process` ni `_process`).
  - **`patrol_loop`** (2026-11-03): en vez de ida y vuelta, da vueltas al
    circuito (del último punto vuelve al primero), con `patrol_pause` al
    empezar cada vuelta (0 = sin parar).
  - **`patrol_pause_max`**: si es mayor que `patrol_pause`, cada descanso dura
    un tiempo al azar entre los dos (la corredora: 12–15 s).
  - **`heading`** (variable): hacia dónde va o, mientras descansa, hacia
    dónde irá en el siguiente tramo (aunque el sprite mire a cámara).
  - **`move_animation`** (`"walk"` por defecto): prefijo del ciclo de
    movimiento. `"run"` reproduce `run_side`/`run_front`/`run_back` (la
    corredora y Toby). Si falta el de frente o espaldas usa el de lado,
    volteado según hacia dónde va, así un sprite dibujado solo de lado sirve
    para cualquier ruta. Para estar quieto usa `idle_<dir>`, si no
    `idle_front`, si no `idle_side`.
  - **`follow_trail(lider, distancia, velocidad)` / `stop_trail()`**
    (2026-11-13): sigue el camino real del líder (una cola de sus posiciones)
    a `distancia` px por detrás, con `move_and_slide` y sin ser sólido.
    Pensado para quien va de la mano o de la manga (Lía); ver "La plaza (Lía)".
  - **`follow(lider, offset)` / `stop_following()`**: el NPC se queda a un
    `offset` fijo del líder, como un perro con correa. No se cambia de lado
    al girar (a la ida va detrás y a la vuelta delante, o al revés). Lo
    alcanza suavemente (en marcha se queda unos 9 px corto), corre mientras
    se acerca y, quieto, mira hacia el `heading` del líder: al final de un
    tramo, hacia el siguiente punto. No choca mientras sigue. Hay que llamar
    `stop_following()` antes de moverlo por código.
- **`WalkingNPC.stops_when_talked_to`** (grupo "Interaction" del inspector,
  `true` por defecto) decide si el NPC se frena cuando Alice le habla. Si está
  activado, `street_zone_1.gd` lo congela durante el diálogo
  (`PROCESS_MODE_DISABLED` también pausa su `Tween`) y lo suelta en
  `Dialogic.timeline_ended`. Los dos peatones de la calle lo tienen
  **desactivado**: siguen caminando como si no notaran a Alice, y su
  `InteractableArea` se va con ellos. Por eso el cartel "[Espacio]" solo
  aparece mientras el peatón pasa cerca de Alice, y hay que hablarle al vuelo.
- **`WalkingNPC.talk_animation`**: animación que se reproduce mientras está
  frenado por un diálogo. El sprite pasa a `PROCESS_MODE_ALWAYS` para seguir
  animándose aunque el NPC esté congelado, y al terminar vuelve a la
  animación que tenía.
- **El gato de la calle** (`MiddleLayer/NPCS/StreetCat`): un `WalkingNPC` que
  va y viene por la vereda frente al edificio rojo, al lado de la salida del
  metro (`PedestrianRoutes/StreetCat`, x 290–480, y 1014), así Alice lo cruza
  enseguida. Se frena al hablarle y maúlla (`talk_animation = "meow"`).
  `street_cat` le recuerda a Wilson ("Tienes la misma cara que pone Wilson
  cuando quiere algo"); las veces siguientes, `street_cat_again`, una línea
  corta (`_on_cat_interacted` en `street_zone_1.gd`). El sprite,
  `global/npcs/assets/street_cat.aseprite`, se recortó de la hoja "cat 16x16
  with text" del Free pack (celdas de 32×32 desde x=80): `idle_front` (cuadros
  de frente de la fila de descanso, sin los que se da vuelta), `walk_side`
  (fila "walk right", 8 cuadros) y `meow` (fila "meow sit"). El cuerpo del
  gato termina en la fila 24 de la celda, por eso el `offset` es (0, −8).
- **Arte de los peatones:** cada uno tiene su propio `.aseprite` en
  `global/npcs/assets/`, por ejemplo `pedestrian_red_cap.aseprite`. Se importa con el
  importador **"Aseprite SpriteFrames"** de AsepriteWizard, así que cada etiqueta
  es una animación y el `AnimatedSprite2D` usa el archivo directo. Solo hacen
  falta dos etiquetas: **`idle_front`** (los 3 cuadros de reposo de la hoja de
  NPCs) y **`walk_side`** (mirando a la derecha). Como solo caminan en
  horizontal, `flip_h` resuelve la izquierda. La caminata **sale del `walk_side` de
  Alice** (`player/walk_animation.aseprite`), "vestida" por código con la paleta de
  cada peatón y retocada a mano. La rubia parte del de gorra roja ya corregido,
  con flequillo, mechones, pestaña y más volumen en la nuca, retocados con el MCP
  de Aseprite.
  Lo que generaba Sprite Fusion tenía demasiado detalle para este estilo.
- `WalkingNPC.face_direction()` hacia el frente o la espalda **quita el
  `flip_h`**. Antes, un NPC que venía caminando hacia la izquierda quedaba
  espejado al girarse.
- **Ojo:** `InteractableArea` reacciona a cualquier área de la capa 4, no solo
  a Alice. Si la ruta de un peatón cruza el área de otro NPC, los carteles
  "[Espacio]" se encienden solos. Mantén sus áreas separadas.
- Diálogos en `dialogic/timeline/street/` (ids `street_*`). Ya están revisados,
  no son placeholders. Ver "Tono de los diálogos" más abajo.

### Pensamientos e interacciones
Mismo patrón que la estación desconocida:
- **Apertura: el objetivo en la caja de abajo.** Al entrar a la calle por
  primera vez (`GameManager.street_arrival_seen`), un segundo después del
  fundido, Alice dice `street_arrival`: "No sé dónde estoy. Pero necesito una
  tienda que venda comida para gatos. Wilson me está esperando.". Va en la caja
  y no en la nube porque es el objetivo de toda la calle y no se puede perder.
  No rompe la regla de los dos lenguajes: no se dispara al caminar, es la
  apertura de la escena (como el saludo de Leo). Reemplaza al antiguo
  pensamiento `Arrival`.
- **Primer vistazo a la torre de cristal.** `GlassTowerSighting` es un
  `VisibleOnScreenNotifier2D` que cubre la torre. La primera vez que asoma en
  pantalla (`GameManager.glass_tower_seen`), Alice queda quieta, la cámara se
  desliza hasta la torre (`Player.pan_camera_to()`, 0,9 s), se queda 1,4 s y
  vuelve (`reset_camera()`, 0,7 s). Mientras tanto, en la nube: "Qué edificio más raro... todo de
  cristal.". Si después escucha "la torre de cristal", ya sabe cuál es.
- **Recordatorio si se pierde** (`_tick_lost_reminder` en `street_zone_1.gd`).
  Si pasan 150 s caminando (sin contar diálogos ni cutscenes) sin encontrar una
  pista nueva (`GameManager.clue_added` reinicia el reloj) y sin acercarse a
  menos de 220 px de la tienda, sale en la nube: "Si le preguntara a alguien,
  ya habría llegado. ...No." y, la segunda vez, "Podría fijarme mejor en los
  carteles. O en lo que dice la gente.". Si ya oyó a la chica del teléfono,
  apunta a la torre: "Un minimercado detrás de la torre de cristal, cruzando
  la avenida... Tiene que estar cerca.". Como máximo 2 recordatorios, y ninguno después de entrar a la
  tienda de Leo.
- **`ThoughtTriggers`:** pensamientos espontáneos que se disparan una sola vez
  al pasar: `FirstCrossing`, `Houses`, `ShoppingBlock` y, desde 2026-10-25,
  tres que hablan de Alice y no del objetivo (todos con `wait_for_current`):
  - `WalkNormally` (700, 420), en la vereda frente a la torre, por donde pasa
    la peatona: "Camina normal. ¿Cómo se camina normal?"
  - `BeenHereBefore` (843, 560), vereda derecha de la manzana central, con
    `skip_visits = 1`: "Ya pasé por aquí. Creo." solo la segunda vez.
  Quedan para cuando haya sprites: "¿Cómo hace la gente para hablar tan
  fácil?" (dos amigas charlando).
- **`FirstCrossing` explica la regla del mapa: solo se cruza por los pasos de
  cebra** ("(mira la calle) Mejor cruzo solo por los pasos de cebra.", y
  después "Hay muy poca gente..."). Está en x=540, en la columna del café, por
  donde pasan todos los caminos hacia la primera esquina. Antes estaba en
  x=777, pegado al borde, y aparecía cuando Alice ya había chocado con la calle.
  Tiene `wait_for_current`, para no cortar otro pensamiento. `ShoppingBlock` está en la vereda, junto a la
  panadería, y cierra el desvío: "Una panadería, discos... Nada para
  gatos." Antes decía "Esto es una zona de tiendas. Por
  aquí tiene que haber algo.", y en los dos playtests hizo creer que la tienda
  estaba en esa manzana. El olor a pan quedó solo en el diálogo de la puerta
  (`BakeryDoor`), así no se repite.
- **`InteractableDetectors`:** además de los diálogos de los NPCs fijos, objetos
  clave para la historia (`Shop`, `BakeryDoor`, `ATM`, `Payphone`,
  `SubwayEntrance`, `GlassTower`), cada uno con su `street_*.dtl`.
- **`RemarkInteractable` en la calle** (ver sección 5):
  - `VendingMachines` (grupo `vending`, compartido con la estación).
  - `AdColumn` y `AdColumn2`, la que está junto a la tienda de Leo (grupo
    `ad_column`).
  - **Puertas de tiendas, con diálogo propio en la caja** (`timeline_name`),
    porque tienen acotaciones y más de una línea:
    - `CafeDoor` (junto al inicio, `street_cafe`): "(mira por el cristal; hay
      gente riendo en una mesa) Aquí no venden comida para gatos." / "Igual,
      no entraría. Hay mucha gente."
    - `CafeDoorNorth` (junto a Leo, `street_cafe_north`): "(huele a pan
      tostado) Antes venía a sitios así. Con un libro. Sola." / "Me gustaba.
      Creo."
    - `PizzaDoor` (`street_pizza`): "Huele a pizza." / "Qué hambre..."
    - `VinylDoor` (`street_vinyl`): "¿Quién compra discos hoy en día?" / "(ve
      a una chica en el mostrador comprando uno)" / "Supongo que gente
      cool... No como yo."
  - **Casas y edificios, una línea distinta cada uno** (antes los 7 decían "No
    es mi casa."): `HouseDoorGreen` "Alguien vive aquí y sabe exactamente cómo
    volver.", `HouseDoorGrey` "Si tocara el timbre, ¿qué diría? 'Hola, me
    perdí'... No.", `HouseDoorNorth1` "Hay luz dentro. Alguien está en casa.",
    `HouseDoorNorth2` "Plantas en la ventana. A mí nunca me duran.",
    `HouseDoorNorth3` "Se oye una tele. Como en mi casa.",
    `BuildingDoorNorthwest` "Un portero automático. Odio hablar por esas
    cosas.", `BuildingDoorWest` "Tantos timbres. Tanta gente que no conozco." y
    `ATMBuildingDoor` "Cerrado. Casi me alegro: así no tengo que hablar con
    nadie."
  - **Regla (2026-10-25):** lo que Alice encuentra dice algo de ella (miedo a
    molestar, a la gente, a que la miren; su casa, su rutina), no repite el
    objetivo. Wilson solo se nombra en la llegada y en el gato; la panadería
    ("No. El dinero es justo."), la entrada del metro ("Y volver con las manos
    vacías no es una opción."), los bordes y las máquinas ("Otra máquina. El
    dinero ya tiene dueño.") ya no lo nombran.
  - NPCs sin diálogo (`AmbientThought`): `NewspaperReader` y `VinylBrowser`
    con línea propia, `BenchSitter` con el pool.
  - Las dos bocas del metro ya las cubre la misma área `SubwayEntrance`
    (89×109).
- **La torre de vidrio es una interacción, no un pensamiento.** Antes era un
  `ThoughtTrigger`, pero el jugador seguía caminando y el momento de
  "admirarla" pasaba desapercibido. Ahora `GlassTower` está frente a la puerta
  de vidrio y Alice la mira solo si el jugador se detiene y aprieta Espacio,
  sin cortarle la caminata.
- **La tienda de Leo** es la del rincón de arriba a la derecha. Tiene dos áreas:
  `Shop` es el escaparate, donde Alice ve la comida para gatos
  (`street_shop`), y `ShopDoor` es la puerta, un `SceneTransitionArea`
  ("[Espacio] Entrar") que lleva a `leo_store.tscn` (sección 11).
- La **tienda de vinilos**, al lado de la panadería, todavía no tiene
  interacción.
- **Ojo al colocar un área de interacción:** el detector de Alice es un
  cuadrado de 8×8 que queda 16 px delante de ella, en la dirección en que mira
  (y 5 px más arriba). El área tiene que cubrir ese punto **desde todos los
  lados por los que Alice puede pegarse al objeto**, no solo de frente. En el
  playtest a ciegas, la jugadora no encontró la cabina, el cajero, la
  estudiante, el oficinista ni el volante: con áreas de 30×26 compartidas, la
  mitad de las posiciones pegadas al objeto no activaban el cartel.
  - Ahora cada área tiene su propio `RectangleShape2D_ia_<Nombre>`, del tamaño
    justo para cubrir todas las posiciones donde Alice queda pegada al objeto
    mirándolo, más 2 px. Se calculó con el recorrido de lo caminable.
  - Los peatones usan `RectangleShape2D_ia_pedestrian` (40×34), que se mueve
    con ellos.
  - Las áreas no pueden pisarse entre sí, porque se encenderían dos carteles a
    la vez. Si dos áreas quedan al lado (como `Shop`, el escaparate, y
    `ShopDoor`, la puerta), tienen que dejar entre ellas un hueco más ancho que
    el detector (8 px). Entre esas dos quedan 9 px.
- **`InteractableArea` solo reacciona al detector de Alice** (`_is_player_detector`).
  Antes mostraba y escondía su cartel con cualquier área de la capa 4: cuando
  la rubia pasaba frente al oficinista, el cartel del oficinista se escondía
  aunque Alice siguiera ahí. Además, ningún cartel queda visible durante un
  diálogo, y al terminar vuelve a aparecer si Alice sigue en el área.
- **Si el detector toca dos áreas, gana la más cercana** (`Player._try_to_interact`).
  Antes ganaba la primera de la lista.
- **Globito sobre los NPCs con diálogo** (`global/interaction_hint.tscn`):
  - Es un `Sprite2D` con un "..." dibujado en `interaction_hint.aseprite`
    (13×9). Flota 2 px arriba y abajo, redondeado a píxeles enteros, y se
    esconde mientras haya una conversación en la caja de abajo. Con un
    pensamiento en la nube se queda, porque la nube no frena a Alice.
  - Ya no se pone a mano: viene dentro de `NpcTalkArea` (sección 5). **Solo
    la gente con conversación de verdad lo lleva**: en la calle, la chica del
    teléfono, el repartidor, la abuela y el gato. La gente de fondo usa
    `AmbientThought`, sin globito.

### Pistas hacia la tienda de Leo
La tienda de Leo no se ve desde el inicio. La idea es que el jugador la
encuentre explorando y que **explorar le dé información**. Alice es tímida y
no le pregunta nada a nadie: las pistas le llegan observando y escuchando
("(alcanza a oír) ..."). Todas son opcionales y ninguna bloquea el camino.
Las pistas buenas comparten un detalle para reconocer el lugar: **el cartel de
frutas** del escaparate de Leo.

| Área (`InteractableDetectors`) | Dónde | Tipo | Timeline |
|---|---|---|---|
| `PetsShopDoor` | Puerta de la tienda PETS, arriba de la panadería | **Precisa** (desde 2026-10-25, clue `pets_note`): "Cerrado por reformas", pero debajo hay un papelito a mano: "Mientras tanto, comida para mascotas en el minimercado detrás de la torre". Alice: "Por lo menos alguien pensó en gente como yo." Es la segunda pista precisa, junto con la anciana. | `street_pets_closed` |
| `BrokenPayphone` | Segunda cabina, junto al señor del diario | Falsa: "(levanta el auricular) ... No hay tono." La otra cabina (`Payphone`) tiene el diálogo de "Ni siquiera el mío". | `street_payphone_broken` |
| `VendingMachines` | Máquinas entre la panadería y los vinilos | Falsa, con humor | `street_vending` (grupo `vending`) |
| `BusStopGrandma` | Abuela (`BusStopGrandmaNPC`, col. 15, personaje `grandma` = "Anciana"), en la manzana de arriba a la derecha (se movió desde la parada; el nombre quedó) | **La precisa**: Alice se atreve a preguntarle y ella contesta "Hay un minimercado justo detrás de la torre de cristal." | `street_grandma` |
| `BusStopMap` | Mapa de rutas de la parada | A medias: "Hay tiendas pasando la torre." | `street_bus_stop` |
| `PhoneGirl` | Chica del teléfono (ya existía) | Buena pero vaga: oye "...sí, en el minimercado ese, junto a la torre de cristal...", y Alice **la repite**: "¿Un minimercado? ¿Junto a la torre?" / "Quizá ahí vendan comida para gatos." | `street_phone_girl` |
| `Delivery` | Repartidor (`DeliveryNPC`, col. 14), vereda este de la manzana central | Buena: caja de "Minimercado" con frutas | `street_delivery` |
| `AdColumn` | Columna de afiches de la manzana de Leo | Buena, la confirmación: volante con frutas | `street_ad_column` |

- **Registro:** `street_zone_1.gd` (`CLUE_AREAS`) conecta el `interacted` de
  cada pista buena o a medias con `GameManager.add_clue(id)`. Las falsas no se
  registran. Las pistas viven en `GameManager.found_clues`.
- **Lugares que reaccionan a lo que Alice ya sabe** (`CLUE_REACTIONS` en
  `street_zone_1.gd`). Si Alice vio alguna de las pistas indicadas, el área
  pasa a otro timeline. El cambio se hace en el `interacted` del área, que se
  emite justo antes de que arranque el timeline. Sin esas pistas queda el
  diálogo de siempre.

  | Área | Pistas que la activan | Timeline nuevo |
  |---|---|---|
  | `Shop`, el escaparate de Leo | `delivery_box` o `store_flyer` | `street_shop_found`: "El cartel de frutas... Es aquí." |
  | `GlassTower` | `overheard_store` | `street_glass_tower_clue`: "Junto a la torre de cristal", decía. Aquí delante no hay ningún minimercado... (mira por encima de la torre) ¿Al otro lado de la avenida? |

- **Por qué existe la reacción de la torre:** en el playtest, la jugadora
  escuchó "el de la torre", llegó a la base de la torre y se quedó sin saber
  qué hacer. La tienda de Leo está detrás de la torre, al otro lado de la
  avenida, y desde la base no se ve. Ahí la torre repite la pista y deduce
  la avenida.
- **De vaga a precisa (2026-10-23), en capas.** Cada jugador recibe solo la
  ayuda que necesita, y las citas coinciden entre sí:
  1. **La chica** da el punto de referencia, vago: "junto a la torre de
     cristal". No dice el camino.
  2. **La torre**, si Alice llega a su base habiendo oído a la chica, cita
     esa misma frase y deduce el resto: "¿Al otro lado de la avenida?". La
     dirección es un premio por haber ido, no algo que se regala.
  3. **La anciana** dice "justo detrás de la torre de cristal", y es la única
     vez en la calle que Alice le pregunta algo a alguien: la respuesta clara
     es el premio por atreverse a hablar. Desde 2026-10-25 hay una segunda
     pista precisa, el papelito de la tienda de mascotas cerrada ("...en el
     minimercado detrás de la torre"): premia mirar con atención en vez de
     hablar. (No es
     un Rompecabezas de la Ansiedad a propósito, para no saturar: el de la
     estación y los dos de Leo alcanzan.)
  4. **El recordatorio** (`LOST_TOWER_LINE`), solo tras 150 s sin avanzar:
     "Un minimercado junto a la torre de cristal... Quizá al otro lado de la
     avenida." Es la red de seguridad; quien va bien nunca lo ve.
  Se probó poner "cruzas la avenida y lo ves" en la pista de la chica, pero
  se lo daba todo hecho al jugador. Las cifras del playtest 6 (6–8 min
  perdido) están infladas por la latencia del tester.
- **Las citas tienen que coincidir.** La torre y el recordatorio repiten
  "junto a la torre de cristal", como la chica; lo de la avenida es deducción
  de Alice, no una cita, y "detrás" queda solo para la anciana. **Si se
  cambia una frase, hay que cambiar las otras:** el jugador nota cuando Alice
  "recuerda" una frase que nadie dijo.
- **"Minimercado", no "almacén".** "Almacén" puede ser un depósito o muchas
  otras cosas; "minimercado" es español neutro y se entiende como una tienda
  chica de comida. Se usa en el volante, la caja del repartidor, la chica del
  teléfono y la torre.
- **NPCs de pista vs. de ambiente.** Solo los que dan pistas (la chica del
  teléfono, la abuela de las latas y el repartidor) tienen conversación. Los
  de ambiente (`OfficeMan` —hoy la chica deportista, ver "NPCs repetidos"—,
  `Student` y los peatones
  `PedestrianA`/`PedestrianB`, más `NewspaperReader`, `VinylBrowser` y
  `BenchSitter`) son `AmbientThought`: sin globito; cerca de ellos aparecen
  las burbujitas sobre Alice y Espacio muestra una línea en la nube (su mejor
  momento de los diálogos viejos, recortado a 1 o 2 líneas). Sus `.dtl` (`street_office_man`, `street_student`,
  `street_headphones_guy`, `street_pedestrian_cap`,
  `street_pedestrian_blonde`) se borraron. El gato es la excepción: conserva
  su diálogo (Wilson).
- **Los peatones solo se paran si Alice les "habla"** (Espacio). Pasar al lado
  no los detiene. Al pulsar, `_on_pedestrian_interacted` los congela mirándola
  hasta que termina **su** pensamiento (`RemarkInteractable.remark_finished`),
  no cualquiera: si el Espacio corta un pensamiento del suelo, el fin de ese no
  los suelta. Varios Espacios seguidos solo alargan la parada (contador en el
  meta `talk_holds`), y siguen con el paso que traían. Para que sea fácil
  alcanzarlos caminando, su `AmbientThought` tiene un círculo de 24 px (no
  16). El gato sí se para por cercanía (`pause_near_player`, 20 px).
- **NPCs repetidos (2026-10-25).** El chico de auriculares salía en las cuatro
  escenas. Ahora el andén de salida y el tren comparten gente a propósito
  (subieron al mismo tren), y la estación desconocida y la calle usan
  personajes de la hoja que no salían en ningún lado:

  | Escena | Nodo | Antes (col.) | Ahora (col.) | Texto nuevo |
  |---|---|---|---|---|
  | Estación desconocida | `LinseningGuyNPC` / `ListeningGuy` | auriculares (4) | guitarrista (16) | "Toca como si nadie lo estuviera escuchando." / "Qué envidia." |
  | Estación desconocida | `OficinistManNPC` / `OfficeWorker` | oficinista (7) | hombre calvo (20) | "Tiene cara de pocos amigos. No lo miro." |
  | Estación desconocida | `NormalGuyNPC` / `VendingGuy` | chico (6) | niño del globo (19) | "Un niño con un globo." / "Es el único aquí que no tiene prisa." |
  | Calle | `HeadphonesGuyNPC` / `HeadphonesGuy` | auriculares (4) | chica con perro (18), **quitada** después: su sitio, junto al STOP, lo ocupa la pareja | ("Saca a pasear al perro como si nada." / "Yo tuve que ensayar en el espejo para salir." — línea libre para reubicarla) |
  | Calle | `OfficeManNPC` / `OfficeMan` | oficinista (7) | chica deportista (17) | "Ropa de deporte. Sale a correr... por gusto." / "A mí me cuesta salir hasta para comprar." |

  Los nombres de los nodos se dejaron igual. Siguen repitiéndose el lector de
  diario (andén y calle), la estudiante (andén y calle) y el chico sentado
  (estación desconocida y calle).
- **La pareja que discute (2026-10-25).** Al pie del paso de cebra de arriba,
  junto al café del inicio (x≈737–767), una pareja discute y tapa el paso:
  `CoupleGuyNPC` (col. 10) y `CoupleGirlNPC` (col. 12), más `CoupleBlocker`
  (`StaticBody2D`, capa 1, 34×12 en (752, 899)) para que no se pueda pasar
  entre ellos. `StreetCouple` es un `NpcTalkArea` (globito "...", porque sí
  responden) con `street_couple`:
  - Oye la discusión (personajes `couple_girl` "Chica" y `couple_guy` "Chico")
    y sale un **Rompecabezas de la Ansiedad** (`puzzles/street_couple.tres`,
    15 s): "Perdón... ¿me dejan pasar?" (`ask`) o "Ya terminarán..." (`wait`),
    con distractores "Disculpen", "cruzar", "rápido", "calle". Interrumpir a
    desconocidos es justo un momento de mucha ansiedad (regla 1 del puzzle).
  - `ask`: se callan, "Ay... perdona. Claro." / "Perdón, perdón.", y la señal
    `couple_step_aside` los aparta a los costados (`_clear_couple`): el
    bloqueo y el área se apagan. Alice: "...Lo dije." (`relaxed`). Queda en
    `GameManager.street_couple_cleared`: si vuelve a la calle, siguen
    apartados.
  - `wait`: **Alice se queda escuchando y se entera de chismes**, uno nuevo
    cada vez que espera (`GameManager.street_couple_waits`, que sube con la
    señal `couple_waited`; dura entre visitas):
    1. "¡Y encima invitaste a tu ex al cumpleaños de MI hermana!" / "¡Es amiga
       de tu hermana!..." → Alice: "...¿A su ex?" / "No debería estar
       escuchando esto."
    2. "¿Y lo del perro?..." / "¡Se comió mis zapatos nuevos, Marcos!" →
       Alice (por Wilson y sus zapatos): "Igual que en casa..."
    3. y siguientes: "¡No me hables así delante de la gente!" / "¿Qué gente?
       ¡Si no hay nadie!" → Alice: "...Estoy yo."
  - Silencio: "(abre la boca, pero no le sale nada)" / "Siguen discutiendo."
  - Después de esperar o de callarse, Alice pregunta "¿Lo intento otra vez?" y
    hay un menú: **"Intentar hablarles otra vez"** salta (`jump try`) a la
    etiqueta `label try`, justo antes del puzzle, sin salir de la
    conversación; **"Cruzar por el otro paso"** termina con "Mejor cruzo por
    el otro lado." (`nervous`).
  - Ojo con Dialogic: un menú (`- opción`) tiene que ir **justo después de una
    línea de texto**. Si va después del cierre de un `if/else` (o de un
    comentario `#`), no se muestra y la conversación termina sin preguntar.
    Por eso está la línea "¿Lo intento otra vez?".
  - **Nunca bloquea el juego:** el paso de cebra de la derecha lleva al mismo
    lado.
  - **Se ve de lejos que discuten:** `StreetCouple/ArgueFx` (`AnimatedSprite2D`,
    `assets/couple_argue.aseprite`, tag `argue`, 4 frames de 0,22 s) muestra
    un "!!" amarillo y un "#!" rojo (palabrota de cómic) que se alternan sobre
    él y sobre ella, con un saltito de 1 px, en el estilo del "MEOW!" de
    Wilson (amarillo `#fbf236`, contorno negro que sigue cada signo). Se
    esconde cuando se apartan (`_clear_couple`). Se puede mover arrastrando el
    nodo en el editor.
  - `street_zone_1.gd` despacha `anxiety_puzzle:<id>` con `ANXIETY_PUZZLES`,
    igual que la estación y la tienda de Leo.
- **El coche aparcado (2026-10-25).** Un coche negro aparcado en la calle de
  las casas, junto a la acera de la parada (`MiddleLayer/ParkedCar` en
  (505, 839): `Sprite2D` con la región (8, 88, 83×40) de
  `assets/vehicles.aseprite`, que ahora se importa como textura estática).
  `InteractableDetectors/ParkedCar` (área de 80×14 en el borde de la acera,
  `one_time_interaction`) abre `street_car`.
  - **Por qué se acerca Alice:** su reflejo en la ventanilla oscura. Mira que
    no haya nadie y se arregla el pelo: Alice nunca se mira en público, y la
    única vez que lo hace la "pillan". Retoma el espejo de casa y el miedo a
    ser vista. (Primero se probó un gato dibujado en el polvo, pero Alice
    hacía algo raro sin motivo; se descartó.)
  - El dueño aparece "de la nada" (`car_owner_appears`: `CarOwnerNPC`, col. 7,
    el oficinista del maletín, sin colisión, con un fundido). Se coloca
    respecto al sprite `Body` del coche (`CAR_OWNER_OFFSET`, junto a la puerta
    del conductor, en la acera), así que si se mueve el coche en el editor él
    lo sigue. Personaje `car_owner` = "Dueño". "¿Todo bien?". Alice se queda helada (`shocked`) y sale un **Rompecabezas de la
    Ansiedad** (`puzzles/street_car.tres`, 15 s): "Solo... me estaba...
    arreglando el pelo." (`explain`) o "Perdón, perdón." (`sorry`), con
    distractores "mirando", "coche", "nada", "robar".
  - Ninguna rama la juzga: el dueño se ríe con ella ("Tranquila. Yo también lo
    hago en todos los coches."; con `sorry`: "¿Perdón por qué?..."; con
    silencio: "Tranquila, mujer..."). "Bueno, me voy, que llego tarde." →
    `car_drives_away`: él se sube y el coche se va hacia la derecha (760 px
    en 3 s). Alice: "(se va casi corriendo) ...Quiero que me trague la
    tierra." / "Pero se rió conmigo. No de mí." (`nervous` → `relaxed`).
  - `GameManager.street_car_gone`: al volver a la calle ya no está.
  - Se quitó el pensamiento de paso `ShopWindowReflection` ("Mi reflejo en el
    escaparate..."): el momento del reflejo es el coche, y tener los dos cerca
    repetía la idea.
- **Coches aparcados de decorado** (`MiddleLayer/ParkedVehicles`, con
  y-sort): `Sprite2D` con una región de `assets/vehicles.aseprite`,
  `centered = false` y `offset = (-ancho/2, -alto)`, así el punto de apoyo es
  el centro del borde inferior (para ordenarse bien con Alice). Están sobre la
  calzada, que ya tiene colisión, así que no llevan cuerpo propio. No tapan
  ningún paso de cebra.

  | Nodo | Región | Dónde (borde inferior) |
  |---|---|---|
  | `BlueCar` (de perfil) | (6, 22, 85×42) | (697, 345): avenida de la torre, carril de abajo, a la derecha de la torre. Más abajo se metía en la valla de la plaza. |
  | `BrownVan` (desde atrás) | (110, 37, 36×59) | (875, 656): calle vertical derecha, carril derecho, entre los dos cruces |
  | `WhiteVan` (desde atrás) | (174, 29, 37×67) | (266, 631): calle vertical izquierda, carril derecho, entre los dos cruces |

  Las furgonetas se ven de espaldas: están aparcadas mirando calle arriba. Si
  hicieran falta en el otro carril, habría que dibujarlas de frente.
  - **Cada uno tiene un pensamiento** (`RemarkInteractable` en la acera, sin
    globito; la línea sale en la nube). Por la regla de coherencia: el coche
    negro responde, así que los demás coches también. No repiten lo del
    reflejo (eso es del coche negro) y cada uno dice algo de Alice:
    `BlueCarRemark` (697, 356, sobre la valla de la plaza; se alcanza desde la
    acera de abajo) "Nunca aprendí a conducir. Tampoco tuve a dónde ir.";
    `BrownVanRemark` (893, 626) "Una mudanza. Alguien empezando de cero... Qué
    valor."; `WhiteVanRemark` (290, 597) "Hay alguien dentro comiéndose un
    bocadillo. No miro. No miro."
- **Ojo con `StreetRoadColisions`:** es una capa de colisión y tiene que estar
  oculta (`visible = false`; las colisiones funcionan igual). Al editar el mapa
  quedó visible una vez y tapaba media calle con marrón.
- **Una pista no puede depender de otra.** El jugador puede verlas en
  cualquier orden, o ninguna, así que ningún texto debe nombrar una pista
  anterior (por ejemplo "como en la caja del repartidor").

### Tono de los diálogos
Todos son monólogos de Alice: los NPCs no hablan. Al escribir uno nuevo:
- **Poco texto y nada de explicar lo que ya se ve.** El jugador ya sabe que
  está perdida y sin teléfono. No hace falta repetir el objetivo (la comida de
  Wilson) en cada diálogo. Ya lo dicen `street_arrival`, el de
  gorra roja, la entrada del metro y el límite del mapa.
- **Mostrar, no decir.** El teléfono público termina en "Ni siquiera el mío" en
  vez de "estoy sola". La panadería cierra con "No. Es para Wilson." y nada más.
- **Variar el cierre.** Su timidez aparece de varias formas: el oficinista se
  echa atrás ("No. Mejor no."), la estudiante aparta la mirada, la rubia
  intenta hablarle pero apenas se le oye. No todos los NPCs terminan con Alice
  decidiendo no hablar.
- **Las acotaciones van en minúscula, entre paréntesis y sin punto**
  (`alice: (se acerca al escaparate)`). Si la acción es de Alice no se nombra. Si es
  de otro personaje, sí: `(la chica levanta la vista un instante; Alice aparta
  la mirada)`.
- **Las acotaciones no pueden contradecir lo que pasa en pantalla.** Los
  peatones siguen caminando mientras Alice les habla (ver
  `stops_when_talked_to`). Si un peatón se configura para frenarse, nada de
  "(la chica se aleja)".

---

## 11. La tienda de Leo (`scenes/leo_store_scene/scenes/leo_store.tscn` + `.gd`)
Es el interior al que se entra por `ShopDoor` en la calle. Acá pasa **la
primera conversación con Leo**, la escena "Escena Leo" del Twine
(`Documents/Twine/Stories/Escena Leo.html`), adaptada a las reglas del juego.

```
LeoStore (Node2D, y_sort)               leo_store.gd
├── InferiorLayer / MiddleLayer / SuperiorLayer   el tileado de la tienda
│   └── MiddleLayer/NPCS/Leo   StaticBody2D: AnimatedSprite2D (leo_npc.aseprite)
│                               + colisión en los pies
├── CounterCollision           StaticBody2D: bloque de las dos cajas y baranda
├── InteractableDetectors
│   ├── LeoCounter             NpcTalkArea "[Espacio] Hablar" (su burbuja va sobre Leo)
│   ├── TunaShelf              la góndola de arriba a la izquierda: ahí está el atún
│   ├── DrinksShelf, PantryShelf, CannedShelf, SnacksShelf, CleaningShelf
│   │                          las otras cinco góndolas: Alice busca y no encuentra
│   ├── FruitCrates            "[Espacio] Mirar", las cajas de fruta (secundario)
│   └── ExitToStreet           SceneTransitionArea a la calle
└── ThoughtTriggers/CrushThought   franja de suelo: pensamiento "Es muy lindo"
```

### El flujo (los 11 pasos del guion)
1. **Al entrar** (`_play_greeting`, tras 1 s de fundido): `leo_store_greeting`.
   Leo saluda con la animación `wave` durante todo el diálogo de entrada, y
   vuelve a `idle_side` justo cuando Alice se desvía a las góndolas (señales
   `leo_wave` / `leo_wave_end`). Cuando cruza hacia los pasillos de la izquierda
   pisa `CrushThought`, una franja de suelo vertical (12×190 en x≈572, de
   y 280 a 470), y sale la nube de pensamiento: "Ese es el cajero...", "...es muy lindo.",
   "¿Por qué pensé eso?". Si sube derecho por el pasillo del mostrador no la
   cruza. Sale una sola vez en todo el juego
   (`GameManager.leo_crush_thought_shown`), aunque Alice salga y vuelva.
2. **Buscar la lata.** Las seis góndolas dicen lo mismo, "[Espacio] Buscar",
   para que la del atún no se destaque. El atún está solo en `TunaShelf`, la
   de arriba a la izquierda, lejos de la puerta. En las otras cinco Alice
   busca y no encuentra (`leo_store_shelf_drinks`, `_pantry`, `_canned`,
   `_snacks`, `_cleaning`, conectadas desde `SEARCH_SHELVES`); con la lata ya
   encontrada todas dicen `leo_store_shelf_done`. En `TunaShelf`
   (`leo_store_tuna`) por fin la encuentra y agarra una sin mirar.
3. **El mostrador** cambia según el paso: sin lata, `leo_store_counter_early`
   ("Primero... la comida de Wilson"); con lata, `leo_store_checkout`; después
   de hablar, `leo_store_after`. Se elige en `_on_counter_interacted`, que
   corre antes de que el área arranque su timeline (igual que en la calle).
4. **`leo_store_checkout`** tiene las tres decisiones del Twine. Las dos
   primeras son **Rompecabezas de la Ansiedad** (ver `AnxietyPuzzle`, sección
   5); la tercera es un menú normal:
   - "¿Estás bien?" (`puzzles/leo_are_you_ok.tres`): "La verdad... no. Me
     perdí." → `truth` (+1), "N-no, estoy bien." → `lie` (0), "(...)" o
     tiempo agotado → `silence` (−1). Las tres ramas terminan en que Alice se
     perdió. Distractores: "Sí...", "metro", "Wilson".
   - El número (`puzzles/leo_number.tres`): "Oye, ¿me das tu número?" → `ask`
     (+1, iniciativa); "Bueno... gracias." → `leave`; silencio → Leo se lo da
     igual. En todos los casos Alice termina con el número (`leo_number`).
     Distractores: "teléfono", "atún", "adiós".
   - Tienen tres distractores cada uno; el de la estación, que es el
     tutorial, solo dos. (Hasta el 2026-10-23 los de Leo no tenían ninguno:
     se habían perdido al guardar desde el editor.)
   - Darle el suyo (menú): +2 si había pedido el de él, +1 si no; o no
     dárselo (0).
5. **La salida.** `ExitToStreet` está siempre bloqueada (`is_locked`).
   **Sin haber pagado** (`leo_talk_done` en falso, 2026-11-14, el usuario no
   quiere que se pueda salir sin la comida de Wilson): `_refuse_to_leave()`
   muestra en la nube una de `LEAVE_REFUSAL_LINES` ("No puedo irme ahora.",
   "Tengo que encontrar la comida de Wilson.", "Sé que estás nerviosa, Alice,
   pero tenemos que hacer esto."), al azar y nunca la misma que la anterior,
   y la hace retroceder 16 px hacia dentro (`LEAVE_REFUSAL_STEP`), como un
   borde del mapa. Antes se podía salir a la calle sin comprar.
   **Ya pagado:** al intentar salir, `blocked_interaction` dispara
   `leo_store_farewell` ("Oye, Alice", dos variantes) y al cerrarse se pasa a
   `scenes/demo_end/demo_end.tscn`. Leo solo nombra a Wilson si Alice se lo
   dijo (rama de la verdad o al pedirle el número, señal `leo_knows_wilson`);
   si no, dice "tu gato".
6. **La reflexión y `demo_end.tscn`**: al salir, `_leave_store` usa
   `FadeTransition.transition_with_interlude` (la misma pieza que la escalera
   al metro) para contar, con la pantalla en negro, cómo Alice sale a la calle.
   Hay dos versiones según si le dio su número (`REFLECTION_GAVE_NUMBER` /
   `REFLECTION_KEPT_NUMBER`) y un cierre común (`REFLECTION_END`, que termina
   con el salto de tiempo hasta la plaza, adonde lleva ahora; `demo_end` llega
   al final de la plaza, sección 15). Antes era
   una timeline de Dialogic (`leo_store_reflection`, borrada) con la caja de
   diálogo sobre negro. `demo_end.tscn` muestra, sobre la portada oscurecida
   (`ui/cover.aseprite` al 30 %), uno tras otro, "Continuará...", "Gracias por jugar" con la invitación a dejar un
   comentario, y dos opciones que se eligen con flechas y Espacio, como en la
   pantalla de idioma: **Empezar de nuevo** (`GameManager.reset()` +
   `Dialogic.VAR.reset()` y vuelta a la pantalla de idioma) y **Salir**
   (`AppExit.quit_game()`). Las opciones solo responden cuando ya
   aparecieron, para que un Espacio de más no cierre el juego.
   **Canción del final (2026-12-15):** su `SceneAudio` toca entera la canción
   de Alice (`audio/music/clara_ocupar_espacio.ogg`, 3:36, sin Loop), que
   entra con el fundido de `SoundManager` tras el interludio de cierre de la
   escena de Clara. Suena una vez y luego queda en silencio. La pantalla no
   se cierra sola, así que nada la corta. Al elegir cualquiera de las dos
   opciones, la música se apaga a la vez que la pantalla funde a negro (en
   **Salir** también: 1 s y se cierra). El título, «Grito en voz baja» /
   "Quietly Loud" (`SongTitle`), sale pequeño abajo a la derecha junto con
   los agradecimientos.
   `GameManager.reset()` toma los valores iniciales de una copia nueva del
   script, así que una variable nueva de estado vuelve a cero sola (salvo las
   de `NOT_RESET`: la referencia a Wilson y `missing_prep_text`).

### Estado en `GameManager`
`leo_greeted`, `leo_has_tuna`, `leo_talk_done`, `leo_confidence` (la
"confidence" del Twine, guardada para escenas futuras),
`leo_alice_took_initiative`, `leo_gave_number`, `leo_knows_wilson` y el objeto `leo_number` en
`collected_items`. Se actualizan con señales de Dialogic (`leo_greeted`,
`leo_tuna_taken`, `leo_took_initiative`, `leo_number`, `leo_gave_number`,
`leo_talk_done` y `leo_confidence:<n>`). Si Alice sale a la calle antes de
hablar y vuelve, la escena sigue desde donde quedó y no repite el saludo.

### Decisiones al adaptar el Twine
- La prosa pasa a acotaciones: lo de Alice como `alice: (...)` y lo de los
  demás como narración sin nombre (`(Leo no se ríe. Solo asiente.)`). Lo que
  Alice piensa en el momento va en la nube de pensamiento (paso 1).
- El paso 4 es jugable: el mostrador no deja avanzar hasta tener la lata.
- Español neutro en Leo: el guion traía "boli", "pues", "vale". Se usa
  "bolígrafo" y tuteo, como el resto del juego.
- Tres arreglos de continuidad: Alice escribe su número en **una esquina
  arrancada** del ticket (en el Twine se lo daba entero y se quedaba sin el de
  Leo); "sobre todo los lunes" pasó a "antes del primer café" (el oficinista
  de la calle sugiere que es domingo); y Leo explica que **el metro de esa
  calle es el de la línea que termina en la terminal**, y que la otra línea
  pasa por la plaza (si no, no se entiende por qué Alice no vuelve por donde
  vino). Se quitó "no tenía otra cosa que hacer hasta averiguar cómo volver":
  Alice salió justamente a comprar la comida.

### Medidas y colisiones
- **Alice** arranca en (591, 504). La cámara baja hasta y=600 (antes 552)
  para que, en la puerta, Alice quede por encima de la caja de diálogo. **`ExitToStreet`** está en (593, 524) con
  32×24: más abajo el detector de Alice ya no llega, porque la colisión de la
  entrada la frena en y≈505.
- La cámara está limitada a 314–774 × 185–600.
- Leo está en (730, 466), detrás de la caja de abajo, y `LeoCounter` en
  (703, 450).
- **Los mostradores y la baranda no tienen colisión en el tileset** (las
  góndolas sí). Por eso existe `CounterCollision`: sin él Alice atravesaba la
  caja y quedaba encima de Leo. Si se pinta esa colisión en los tiles, se
  puede borrar.
- Las áreas de las góndolas cubren cada grupo de estantes con 6 px de margen
  arriba y abajo, así se pueden usar desde los dos pasillos. Sus carteles
  están subidos por encima del estante (offset ≈ −40): en el sitio por
  defecto tapaban el pensamiento que sale después de agarrar la lata.
- **Todas las áreas de esta escena tienen `[editable path]` en el `.tscn`.**
  Sin eso, al guardar la escena desde el editor Godot descarta los cambios de
  forma y de cartel de los hijos de cada instancia (ya pasó una vez con
  `LeoCounter` y `TunaShelf`). Si agregas otra área instanciada, márcala con
  "Hijos editables".
- Los carteles "[Espacio] Buscar" van centrados sobre su góndola (offset
  −7/7). Puestos encima del estante parecían de la góndola de arriba.

### Y-sort de los muebles
Góndolas, heladeras, frutas, freezers y la maceta están en
`AssetsLayerInferior`, que ahora tiene `y_sort_enabled` (antes no, y Alice se
dibujaba siempre encima). Cada tile tiene `y_sort_origin` apuntando a la base
de su mueble: el final de su columna de tiles menos 4 px, que queda por
encima del punto más cercano al que llega Alice desde abajo (p. ej. góndolas
de abajo: base 428, Alice frena en 435). Los mostradores
(`AssetsLayerSuperior`) usan la misma regla. Excepciones:
- Las dos alfombras de las cajas tienen origen −64: son planas y Alice
  siempre va encima.
- Lo que está contra las paredes laterales (las columnas de estantes, las
  rejillas y los cuadros de los costados) tiene origen −64, como las
  alfombras: Alice nunca puede quedar detrás, así que siempre va delante. Con
  origen 0 por tile, el estante de abajo le tapaba las piernas al pararse al
  lado. La excepción es la maceta de abajo a la izquierda, que comparte tiles
  con la de la puerta y se ordena por su base.
- El poste bajo la caja de abajo va por tile (origen 0).
Los valores se calcularon con un script en Godot que recorre las celdas de
cada capa. Si se pintan muebles nuevos, hay que darles su `y_sort_origin`.

### Sprite de Leo
`global/npcs/assets/leo_npc.aseprite`, 32×32, basado en la ilustración de
Leo: pelo castaño despeinado, ojos celestes, camisa naranja arremangada,
delantal con el carrito, pantalón gris azulado y zapatillas grises. Tags:
`idle_side` (mirando a la izquierda, hacia su mostrador; es su pose normal,
`LEO_IDLE` en `leo_store.gd`), `idle_front` (con parpadeo; respaldo si falta
`idle_side`) y `wave` (retocado a mano), que solo usa al saludar al entrar. Se importa como
`SpriteFrames`, igual que `pedestrian_blonde`.

---

## 12. Idiomas (español e inglés)

El juego se escribe en español y se puede jugar en español o en inglés. Todo
usa el sistema de traducción de Godot (`TranslationServer` + CSV importados),
y Dialogic usa el suyo encima del mismo sistema.

**Pantalla de idioma** (`scenes/language_select/`): es la escena principal.
Flechas para elegir, Espacio o Enter para confirmar, y pasa al apartamento con
`FadeTransition`. Viene marcado el último idioma usado. La escena tiene
`auto_translate_mode` desactivado: cada idioma se muestra con su propio nombre.

**`Localization`** (autoload, `autoload/Localization.gd`): guarda el idioma en
`user://settings.cfg` y lo aplica al arrancar, así que una escena lanzada sola
desde el editor también sale en el último idioma elegido.
`Localization.set_language("en")` cambia todo el juego.

**Los textos, en tres CSV** (`translations/`, columnas `keys,es,en`):

| Archivo | Qué tiene | Clave |
|---|---|---|
| `dialogic_timeline_translations.csv` | Todas las líneas y opciones de los `.dtl` | `Text/<id>/text`, `Choice/<id>/text` |
| `dialogic_character_translations.csv` | Nombres de los personajes (`.dch`) | `Character/<id>/name` |
| `game_text.csv` (solo `keys,en`) | Todo lo demás: pensamientos (`ThoughtTrigger`, `RemarkInteractable`, `AmbientThought`, `BoundaryArea`), `prompt_text`, textos de `Label`/`Button`, constantes de código (`LOST_LINES`, `STUMBLE_LINE`, el interludio de Leo...) | el propio texto en español |

- **Dialogic:** cada línea de un `.dtl` lleva al final un `#id:xx`. Ese id es
  la clave en el CSV: **no lo borres ni lo copies a otra línea** al editar.
  Si cambias el texto en español, el inglés sigue siendo el viejo hasta que
  lo actualices en el CSV.
- **`game_text.csv`** usa el texto en español como clave: si una línea no
  está en el CSV (o su columna `en` está vacía), se ve en español. Si cambias
  una línea en español en el inspector, su traducción se pierde (queda la
  vieja en el CSV como fila huérfana hasta la próxima actualización).
- **Qué textos encuentra el recolector:** en escenas, las propiedades
  `lines`, `first_line`, `thought_lines`, `thought_text`, `prompt_text`,
  `interlude_lines` (y `text` de `Label`/`Button`); las mismas en los `.tres`
  (p. ej. `global/remarks/ambient_npc_pool.tres`); en código, las constantes
  que parecen frases y cualquier literal escrito como `tr("...")`. Las
  constantes se recorren enteras: textos sueltos, `Array`,
  `PackedStringArray` y los **valores** de los `Dictionary`, también
  anidados (las claves son ids y no se recogen). Antes del 2026-11-17 solo
  miraba textos y listas de primer nivel, así que al actualizar el CSV
  **borraba unas 100 claves** que la plaza guarda en diccionarios (charlas y
  curiosidades de Lía, cabinas, pensamientos, guardia...). Comprobado con
  el arreglo, dentro del juego y en modo `--script`: el CSV sale con las
  mismas 309 claves y sin perder ningún `en`. Un texto
  nuevo con otro nombre de propiedad hay que añadirlo a
  `TranslationCollector.TEXT_PROPERTIES`.
- **Cómo se traduce en el juego:** `ThoughtBox.say()` pasa cada línea por
  `tr()`; los `Label` y `Button` se traducen solos (`auto_translate`), y por
  eso `prompt_text`, el interludio de `FadeTransition` y los textos fijos de
  las escenas no necesitan código. Una constante nueva de código que se
  muestre de otra forma necesita su `tr()`.
- **Puzzles:** tienen su propia versión por idioma (ver `AnxietyPuzzle`, §5).
- **Texto dibujado en el arte** (carteles, "MEOW!"): no se traduce.

**Flujo al escribir texto nuevo:**
1. Escríbelo en español, como siempre.
2. Diálogos: Dialogic → Ajustes → Traducción → **Update CSV files** (añade los
   `#id:` nuevos y las filas al CSV, sin tocar las traducciones que ya hay).
   **Cuidado:** si sale un aviso de que cambiaron los ajustes, elige
   "Keep old & Generate new": el botón OK de ese aviso, y el botón de borrar
   traducciones de esa pestaña, borran los CSV con todo el inglés.
3. Resto del texto: abre `global/localization/update_translations.gd` en el
   editor de scripts y pulsa **Ctrl+Shift+X** (Archivo → Ejecutar).
4. Rellena la columna `en` de las filas nuevas (Excel/Sheets/un editor de
   texto; guárdalo en UTF-8). Godot reimporta el CSV solo.

Desde la terminal, con el editor cerrado, todo de una vez:
`godot --headless --path . --script res://global/localization/update_translations_cli.gd`
(`TranslationCollector`, `global/localization/translation_collector.gd`).

Añadir un tercer idioma: una columna nueva en los CSV, su código en
`Localization.LANGUAGES` y en `TranslationCollector.LOCALES`, una opción en la
pantalla de idioma, y versiones de los puzzles.

### Español neutro (2026-11-15)
Todo el texto en español está en un español neutro de doblaje, sin marcas
fuertes de España ni de un solo país (revisión de Guion aprobada por el
usuario: `narrative/revision_espanol_neutro.md`). Al escribir texto nuevo:

| Se usa | Se evita |
|---|---|
| auto, estacionado | coche, carro, aparcado |
| lentes | gafas, anteojos |
| refrigerador | nevera, frigorífico |
| boleto (del metro); "ticket" solo para el recibo de la tienda | billete |
| teléfono | móvil, celular |
| paso peatonal | paso de cebra |
| folleto | volante, flyer |
| tomar (un tren), agarrar (con la mano) | coger |
| Bueno, Está bien, De acuerdo; coletilla "¿sí?" | vale, ¿vale? |
| ustedes | vosotros, os, vais |
| dice (un texto escrito) | pone |
| mostrar | enseñar (con ese sentido) |
| a lo mejor, quizá / de todos modos, aun así | igual (con esos sentidos) |
| cuando sea grande (Lía) | cuando sea mayor |
| seguro que + verbo | "seguro" sin "que" |
| "lindo" para personas, "bonito" para cosas | — |

Diminutivos de niña en Lía (poquito, despacito) sí; regionales en la
narración o en Alice (cachetes, chiquito), no. Al aplicarla se cambiaron solo
los textos en español: las líneas de las timelines conservan su `#id` (se
rehízo la columna `es` del CSV y el inglés de las cuatro que cambiaban de
sentido), y en `game_text.csv` cambiaron a la vez la clave y el texto en el
código o la escena. También se borraron dos claves que ya no usaba nada.

---

## 13. Sonido

Todo el audio está en `audio/` (`ambience/`, `music/`, `sfx/`), ya recortado, en
bucle y con el volumen igualado. De dónde sale cada archivo, y qué se le hizo,
está en `audio/CREDITS.md` (todo de Pixabay, sin atribución obligatoria).

**Tres buses** (`default_bus_layout.tres`, panel Audio del editor): `Music`
(−2 dB), `Ambience` (−8 dB: el ambiente es aire de fondo, nunca tapa la música) y `SFX`. Para subir o bajar un tipo de sonido en todo
el juego, se toca el bus, no cada archivo.

**`SoundManager`** (autoload, `autoload/SoundManager.gd`): sobrevive a los
cambios de escena, así que el sonido de una escena se funde con el de la
siguiente (1,5 s) en vez de cortarse. API: `set_music(stream, db)`,
`set_ambience(stream, db)` (null = silencio; si es el mismo stream sigue
sonando donde iba) y `play_sfx(stream_o_nombre, db, pitch)`.

**`SceneAudio`** (`global/scene_audio.gd`): un nodo por escena dice qué suena en
ella, con `ambience`/`music` y su volumen en el inspector. Hueco vacío =
silencio (lo anterior se apaga). Una escena sin `SceneAudio` deja sonar lo que
hubiera.

**Música propia** (ElevenLabs, 2026-11-11, ver `audio/CREDITS.md`): cada
momento es una **lista** (`audio/music/playlists/<nombre>.tres`,
`AudioStreamPlaylist`, orden aleatorio, en bucle, 2 s de fundido entre
pistas), no un archivo en bucle: así alterna las variantes. Las pistas están
igualadas a −21 LUFS (FFmpeg `loudnorm`) y el volumen de cada escena se ajusta en su
`SceneAudio`. Para añadir una variante, se mete el OGG en la lista. Si dos
escenas seguidas usan la misma lista (calle → plaza), la música sigue sin
cortarse.

| Escena | Ambiente | Música |
|---|---|---|
| Selección de idioma (menú) | — | `theme` (−6 dB) |
| Apartamento | `apartment` (salón, tráfico lejano; −2 dB) | `apartment` (−8 dB, debajo de los diálogos) |
| Andén | `metro_platform` (andén + gente) | — (falta la del metro) |
| Vagón | (su `TrainAmbience` propio, `train_ride`, que se apaga al dormirse) | — (`HeadphonesSong` propio mientras se duerme, sección 8) |
| Estación desconocida | `unknown_station` (andén vacío, apagado) | — |
| Calle | `street` | `street` (−12 dB, casi de fondo) |
| Plaza | `street` | `street` (−12 dB); `lia` (−10 dB) desde `lia_grabs_sleeve` hasta que Lía se va con su madre (`plaza.gd`, `LIA_MUSIC`) |
| Tienda de Leo | `leo_store` (nevera) | `leo_store` (−6 dB) |
| Fin de la demo | — | `clara_ocupar_espacio` entera, una vez, sin bucle (2026-12-15) |

**Efectos y dónde se disparan:**
- **Tren:** `metro_stations.gd` hace sonar la llegada al llamar al tren y la
  campanita al abrir y cerrar las puertas (señales `doors_opened`/`doors_closed`
  de `metro_train`). `unknown_station.gd` hace sonar la salida al irse el tren: el sonido va pegado al tren (`AudioStreamPlayer2D` hijo de `MetroTrain`, se desplaza y se atenúa con él) y además se apaga en lo que tarda el tren en irse (`arrival_time * 1.5`), así que se disipa mientras se aleja.
- **Puertas** (`basic_door.gd`): `open_sound` (export) al abrirse. Vacío = puerta
  muda.
- **Campanita de la tienda:** al entrar (`leo_store.gd`, `_ready`).
- **Wilson:** mientras maúlla (animación `meowing`), un maullido cada
  `meow_interval` s (3). Suena desde donde está él (`AudioStreamPlayer2D`, se
  apaga a `meow_hearing_distance` px), así que se pierde al alejarse y no
  sigue en el interludio. Después de la despedida (`stay_home()`, la llama
  `outside_door.gd`) solo maúlla `meows_after_goodbye` veces (2). En los diálogos, `[signal arg="sfx:meow"]` antes de cada
  línea en que maúlla.
- **Desde Dialogic:** `[signal arg="sfx:<nombre>"]` con cualquier nombre de
  `SoundManager.SFX` (`meow`, `door_open`, `shop_bell`, `train_chime`).
- **Rompecabezas de la Ansiedad:** solo en los de verdad (no en el espejo), un
  latido que se acelera (×1 → ×1,4) y sube de volumen con la presión, y una
  respiración que entra al 60 % del tiempo (`BREATHING_FROM`) y no pasa de
  −24 dB. Antes entraba a la mitad y llegaba a −12 dB, y en YouTube
  comentaron que el jadeo era exagerado. Se apagan con el puzzle.
- **Pasos de Alice** (`player.gd`): en cada fotograma de `step_frames`
  (`[0, 3]`) de `walk_front/back/side` suena uno de los 4 `footstep_*.ogg`,
  nunca el mismo dos veces seguidas y con el tono un poco al azar (×0,92–1,08),
  a `footstep_volume_db` (−12). Solo con animaciones `walk_`, así que las de
  cinemática no suenan. Si un paso no cae justo cuando el pie toca el suelo,
  cambia `step_frames` en el inspector de Alice.
  Al girar caminando, la animación nueva sigue en el mismo fotograma y punto
  del ciclo (`_switch_walk_animation`) en vez de volver al 0, que es un
  fotograma de paso: si no, sonaba un paso de golpe y cortaba el anterior.
  Además, nunca suenan dos pasos a menos de 0,25 s y un paso no corta la
  cola del anterior (`max_polyphony = 2`).
- **Pantalla de idioma:** un pitido suave al mover la selección.
- **"Bajo el agua" en el Rompecabezas:** al empezar cualquier puzzle,
  `SoundManager.set_muffled(true)` baja el filtro de paso bajo de los buses
  `Music` y `Ambience` (20 kHz → 500 Hz) y los baja 6 dB en 0,6 s; al acabar
  vuelve todo. El latido y la respiración van por `SFX`, sin filtro.

Añadir un sonido: recórtalo/normalízalo, ponlo en `audio/`, apúntalo en
`CREDITS.md`, y si es un bucle activa **Loop** en su panel de importación.

**Bucles de música sin corte:** la música no se repite de punta a punta (se
notaba un corte a mitad de frase). Cada pista se analizó para encontrar dos
puntos donde suena lo mismo (mismo compás de la misma frase): el archivo
acaba en el punto final E, sus últimos 80 ms se funden con lo que suena justo
antes del punto S, y el importador vuelve a S al llegar al final (**Loop** +
`loop_offset` = S en segundos, en el panel de importación). La intro solo
suena la primera vez. Los puntos de cada pista están en `CREDITS.md`. Una
música nueva necesita lo mismo: si solo se activa Loop, vuelve al segundo 0.

---

**Arranque del tren visto desde el andén** (2026-11-17): el sonido de
salida (`audio/sfx/train_departure.ogg`) es del propio tren. `metro_train.gd`
tiene el export `departure_sound` (vacío por defecto) y
`departure_hearing_distance` (900 px). Si tiene sonido, `leave_station()` lo
reproduce en un `AudioStreamPlayer2D` hijo del tren (bus `SFX`): se mueve
con él y baja a −60 dB durante lo que tarda en irse (`arrival_time` × 1,5).
Lo usa `unknown_station.tscn`. En `metro_stations` va vacío, porque Alice
va dentro y la escena cambia enseguida. Antes, cada escena tenía su propia
copia de `_play_departure_sound()`.

**Coches que pasan** (2026-12-28): cada vehículo de `PassingTraffic` lleva
su propio `AudioStreamPlayer2D` (bus `SFX`) con un bucle por vehículo,
asignable desde el editor (exports `sounds`/`sound_volumes_db`). Los tres
bucles de Sonido son `audio/sfx/car_tyres_1`, `car_tyres_2` y
`car_tyres_heavy`. Volumen, distancia, tono y fundidos en §3,
`PassingTraffic`. Sin bucle asignado, los coches pasan en silencio. Ojo:
`AudioStreamPlayer2D` deja un sonido mono centrado 6 dB por debajo del
archivo en cada canal; la pieza lo compensa (`CENTRE_PAN_DB`), otros usos
de `AudioStreamPlayer2D` no.

## 14. Cosas pendientes / a vigilar

- **Niño del globo (2026-12-23, arte):** en `npcs_sprite_sheet.aseprite` la
  columna 19 (el niño del globo, `NormalGuyNPC` de `unknown_station`) tiene
  vacío el primer fotograma de su animación (fila 0, píxeles x 608–639,
  y 0–31): cada tres pasos el cuerpo desaparece y solo queda la sombra
  (`CharacterShadow` se dibuja siempre). Lo arregla Arte rellenando ese
  fotograma; no se tocó en código.
- **Sombra del gato de la calle (2026-12-23, arreglado):** el arte de
  `street_cat.aseprite` deja 7 filas vacías bajo las patas y
  `CharacterShadow` supone 2 (`feet_margin`), así que la sombra quedaba ~5 px
  por debajo. Su `Shadow` en `street_zone_1.tscn` tiene ahora
  `feet_margin = 7` (comprobado andando y quieto). La de Wilson no cambia.
- **Feedback de jugadores para el Rompecabezas de la Ansiedad (pendiente, 4 nov 2026).**
  Viene de un comentario de @ryux0000 en un vídeo de YouTube:
  *"You should probably have those thoughts literally switch up/change in random intervals. Probably even add thoughts like 'can I go home', 'I gotta go', etc. In my opinion the panting is kinda exxagerated."*
  Plan acordado:
  - **Pensamientos que cambian solos.** Solo las palabras distractoras (`extra_words`); las de las respuestas se quedan quietas para que el puzzle siga siendo justo. Cada pocos segundos, una distractora se desvanece y reaparece como otro pensamiento de una lista común (*"go home"*, *"just leave"*, *"they're staring"*, *"say something"*, *"too late"*…). Con más presión, cambian más a menudo. La lista va en `game_text.csv` con su versión en español.
  - **Respiración más contenida.** Hoy `BREATHING_DB` sube hasta -12 dB y entra en la segunda mitad del tiempo (`pressure * 2.0 - 1.0`). Bajar el máximo a unos -20 dB y que entre solo en el último tercio. Si sigue sonando forzada, cambiar `audio/sfx/breathing_loop.ogg` por una respiración más corta.
  - **Para la comunidad:** cuando esté hecho, enseñarlo en un vídeo ("a viewer suggested this, so I added it") y contestar a @ryux0000.

- **Crash al cerrar el juego en macOS y Windows (Godot 4.7).** Cerrar el juego después de
  haber cargado cualquier escena con `TileMapDual` termina con
  `Program crashed with signal 11` dentro de `NSApplication terminate`
  (MoltenVK). Pasa al pulsar "[Espacio] Salir" en `demo_end`, pero también con
  Cmd+Q desde cualquier escena jugable. Comprobado aislando el nodo: un
  `TileMapDual` solo crashea al cerrar, y la escena sin ese nodo cierra limpio.
  Sigue pasando aunque se libere el nodo antes de salir, y no lo causan el
  shader fantasma ni las conexiones de sus *watchers* al `TileSet`. Es un fallo
  del addon (v5.0.2) o del motor, no del juego.
  **Rodeo actual: el autoload `AppExit`** (`autoload/AppExit.gd`). En macOS
  y Windows (`FORCED_EXIT_SYSTEMS`),
  todas las salidas terminan el proceso directamente (`OS.kill` del propio
  proceso), sin pasar por el cierre normal de Godot: "[Espacio] Salir" de
  `demo_end` llama a `AppExit.quit_game()`, y Cmd+Q, Alt+F4 o el botón de
  cerrar llegan como `NOTIFICATION_WM_CLOSE_REQUEST`, que `AppExit` atiende con
  `auto_accept_quit = false`. En otros sistemas cierra con `get_tree().quit()`.
  No hay partidas guardadas, así que no se pierde nada. **Para cerrar el juego
  desde código, usa siempre `AppExit.quit_game()`, nunca `get_tree().quit()`.**
  Si una versión nueva del addon o de Godot arregla el crash, este rodeo se
  puede quitar.
  **Windows (2026-12-15):** tras cargar la plaza, de día o de noche, el
  proceso terminaba con 0xC0000005, incluso con un `get_tree().quit()` a
  secas. Probablemente es el mismo fallo, pero no se aisló el nodo. Con el
  rodeo termina con código 0: probado tras las dos plazas con la X, Alt+F4 y
  "Salir".
  **Guardar siempre al cambiar, nunca al salir:** tras `OS.kill` no se
  ejecuta nada más. Hoy solo se guarda el idioma (`user://settings.cfg`), en
  el momento de elegirlo. Si se añaden volúmenes u otros ajustes, deben
  escribirse igual. El script no es `@tool`: no corre dentro del editor.

- **La salida de `unknown_station.tscn` es un placeholder deliberado.**
  `ExitToStreet`/`ExitToStreet2` apuntan a `apartment.tscn` porque la escena de
  la calle todavía no existe — no es un bug, es la decisión consciente de no
  dejar un `next_scene_path` vacío que no lleve a ningún sitio.
- **Al salir de la tienda de Leo, Alice aparece en el inicio de la calle**
  (177, 613) y no frente a la puerta. Además los `ThoughtTriggers` de la calle
  se vuelven a disparar, porque la escena se recarga desde cero. Para
  arreglarlo hace falta un punto de aparición, como `SpawnContainers` en
  `metro_train_interior.gd`, y guardar en `GameManager` qué pensamientos ya
  salieron.
- `metro_stations.tscn` es la escena activa del andén. La copia antigua con
  espacio fue eliminada para evitar rutas ambiguas.
- **Gente del andén:** con conversación (globito "..."), `ImportantMan` y
  `TwoYoungGuys`. De fondo (`AmbientThought`): `BenchSitter` (pool),
  `ReadingStander` ("Lee de pie, en pleno andén." / "Yo me mareo si leo en el
  metro."), `PhoneGirl` ("Habla por teléfono como si nadie la oyera.") y
  `ListeningGuy` ("Auriculares puestos. Así nadie te habla." / "Yo también
  llevo los míos."). Los tres últimos antes no respondían a nada.
- La escena reutilizable de escaleras vive en `global/stairs/` y conserva su
  UID original para no romper las instancias existentes.
- **`TrainAmbience`** no tiene sonido asignado; el código lo detecta y no falla.
- El `SpriteFrames` del trabajador y de `WalkingNPC` en general siguen usando
  arte placeholder en varias animaciones — revisa `has_animation()` antes de
  asumir que algo se ve como debería.
- `basic_door.gd::_is_player_body()` acepta cualquier `CharacterBody2D`, así que
  Wilson y los NPCs también abren puertas. Puede ser intencionado.
- **Toda la calle se bajó 12 filas (384 px)** para dejar sitio a más ciudad
  arriba sin coordenadas negativas. La zona jugable va ahora de y=384 a
  y=1152 (las coordenadas de esta sección y de "Límites del mapa" son
  anteriores: súmales 384). La franja y=0–384 está vacía; los tejados más
  altos (torre de vidrio y edificio alto) llegan hasta y=256.
- La cámara de Alice en la calle tiene `limit_top = 0` y
  `limit_bottom = 1152`. Antes del cambio, la torre de vidrio y el edificio alto subían hasta
  y=-128 y quedaban cortados; con la franja nueva ya se pueden mostrar.
- La franja de arriba ya tiene y-sort y colisiones: árboles grandes, macetas
  con árbol, columna verde, jardineras y cartel del café, carrito de comida,
  contenedores y columna bajo el muro de ladrillo, parquímetro, sillas del
  patio, parada de bus y el edificio amarillo de la esquina (colisión en todo
  su contorno). `BoundaryLeft`/`BoundaryRight` ahora miden 16×1152 y cubren
  todo el alto del mapa.
- **Después del prólogo existen** la calle (sección 10) y la tienda de Leo con
  su conversación completa (sección 11), que termina en "Continuará...". No
  existen todavía los encuentros con Clara/Rosa (Lía está en la sección 15), inventario, guardado,
  menús ni arte de retratos/cinemáticas. La "confianza" con Leo ya se guarda
  en `GameManager.leo_confidence`, pero nada la usa aún.
- **`fonts/m3x6.ttf` está modificada**: la original no traía tildes, ñ ni ü,
  y esas letras salían con la fuente de respaldo (más grandes y lisas). Se le
  agregaron á é í ó ú ñ ü y sus mayúsculas con `fonttools`, dibujadas en su
  misma grilla de píxeles (la tilde son dos píxeles en diagonal, una fila por
  encima de la letra). La usan los carteles "[Espacio]", los pensamientos y
  "Continuará...". Si se reemplaza el archivo por la versión original de
  Daniel Linssen, vuelven a romperse las tildes. El prólogo en sí (apartamento → vagón →
  estación desconocida) es jugable de principio a fin.

---

## 15. La plaza: Lía (`plaza.tscn` + `plaza.gd`)

Adaptación del Twine "Escena Lia" (`Documents/Twine/Stories/Escena Lia.html`).
Por ayudar a Lía, Alice pierde el último tren: eso justifica que esté en la
plaza de noche (Clara). **Lía tiene su propio sprite** desde 2026-11-05
(`global/npcs/assets/lia.aseprite`: `idle_front/side/back` y
`walk_front/side/back`); es un `WalkingNPC` con `frames = lia.aseprite`. `_slide()`
reproduce el ciclo de caminar (`play_move()`) en los `WalkingNPC` y al final
los deja quietos mirando hacia donde iban. Su madre también tiene sprite
propio desde 2026-11-16 (`global/npcs/assets/lia_mom.aseprite`, `WalkingNPC`).

**Los movimientos de cutscene rodean obstáculos** (2026-11-17): `_slide()` y
`_walk_player()` ya no van en línea recta. Piden la ruta a `CutsceneNav`
(`global/cutscene_nav.gd`, un `NavigationRegion2D` en la raíz de la plaza),
que al arrancar hornea en segundo plano la zona caminable a partir de todas
las colisiones estáticas de la escena (tiles y `StaticBody2D`, capa 1) dentro
de `bounds`, con un margen de `agent_radius` 10 px. Con 6 px pasaban rozando
el borde de arriba de los setos, que solo chocan en su base. Mientras no está
lista, `route()` devuelve la línea recta. `_slide()` conserva la velocidad de
la línea recta, así que un rodeo tarda un poco más. Afecta a la madre, la
salida de la familia, Lía (curiosidades, palomas, Toby, ir junto a Alice),
Toby y Alice yendo al guardia. La madre camina a `MOTHER_WALK_SPEED`
(75 px/s) y la familia se va a `LEAVING_WALK_SPEED` (50 px/s). Antes
recorrían unos 400 px en 1,8 s y 3 s, y parecía que se deslizaban.
**Dos modos de ruta** (2026-11-17, corregido 2026-11-23): el césped no tiene
colisión (Alice puede pisarlo). `CutsceneNav` hornea dos mallas, cada una en
su propio mapa de navegación privado (ya no es un `NavigationRegion2D`, es un
`Node2D`):
- **Libre** (por defecto, `route(from, to)`): solo bloquean las colisiones.
  Es para los movimientos cortos: las curiosidades de Lía, ir junto a Alice,
  Toby, el guardia, el corredor.
- **Solo pavimento** (`route(from, to, true)`, y `_slide(..., true)` /
  `_path_length(..., true)` en la plaza): además evita el césped. Solo la
  usan quienes llegan o se van como transeúntes: la llegada de la madre y la
  salida de la familia. `avoid_layers` = `FloorLayer1` (el césped): cada celda
  pintada ahí entra como obstáculo (una franja por fila de celdas), salvo si
  también está pintada en `keep_layers` = `FloorLayer2`, el pavimento (parte
  de la plazoleta de la fuente tiene pavimento encima del césped). Si el
  origen o el destino están en césped no hay camino por pavimento hasta ahí,
  así que usa la libre.

Antes todo iba solo por pavimento y era un bug (vídeo del usuario,
2026-11-23): con Alice y Lía dentro del jardín del picnic, Lía salía del
jardín, daba la vuelta por la acera de fuera de la valla y el último tramo
la cruzaba (471 px en vez de 76). Probado: desde cualquier punto con línea
recta despejada las rutas a las 8 curiosidades miden lo mismo que la recta
(287 casos) y ningún tramo cruza colisiones estáticas. En el juego, Lía va
directa a cada una (también a la furgoneta de helados). La madre y la salida
de la familia siguen 100 % por pavimento.

**El sitio de Lía nunca cae dentro de una colisión:** algunos puntos de
curiosidad están sobre lo que enseñan (el del escaparate, dentro de la pared
del edificio), así que, llegando de lado, el sitio a `look_distance` caía en
la fachada. `_lia_explores()` y las palomas pasan el sitio por
`cutscene_nav.closest()`: el punto caminable más cercano. En el escaparate,
Lía queda en y=152, justo delante de la fachada.

**Aviso «Navigation region synchronization had N edge error(s)»:** ya salía
antes de los dos modos (la malla de solo pavimento da 64). Ahora sale también
para la malla libre (48). Viene de las colisiones de tiles de 8×8 que se tocan
borde con borde: el horneado deja aristas coincidentes. La peor zona es la
columna de `MiddleLayer/AddonsSuperior` en x≈1272–1280, y≈1030–1300 (el
borde derecho, abajo), más algunos remates de setos. No afecta a las rutas.
Probado sin éxito: `cell_size` 2 o 4, triangular en vez de partición
convexa, agrandar los obstáculos y excluir esa columna (quedan 34 y 18).

**Lía sigue el rastro de Alice** (2026-11-13, `WalkingNPC.follow_trail()`):
Alice va dejando un punto cada 3 px por donde pasa y Lía va al punto que queda
`LIA_FOLLOW_GAP` (24 px) atrás en ese camino, hasta `LIA_FOLLOW_SPEED`
(130 px/s), con `move_and_slide` contra el mapa (máscara 1; ella no es sólida,
así que nunca empuja a Alice). Solo pisa por donde pasó Alice: ya no atraviesa
paredes, farolas ni la calzada, y al girar Alice no salta al otro lado. Si se
queda atascada lejos más de 1,2 s, salta al rastro. Su colisión se reduce a
los pies (`LIA_FEET`, 10 × 6, en `_shrink_lia_body()`), como la de Alice.
`_lia_takes_sleeve()` / `_lia_lets_go_sleeve()` la enganchan y la sueltan
(cutscenes, Toby, palomas, curiosidad, fuente). El llanto que oye Alice al
llegar es `audio/sfx/lia_crying_loop.ogg` (bucle) en un `AudioStreamPlayer2D`
de Lía (−4 dB, se apaga a 360 px), solo en `ARRIVED`; empieza en un punto al
azar y suena más fuerte al acercarse. Bajo cada globo de "¡Mamá!" baja a
−16 dB y vuelve (`_duck_crying()`), y sigue durante el foco del metro. Se
apaga con fundido de 1 s al hablarle (su `TalkArea`) o, en la ruta del metro,
al terminar el minijuego (`_play_puzzle()`); también, por si acaso, al ir
Alice a ella, al correr ella hacia Alice y al agarrarle la manga.
La animación `cry` de `lia.aseprite` la usa `_lia_waits_crying()` al esperar
en la banca.

### Recorrido
**Textos: "Escena Lia v2"** (aprobada 2026-11-12; fuente
`narrative/twee/escena_lia_v2.twee`, de la sesión de Guion). Ids nuevos de
Dialogic `374`–`3ae` (contador 943); quitadas `302` y `31e`.

1. **Llegada** (`ARRIVED`). Nube: "Llegué. Solo falta bajar al metro y...",
   "...¿Alguien está llorando?". Lía (`MiddleLayer/NPCS/Lia`) llora
   junto a la banca con baranda que está encima de la entrada del metro, en la
   acera de abajo (1110, 1060), al mismo lado de la calle que Alice; su `Bark`
   (`SpeechBark`) dice "¡Mamá!" cada 4 s si Alice está a menos de 360 px.
   **Prisa de Alice** (`ARRIVAL_BEATS`, `_think_about_lia`): tras los dos
   pensamientos de llegada, tres más, una vez cada uno y al menos 4 s
   (`ARRIVAL_BEAT_GAP`) entre ellos: "Está sola. ¿Dónde están sus padres?"
   cuando Lía entra en pantalla; "Alguien la va a ayudar. Alguien que no
   tenga un tren que coger." a 160 px de Lía o 200 px del metro; "...Debería
   preguntarle qué le pasa. Pero el metro..." a 100 px de Lía o 130 px del
   metro. Cada entrada es `[frase, distancia a Lía, distancia al metro]`.
   **Pasos peatonales cerrados hasta conocer a Lía** (2026-11-06): el primer
   objetivo de Alice es el metro, que está de este lado de la calle. Los tres
   pasos (`MapBoundaries/Crosswalks/CrosswalkLeft`, `Middle`, `Right`, en
   x = 63, 638, 1216, y = 1016) son `BoundaryArea` como los bordes del mapa:
   Alice piensa "No me conviene alejarme. La entrada del metro debería estar
   por aquí cerca." y retrocede. El resto de la calle ya tiene colisión.
   Cada uno tiene su `CollisionShape2D` con `RectangleShape2D_crosswalk`
   (84 × 22) y "Hijos editables" activado (`[editable path=...]`): sin eso el
   editor descartó el tamaño al guardar y volvieron al área pequeña por
   defecto.
   `plaza.gd` los desactiva (`_open_crosswalks()`) con `lia_grabs_sleeve` y al
   cargar la plaza en cualquier etapa que no sea `ARRIVED`.
2. **Primera decisión** (2026-11-06: Lía ya no persigue a Alice nada más
   llegar al metro). Dos formas de llegar a ella:
   - **Hablarle antes del metro** (su `TalkArea`): `plaza_lia_meet` desde el
     principio. Descripción de la niña, Alice piensa "(tiene que ser rápido.
     El metro no la va a esperar.)" y salta a `approach` (*Rama_Acercarse*,
     +1, `lia_approached_first`) sin rompecabezas, porque ya eligió
     acercarse. Luego la **segunda decisión** (menú: calmada +2 / nerviosa +1
     / bloqueada −1).
   - **Ignorarla e ir al metro**: al entrar en `SubwayArea`,
     `_lia_at_the_metro()` bloquea a Alice y arranca
     `Dialogic.start("plaza_lia_meet", "metro")`. `[signal arg="focus_on_lia"]`
     lleva la cámara hacia Lía (`pan_camera_to`, 0,9 s). Desde el 2026-11-14
     encuadra a las dos (`_frame_alice_and_lia`: el punto medio, bajado lo
     justo para que los pies de Alice queden por encima de la caja de
     diálogo, que tapa el 27 % de abajo, `DIALOGUE_BOX_SHARE`); antes centraba
     a Lía y Alice quedaba debajo de la caja. "(La niña sigue
     llorando.)", "(Nadie se detiene...)", "(podría seguir caminando. Nadie la
     obliga a meterse. Pero no puede dejar de mirarla.)". Después el
     rompecabezas `plaza_lia` hace de las tres decisiones del Twine:
     - "ask" = *Rama_Acercarse*: `alice_goes_to_lia` (la cámara vuelve y
       Alice camina hasta 22 px de Lía) y salta a `approach`.
     - "leave" = *Rama_No_Acercarse_Pasa*: `alice_turns_away` (mira hacia la
       escalera), "da media vuelta" y `chase`: Lía corre hasta ella
       (`lia_comes_to_alice`) y le agarra la manga (−1,
       `lia_tried_to_leave`), luego `forced`.
     - callarse = *Rama_No_Acercarse_Espera*: Lía la ve, se levanta y corre
       hasta ella (`lia_comes_to_alice`), "¡Tú llevas rato mirándome!",
       luego `forced`.
     `lia_comes_to_alice` la pone en el primer sitio libre junto a Alice
     (`_free_spot_by_alice`: el lado de donde viene, el otro, debajo,
     encima; comprueba que sus pies no toquen nada sólido). Lía se desliza
     con la colisión apagada y antes podía quedar encima de la barandilla de
     la boca de metro.
     Cada señal de movimiento pausa Dialogic mientras dura. Al terminar, la
     cámara vuelve a Alice y se desbloquea.
   Todas terminan en `[signal arg="lia_grabs_sleeve"]` (`WITH_LIA`): Lía la
   sigue agarrada de la manga (Alice camina a ×0.75) y le va hablando en su
   `Bark` (ver "Burbujas de Lía" más abajo). Al empezar, nube
   (`SEARCH_START_LINES`): "Alguien en la plaza tiene que haberla visto." y
   "Solo hasta encontrar a su mamá. Después, el metro.". Si Alice vuelve al
   metro durante la búsqueda: sin pistas, "El tren todavía no ha pasado." /
   "Primero, su mamá." (`SUBWAY_WITH_LIA_LINES`); con 1 o 2,
   "Aquí no hay nadie con vestido rosa." / "Vamos, Lía. Por aquí no es."
   (`SUBWAY_SEARCHING_LINES`).
3. **La búsqueda** (`WITH_LIA`). Tres personas pueden ayudar, en el orden
   que el jugador quiera (o ninguno); con **2 pistas** (`LIA_CLUES_NEEDED`)
   Alice sabe que tiene que ir a la fuente (`KNOWS_FOUNTAIN`). En cada una,
   Lía sube la tensión:
   - **Heladero** (`IceCreamMan`, columna 22 de `npcs_sprite_sheet`, en la
     acera junto a su camión, `plaza_ice_cream`): un señor mayor y paciente.
     El camión es `ParkedVehicles/IceCreamVan`
     (`scenes/street_scenes/assets/ice_cream_van.aseprite`, textura fija,
     región 71×58 del lienzo de 100×100; la posición del nodo es la base de
     las ruedas), aparcado en el tramo despejado de la calle de abajo, junto
     al paso de cebra de la derecha. Alice tartamudea y Lía la
     interrumpe a gritos. Pista: la vio ir hacia la fuente hace unos veinte
     minutos. Si Alice no se acercó a Lía por su cuenta, después viene la
     charla de "¿Tú qué estabas comprando?" del Twine.
   - **Señora del perro** (`DogLady`, `plaza_dog_lady`): mujer joven que sale
     a correr con Toby (`MiddleLayer/NPCS/Toby`, sin "..." porque no habla).
     Desde 2026-11-03 los dos son `WalkingNPC` con sus propios sprites
     (`global/npcs/assets/sporty_girl.aseprite`: `idle_front`, `run_side`;
     `dog.aseprite`: `idle_side`, `run_side`; las columnas 23 y 24 de la hoja
     ya no se usan). Sus animaciones van en el export `frames` de cada
     `WalkingNPC` (ver más abajo) y `move_animation = "run"`. Ella va y vuelve por la acera
     de arriba, entre la valla y los edificios (`JoggingRoute/Point1`–`2`,
     y = 210, 70 px/s), y descansa 12–15 s en cada punta; se para y mira a
     Alice si se acerca a 44 px (`pause_near_player`), así se le puede
     hablar. Toby la sigue con `follow()` a 16 px a su derecha y 5 px más
     abajo; en las puntas mira hacia el siguiente tramo. Las palomas que
     estaban en esa acera (`Pigeons/TopSidewalk`) pasaron al paseo central de
     arriba (640, 300). **Colocación al hablar con ella** (2026-11-17,
     esquema del usuario; en todos sus timelines: el de la pista, `_extra`,
     `_idle` y `_after`, con o sin Lía): al empezar el timeline, Dialogic
     espera (`_runner_layout`, conectado a `interacted` →
     `timeline_started`) mientras todos caminan a su sitio por la ruta de
     `CutsceneNav`. Alice queda a 28 px a la izquierda de la corredora,
     mirando a la derecha; si venía por la derecha, la rodea por abajo.
     Lía (si está con ella) va abajo a la izquierda de Alice (−14, +12) y
     mira a la derecha. Toby va abajo a la derecha de la corredora
     (+14, +12) y mira a la izquierda. La corredora solo tiene `idle_front`
     y `run_side`, pero su `idle_front` está en 3/4 mirando a la derecha:
     durante la charla se voltea para mirar a Alice
     (`WalkingNPC.flip_front_idle`, una variable que la escena activa un
     rato y que hace que `face_direction()` voltee la pose de frente hacia
     la izquierda). Al terminar se apaga y ella vuelve a su orientación
     normal (decisión del usuario, 2026-11-17). En ese
     arreglo, `toby_comes` hace que Toby trote a olfatear las rodillas de
     Alice y vuelva a su sitio a los 1,4 s, y `lia_lets_go` solo le suelta la
     manga (Lía no se mueve). Al terminar (`_runner_talk_over`), Toby vuelve
     a seguir a su dueña, Lía vuelve a la manga si la llevaba y la corredora
     sigue corriendo cuando Alice se aleja (`pause_near_player`). Menú: preguntar igual (+1) o
     apartarse primero. Pista: iba preocupada, preguntando por una niña,
     hacia la fuente.
   - **Chico con auriculares** (`Teen`, columna 25 de `npcs_sprite_sheet`,
     sentado en la banca frontal del paseo de la derecha, raíz en (957, 502),
     `plaza_teen`, personaje `headphones_teen`): no la oye. Lía le tira de la
     manga ("¡Más fuerte!"). Menú: subir la voz (+1) o hacerle gestos. Pista:
     no vio a nadie, pero la fuente está al otro lado.
   Cada pista se manda con `[signal arg="lia_clue:<id>"]` y se guarda en
   `GameManager.lia_clues`. `plaza.gd` (`_refresh_helpers`) les cambia el
   `timeline_name` en cuanto cambia la etapa (`_set_stage()`, el único sitio
   donde se asigna `plaza_stage`) y al terminar cada diálogo. Antes solo lo
   hacía al terminar un diálogo: como la etapa pasa a `LIA_HOME` justo
   después de `plaza_lia_fountain`, el primer ayudante al que se hablaba
   tras entregar a Lía hablaba como si siguiera con Alice (2026-11-17).
   Reglas: la de la pista solo mientras se busca y no se les ha
   preguntado; en `KNOWS_FOUNTAIN`, al que nunca se le preguntó,
   `<timeline>_extra` (conversación opcional completa, ver abajo); si no,
   `<timeline>_idle` (una línea antes de Lía y otra después). Tras la
   primera pista sale "Mejor preguntarle a alguien más..." y tras la segunda
   "La fuente. Vamos a la fuente.".

   **Con 2 pistas (`KNOWS_FOUNTAIN`)** (2026-11-12, opción A del usuario):
   - Los ayudantes **que ya ayudaron** ofrecen una vez su despedida
     `plaza_<ayudante>_extra` (`plaza_ice_cream_extra`,
     `plaza_dog_lady_extra`, `plaza_teen_extra`), que termina con
     `[signal arg="lia_extra:<id>"]`; luego pasan a `_idle`.
   - El **que falta** ofrece su conversación completa normal, con una
     variante para "ya sabemos lo de la fuente": un bloque
     `if {GameManager.lia_knows_fountain}:` dentro de su timeline (getter de
     `GameManager`, verdadero en `KNOWS_FOUNTAIN`). Su `lia_clue` final ya no
     suma pista ni lanza pensamientos: `_add_clue` lo apunta en
     `GameManager.lia_extras` y pasa a `_idle`.
   - Variantes (textos de Guion): el heladero cambia "¡Hacia la fuente!"
     (`#id:328`, que pasa a un `else`) por dos líneas tras `#id:327`; la
     corredora añade dos tras `#id:343`; el chico dos tras `#id:35b` (sigue
     la burla de "superfuerte" si le subió la voz).
   La de la corredora reutiliza `toby_comes` / `lia_lets_go` /
   `lia_holds_on` (Toby se le sienta en el pie). El chico tiene además dos
   líneas al final si Alice le subió la voz (`[signal arg="lia_teen_loud"]`
   → `GameManager.lia_teen_loud`).

   **Burbujas de Lía** (2026-11-12): los textos están en
   `scenes/plaza_scene/scenes/lia_chatter.gd` (`LiaChatter`), en tres fases
   según las pistas: `EARLY` (0), `MIDDLE` (1) y `LATE` (2, camino a la
   fuente). Cada entrada es `[frase de Lía, respuesta de Alice]`. Lía dice
   una cada 20–30 s (`LIA_CHATTER_EVERY`), sin repetir hasta agotar la fase,
   y empieza de nuevo al cambiar de fase. Alice contesta **en voz alta**, en
   su propio `SpeechBark` (lo crea `plaza.gd` sobre su cabeza,
   `ALICE_BARK_OFFSET`), 1,4 s después; una respuesta `""` = se queda
   callada. Nada sale durante una conversación. Cada frase necesita su fila
   en `game_text.csv`. Seis pares por fase.
   **Burbujas que no se pisan** (2026-11-14): con Lía de la manga, la
   respuesta de Alice salía encima de la frase de Lía y no se leía ninguna.
   `SpeechBark` lleva una lista de las burbujas en pantalla (`_shown`, la más
   antigua primero) y la que salió después sube por encima de cualquier otra
   que tape (`_above_earlier_bubbles`, 4 px de separación). Vale para todas
   las burbujas del juego.

   **Lía señala a los ayudantes** (2026-11-14, playtest: la corredora se
   mueve y el chico no se ve): en `WITH_LIA`, con Lía de la manga, al pasar a
   menos de `HELPER_HINT_DISTANCE` (110 px) de un ayudante al que aún no le
   preguntaron, Lía dice sus burbujas y Alice contesta en la suya
   (`HELPER_HINTS`, mismo formato que las curiosidades, `_lia_then_alice`).
   Una vez por ayudante (`GameManager.lia_helper_hints`), nunca encima de
   otra burbuja ni de una conversación, y retrasa su charla
   (`_point_out_helpers`). El heladero está junto a su camión: antes de la
   primera pista, su aviso y la curiosidad `IceCreamVan` (versión `early`)
   hablan del mismo sitio, así que solo sale la primera que toque (cada una
   marca la otra como vista).

   **La fuente con una sola pista** (2026-11-14): llegar a la fuente en
   `WITH_LIA` con una pista no hacía nada y parecía un cuelgue. Ahora sale un
   pensamiento una vez por visita (se rearma al salir del área) y la escena
   no se dispara (`_fountain_too_early`): con una pista
   `FOUNTAIN_ONE_CLUE_LINES` ("No está aquí. Todavía no."...), sin pistas
   `FOUNTAIN_NO_CLUE_LINES` ("Una fuente... pero ni rastro de su mamá."...).

   **La entrada de la plaza** (`MapBoundaries/BoundaryEntry`, 2026-11-14):
   decía "Por ahí vine. Ahora, a buscar el metro." también con Lía. Ahora
   `plaza.gd` le cambia `thought_lines` según la etapa en su `interacted`
   (`ENTRY_LINES`): con Lía, "Por ahí vine yo." / "Su mamá se fue hacia la
   plaza, no por aquí."; después, "Por ahí no. La entrada del metro está
   aquí al lado.". La pista de Lía también cambió (`plaza_lia_meet`, ids
   293, 29d, 2a6, 2ba): su mamá se fue "hacia la plaza", al otro lado de la
   calle, no "por la entrada de la plaza", que está cerrada.

   **Cabinas de la plaza** (2026-11-14): las cuatro cabinas azules de la valla
   de abajo del parque (`InteractableDetectors/Payphones/Payphone1..4`,
   `InteractableArea` sin timeline, 18×34, en x 276/404/884/1012, y 858)
   responden igual y comparten la cuenta. Antes de Lía (`ARRIVED`) están
   apagadas (`_refresh_payphones`). Con Lía (`WITH_LIA`/`KNOWS_FOUNTAIN`), la
   primera vez Alice piensa "Una cabina. No me queda ni una moneda." y Lía
   contesta en burbujas (se sabe el número de su mamá... más o menos), con
   respuesta de Alice; las siguientes, Lía juega a llamar. Sin pista y sin
   caja. Después de que Lía se va, solo nube sobre el número de Leo, y otra
   las siguientes veces. Textos en `PAYPHONE_WITH_LIA` / `PAYPHONE_ALONE`;
   la cuenta por fase en `GameManager.plaza_payphone_visits`. Las dos
   cabinas de la calle (`street_payphone*`) no cambian: ahí Alice todavía no
   tiene el número de Leo.

   **Setos** (2026-11-14): los setos de la plaza (atlas `41–46 × 4–7` de
   `Addons`) solo tenían colisión en la fila de abajo y Alice podía cruzar
   por su mitad de arriba, como si caminara por dentro. Las filas 5 y 6
   tienen ahora colisión; la de arriba (4) sigue libre para que pueda
   quedarse detrás con las piernas tapadas.

   **Lía y las palomas** (2026-11-12, rediseñado el 2026-11-13; opcional,
   una sola vez, no da pista): empieza como una curiosidad y solo pasa a la
   caja si Alice se queda. Con Lía de la manga (`WITH_LIA` o
   `KNOWS_FOUNTAIN`), la primera vez que Alice se acerca a un grupo de
   palomas, el grupo avisa (`PigeonFlock.player_approached`) y `plaza.gd`
   (`_on_pigeons_approached`) lo pone en `calm` para que Alice no lo
   espante. No arranca si Lía ya está mirando otra curiosidad, durante el
   enfriamiento de 15 s (`CURIOSITY_COOLDOWN`), en una cutscene o durante
   una conversación. Lía suelta la manga, corre hasta 18 px del grupo y dice
   sus burbujas; Alice contesta en la suya (`LiaCuriosity`, entrada
   `"Pigeons"`; mismo formato que los puntos de curiosidad, con `lia_after`
   = lo que grita Lía si Alice sigue andando). Alice camina libre a
   velocidad normal. Cada frame (`_watch_alice_by_the_pigeons`):
   - **Se queda**: cuando ya acabaron las burbujas (no corta las de Lía),
     Alice sin moverse **y sin pulsar dirección** (empujar una pared no
     cuenta) a menos de `PIGEON_STAY_DISTANCE` (85 px) de Lía durante
     `PIGEON_STAY_TIME` (1 s desde el 2026-11-15; antes 2) → `_pigeons_up_close()`: se bloquea y suena
     `plaza_lia_pigeons`, que empieza con Alice ya parada a su lado (la
     línea «¡Mira! ¡Esa es más gorda!» pasó a ser globito); su
     `[signal arg="pigeons_fly"]` hace volar el grupo lejos de Lía
     (`fly_away_from`; si no, vuelan al terminar).
   - **Sigue andando**: a más de `PIGEON_LEAVE_DISTANCE` (110 px) de Lía,
     o empieza una conversación → `_lia_leaves_the_pigeons(true)`: Lía dice
     su `lia_after` y vuelve a la manga; el grupo deja `calm` y es un grupo
     normal (Alice puede espantarlo después).
   - **Nada de eso** en `PIGEON_WAIT` (8 s) tras las burbujas → Lía vuelve
     sola, sin frase.
   Las dos salidas ponen el enfriamiento de curiosidades y devuelven a Alice
   la velocidad de la manga. Cuenta como visto en ambos casos
   (`GameManager.lia_pigeons_seen` se pone al empezar). Los umbrales son
   amplios porque Alice nota el grupo a ~70 px de Lía. Textos de Guion
   (una sola versión para `early` y `late`: tres globitos de Lía, «Lía...»
   de Alice y «¡Espérame! ¡Adiós, paloma gorda!» al irse).
4. **La fuente** (`StoryAreas/FountainArea`, solo en `KNOWS_FOUNTAIN`):
   `plaza_lia_fountain`. Lía se pone al lado de Alice y viene la **tercera
   decisión** (esperar +2 / buscar a seguridad +1 / pánico −1 y final
   "agridulce"). `time_passes` funde a negro y deja el cielo más rojo;
   `lia_mom_arrives` trae a la madre desde `MotherStart` hasta el lado de
   Lía (es un `WalkingNPC` con su propio sprite,
   `global/npcs/assets/lia_mom.aseprite` en el export `frames`: camina con
   `walk_*` al deslizarse, mira a Lía al llegar y vuelve a caminar al irse); `lia_drawing_given` añade `dibujo_lia`; `lia_leaves` se las
   lleva a `FamilyExit` mientras siguen las líneas. Termina con el reloj de
   la fuente: Alice ya sabe que perdió el tren (`LIA_HOME`, camina a ×0.8,
   "ya no corre"). En la v2, Alice contesta "Entonces... seguiremos
   buscándola." en todas las rutas (antes solo si no se acercó primero), el
   dibujo es "para que te acuerdes de mí" en los dos finales y Alice lo
   guarda en el bolsillo de dentro. El agridulce ya no pesa como un fracaso:
   solo cambia que Alice no consigue despedirse.
5. **Bajada al andén** (`SubwayArea` en `LIA_HOME`, desde 2026-11-17,
   decisión del usuario): `_go_down_to_the_metro()` hace que Alice dé un
   paso hacia la boca y la escena funde a `plaza_metro.tscn` en
   `SpawnPoints/FromPlaza`. La etapa **sigue en `LIA_HOME`**: el contrato con
   `plaza_metro.gd` (Código 2) es que esa escena pone `MISSED_TRAIN` cuando
   se cierran las puertas del tren y, si Alice llega ya en `MISSED_TRAIN`,
   se salta la cutscene. Allí el tren se le va, oye a Clara cantar desde
   arriba y, al salir por la escalera, termina la demo. Si sube antes de que
   se cierren las puertas, vuelve a la plaza en `LIA_HOME` por
   `SpawnPoints/MetroExit` (1200, 1112), que queda fuera de `SubwayArea`
   (empieza en y = 1134): la boca no se dispara al aparecer y puede volver a
   bajar.
   **Antes era la reja**: `_miss_the_train()` arrancaba `plaza_missed_train`,
   caía la noche, Alice se ponía los auriculares y el interludio de
   *Transicion_Clara* (`NIGHT_LINES`) llevaba a `demo_end`. La función, ese
   timeline y `NIGHT_LINES` / `DEMO_END_SCENE` / `NIGHT_FALL_TIME` siguen en
   el código **sin uso**; se limpiarán cuando el final nuevo esté hecho.
Con cada pista nueva, al acabar el diálogo sale un pensamiento con el
siguiente sitio (`CLUE_*_LINES`).

**La etapa nunca retrocede** (2026-11-13): `_advance_to()` ignora una etapa
igual o anterior y `_add_clue()` solo cuenta pistas en `WITH_LIA`. Antes, el
ayudante que faltaba, consultado después de la fuente, volvía a poner
`KNOWS_FOUNTAIN` y el reencuentro se repetía. **Después de que Lía se va**
(`LIA_HOME`, `MISSED_TRAIN`), los tres ayudantes usan
`plaza_<ayudante>_after` (textos de Guion, con retratos de Alice), con dos
versiones según si Alice habló con ese ayudante con Lía
(`{GameManager.lia_met_ice_cream}`, `lia_met_dog_lady`, `lia_met_teen`:
dio pista o tuvo su conversación; `GameManager.lia_has_met(id)`).

**Toby y Lía, en fila** (2026-11-13): cuando Toby viene a Alice, se pone a
`TOBY_BESIDE_ALICE` (20 px) del lado contrario a la corredora y Lía, a jugar
con él, a `LIA_BESIDE_TOBY` (38 px) del mismo lado (`_away_from_jogger()`).
Corredora | Alice | Toby | Lía, sin taparse.

**Puntos de curiosidad** (2026-11-13): `CuriosityPoints/<Nombre>` en
plaza.tscn (`CuriosityPoint`, `global/curiosity_point.gd`: un `Marker2D`
`@tool` con `trigger_radius` 64 (antes 48; `GardenTables`, 72) y
`look_distance` 16, que dibuja ambos en el editor). Con Lía de la manga, la primera vez que Alice pasa a menos de
`trigger_radius` de uno, Lía suelta la manga, corre hasta él, dice sus frases
en su burbuja y Alice contesta en la suya (`LiaCuriosity`,
`scenes/plaza_scene/scenes/lia_curiosity.gd`, por nombre de nodo; frases en
`game_text.csv`). Cada punto tiene versión `early` (sin pistas) y `late`
(desde la primera); el camión la parte en `late_met` / `late_not_met` según
si ya hablaron con el heladero (`"helper"`). Opcional `lia_after`: una última
frase de Lía tras la respuesta de Alice. Alice puede esperar o seguir: si se aleja 90 px
(`CURIOSITY_LEAVE_DISTANCE`) o empieza una conversación, Lía vuelve corriendo
a la manga. Una vez por punto (`GameManager.lia_curiosities_seen`) y 15 s
entre uno y otro (`CURIOSITY_COOLDOWN`).
**Puntos que no se pierden** (2026-11-15, el usuario pasaba cerca y a veces
no saltaban). La causa: el punto solo se miraba mientras Alice estaba dentro
de su radio (48 px), y si en ese momento corrían los 15 s de espera o había
un pensamiento en pantalla (los pensamientos también son timelines de
Dialogic), se ignoraba sin recordarlo. Ahora los pensamientos no bloquean
(solo una conversación, una cutscene o la espera).
**Segunda vuelta** (2026-11-15, seguían perdiéndose). Comprobado pasando
andando sin parar junto al guitarrista: Lía corría, decía su primera frase y
Alice ya estaba a más de 90 px, así que Lía se volvía sin terminar y el punto
quedaba gastado para siempre (se marcaba como visto al empezar a correr).
Ahora:
- Al activarse, Lía avisa primero desde donde está, en su burbuja, con una
  de `CURIOSITY_CALL_LINES` ("¡Alice, mira!", "¡Espera, espera!", "¡Uy! ¿Qué
  es eso?", "¡Para! ¡Mira allá!"; al azar, nunca la misma que la anterior), y
  a los `CURIOSITY_CALL_TIME` (0,7 s) sale corriendo.
- El punto solo se marca como visto con su primera frase
  (`_mark_curiosity_seen`); si se corta antes, queda para la próxima vez.
- Desde esa primera frase, Lía dice todas las del punto aunque Alice siga
  andando: vuelve a la manga y sigue hablando en su burbuja, que la sigue, y
  Alice contesta en la suya (`_curiosity_talking`, `_curiosity_still_on`).
  Solo lo cortan una conversación o una cutscene. Su charla y los avisos de
  ayudantes esperan mientras tanto.
- Mientras Lía mira, Alice camina más despacio (`CURIOSITY_SPEED_SCALE`,
  ×0,6) y Lía se vuelve a 140 px (`CURIOSITY_LEAVE_DISTANCE`, antes 90).
- Varios pendientes en cola (`_pending_curiosities`): al acabar la espera
  salta el primero que siga a menos de `CURIOSITY_PENDING_REACH` (120 px).
- Radio 80 en todos los puntos (todos tienen suelo pisable a menos de 12 px,
  pero la acera pasa más lejos).
Probado andando sin parar junto al guitarrista y al picnic: se oyen el aviso,
las dos frases de Lía y la respuesta de Alice. Puntos (8): `PetShopWindow`, `CoffeeBoard`, `IceCreamVan`,
`Guitarist`, `Picnic`, `RedBike`, `GardenTables`, `AdColumn` (la columna de
anuncios verde junto al café, (580, 1100)). Textos de Guion. Las palomas empiezan igual que una curiosidad (no
coinciden con otra: comparten `_exploring`/enfriamiento) y son el único
momento que puede acabar en caja, si Alice se queda (ver arriba).

**Picnic** (2026-11-15): el mantel (`Addons`, atlas `47–54 × 0–6`, celdas
104–111 × 95–101) se dibujaba encima de Alice y Lía, porque cada fila se
ordenaba a su propia altura. Ahora todas sus baldosas tienen
`y_sort_origin = -(fila·8 + 8)`: el mantel entero se ordena en su borde de
arriba y quien se pare encima queda por delante.

**Arreglos del mapa** (2026-11-13):
- Edificio con fachada diagonal (acera del metro, abajo a la izquierda): sus
  tiles de esquina (`Buildings`, atlas 33–34 × 10–11) bloqueaban el cuadrado
  entero. Ahora (34,10) y (34,11) no tienen colisión y (33,11) tiene un
  triángulo que sigue la diagonal. **Ojo: esas celdas están volteadas en
  horizontal** (alternativa 4096), así que el polígono del tileset va en
  espejo. El tile (34,11) estaba además suelto en la celda (9,33), fuera del
  edificio, y bloqueaba 32 px de acera a la derecha; al quitarle la colisión
  al tile ya no bloquea (sigue dibujado; si es un tile perdido, que lo mire
  Arte).
- Fuente: toda ella se ordenaba en y = 603 (su base), así que Alice quedaba
  detrás en las esquinas de abajo y a los lados. Ahora (tileset de
  `WallsSuperior`, fuente 2, atlas 19–26 × 9–14) las filas de arriba (columna
  central y borde de atrás) se ordenan en el centro, y = 557; las del borde
  delantero, cada una en su base (571, 587, 603); los tiles diagonales de las
  esquinas de abajo, en 591.
- **Boca de metro de la plaza** (2026-11-17, rehecha 2026-11-24): son dos
  tramos de escalera apilados, cada uno de 4 filas de tiles (atlas 1–3 × 6–9,
  la variante con la escalera hacia la izquierda). El de arriba está en
  `Buildings` (filas 33–36, base en y = 1198) y el de abajo en `Buildings2`
  (filas 35–38, base en y = 1263). Funciona como la variante de la calle
  (`street_zone_1`, atlas 1–3 × 10–13), que tiene la misma configuración en
  el tileset de la plaza:
  - **Orden:** cada fila apunta a la base de su tramo (`y_sort_origin` 112,
    80, 48 y 16 de arriba abajo). Así los postes altos se dibujan delante de
    Alice y de Lía cuando están detrás de la boca, y detrás cuando están
    delante. Antes tenían origen 0, cada fila se ordenaba en su centro y
    Alice, detrás, pasaba por encima de los postes.
  - **Colisión** solo en la base: la fila 8 desde el pie de la baranda
    trasera (y = 1,9 del tile) y la fila 9 entera. Las filas altas (6–7,
    postes y caperuzas) no chocan.
  - `SubwayEntranceBody` (`StaticBody2D` en (1200, 1207,5), 94×23) ya no
    cubre toda la boca: solo tapa el hueco entre la base del tramo de arriba
    (1198) y la baranda trasera del de abajo (1217).
  - `SubwayArea` es de 140×142 para que Alice entre en ella al chocar por
    cualquier lado.
  - Probado: Alice para en y = 1145 por detrás y en 1266 por delante, y
    choca con la base por los lados (también en el hueco entre los tramos).
    Los postes tapan a Alice y a Lía por detrás y por los lados, y la
    silueta no salta tras un poste fino. `CutsceneNav` rodea la boca por el
    pasillo de la derecha sin cruzar colisiones. En LIA_HOME, entrar por
    arriba lleva a `plaza_metro.tscn`.
- **Fuente animada** (2026-11-15): ya no es de tiles. Es un objeto aparte,
  como el reloj y la taza del apartamento:
  `scenes/plaza_scene/scenes/animated_fountain.tscn` (`AnimatedSprite2D`,
  animación `flow` en bucle), instanciada en `MiddleLayer/AnimatedFountain`
  en (584, 592). El sprite sale de
  `scenes/street_scenes/assets/fountain_water.aseprite` (128×112, de Arte):
  la piedra (capa `fountain_base`, abajo del todo) más las capas del agua,
  de abajo arriba `top_ripple`, `basin_waves`, `lip`, `streams`, `foam` y
  `drops` (gotitas sueltas), en 16 fotogramas de 110 ms (etiqueta `flow`).
  La piedra se llamaba `ref_fountain` y estaba oculta; Arte la renombró y la
  hizo visible porque es parte del sprite. Su `.import` tiene el patrón de
  exclusión vacío: no le pongas uno que deje fuera `fountain_base`, o la
  fuente queda sin piedra. El origen del nodo está en y = 592 (el dibujo
  sube con `offset (0, -101)`, `centered` apagado). **Orden por franjas**
  (2026-11-17): con un solo punto de orden, quien estaba delante de una
  esquina de la base octogonal quedaba detrás de la fuente. Ahora la raíz
  lleva el script `StripSortedSprite` (`global/strip_sorted_sprite.gd`, con
  `y_sort_enabled`). Al arrancar parte el sprite en franjas verticales de
  16 px, cada una un `AnimatedSprite2D` hijo con su propio punto de orden
  (`strip_sort_y`, en px desde arriba del fotograma: el punto más alto del
  borde delantero dentro de la franja: 89.6, 96, 106, 112, 106, 96, 89.6,
  89.6). Las franjas siguen el fotograma de la raíz, que ya no se dibuja.
  Probado en las cuatro esquinas y los dos lados. Sirve para cualquier otro
  objeto animado ancho con frente diagonal o redondo. La colisión, que antes daban los
  tiles, es un `StaticBody2D` con un polígono que copia la de esos tiles. Se
  quitaron los 56 tiles de la fuente de `WallsSuperior` (celdas x 36–43,
  y 31–37); las entradas del tileset (atlas 19–26 × 8–14) siguen ahí sin
  usarse en la plaza.
- **Sonido de la fuente** (2026-11-15): `WaterSound`, un
  `AudioStreamPlayer2D` dentro de `animated_fountain.tscn`, en (64, −45)
  respecto a la raíz, que es el centro del agua; en el mundo, (648, 547).
  - Reproduce `audio/ambience/plaza_fountain_loop.ogg` en bucle por el bus
    `Ambience`. Viaja con la fuente. No usa autoplay: lleva el script
    `RandomStartSound2D` (`global/random_start_sound_2d.gd`), que lo arranca
    en un punto al azar del bucle, como el llanto de Lía. Sirve para
    cualquier otro sonido posicional en bucle (máquinas, otra fuente).
  - El agua es un acuario, borboteo suave, elegido por el usuario por ser más
    sutil que la primera fuente. Bucle de 50 s a −28 LUFS (ver
    `audio/CREDITS.md`).
  - `volume_db` +5, `max_distance` 300 px, `attenuation` 1.5,
    `panning_strength` 0.5.
  - Junto a la fuente queda unos 4 dB por debajo del ambiente de calle: se
    oye, pero discreto; no subirlo para igualar a la calle. Se apaga antes de llegar a los paseos. Suena en todas las
    etapas, también de noche.
  - El que "oye" es la cámara (centrada en Alice).

### Estado en `GameManager`
`plaza_stage` (`PlazaStage`: `ARRIVED`, `WITH_LIA`, `KNOWS_FOUNTAIN`,
`LIA_HOME`, `MISSED_TRAIN`), `lia_clues`, `lia_confidence`,
`lia_approached_first`, `lia_tried_to_leave`, `lia_outcome`
(`"feliz"`/`"agridulce"`), `lia_extras`, `lia_pigeons_seen`,
`lia_teen_loud` y `lia_curiosities_seen`. Señales: `lia_approached_first`, `lia_tried_to_leave`,
`lia_bittersweet`, `lia_confidence:<n>`, `lia_extra:<id>`, `lia_teen_loud`.
Las de la escena (`lia_grabs_sleeve`, `lia_clue:<id>`, `lia_lets_go`,
`lia_holds_on`, `toby_comes`, `pigeons_fly`, `focus_on_lia`,
`alice_goes_to_lia`, `alice_turns_away`, `lia_comes_to_alice`,
`time_passes`, `lia_mom_arrives`, `lia_drawing_given`, `lia_leaves`) las
atiende `plaza.gd`. `_restore_stage()` monta la escena según el paso, así que
se puede recargar en cualquier momento.

### Decisiones al adaptar el Twine
- La primera decisión es el rompecabezas (primer contacto); la segunda y la
  tercera, menús de Dialogic.
- *Rama_No_Acercarse_Pasa* es jugable de verdad: pasa si Alice camina al
  metro. Elegir "Tengo que irme" en el rompecabezas lleva al mismo texto.
- La madre lleva **vestido rosa** (el primer borrador decía abrigo rojo).
- El quiosco de *Rama_Buscar_Adulto* se cuenta en la narración; el señor de
  la radio es el personaje `plaza_old_man` ("Señor").
  **Guardia** (2026-11-15): un guardia de seguridad
  (`MiddleLayer/NPCS/PlazaGuard`, un `WalkingNPC` con el sprite del
  trabajador del metro, `metro_worker_npc.aseprite`, en `frames`; es otra
  persona) hace **una ronda** tranquila al suroeste de la fuente toda la tarde
  (`GuardRoute`, de (470, 680) a (600, 680), 20 px/s, paradas de 4–8 s, se
  para junto a Alice). Lejos del camino de la madre (este), del guitarista y
  de las palomas de la fuente. Lleva un `AmbientThought` con dos versiones
  (`_on_guard_thought`, que las cambia con `RemarkInteractable.set_lines()`
  y vuelve a la primera): con Lía, "Un guardia." / "Seguro que tiene cosas
  más importantes que hacer." (y `GameManager.plaza_guard_noticed` lo
  recuerda); cuando Lía ya se fue, "Sigue con su ronda." / "Como si fuera un
  día cualquiera.". En la rama, la narración #id:2e6 dice que Alice camina
  hacia él y, si se había fijado en él, Alice lo recuerda (#id:3d4,
  `if {GameManager.plaza_guard_noticed}`) antes del minijuego. Antes de esa
  narración, Lía pregunta "¿Me van a regañar?" (#id:3d5) y Alice la calma
  (#id:3d6).
  **Por qué no le preguntan desde el principio** (Guion, aprobado por el
  usuario): la primera vez que pasan cerca de él buscando (`WITH_LIA`, a
  `HELPER_HINT_DISTANCE`), Lía dice en su burbuja "¡A ese no! Si le
  contamos, mi mamá va a saber que me levanté de la banca." y después Alice
  piensa "...Y yo tendría que hablar con un guardia." / "Mejor le
  preguntamos a la gente." (`_lia_refuses_guard`, una vez por partida con
  `GameManager.lia_guard_refused`, nunca encima de otra burbuja, un
  pensamiento o una conversación). Es un personaje: la silueta no lo cuenta como
  algo que tapa a Alice.
  En la rama, `guard_comes` lo para donde esté (`WalkingNPC.stop_patrol()`)
  y Alice camina hasta él (`GUARD_TALK_DISTANCE`, 22 px) con Lía a su lado.
  `guard_leaves` lo devuelve a su ronda desde donde está
  (`start_patrol(true)`; mientras se aleja se le quita `pause_near_player`,
  que lo dejaba quieto junto a Alice) y Dialogic sigue a los 1,2 s.
  **Texto final** (Guion, aprobado por el usuario): el personaje es
  `plaza_guard` ("Guardia"/"Guard", `dialogic/characters/plaza_guard.dch`,
  sin retrato); `plaza_old_man` ya no se usa. Con el guardia ya al lado sale
  un **Rompecabezas de la Ansiedad** fácil, `plaza_guard`
  (`scenes/plaza_scene/puzzles/plaza_guard.tres` + `_en`, en
  `ANXIETY_PUZZLES` de `plaza.gd`): "Disculpe... / esta niña / se perdió.",
  2 distractores, 25 s, `hint_from_start`. Si lo arma (`ask`), Alice habla
  (#id:2e7) y `lia_confidence +1`; si calla o se le acaba el tiempo, Lía habla
  por las dos (#id:3ce) y Alice asiente (#id:3cf). Las dos ramas siguen en
  "¿Cómo te llamas?" (#id:3d0–3d3, 2e8) y después `guard_leaves`.
- El reloj está en la fuente y Alice **ya no corre** al metro (como en el
  Twine): sabe que lo perdió antes de llegar a la reja.

### Gotcha: ids de personaje que empiezan por "do"
Dialogic lee cualquier línea que empieza por `do` como un evento *Call*
(`do Autoload.metodo()`), así que `dog_lady: ...` se saltaba con
"Call event failed". Por eso la señora es `lady_with_dog`. No pongas ids de
personaje que empiecen por "do".

### Gente de fondo en la plaza (2026-11-05)
Solo `AmbientThought` (icono de pensamiento sobre Alice + una línea en la
nube, traducida en `game_text.csv`), sin "...":
- **`MiddleLayer/NPCS/DaytimeCrowd`** (`Node2D` con y-sort), los que se van
  al terminar la tarde:
  - `NewspaperReader` (columna 0), sentado en la banca frontal del paseo de la
    izquierda (332, 502), con el mismo truco que el chico de auriculares
    (`position (0, 20)`, `offset (0, -20)`);
  - `PigeonGrandma` (15), junto a las palomas de arriba de la fuente;
  - `Guitarist` (16), abajo de la fuente;
  - `CafeWoman` (21) y `CafeMan` (20), de pie junto a la mesa redonda del
    jardín de abajo a la izquierda;
  - `PicnicGirl` (18, con su perrito), al borde del mantel del picnic.
  `plaza.gd` (`_send_crowd_home()`) los desactiva cuando pasa el tiempo
  (`time_passes`, con la pantalla a negro) y al cargar la plaza en
  `LIA_HOME` o `MISSED_TRAIN`; también apaga su aviso sobre Alice.
- **Acera del metro** (2026-11-06, al sur de la calle, donde empieza Alice),
  también en `DaytimeCrowd`: `BenchReaderSouth` (columna 1, sentado leyendo
  en la banca de la derecha, raíz (792, 1190), `sort_lower = 11`) y
  `CoffeeWaiter` (columna 7, con maletín, en la puerta del café). Tres grupos
  de palomas más en `MiddleLayer/Pigeons`: `SouthBenches` (210, 1245),
  `ShopFront` (420, 1140) y `SubwaySidewalk` (900, 1250).
- **Paseantes** (`StrollerSidewalk` con `pedestrian_red_cap`, por la acera de
  abajo; `StrollerWalkway` con `pedestrian_blonde`, por el paseo de la
  izquierda hasta la plaza central): `WalkingNPC` con rutas en
  `StrollerRoutes`, `pause_near_player = 24`. `plaza.gd` les llama
  `start_patrol()` y siguen también de noche. Solo tienen ciclo de lado, así
  que sus rutas son horizontales.
- Las palomas del paseo de la izquierda (nodo `Pigeons/Node2D`) bajaron a
  y = 546 para que la paseante no las atraviese.

### Palomas (`PigeonFlock`, `global/npcs/scripts/pigeon_flock.gd`)
Pieza reutilizable: un `Node2D` con el script, puesto en una capa con y-sort,
crea 3–4 palomas (`count = 0`) repartidas alrededor (`spread`), con plumaje
al azar (`pigeons.aseprite`, importado como `SpriteFrames`: 9 colores con
`peck`, `stand`, `sit` y `rest`). Cada 1,5–4 s cada una cambia de pose o,
con probabilidad `walk_chance` (45 %), da un paseo corto a un punto al azar
a menos de `wander_radius` (12 px) de donde apareció, a `walk_speed`
(14 px/s), mirando hacia donde va, y al llegar se pone a picotear.
Nunca se superponen: al aparecer y al elegir adónde caminar guardan
`min_gap` (11 px) con las demás, contando dónde están y adónde van, y no
cruzan por encima de otra. Si no encuentra un sitio libre, en vez de caminar
cambia de pose. Si Alice
se acerca a menos de `scare_distance` (44 px) de cualquiera, sale volando
todo el grupo (emite `flew_away`): lejos de ella y hacia arriba, por encima
de todo, mirando hacia donde vuelan (el dibujo mira a la izquierda, así que
se voltea al volar a la derecha) y acelerando (`takeoff_speed` →
`max_speed`), y crecen un poco al despegar (`takeoff_scale` 1.3 en
`takeoff_grow_time` 0,35 s), como si se acercaran a la cámara. Cada paloma lleva un `VisibleOnScreenNotifier2D` y se borra
con `queue_free()` al salir de la pantalla; el grupo se borra con la última
(y como red de seguridad, a los 8 s). Vuelven al recargar la escena. **El sprite no tiene animación de vuelo:** se alternan el fotograma
de alas arriba de `peck` y el de `stand`. Si se dibuja una tag
`<color>_fly`, se usa sola. Tampoco hay sonido de aleteo: `takeoff_sound`
está vacío. En la plaza hay nueve grupos en `MiddleLayer/Pigeons`.
**Para que una escena monte algo con ellas** (2026-11-12): cada grupo se
apunta al grupo de Godot `pigeon_flock`. Emite `player_approached` una vez,
cuando Alice llega a `scare_distance + notice_margin` (28 px), justo antes de
espantarlas. Si la escena pone `calm = true` en ese momento (las señales
corren al instante), Alice ya no las espanta. `fly_away_from(punto)` las hace
volar lejos de ese punto. Lo usa el
momento de Lía con las palomas.
**Sonido** (2026-11-13, archivos de la sesión de Sonido): al despegar, un
aleteo por bandada (`takeoff_sound` = `audio/sfx/pigeon_takeoff.ogg`, −5 dB,
`takeoff_volume_db`). En el suelo, de vez en cuando (cada 5–11 s,
`coo_interval`), un arrullo al azar de `coo_sounds` (`pigeon_coo_1..3.ogg`,
−12 dB) desde la bandada, en un `AudioStreamPlayer2D` que se apaga con la
distancia y solo si Alice está a menos de 160 px (`coo_hearing_distance`).
Son los valores por defecto del script: todas las bandadas los tienen.
**Es `@tool`:** en el editor cada grupo dibuja una vista previa quieta (4
palomas, o `count` si no es 0), el rectángulo donde se reparten (`spread`,
amarillo) y, en rojo, más o menos hasta dónde puede llegar Alice antes de que
salgan volando (`scare_distance` contado desde el borde del grupo). Las
palomas de la vista previa no tienen *owner*, así que no se guardan en el
`.tscn`; en el juego se generan al azar como siempre.

## 16. El andén del metro de la plaza (`plaza_metro.tscn` + `.gd`)

**Estado (2026-11-17):** la sala la diseña el usuario desde cero en el
editor; la cutscene está programada con los textos de Guion
(`narrative/final_demo_metro.md`, aprobados por el usuario; en
`game_text.csv`). La canción de Clara la hará el usuario más adelante:
hasta entonces `ClaraVoice` no tiene audio y la escena va igual, en
silencio. Se llega desde la plaza en `LIA_HOME` (lo cablea `plaza.gd`). Se
puede ejecutar sola: la cutscene corre igual. El anochecer no ocurre en el
andén: lo cuenta el interludio final (`ENDING_LINES`).

**La cutscene** (`plaza_metro.gd`, todo sale de los `Marker2D` y nodos de
la escena, nunca de coordenadas fijas):
1. **Llega el tren mientras Alice baja.** Alice entra caminando sola desde
   la izquierda, escalera abajo (`SpawnPoints/FromPlaza` es un `SpawnPoint`
   con `walk_in` y `direction` derecha), y a la vez el tren empieza a llegar
   (`enter_in_station()`, con su sonido y `TRAIN_ARRIVING_LINES`). El jugador
   recupera el control en ~1 s, mucho antes de que se abran las puertas
   (~7 s): oye llegar el tren mientras baja y parece que llega a tiempo.
2. **Se le va, por poco.** Las puertas se abren y el tren la espera el tiempo
   que haga falta (no hay límite de tiempo: la escalera está cerrada, así
   que solo se puede ir hacia delante). Solo cuando Alice llega de verdad al
   borde del andén, a `DOORS_CLOSE_DISTANCE` (40 px) de
   `CutscenePoints/AliceSeesDoors`, se bloquea el control, se gira hacia el
   tren y las puertas se cierran delante de ella (`DOORS_CLOSING_LINES`). La
   cámara encuadra las puertas y vuelve. El tren se va con su sonido
   (`departure_sound` de `MetroTrain`, lo pone `leave_station()`) y
   `TRAIN_GONE_LINES`. El control vuelve justo tras «No, no, no...», con el
   tren ya arrancando (se va solo, con su sonido; la cámara regresa a Alice
   a la vez): `TRAIN_GONE_LINES` sale en la nube mientras ella ya camina. Si
   llega a `HearClaraZone` antes de que acabe esa nube, lo de Clara espera a
   que termine. El andén sigue en silencio hasta que vuelve a la escalera. No es un fallo: siempre lo
   pierde.
3. **Clara, al volver.** Clara no se oye enseguida: se oye cuando Alice,
   de vuelta, entra en `CutscenePoints/HearClaraZone` (un `Area2D` cerca del
   pie de la escalera). Antes de perder el tren esa zona no hace nada (Alice
   la cruza al entrar). Al entrar: `ClaraVoice` empieza con fundido (si
   tiene audio, suena sola 1,5 s antes de la nube), Alice se gira hacia la
   voz y sale `HEARS_CLARA_LINES`; luego se enciende `ExitToPlaza`.
4. **Fin de la demo.** La bajada es de ida: `ExitToPlaza` está apagada
   desde que entra hasta que oye a Clara, así que no puede volver a subir a
   media cutscene ni antes de oírla. Después, al cruzarla, `ExitToPlaza`
   (`walk_off_screen`, hacia la izquierda, sin `next_scene_path`) le quita el
   control y la hace caminar sola escalera arriba hasta salir del mapa, con
   la cámara quieta. Al emitir `walked_out`, `transition_with_interlude` con
   `ENDING_LINES` (el anochecer; `_ending_lines()` cambia la línea del
   bolsillo por «Tiene el dibujo de Lía en el bolsillo.» si Alice no le
   pidió el número a Leo) lleva a la plaza de noche
   (`PLAZA_NIGHT_SCENE`, punto `SpawnPoints/FromMetro` vía
   `GameManager.spawn_point`), donde Clara está cantando (§17). La demo
   termina allí. `plaza_stage` llega como `LIA_HOME` y pasa a `MISSED_TRAIN`
   cuando se cierran las puertas; la escena no lo vuelve a mirar.

**Prisa (`HURRY_LINES`).** Mientras las puertas están abiertas y Alice aún
no ha llegado a `PassengersCue`, si se entretiene o vuelve atrás piensa en
la nube el siguiente pensamiento del banco, en orden y sin repetir; al
agotarlo no sale más. Su avance se mide por la distancia a `PassengersCue`
(el pasillo va recto hacia ahí desde la escalera). Sale uno si no se acerca
16 px en `HURRY_STALL_TIME` (8 s) o si está 160 px más lejos que lo más
cerca que llegó; nunca con otra nube o diálogo en pantalla y con al menos
`HURRY_MIN_GAP` (10 s) entre dos. Se apaga al cruzar `PassengersCue` o al
cerrarse las puertas. Medido: yendo directo, ninguno; quieta en la
escalera, uno a los 8 s de abrirse las puertas y luego uno cada 10 s; a
mitad del pasillo y volviendo, uno al retroceder ~250 px. Son 5
pensamientos de Guion aprobados por el usuario, de una línea cada uno.

**Pasajeros.** Bajan por las **puertas centrales** cuando se cumplen las
dos cosas: las puertas están abiertas y Alice sube hacia el andén (entra en
`CutscenePoints/PassengersCue`, arriba del paso de los torniquetes, el único
camino al andén). Cada `WalkingNPC` de `MiddleLayer/Passengers` con ruta en
`PassengerRoutes/<su nombre>` aparece con fundido en su puerta (primer
punto), se queda en el umbral y luego camina el resto de la ruta
(`walk_path`, sin colisión: nunca empuja ni bloquea a Alice) y se desvanece
al final. **Ritmo adaptativo:** el horario base (`start_delay` + fundido 0,4 s
+ `PASSENGER_DOOR_PAUSE` 0,9 s; el último sale a ~4 s) corre en un reloj
propio (`_alight_clock`). Cada fotograma se estima cuánto tarda Alice en
llegar a las puertas a su velocidad (por el hueco de las rejas si aún está
abajo) y se acelera el reloj (hasta ×4, y su caminata hasta ×2,5) para que
el último salga `PASSENGER_ETA_MARGIN` (0,4 s) antes de que ella llegue. Si
va despacio, el ritmo es el base. Si aun así llega con alguien dentro, todos
bajan en ese instante y las puertas se cierran: **Alice nunca espera ante
puertas abiertas.** Medido: a toda velocidad, ritmo ×1,26 y las puertas se
cierran justo al llegar; despacio, ritmo base, los tres bajan mientras ella
se acerca.
Todos pasan por el hueco central de la fila de rejas y por los torniquetes
de la derecha (los de la izquierda están cerrados):
- `MetroWorker` (0 s): puerta x 644 → puerta de servicio del extremo
  derecho del pasillo.
  Los que se van por la puerta de servicio (metadato de ruta `door_sound`)
  caminan hasta la propia puerta (último punto (1240, 550), pegado a ella,
  subiendo con `walk_back`) y se desvanecen ahí en 0,2 s con el sonido
  `door_open.ogg` posicional en la puerta (bus SFX, −8 dB; si llegan dos
  en menos de 0,8 s, suena una vez). La rubia acaba en x −40, fuera de
  cuadro, así que su fundido no se ve.
- `RedCap` (1,4 s): puerta x 536 → también a la puerta de servicio.
- `Blonde` (2,8 s): puerta x 760 → pasillo hacia la izquierda → sube la
  escalera por el carril de escalones y sale del mapa.
Las rutas se comprobaron contra la colisión cada 4 px. **Para añadir un
pasajero:** instancia `walking_npc.tscn` en `Passengers` con su `frames`
(necesita `walk_front`/`walk_back` para verse bien bajando) y crea en
`PassengerRoutes` un `Node2D` con el mismo nombre, sus `Marker2D` en orden
y, si hace falta, `start_delay`.
(El 2026-11-18 se probaron pasajeros dibujados tras las ventanas del tren y
se descartaron: parecían pegatinas encima del vagón.)

**`ClaraVoice`** (`AudioStreamPlayer2D`, bus Ambience, junto a la escalera):
el gancho para la voz de Clara. Su `stream` (en bucle) llegará con la canción; con voz, suena sola 1,5 s antes de la nube de Alice; al
ser posicional, se oye más fuerte al acercarse a la escalera. Muévelo a
donde quede la salida del andén. Sin `stream`, la cutscene sigue igual.

**Cómo se hizo:** a partir de `metro_stations.tscn`, con los mismos
TileSets, capas, tren, luces y ambiente. Del mapa solo queda la sala del
andén (suelo, vías y paredes con su colisión, todo lo que está por encima
de y = 360). Se quitaron el pasillo, el vestíbulo, los torniquetes, el
decorado (bancos, carteles), los NPCs y la lógica de aquella estación. Los
TileSets están copiados dentro de la escena: cambiarlos aquí no afecta a
`metro_stations.tscn`.

**Qué es cada nodo (dónde pintar):**

| Nodo | Qué es |
|---|---|
| `PlazaMetro` (raíz, `y_sort_enabled`) | Script `plaza_metro.gd`. |
| `InferiorLayer` | Suelo y vías (tiles de 32 px). Pinta aquí el suelo del andén. |
| `MiddleLayer` | Capa con orden por y. Tiene el mismo TileSet que la de `metro_stations`; hoy le quedan 20 tiles. Dentro van `AssetsLayerInferior`, para lo que se pisa o queda por debajo, y `AssetsLayerSuperior`, para objetos que tapan a Alice (bancos, columnas, carteles; tiles de 8 px). Las dos están vacías. |
| `MiddleLayer/NPCS` | Vacío, para la gente del andén. |
| `MiddleLayer/Player` | Alice. Los límites de la cámara están en `Player/Camera2D` (izquierda 152, arriba −38, derecha 1127, abajo 420): ajústalos al tamaño de la sala. |
| `MiddleLayer/MetroTrain` | El tren (`metro_train.tscn`). Fuera de pantalla a la derecha (2172, 129) hasta que la cutscene llame a `enter_in_station()`. Se para en `station_position_x` = 600. `next_scene_path` está vacío, para que no lleve al vagón. |
| `SuperiorLayer` | Capa por encima de todo (z 2). Vacía. |
| `SuperiorLayer/WallBorders` | Bordes de pared (TileMapDual). Su hija oculta `ColisonesDual` lleva las colisiones de las paredes. Del borde de abajo no queda nada: hay que cerrar la sala por abajo al diseñarla, o Alice puede salirse. |
| `SuperiorLayer/TileMapLayer` | Decorado alto (8 px). Vacío. |
| `LightsContainer` | Un `Node2D` simple (sin el script de parpadeo de `metro_stations`). Una `PointLight2D` por lámpara (`MetroAmbientalLight*`), `StairsLight` y `DarkFilter`. Ver **Iluminación** abajo. |
| `InteractableDetectors`, `ThoughtTriggers` | Vacíos, para lo que se pueda mirar y los pensamientos de suelo. |
| `SceneAudio` | Ambiente del andén (`metro_platform.ogg`), el mismo de la otra estación. |
| `SpawnPoints/FromPlaza` | `SpawnPoint` con `walk_in` (dirección derecha): Alice entra caminando desde la izquierda, escalera abajo, hasta este punto. Es el sitio por defecto si no se pide otro. |
| `CutscenePoints/TrainStop` | Donde se para el tren (600, 129): el mismo `station_position_x`. |
| `CutscenePoints/AliceSeesDoors` | En el borde del andén frente a las puertas (623, 300): cuando Alice llega a 40 px de aquí, se cierran (el tren espera hasta entonces). |
| `CutscenePoints/PassengersCue` | `Area2D` (90×24) arriba del paso de los torniquetes de la derecha, en (846, 448): cuando Alice la pisa con las puertas abiertas, empiezan a bajar los pasajeros. |
| `CutscenePoints/HearClaraZone` | `Area2D` (90×100) cerca del pie de la escalera, en (170, 595): tras perder el tren, al entrar Alice oye a Clara y se abre la salida. Antes no hace nada. Muévela si cambia la escalera. |
| `ClaraVoice` | La voz de Clara, posicional, encima del rellano de la escalera (24, 530), "desde arriba" (ver arriba). |
| `MiddleLayer/Passengers` | Pasajeros que bajan del tren (`WalkingNPC`, ocultos y sin colisión hasta que se abren las puertas): `MetroWorker` (trabajador con uniforme granate, `metro_worker_npc_b`), `Blonde` y `RedCap` (los peatones de la calle). |
| `PassengerRoutes/<nombre>` | La ruta de cada pasajero, con el **mismo nombre** que su nodo en `Passengers`: sus `Marker2D` en orden; el primero es la puerta por la que sale. Metadato opcional `start_delay` (segundos) para que no bajen todos a la vez. |
| `ExitToPlaza` | La salida por la escalera: un `ExitArea` sobre el rellano de arriba de la escalera (24, 564), con `walk_off_screen` hacia la izquierda y sin `next_scene_path`: Alice sale caminando del mapa y la escena hace el final con `walked_out`. Empieza con `monitoring = false` para no dispararse al llegar; la cutscene la enciende al oír a Clara. |

**Iluminación** (estándar del metro, ver «Iluminación estándar del metro»; variante «A′», elegida por el usuario el 2026-11-18; las luces de lámpara son instancias de `metro_lamp.tscn`): luz
pareja y legible, sin puntos quemados ni agujeros negros.
- **Relleno base:** lo da `DarkFilter` (`CanvasModulate`, azul pizarra
  0.6/0.65/0.74), no la suma de halos.
- **Lámparas:** cada lámpara pintada tiene su `PointLight2D` con la textura
  `global/lights/light_fluorescent.tres` (degradado radial de caída rápida),
  blanco verdoso (0.85/1/0.97), energía 0.45. Cada halo crece hasta casi
  tocar el de su lámpara más cercana, sin solaparse: radio visible ≈ 38 px
  por unidad de escala, escala x ≈ 0,45 × distancia a la vecina / 38. Así,
  las del pasillo, juntas, van a (2, 1.6); el pilar izquierdo
  (`MetroAmbientalLight3`) a (2.25, 1.8), y las tres de la pared de arriba
  (12, 13, 14), muy separadas, a ~(3.8, 2.2) con energía 0.4. Las luces de pilares y pasillo están 35 px por debajo de su
  lámpara para que el charco caiga en el suelo donde camina Alice; las
  lámparas (tiles) no se movieron.
- **`MiddleLayer/MetroTrain/TrainLight`:** luz cálida y alargada delante
  de las puertas, hija del tren solo en esta escena (no toca
  `metro_train.tscn`): llega y se va con él.
- **`LightsContainer/StairsLight`:** luz cálida suave en la escalera, por
  donde llega la voz de Clara.
- `global/lights/light_soft_wide.tres` es la versión ancha y suave (tren,
  escalera). Las dos texturas sirven para otras estaciones.
- Para añadir una lámpara: duplica una `MetroAmbientalLight*` y ponla bajo
  la nueva lámpara (+35 px en y si está en pared de pasillo o pilar).

**Colisión de la escalera** (TileSet interno de la escena, `stairs.aseprite`):
la franja diagonal del pasamanos (tiles (1,1), (2,1), (2,2) y (3,2)) está
puesta **a propósito** por el usuario (2026-11-18): se baja por el carril de
escalones de abajo, no por todo el ancho. No quitarla. Las rutas que suben o
bajan la escalera (la de `Blonde`) van por ese carril.

Todas las posiciones son provisionales: mueve los marcadores y la salida a
donde quede la escalera en el diseño.

**En la plaza:** `SpawnPoints/MetroExit` (1200, 1112), justo encima de la
boca de metro y fuera de `SubwayArea`. `plaza.gd` lo lee al arrancar
(`_place_at_spawn_point()`, que deja a Alice mirando hacia arriba).
**`ExitArea` tiene ahora `spawn_point`**, como `SceneTransitionArea`: es
el nombre del `Marker2D` bajo `SpawnPoints` en la escena siguiente.

## 17. La plaza de noche: escena de Clara (`plaza_night.tscn` + `.gd`)

**Estado (2026-12-20):** la escena es la v5, aprobada por el usuario tras
la ronda 6 del playtest. Guion: `narrative/escena_clara_v5_lectura.md`
(twee: `narrative/twee/escena_clara_v5.twee`). Se llega desde el andén
(`plaza_metro`, tras el interludio del anochecer) y la escena termina la
demo (`demo_end`). Se puede ejecutar sola.

**Historia:** la v3 (2026-12-14) se jugó hasta que llegó la v5, que se montó
como escena heredada de ella. En la limpieza A (2026-12-20) la v5 se aplanó
(escena independiente; comprobado propiedad por propiedad: 501 nodos y 0
diferencias), se borró la v3 (escena, script, sus 16 timelines,
`SingerLight`, `rhythm_test` y el rompecabezas `clara_why_here`) y la v5 pasó
a llamarse `plaza_night.tscn` + `.gd`, con sus timelines en
`dialogic/timeline/clara/clara_<tramo>.dtl`. La v3 sigue en git (9a345a1).

**Cómo se hizo:** copia de `plaza.tscn` con sus TileSets (copias internas:
cambiarlos aquí no toca la plaza de día), sus capas de tiles, la fuente
animada, los coches aparcados (la furgoneta de helados sigue, porque el
heladero está recogiendo), las colisiones, los límites del mapa y la
colisión de la boca del metro. Se quitaron todos los personajes, las
palomas, la lógica de la plaza de día (Lía, guardia, curiosidades,
cabinas, zonas de historia, `CutsceneNav`) y el filtro de atardecer.

**Lo que de noche no está (2026-12-18, solo en `plaza_night.tscn`):** la
furgoneta de helados (`ParkedVehicles/IceCreamVan`, borrada), el carrito con sombrilla del parque del
suroeste y sus dos juegos de mesa y sillas, el mantel de picnic del parque
del sureste, las dos bicis (junto a la verja y bajo el árbol del parque del
noroeste) y la pizarra de la cafetería de la calle de abajo. Son celdas
quitadas de `Addons`, `AddonsInferior`, `AddonsSuperior` y sus sombras de
`Shadow`; la plaza de día no cambia. La farola doble de la verja de la
calle de abajo junto al árbol grande del sureste no tenía la cabeza
izquierda (su celda de `WallsSuperior` era la del tronco): va en una capa
propia, `MiddleLayer/LampOverTree`, y tiene su luz (`StreetLamp32`,
`pool_radius` 76; `StreetLamp24` baja a 90 para que no se pisen). Los
puntos de escena no caen dentro de la colisión de la fuente
(`CutsceneNav.route()` acaba siempre en el punto pedido): `ClaraEntry`
(575, 530), `ClaraGone` (700, 515), `PasserbyFrom` (575, 556)
y `flee_path` (566, 548).

**Qué es cada nodo (dónde pintar):**

| Nodo | Qué es |
|---|---|
| `PlazaNight` (raíz, `y_sort_enabled`) | Script `plaza_night.gd`. |
| `InferiorLayer/*` | Suelo, césped, pavimento, sombras y detalles de suelo (como en la plaza de día). |
| `MiddleLayer/*` | Muros, edificios y objetos con orden por y; `AnimatedFountain`; `ParkedVehicles`; `Player` (con su cámara); `NPCS`: Clara, su público (`Audience`) y el paseante de la moneda (`Neighbours/StrollerCap`). |
| `SuperiorLayer/*` | Colisiones de calzada y bordillos. |
| `LightsContainer/NightFilter` | `CanvasModulate` nocturno (0.38, 0.4, 0.58): oscuro pero legible. |
| `LightsContainer/StreetLamps` | Una `StreetLamp` por farola pintada (31). Ver **Iluminación** abajo. |
| `MapBoundaries/*` | Límites del mapa con los pensamientos de noche (ver **Bordes del mapa** abajo). |
| `SubwayEntranceBody` | Colisión de la boca del metro. |
| `SceneAudio` | Ambiente nocturno: el script le pone `night_ambience` (`plaza_night_crickets.ogg`, de Sonido) antes de que arranque. Sin música: la canción de Clara la controla el script. |
| `CutsceneNav` | Rutas que rodean bancas y setos en las escenas (como en la plaza de día). |
| `MiddleLayer/NPCS/Clara` | `WalkingNPC` con `clara_frames`; canta de pie (`play_stand`) en (762, 404). |
| `MiddleLayer/NPCS/Audience/*` | El público de Clara cuando llega Alice. |
| `SpawnPoints/FromMetro` | `SpawnPoint` con `walk_in` hacia arriba al lado de la boca del metro (1125, 1112), no por encima: cruzarla rompía el orden de profundidad (2026-12-17). Sitio por defecto. |
| `CutscenePoints/AliceBench` | La banca del medio de la fila de arriba (bajo el seto), donde se sienta Alice (324, 512). |
| `CutscenePoints/ClaraBenchSeat` | La otra punta de esa misma banca, donde se sienta Clara (345, 512). |
| `CutscenePoints/ClaraBenchFront` | Delante de esa banca, en el pavimento (345, 530): adonde llega la ruta de Clara antes de sentarse. |
| `CutscenePoints/CrowdEdge` | Detrás del público, donde se queda Alice escuchando. |
| `CutscenePoints/ClaraEntry` | Por dónde aparece Clara cuando viene a la banca. |
| `CutscenePoints/TooCloseZone` | Círculo alrededor del grupo de Clara: en la huida, Alice no puede entrar. |
| `CutscenePoints/FleeRoute/*` | La ruta de la huida, en orden. |
| `Seats/*` | Un `SeatSpot` por banca (`scenes/plaza_scene/seat/`): dónde puede sentarse Alice. |
| `WayOut` | `ExitArea` de la salida, bajo la farola naranja. |

**Iluminación de noche:** mismo criterio que el estándar del metro. El
relleno lo da `NightFilter`; cada farola pintada lleva una
`global/lights/street_lamp.tscn` (script `street_lamp.gd`, `@tool`, se ve
en el editor), colocada en el **pie** del poste. Para que la luz se lea
como que sale del farol, la pieza tiene tres partes:
- **Cabeza** (`HeadA`/`HeadB`, a 17,5 px del poste y 68 px de altura): un
  brillo pequeño (`Glow`, `PointLight2D`) y un halo aditivo (`Halo`).
- **Cono** (`ConeA`/`ConeB`, `Polygon2D` aditivo en tiras): baja de la
  cabeza al suelo y se desvanece hacia los lados y hacia abajo
  (`cone_alpha`, 0,4 en la cabeza).
- **Charco** (`Pool`, `PointLight2D` con `light_soft_wide.tres`) en el
  suelo, justo debajo del farol; en la doble, uno solo más ancho entre las
  dos cabezas, para que no se queme donde se cruzarían.

Exports: `kind` (0 brazo a la derecha, 1 a la izquierda, 2 doble, con dos
cabezas y dos conos), `pool_radius` (px donde el charco llega a cero),
`color` (sodio cálido (1, 0.7, 0.4)), `pool_energy` (0,75) y `cone_alpha`.
`pool_radius` = 0,6 × la distancia a la vecina más cercana (en elipse,
tope 180 px): los charcos casi se tocan y solo se cruzan las colas, sin
zonas quemadas. Pie del poste según el tile de la farola (`street_addons`,
en `WallsSuperior`): hacia la derecha, tile (20, 3) + (4, 79); hacia la
izquierda, (23, 3) + (11, 79); doble, (24, 3) + (32, 79).

**Bordes del mapa:** `BoundaryLeft`, `BoundaryRight` y `BoundaryEntry`
(abajo, hacia el metro) llevan en la escena la línea de la llegada, «¿Y si
voy a ver quién canta? Solo a ver.». En cada toque, `_edge_line()` la cambia
por la del momento (ver «Tres tramos con el jugador»). Los bordes de los
pasos de cebra de la plaza de día se quitaron: de noche Alice llega por
debajo de la calle y tiene que cruzarla.

**Estado en `GameManager`** (sección «Clara», 2026-12-14):
- `clara_confidence: int = 0`: la confianza que Alice gana con Clara, igual
  que `lia_confidence` y `leo_confidence`. Se suma desde un timeline con
  `[signal arg="clara_confidence:<n>"]` (puede ser negativo) o desde código.
- `clara_verse_accuracy: float = -1.0`: la precisión (0–1) del minijuego de
  ritmo del verso, la `accuracy` de `RhythmGame.finished`; -1 significa que
  aún no se jugó. La escena la guarda al terminar el minijuego.

No hay partida guardada. `GameManager.reset()` («Empezar de nuevo») devuelve
las dos a su valor inicial sola, porque toma los valores de una copia nueva
del script.

### Cómo funciona la escena

- **Diálogo:** `dialogic/timeline/clara/clara_<tramo>.dtl`, uno por tramo
  entre dos silencios o pensamientos; `_talk()` los arranca por ruta.
  `_meet_clara()` es la lista de la escena en orden.
- **Tres tramos con el jugador** (notas del usuario, 2026-12-17). Durante
  ellos `_stage` es `WAITING`, `FLEEING` o `LEAVING` y `_physics_process()`
  vigila a Alice; nunca se queda atascada ni sale de la plaza:
  - **La llegada:** al subir del metro, «¿Música? ¿A estas horas?»
    (`_arrive()` espera al `SpawnPoint`); a medio camino, «Yo conozco esa
    melodía...» (un `ThoughtTrigger` creado en código: una franja de
    `melody_thought_size` centrada en `CutscenePoints/MelodyThought`, a lo
    ancho de la calle que hay que cruzar). Al ver a Clara se acaba el control.
  - **De la huida a la banca:** tras «Todos me miran.» / «...Mejor me voy.»
    (que acaban justo al final de la ruta de la huida) el jugador la lleva:
    «Me tiemblan las piernas...» / «Necesito sentarme. Lejos de aquí.»
    (`AWAY_THOUGHTS`; «Me oyeron.» se quitó en la ronda 6: no añadía
    nada). Si sus pies entran en
    `CutscenePoints/TooCloseZone` (un `Area2D` con un **círculo** centrado
    en el grupo de Clara, que cubre a todos con margen, editable en la
    escena; desde la ronda 5 del playtest, porque el rectángulo dejaba
    llegar al grupo por el lado de la banca de arriba y entre ellos; `_in_zone()` lo mira por el punto
    de los pies, no con `overlaps_body()`, que va un paso de física tarde y
    la dejaba volviendo para siempre al mismo sitio), «No. Por ahí no.» y
    vuelve andando al último sitio fuera (`_turn_back()`; si insiste, la
    línea no se repite hasta `TURN_BACK_QUIET` segundos después). Desde la
    ronda 6 el círculo es el que dibujó el usuario: centro (762, 425),
    radio 100. Cubre la banca de arriba a la derecha, llega a la base del
    árbol solitario y baja hasta la banca de lado de la derecha; por la
    izquierda acaba en x≈662, así que el paso a la izquierda del grupo
    sigue libre. La banca de arriba a la izquierda sigue alcanzable
    («Aquí no... Aquí me ven.»).
  - **La ruta de la huida** (2026-12-19, dibujada por el usuario): los
    `Marker2D` de `CutscenePoints/FleeRoute`, en orden (`_flee_route()`):
    baja recta por la derecha de la fuente, entre la fuente y la columna de
    bancas de lado, a la altura del borde de abajo de la fuente gira a la
    izquierda y acaba en el empedrado justo debajo de ella. Entre punto y
    punto la lleva `CutsceneNav`. Ahí recupera el control.
  - **Sentarse con Espacio** (2026-12-19, ronda 4 del playtest): cada banca
    de frente tiene un **`SeatSpot`** (`scenes/plaza_scene/seat/seat_spot.tscn`)
    bajo el nodo `Seats` de la v5, puesto en el **centro** de su dibujo
    (ronda 5: así el aviso «[Espacio] Sentarse», centrado en el origen del
    `Area` y subido encima del respaldo en `seat_spot.tscn`, queda centrado
    sobre la banca en todas las instancias). Es el componente reutilizable
    del asiento:
    - `SitPoint` (`Marker2D`): dónde se sienta Alice (`sit_point()`).
    - `Area`: un `InteractableArea` con «[Espacio] Sentarse» delante del
      asiento. Su forma es local a la escena (cada asiento tiene la suya) y
      la ajusta `reach` (cuánto baja al empedrado).
    - Exports: `sittable` (si se puede sentar; en el editor los que no
      llevan una X roja), `facing` (hacia dónde mira; hoy todos abajo),
      `reach`.
    - `offer(on)` lo enciende o apaga (área, colisión, `monitoring` y
      `monitorable`); emite `chosen(seat)` con Espacio. No decide nada: la
      escena escucha y decide.
    La v5 los enciende al empezar la huida (`_offer_seats(true)`) y los
    apaga al sentarse. **Es una excepción deliberada a «los bancos no
    responden»:** solo en esta fase. Nadie se sienta solo al pasar.
    - **Cuáles valen** (decisión del usuario, 2026-12-19): solo las bancas
      de frente, y lo marca `sittable` en cada `SeatSpot`. Las dos de
      arriba, junto al grupo (`SeatTopLeft`, `SeatTopRight`), no valen:
      Espacio dice «Aquí no... Aquí me ven.», nunca por acercarse. Las
      otras cuatro (dos al oeste, dos al este) sí. Las bancas de lado y de
      espaldas son decorado: no tienen `SeatSpot`, ni aviso, ni respuesta.
    - **Al sentarse** (`_on_bench_chosen()` → `_sit_down_alone()`): «Aquí
      no me ve nadie.», sube de espaldas al asiento como Clara. Los puntos
      de la banca de la escena (`BENCH_POINTS`: `AliceBench`,
      `ClaraBenchSeat`, `ClaraBenchFront`, `CoinSpot`) están en la banca de
      siempre y `_point()` les suma `_bench_shift`, lo que hay de esa banca
      a la elegida: Clara, la `BenchLight`, la moneda, la funda y la cámara
      van a esa banca.
    - **El grupo se va fuera de cámara** (`_offstage()`, `_slip_away()`):
      un punto andable en la misma fila, `OFFSTAGE_MARGIN` px fuera de la
      vista por el lado pedido (más lejos si ahí hay algo, como la fuente;
      el otro lado si no hay sitio). Quien se ve en pantalla se va andando
      hasta ahí; quien no, desaparece. El calvo y la chica morena
      (`ListenerMan`, `ListenerWoman`) son `base_npc`, sin ciclo de andar:
      `_bystanders()` los encuentra y `_step_off()` los lleva por la misma
      ruta con un pequeño bote por paso (`BYSTANDER_*`) y el sprite girado
      hacia donde van; luego se apagan (ronda 5: antes se quedaban de pie). Clara entra desde ese punto
      (`_clara_way_in`) y sale por otro igual (`_clara_gone_at`); el que tira
      la moneda cruza la fila de delante de la banca de un borde al otro (si
      su ruta no cruza la funda, la moneda sale a los `COIN_WAIT_LIMIT` s).
    - Si tarda `flee_hint_time` (50 s), un recordatorio
      (`SIT_REMINDER_THOUGHTS`, «Busca dónde sentarte, Alice. Lejos de
      todos.») y la cámara le enseña la banca más cercana que vale, y así
      cada `flee_hint_time`.
  - **Clara no cruza la fuente** (2026-12-19): la colisión de la fuente es
    solo el pilón; el surtidor sube por encima y las rutas a y≈515 lo
    atravesaban. En la escena, `CutsceneNav/FountainClearance` es un
    `StaticBody2D` con un rectángulo sobre el surtidor, en la capa física 17
    (que el jugador no choca), y `CutsceneNav.blocking_layers` incluye esa
    capa (65537). Todos los paseos de Clara al final y la huida de Alice van
    por `CutsceneNav`.
  - **La cámara no sale del mapa** (`_framed()`): `pan_camera_to()` mueve el
    `offset` de la cámara, que los límites no frenan; todo vistazo de la
    escena se recoloca para que la vista quepa en los límites de la cámara
    (la banca del oeste está pegada al borde).
  - **La salida hacia El Refugio** (ronda 5 del playtest): tras «Clara.» el
    jugador solo tiene que llevarla hasta la farola naranja. Debajo, en la
    acera, está `WayOut`: un `ExitArea` (nodo de escena, editable) con
    `walk_off_screen` hacia la izquierda y sin `next_scene_path`. Está
    apagado (`monitoring` falso) hasta la fase LEAVING
    (`_open_the_way_out()`). Al pisarlo, Alice sigue sola hasta salir de
    la vista (la cámara se queda quieta; `BoundaryLeft` se apaga para que no
    la devuelva) y la escena hace su final (`plaza_left`,
    `closing_steps_time`, `closing_dark_time`). Ya no hay que cruzar ningún
    borde del mapa: en el resto del juego Alice nunca sale del mapa a mano. Hacia el metro (`CutscenePoints/MetroMouth`, delante
    de la boca, que tiene colisión, y donde subió Alice; `metro_radius`) o
    `BoundaryEntry`: «El metro ya cerró, Alice.» y vuelve. Cada
    `wander_hint_time` (30 s) dando vueltas: «Hasta la farola naranja,
    Alice.» y la cámara le enseña la salida.
  - **La farola de la salida** (2026-12-18): la farola pintada del borde
    oeste de la calle de abajo (`exit_lamp_name`, `StreetLamp18`) es más
    cálida y fuerte que las demás (`exit_lamp_color`, `exit_lamp_energy`;
    solo en la v5, desde el script): «por aquí». Al devolver el control tras
    «Clara.», la cámara va a ella (`_way_out_view()`, la farola más
    `exit_look_shift`), espera y vuelve (`exit_lamp_look_time`). La salida
    es `WayOut`, debajo de esa farola. Clara la nombra antes de irse, en
    `name.dtl` (92a: «¿Ves la farola naranja de la esquina? Ve hasta ella y
    sigue derecho...», tras «Mucho gusto, Alice.»), y la señal
    `clara_points` la gira hacia ella.
  - **El diálogo del nombre** (ronda 5): Clara ya se está yendo hacia la
    fuente cuando Alice la llama, así que se para unos pasos a la izquierda
    de Alice, donde el retrato la tapaba. Con `clara_stops`,
    `_frame_the_pair()` mueve la cámara (`pair_frame_time`) para que los
    dos queden entre `pair_screen_left` (340 px, a la derecha del retrato de
    Alice) y `pair_screen_right` (840 px, a la izquierda del de Clara; era
    1200 antes de tener retrato), siempre dentro de los límites
    (`_framed()`: en la banca del extremo este Alice queda en 860). Si no
    caben los dos, manda el margen izquierdo.
  - **Bordes del mapa** (`_edge_line()`): la escena lleva la línea de la
    llegada. En la llegada se turnan «¿Y si voy a ver quién canta? Solo
    a ver.» y «Afuera solo hay frío...»; en la huida, «¿Y a dónde voy, si no
    sé volver?»; en la salida, la del metro abajo y «Hasta la farola
    naranja, Alice.» a los lados.
- **Subtítulos de la canción de la llegada** (`SongSubtitles`, §18): mientras
  Alice la escucha, la letra de `opening.json` en el sitio y
  con el aspecto de la del verso, con el nombre de quien canta encima y las
  dos cosas en su color: el de su personaje de Dialogic (`clara.dch`,
  `alice.dch`, leído al empezar con `_voice()`), y el nombre de Clara es la
  variable `ClaraName` («Chica de la guitarra» hasta que se presenta). En
  el primer hueco la línea de Clara se corta y el verso que sigue sonando
  sale con el nombre y el color de Alice: es ella la que canta. Si Clara calla a mitad de un
  verso, el resto de esa línea pasa a Alice. En ese mismo momento la cámara
  vuelve a Alice y le suben notas de la cabeza (`singing_notes`,
  `global/effects/singing_notes.aseprite` de Arte, animación `rise`, hija del
  `Player` en `singing_notes_offset`) hasta que acaba el hueco. Clara no se
  gira.
- **Abajo si no hay nada debajo** (2026-12-19): `SongSubtitles.low` (la v5
  lo pone a `not follow_arrows`) baja la letra y el nombre al pie de la
  pantalla. Con flechas se quedan donde estaban.
- **Nombres en los minijuegos de la canción** (2026-12-19): `RhythmGame`
  enseña encima de la letra el nombre de quien canta en su color
  (`voice`, y por sección `voices`: `{"clara": ..., "alice": ...}`, que la
  v5 rellena con `_give_voices()`). El verso es de Alice, `bridge_clara` de
  Clara y `voice_fails_ending` cambia en su sección `clara`. Un tramo sin
  flechas (`_load_chart` sin notas) pone la letra abajo
  (`LYRIC_LOW_OFFSETS`), salvo con `low_lyrics_without_notes` apagado: el
  puente de Clara en «No me sale la voz» suena encima de las
  `WaitingArrows`, así que su letra se queda arriba, como en el verso de
  Alice (`_song_stretch()`, ronda 5).
- **El primer hueco, desde la ronda 4** (2026-12-19, opción A de Guion,
  aprobada por el usuario; desde el 2026-12-24, igual en los 18 huecos):
  **Clara ya no falla ninguna nota.** En el hueco deja de cantar a propósito y le deja la frase al público
  (`_clara_offers_the_line()`: deja de rasguear y la mano se queda quieta
  en las cuerdas; su arte no tiene un frame de mano abierta. Desde la
  ronda 6, sin elevarse: en vista cenital parecía que flotaba). Nadie canta: unos 4,5 s (ronda 5, hueco v4) con
  su acorde sonando sobre la noche (un segundo rasgueo más suave en la
  cola, unos 3 s después de callar), y entra Alice (`hum_at` = `at` + 4,5;
  el clip empieza suave). La
  pausa se cuenta con rótulos grises (#BDBDBD, sin nombre) en la barra de
  subtítulos (`SongSubtitles.captions`, claves de `game_text`):
  `gap_captions` en los tiempos `gap_caption_times` desde que calla
  («(Clara deja la frase al público)», «(Nadie canta)», «(Alice canta sin
  darse cuenta)»), a los 0, 1,5 y 3 s, hasta `gap_captions_end` (4,4 s,
  justo antes de que entre su voz); después, la línea de Alice con su
  nombre y color. Sale del campo `line` del hueco (`{t, end, text}`, con los
  tiempos en que ella la canta de verdad); sin él, `SongSubtitles` la calcula
  de `lyrics` y `hum_delay`. Los versos cantados cambian con fundidos cortos
  (0,1 s al apagar y 0,15 s al encender, sin esperar el apagado si no hay nada
  en pantalla) para ir con la voz; los rótulos tienen el suyo
  (`CAPTION_FADE_TIME`). La cámara va a
  Alice cuando entra su voz, y la plaza se oscurece `instant_after_voice`
  después. `FollowAlong.follow_to_gap(false)`: sin nota mala ni `broke`.
  La nube «¿Fui yo? ...No. Fue ella.»
  se quitó en la ronda 4.
- **Qué hueco toca** (2026-12-24, pedido del usuario: antes solo valía el
  hueco 1 y la espera podía rondar los 2 minutos). Alice entra siempre tras
  2 o 3 versos de Clara, llegue cuando llegue; cambia el verso, no la espera, y
  la canción nunca salta. `FollowAlong._gap_after_the_wait()` cuenta desde que
  Alice está quieta y se cierra la caja de `clara_follow`: descarta los huecos a
  menos de `gap_wait_min` (7 s) o con menos de `gap_lines_min` (2) versos
  oídos (`ClaraOpeningSong.lines_between()`; la guitarra sola no cuenta) y se
  queda con el más cercano a `gap_wait` (11 s). Los tres son exports de la
  escena.
  - Medido en el juego desde 460 puntos de la canción (cada 0,25 s): entre
    7,0 y 28,0 s, media 13,4; el 81 % espera 16 s o menos y el 15 %, más de
    20. Las largas son de quien llega desde el segundo 103 hasta el final:
    ya no da tiempo al último hueco y hay que cruzar la guitarra entre
    vueltas (21 s entre el último hueco y el primero, así que ajustar la
    regla no baja el máximo de 20 s).
  - `start_at` está en 101,2 para que esa guitarra pase mientras Alice camina
    (con 81, quien iba directo esperaba 23,7 s). Yendo directo se empieza a
    escuchar unos 31 s después de cargar y se espera 8,1 s (entra en el hueco
    1); tras 60 s parada antes de ir, 11,9 s. La zona de más de 20 s no vuelve
    hasta unos 116 s después de cargar (calculado).
  - La vuelta dura 114,9 s, la original completa. Se probó a recortar unos 9 s
    de esa guitarra y se descartó: el usuario notaba el enlace.
  - Al añadir o quitar huecos no hay que tocar código. Uno con `fail_at` no se
    usa mientras haya alguno sin él.
- **Sin flechas desde el 2026-12-18** (decisión del usuario: solo mirar y
  escuchar). `FollowAlong` sigue en la escena porque programa el hueco, pero con `lanes_shown` en
  falso no enseña nada ni escucha teclas. `follow_arrows` (export de la v5)
  las vuelve a sacar.
- **El instante** (`_the_instant()`, en el primer hueco): `instant_after_voice`
  después de que entra la voz de Alice, la plaza se oscurece alrededor de Alice
  (`verse_dark_color`, farolas apagadas, una `BenchLight` solo sobre ella con
  `instant_light_level`), el bus `Ambience` baja `instant_ambience_db` (el
  murmullo va en el ambiente) y la cámara se acerca despacio
  (`instant_zoom`, `instant_zoom_time`). Acaba su frase, `first_gap_beat`
  (1 s) de silencio a oscuras y `caught` (866, «¿Te sabes esa parte?»).
  Tras la caja, `[signal arg="plaza_back"]` (`_the_plaza_comes_back()`): luz,
  ruido y cámara vuelven de golpe y dos del público ya miran a Alice
  (`_crowd_turns()`). Luego **el gran momento de Alice** (ronda 5,
  `_alice_realises()`, grupo de exports «Alice's big moment»):
  a) `realise_delay` después se queda helada: «Esa voz...» (el saltito se
  quitó en la ronda 6: en vista cenital parecía que flotaba); b) `still_time` inmóvil (de espaldas, sin
  gesto): «...¿Esa era yo?»; c) se gira uno más (`ListenerMan`), suena
  `heartbeat_one` y da un paso atrás hacia la cámara
  (`step_back_distance`, `step_back_time`): «No, no, no... ¿Qué hiciste,
  Alice?»; d) `heartbeat_two_fast`, la cámara se acerca a ella
  (`panic_zoom`, `panic_zoom_time`), `panic_hold_time` y empieza
  `caught_reply`. El latido de debajo es el del propio puzzle
  (`heartbeat_loop.ogg`). Con `alice_flees` la cámara vuelve a la normal
  (`_panic_camera_back()`). Después, `caught_reply`: el puzzle `clara_caught` (`truth` «Yo... sí. Un poco.»,
  Clara «¡Lo sabía!», se gira otro más, `another_turns`, y +1 de confianza;
  `deny` «No, yo no...», Clara levanta una ceja; silencio «Yo... es que...»)
  y, en las tres, «Lo siento.» y la huida.
- **Primer hueco** (`_follow_the_song()`, `FollowAlong.follow_to_gap()`):
  Clara deja de cantar y tocar (desde la ronda 4, sin fallo: ver
  arriba); queda el
  tarareo de Alice. Las pistas siguen corriendo mudas
  porque son el reloj; al acabar el tarareo la canción se para y no vuelve.
  Todo sale de los datos (`opening_data`), para cualquier número de huecos:
  - `gaps`: `at` (Clara calla), `end`, `hum` (clip de Alice) y `hum_at`
    (cuándo entra, ya sola), `notes` (flechas, sobre sus sílabas) y
    `fail_at`, opcional: la nota mala de ese hueco, que debe ser la tercera
    de un grupo `can_fail`. Sin él se elige un grupo unos `mistake_to_gap`
    segundos antes.
  - `guitar_at`: cuándo empieza a apagarse la guitarra (`at` si falta), y
    `tail` / `tail_at`: un clip con su guitarra apagándose debajo de Alice, al
    volumen de la canción. Dura lo que quiera: sigue aunque acabe el hueco.
  - `voice_fade` y `guitar_fade`, en segundos: lo que tardan en callar la voz
    y la guitarra (0,5 si faltan). Cortos donde Clara vuelve a cantar justo
    después de `at`.
  - `line`: el verso de Alice para el subtítulo (ver arriba). `text` debe ser
    igual que en `lyrics`: es la clave de traducción.
  - `start_at`: segundo de la canción que suena al cargar la plaza (con
    fundido de entrada). Está en 101,2, entre dos versos. Decide la espera de quien va directo a
    Clara, que empieza a escuchar unos 30 s después (ver «Qué hueco toca»).
- **La huida:** Alice echa a andar tras «Lo siento.», con dos cajas aún por
  leer. Va despacio (`flee_slow_speed`) sin gastar los últimos
  `flee_reserve` px, y aprieta el paso con los pensamientos. El camino
  (`CutscenePoints/FleeRoute`) baja por la derecha de la fuente y acaba
  debajo de ella; al acabar, el jugador la lleva (ver arriba). Sin fundido.
- **Escena independiente** (desde el 2026-12-20): antes heredaba de la v3,
  y los exports con el mismo nombre se quedaban con el valor de la v3 (así
  pasó con `clara_seat_raise`). Ahora cada valor está en la escena o en el
  script.
- **La banca:** «Nadie tenía que saber que me la sé.», el suspiro, «Qué
  vergüenza, Alice...», el silencio largo con la plaza vaciándose, «Y encima,
  ni siquiera sé cómo volver a casa.» y «No tengo a dónde ir.». La cámara
  mira `bench_camera_drop` px por debajo, para que los menús no tapen las
  caras. Clara pregunta de pie y solo se sienta
  cuando Alice contesta. Los silencios son exports (`plaza_empties_time`,
  `nowhere_time`, `sitting_time`, `chords_time`, `bars_time`).
- **Cómo se sientan** (viene de la v3): Clara llega por `ClaraEntry` con una
  ruta de `CutsceneNav` solo por pavimento hasta `ClaraBenchFront`, y de ahí
  da el último paso hasta `ClaraBenchSeat`.
  - **El asiento y las patas de la banca (`AddonsSuperior`) ordenan en
    y=520**, por debajo de los pies de quien se sienta (y=512), así que la
    banca las tapaba.
  - `_seat_on_bench()` sube a las dos a `z_index` 1 mientras están
    sentadas, porque el sprite de Alice no se puede mover desde fuera. Se
    cambia solo delante de la banca (o con la pantalla en negro), donde se
    ven por encima de ella de las dos formas, así que no se nota.
  - **Sentarse y levantarse es siempre un paso visible**, nunca un salto
    (revisión del usuario, 2026-12-15): `_clara_sits_down()` (de cara, un
    paso atrás hasta el asiento), `_clara_stands()` y `_alice_stands()` (en
    pie, un paso al frente con `walk_front`, pausa breve y sigue). Duran
    `BENCH_STEP_TIME` (0,6 s) y `BENCH_PAUSE_TIME` (0,35 s). Alice se
    sienta con la pantalla en negro.
  - El dibujo de Clara sube `clara_seat_raise` (9 px desde la ronda 6,
    para que sus pies queden a la altura de los de Alice en cualquier
    asiento) con
    `sprite.position`, poco a poco durante ese paso: sus cuadros de sentada
    están dibujados para un asiento más bajo.
- **Tarareo en la banca** (`_hum_on_the_bench()`): `bench_hum` (Sonido)
  dura justo una vuelta del bucle de la guitarra (9,624 s) y encaja con los
  acordes desde el segundo `bench_hum_at` (0,96: su voz entra a los 0,06 s
  del clip y cae en el acorde de 1,10), así que espera a que llegue
  (una vuelta como mucho) y vuelve a empezar en ese mismo punto en cada
  vuelta (cada vez un sonido nuevo, sin bucle propio: nunca se desfasa)
  mientras dura el timeline `hum`. Al avanzar el jugador se apaga en
  `bench_hum_out_time` (`_fade_out_all()`) y empieza el verso. Volúmenes
  (2026-12-17, el usuario los pidió más altos): `soft_guitar_db` -5 (bus
  Music, a -2 dB) y `bench_hum_db` -7 (va por `play_sfx`, bus SFX a 0 dB):
  Alice queda 1 dB por encima de la guitarra.
- **Poses de Alice sentada:** `sit_eyes_closed` (el tarareo y el verso),
  `sit_look` (vuelta hacia Clara, desde que abre los ojos) y `sit_sing`. La
  boca sigue la letra con la señal `line_sung` de `RhythmGame`
  (`_alice_mouth()`); con los ojos cerrados y sin cantar usa
  `sit_eyes_closed_still` (boca cerrada).
- **Final B de la rama de cantar** (ronda 5, aprobado por el usuario): tras
  «...sin poder hablar» la propia toma de Alice sigue sin palabras (una
  vocalización con coros) y su guitarra resuena hasta el final. Va dentro
  de los archivos del verso (167,47 s; `el_verso_v5.json` acaba en 167,47),
  sin clip aparte. La vocalización (`verse_vocalise`, 152,47–164,12 en el
  reloj del verso) mueve la boca sin letra en pantalla: la v5 la pasa a
  `RhythmGame.wordless_spans`.
- **Poses de Clara** (todas en `clara.aseprite`): de pie lleva la guitarra en
  la mano al llegar (tags `hand_*`) y al hombro al irse (`shoulder_*`).
  `_build_clara_frames()` copia esos tags sin prefijo a un `SpriteFrames` por
  juego y `_clara_carries()` lo pone en `clara.frames`, porque `WalkingNPC`
  pide `idle_*`/`walk_*`. No hay vista de espaldas: usa la de lado. Sentada:
  `sit_hold_look` (mano quieta, mira a Alice), `play_sit` y las `photo_*_sit`,
  que se cambian con `[signal arg="clara_pose:<animación>"]`. Las de
  `CLARA_ONE_SHOTS` no se repiten.
- **Segundo hueco** (`_the_verse()`, `_the_second_gap()`): el verso se para
  antes de `bridge` (ver §18, `hold_section`), sin límite de tiempo y a
  oscuras. «Seguir cantando» reanuda el minijuego (+2). «No me sale la
  voz...» (`_voice_fails()`, +1): tres flechas sin prisa (`WaitingArrows`)
  entran mientras Clara canta el puente (`bridge_arrow_times`); las dos
  primeras van con ella y la última, sola, es de Alice. Al pulsarla suena
  «...aquí estoy.» al momento y Clara sigue con el último estribillo, en un
  solo reloj (`alice_and_chorus`). El silencio ya no resta confianza.
  El estribillo de Clara (`last_chorus_clara.ogg`, 46,47 s desde
  2026-12-18) acaba con su «Mmm, la, la, la...» a capela y el primer acorde
  de cierre apagándose solo: un final, no un corte. La escena espera a que
  acabe (`song.finished`).
- **Ambiente** (2026-12-18): la escena pone en su `SceneAudio`
  `night_ambience` (`plaza_night_crickets.ogg` de Sonido: la noche
  con grillos, viento y coches lejanos) en `_enter_tree()`, antes de que
  arranque. En el cierre la noche baja con el fundido a negro, al mismo
  ritmo (`closing_dark_time`), y después se para.
- **La noche nunca tapa la música** (`_duck_ambience()`, cada frame): si
  suena música (el bus `Music` por encima de `duck_threshold_db`, o un clip
  cantado o silbado de la escena que pasa por SFX, marcado con `_musical()`:
  tarareos de la banca, silbidos, el tarareo del cierre), el bus `Ambience`
  baja `duck_db` (6 dB) en `duck_down_time` y vuelve en `duck_up_time`
  cuando lleva `duck_hold` s sin música. No mientras Alice llega de lejos
  (`Stage.WAITING`: tiene que sonar lejos), ni cuando la escena mueve el bus
  ella misma (el instante y el cierre: `_ambience_held`). Al salir de la
  escena el bus vuelve a su valor (`_exit_tree()`).
- **Una sola luz para las dos** (`BenchLight`, §18), en vez de una cada una
  (sentadas tan juntas, se solapaban y competían): empieza sobre Alice y
  crece con su racha, inclinándose hacia Clara; al abrir los ojos se mueve
  hacia el medio (`clara_waiting_level`), y abarca a las dos cuando vuelve la
  guitarra. En «...aquí estoy.» vuelve a Alice sola (`alone_answer_level`).
  Todo con tweens lentos, sin encender otra.
- **La luz** vuelve en `night_back_time` (6 s) con la señal `night_returns`,
  tras «Aun así, me gustó.», sin fundido a negro.
- **La moneda** (`_the_coin()`, sustituye a los vecinos el 2026-12-17):
  cuando vuelve la noche, un transeúnte (`NPCS/Neighbours/StrollerCap`, el
  único de los vecinos que aparece) cruza por delante de la banca de
  `CutscenePoints/PasserbyFrom` a `PasserbyTo` sin pararse y, al pasar,
  lanza una moneda (dibujada en código) dentro de la funda de Clara con
  `coin_in_guitar_case.ogg` (`coin_db` -13). Clara: «Mira.
  La primera moneda de la noche.» (`coin.dtl`) y, según el segundo hueco,
  `coin_yours.dtl` (cantó) o `coin_half.dtl` (no le salió la voz). Después,
  «...Y no pasó nada malo.».
- **La funda blanda** (Arte, `global/npcs/assets/clara_gig_bag.aseprite`,
  `gig_bag_frames`): cuando Clara se sienta en la banca deja la funda abierta
  (`open`) en el suelo, centrada en `CutscenePoints/CoinSpot` y ordenada con
  los personajes; la moneda cae en el forro (`coin_in_bag_shift`). Se usan
  solo `open` y quitar el nodo (equivale a `gone`); `close` y `closed` quedan
  sin usar.
- **Antes del minijuego** (`_clara_packs_up()`): la funda y la moneda pasan
  del suelo a su regazo y Clara mete la guitarra y cierra la cremallera
  (`pack_sit`, de una sola vez, en `CLARA_ONE_SHOTS`) durante el silencio
  `packing_time`, con Alice mirándola. Después, «Se va.» / «...Y yo, ¿qué
  hago ahora, Alice?» y `home.dtl`. Al levantarse, `shoulder_*` ya lleva la
  funda; las de guitarra siguen en el archivo como `shoulder_guitar_*`.
- **Rompecabezas** `clara_lost` (`puzzles/clara_lost.tres` + `_en`): en sus
  tres finales Alice admite que está perdida.
- **Despedida:** Clara se aleja sin girarse (`clara_leaving_speed`); Alice se
  levanta y «¡Espera!» la detiene (`clara_stops`, `clara_turns`). El silbido
  (`whistle_away_sfx`) se aleja solo y sigue cuando ella ya no se ve.
- **Cierre** (`_the_closing()`): el silbido se apaga, Alice mira la foto y la
  guarda (`to_cafe.dtl`), se gira hacia donde se fue Clara (`ClaraGone`) y
  piensa «Clara.». Luego el jugador la saca de la plaza (ver arriba);
  `closing_silence_time` en negro antes de `demo_end`. El gesto de los
  auriculares (`_headphones_on_and_off()`) está apagado
  (`headphones_gesture = false`, 2026-12-17: el usuario cree que puede
  parecer un fallo). `closing_hum` (vacío) recupera un tarareo suyo.
- **Audio:** el de Sonido, en `audio/music/clara_v5/`.
  El audio de la v3 y `clara_v5_provisional/` se borraron en la limpieza B
  (2026-12-20).

### Jugador automático de la escena de Clara (`tests/`)

Juega la v5 entera sin nadie, como un jugador: va hacia Clara, lee cada
caja, elige en los menús, contesta los puzzles de ansiedad, sigue las
flechas del verso y las que esperan, huye a la banca y sale hacia El
Refugio. Silencia el juego e ignora los mandos (deriva). Por cada partida
da una línea: `DEMO END` con confianza, precisión del verso y objetos, o
`STUCK` con dónde se quedó (etapa, timeline, texto en pantalla, posición de
Alice y si tiene el control). Una etapa de más de `stage_limit` (420 s; la del verso dura unos 4 min)
cuenta como atasco.

Cada partida es `idioma:rama:respuesta[:banca[:primer_menú]]`:
- idioma `es` / `en`;
- rama `sing` («Seguir cantando») / `voice` («No me sale la voz...»);
- respuesta `truth` / `basic` / `deny` / `silence`, la que construye en
  todos los puzzles (si un puzzle no la tiene, `truth`);
- banca, opcional: `default` (el `SeatSpot` de `AliceBench`), `other` (el
  que vale más al este) o el nombre de un `SeatSpot` (`SeatEast`, …); antes vuelve al sur de la fuente
  (`SOUTH_OF_FOUNTAIN`) para que la zona del grupo no la haga volver, y se
  sienta pulsando Espacio delante. Con `+refused` antes prueba Espacio en
  el `SeatSpot` no `sittable` más al oeste («Aquí no... Aquí me ven.»); si
  en `REFUSE_TRY_TIME` s no lo consigue, llama a `_on_bench_chosen()`
  directamente y lo anota. Desde las bancas del este sale por
  `MIDDLE_WALK`. El resultado dice en qué banca se sentó;
- primer menú, opcional: `0` o `1`.

**Desde la línea de comandos** (abre la ventana del juego, ~9 min por
partida; sale con código 0 si todas llegan al final y 1 si alguna se
atasca):

```sh
Godot --path . res://tests/clara_autoplay.tscn -- --runs=es:sing:truth,en:voice:silence
```

`--shots` guarda capturas de puzzles, menús y final en
`user://autoplay_shots/`; `--verbose` imprime todo el registro (cajas,
etapas), no solo el resumen. Las líneas empiezan por `[autoplayer]`.

**Desde el MCP godot-runtime:** con el juego en marcha, `run_script` con el
contenido de `tests/run_clara_autoplayer.gd` (cambiando `RUNS`) y un
`timeout` largo (unos 600000 ms por partida); devuelve el resumen. El nodo
`ClaraAutoplayer` queda con `log_lines` (todo) y `report` (el resumen).

Depende de nombres de la escena (`_stage`, `_point()`, `_bench_front()`,
`cutscene_nav`, los nodos de Dialogic y `AnxietyPuzzle`): si cambian,
actualizar `tests/clara_autoplayer.gd`.

## 18. Minijuego de ritmo: «El verso» (`scenes/plaza_scene/rhythm/`)

**Estado (2026-12-14):** jugable con el audio definitivo de Sonido y el
arte de Arte. Ya está metido en `plaza_night` (§17, «El verso»).

**Qué es:** Alice canta el verso mientras las flechas avanzan por **cuatro
carriles** (de arriba abajo: ←, ↑, ↓, →) hacia su marca, a la izquierda;
se pulsa la dirección cuando la flecha llega (teclado o cruceta:
`ui_left/up/down/right`). Cada nota responde al momento (ver **Acierto y
fallo**). La guitarra no cambia. La canción **nunca** se corta y no hay
pantalla de «fallaste». La letra sale línea a línea como subtítulos
sincronizados, por `tr()`: en inglés se oye en español con subtítulos en
inglés.

**Archivos:**

| Archivo | Qué es |
|---|---|
| `rhythm_game.tscn` + `.gd` (`class_name RhythmGame`) | La pieza: un `CanvasLayer` (capa 10) con la banda oscura de abajo, la letra (`Lyric`) y los carriles (`Track`, dibujados desde el script con el arte de Arte). |
| `song_subtitles.gd` (`class_name SongSubtitles`) | Subtítulos de la canción de la llegada de la v5: `setup(canción, json, voz_clara, voz_alice)` (cada voz `{name, color}`) lee `lyrics` y sigue `song_clock()`; cada línea lleva encima el nombre de quien canta, en su color; en el hueco (`ClaraOpeningSong.current_gap()`) corta la línea de Clara y enseña la de Alice. Se libera al acabar el hueco. |
| `bench_light.tscn` + `.gd` (`class_name BenchLight`) | La luz de la v5: una sola para las dos en la banca. `setup(alice, clara)`; `set_level(0..1)` (la racha) la agranda y la acerca a Clara; `hold_both(cantidad)` la centra entre ellas en una elipse más ancha que alta; `focus_alice(nivel)` la devuelve a Alice; `fade_away(tiempo)`. Los cambios de sitio duran `move_time`. |
| `audio/music/clara_v5/el_verso_v5.json` + `verse_voice/verse_hum/verse_guitar.ogg` | Chart y pistas del verso, de Sonido (167,47 s; las pistas empiezan en el mismo sample y suenan a la vez). |
| `global/ui/rhythm/rhythm_notes.aseprite` | Arte (SpriteFrames, lienzo de 32×32 con todo centrado, dibujado a ×3): `note_<dir>`, `receptor_<dir>`, `receptor_<dir>_pressed`, `hit_big`, `miss_<dir>` (y los antiguos `hit` y `miss`, de respaldo). |

**Uso desde una escena** (la pieza solo emite señales): instanciar
`rhythm_game.tscn`, darle `chart_path`, bloquear a Alice, bajar la música
de la escena (`SoundManager.set_music(...)`) y llamar a `start()`. Al
terminar emite `finished(accuracy, confidence_gain)` (y `note_judged(hit)`
en cada nota). Para la luz, conectar `space_changed(level)` al `set_level`
de una `BenchLight`. Al recibir `finished`,
la escena asigna `GameManager.clara_verse_accuracy = accuracy` y **suma**
`confidence_gain` a `GameManager.clara_confidence`. Sincroniza con el reloj de audio: posición del clip que
suena + `AudioServer.get_time_since_last_mix()` − `get_output_latency()`,
nunca con el `delta` de `_process` (salvo en la entrada).

`hold_section` (v5; vacío = canción seguida) para la canción justo antes de
esa sección del chart y emite `held`; `continue_song()` la reanuda con las
flechas cruzando el carril entero, y `stop_here()` la termina con lo cantado
hasta ahí. Un chart sin `notes` solo se escucha, con su letra,
y suena en el acto. `line_sung(is_singing)` avisa de cada línea de la letra
y también de los tramos de `wordless_spans` (se canta sin palabras: boca en
movimiento, sin letra).

**Acierto y fallo** (cada nota responde al momento, sin medias):
- **Audio:** un acierto deja la voz clara de Alice a 0 dB y el tarareo
  callado hasta la siguiente nota; un fallo sube el tarareo (la misma toma
  con paso bajo, de boca cerrada) a 0 dB y deja la voz clara a −11 dB: Alice
  se achica, no desaparece (`voice_hit_db`, `voice_miss_db`, `hum_hit_db`,
  `hum_miss_db`). El crossfade es muy corto
  (`voice_fade_time`, 0,09 s). Cada uno tiene su sfx, de Sonido: acierto,
  un destello aireado con el acorde de Si♭ muy agudo, sin nota marcada
  (`audio/sfx/rhythm_hit_alt_a.ogg`, a −6 dB; el usuario lo eligió frente al
  punteo y otras dos opciones porque es sutil y no tapa la canción); fallo,
  cuerda grave apagada, `rhythm_miss.ogg` a −4 dB (`hit_sfx`, `miss_sfx`).
- **Luz de Alice** (el espacio que ocupa): la racha de aciertos seguidos
  da `space_changed(level)`, de 0 a 1, que llega a 1 con
  el 35 % de las notas del chart (`streak_share_for_full_space`, mínimo
  `streak_min_for_full_space` = 6; así crece durante toda la canción) en
  aciertos seguidos; un fallo parte la racha por la
  mitad. La `BenchLight` crece con ella: con buena racha llega a Clara.
- **Ansiedad:** cada fallo cierra un poco la viñeta (el mismo shader del
  minijuego de palabras, `global/anxiety_puzzle/anxiety_vignette.gdshader`,
  en su propio `ColorRect`), que late como un corazón, con
  `heartbeat_loop.ogg` muy bajo, y se abre sola en ~2 s
  (`miss_pressure`, `max_pressure`, `pressure_recover_time`).
- **Visual:** un acierto reproduce `hit_big` de Arte sobre el receptor
  (destello cálido y anillo lavanda que se expande) y la línea de letra
  brilla un instante. Un fallo reproduce `miss_<dir>` (la flecha se pone
  gris, se agrieta y cae en trozos) justo a la izquierda del receptor, y la
  línea de letra se queda más tenue (como dicha más bajito) hasta el
  siguiente acierto. Los fotogramas siguen las duraciones de Aseprite. Si
  faltan esos tags, hay respaldo: `hit` más grande con un anillo dibujado y
  la flecha partida en cuatro con la nube `miss`.
- Acierto «bien» (±0,08 s, `good_window`) o «vale» (hasta ±0,15 s,
  `hit_window`): hoy solo cambia el respaldo de `hit`. Además la flecha
  tiene que estar **tocando la marca** (a 39 px como mucho,
  `touch_distance`): en las más rápidas, el límite baja a ±0,09 s
  (`_window_of()`).
- **Mando:** `PressReader` (`press_reader.gd`, también en `FollowAlong`)
  convierte los eventos en pulsaciones. Una palanca manda un evento por
  cada pequeño movimiento: aquí una inclinación es una sola pulsación.
- **Desfase:** el reloj va clavado al audio (±7 ms medidos).
  `get_mean_offset_ms()` da la media de los aciertos de quien juega, : si alguien regular saca siempre un
  valor lejos de 0, hay un retraso de sonido o pantalla que corregir.

**Pulsaciones (anti-machaque):** cada pulsación da como mucho un juicio:
1. la nota más cercana de ese carril, dentro de su ventana: acierto;
2. si está a menos de 0,27 s (`early_window`) pero fuera de la ventana, esa
   nota se gasta como fallo (demasiado pronto);
3. si no, una nota de otro carril a ±0,15 s: fallo de esa nota (dirección
   equivocada);
4. si no hay nada cerca: pulsación suelta, un fallo que no gasta nota.
   Una segunda pulsación en el mismo carril hasta 0,15 s después de un
   acierto (`double_tap_grace`) no cuenta: es un doble toque nervioso.
   Tampoco la que llega justo tarde a una nota ya perdida: sería contar el
   mismo error dos veces.

Las pulsaciones sueltas tienen el mismo feedback que un fallo. **Precisión
= aciertos / (notas + pulsaciones sueltas).** Tocar a tiempo da 100 %;
machacar teclas da ~0 % (con el bot: 1 acierto, 11 fallos y 338 sueltas en
30 s), porque cada nota se gasta antes de tiempo y cada pulsación de más
suma al denominador.

**Resultado:** precisión = aciertos / notas. Confianza: +0 por debajo
del 50 %, +1 del 50 % al 80 % y +2 desde el 80 % (`tier_thresholds`).
Ningún tramo bloquea un final. La escena guarda la precisión en
`GameManager.clara_verse_accuracy` y suma el tramo a
`GameManager.clara_confidence`.

**Exports:** `good_window` (0,08), `hit_window` (0,15) y `touch_distance` (39), `guitar_db` (0),
`voice_fade_time`, `streak_share_for_full_space`, `streak_min_for_full_space`, `travel_time` /
`a_cappella_travel_time` (si el chart no lo dice), `travel_blend_time`, `tier_thresholds`, `art`
(los SpriteFrames de Arte) y el grupo **Feedback** (sfx de acierto y fallo
con su volumen y pitch, la viñeta y el latido).
Accesibilidad, ya preparada: `one_key_mode` (cualquier dirección o
`ui_accept` acierta cualquier nota) y `auto_play` (sin input: la canción
suena con la voz firme y da el tramo medio, +1).

**Formato del chart (JSON, acordado con Sonido):**

```json
{
  "travel": 2.4,
  "end": 60.35,
  "clips": [
    {"role": "voice",  "stream": "res://audio/music/clara_v5/verse_voice.ogg",  "at": 0.0},
    {"role": "guitar", "stream": "res://audio/music/clara_v5/verse_guitar.ogg", "at": 0.0},
    {"role": "hum",    "stream": "res://audio/music/clara_v5/verse_hum.ogg",    "at": 0.0}
  ],
  "sections": [
    {"t": 5.04, "name": "chorus", "travel": 3.0, "travel_end": 2.8},
    {"t": 28.0, "name": "bridge", "travel": 3.4, "a_cappella": true}
  ],
  "notes":    [{"t": 3.02, "dir": "right"}],
  "lyrics":   [{"t": 0.0, "end": 4.0, "text": "Pero hoy voy a ocupar espacio,"}]
}
```

- Todos los tiempos, en segundos desde el inicio del verso.
- `clips`: rol (`voice`, `hum` —también vale `voice_fail`— o `guitar`) y
  cuándo empieza cada pista.
- `notes.t` es el instante exacto del golpe; `dir` es left, up, down o
  right.
- `travel`: segundos que tarda una flecha en cruzar el carril; cada
  sección puede tener el suyo (en el puente, más lento). Menos segundos es
  más rápido.
- `travel_end` (opcional, por sección): el recorrido al terminarla; entre
  medias cambia en línea recta. Sin él, la velocidad es constante.
- **La velocidad nunca salta entre secciones:** en los últimos
  `travel_blend_time` (3 s) de cada una se pasa poco a poco al `travel` de
  la siguiente. Cada flecha mantiene la suya todo el recorrido
  (`_travel_at()`) y ninguna adelanta a otra.
- Entre dos flechas, al menos 0,5 s: con menos, las ventanas de acierto
  (±0,15 s, y 0,27 s por delante) se acercan demasiado.
- `lyrics.text` es la línea en español, sin ♪ (la pieza los añade), y es
  también su clave en `game_text.csv`.

**Dificultad de `el_verso.json`** (sube poco a poco; petición del usuario,
2026-12-15), 70 notas:

| Sección | Notas | Por 10 s | Recorrido |
|---|---|---|---|
| `chorus` | 12 | 3,4 | 3,0 → 2,8 s |
| `verse_2` | 10 | 4,9 | 2,7 → 2,5 s |
| `chorus_2` | 18 | 6,2 | 2,5 → 2,3 s |
| `bridge` (respiro) | 8 | 2,9 | 3,4 s |
| `last_chorus` | 22 | 6,4 | 2,3 → 2,0 s |

**Letra:** los subtítulos siguen lo que se **canta** en la grabación, que
no es exactamente la letra del twee (cambian varias líneas del estribillo
y «solo soy yo, aquí estoy»), y el puente grabado acaba con una línea que
el twee no tiene: «Y aunque me aterra, lo intento... lo intento.». Las 12
líneas están en `game_text.csv`, con un inglés de borrador que debe
revisar Guion.

**Entrada:** el reloj ya no arranca con unos segundos de silencio: si el
chart trae intro (los compases de guitarra antes de la primera nota, como
los 5,04 s de `el_verso.json`), la canción empieza al instante, y solo
espera en silencio si la intro es más corta que el recorrido de la primera
flecha. Los carriles y las flechas no salen hasta `HUD_FADE_LEAD` (1,2 s)
antes de que entre la primera flecha: durante la intro no hay nada que
pulsar. Para alargar la intro basta con añadir guitarra al principio de
los clips y sumar ese tiempo a todos los del JSON.

**Señal `section_started(section_name, a_cappella)`:** sale cuando empieza
una sección del chart (`chorus`, `verse_2`, `bridge`, `last_chorus`…). La
usa `plaza_night`: en las de `"a_cappella": true` Clara deja de tocar, y en
la siguiente vuelve. Una sección sin `travel` usa el del chart (o
`a_cappella_travel_time` si es a capela).

## 19. Herramientas para el playtest a ciegas (`tests/playtest/`)

(2026-12-21) Para el playtest a ciegas: un tester (una IA sin contexto) juega
solo con capturas de pantalla y `simulate_input` de godot-runtime, sin leer el
código. `tests/playtest/playtest_tools.gd` le da estas herramientas, y no cambia nada
del juego. **No es un autoload**: la primera llamada a
`PlaytestTools.ensure(tree)` cuelga el nodo `/root/PlaytestTools` mientras
dura la partida. Así no toca `project.godot` ni llega al juego publicado;
`tests/` va en la exportación, pero nada lo carga.

- **Grabadora de audio:** pone un `AudioEffectRecord` al final del bus
  `Master` y silencia ese bus. Comprobado: el efecto graba igual con el bus
  silenciado (2026-12-21), así que el usuario no oye nada y se graba la mezcla
  completa (música, ambiente y efectos, con los volúmenes de sus buses).
  - `listen()` guarda lo grabado desde el último guardado y sigue grabando.
  - También guarda sola en cada cambio de escena y cada 9 minutos.
  - Formato: WAV PCM de 16 bits, estéreo, a la frecuencia de mezcla
    (48000 Hz en este equipo), sin normalizar. Va en
    `C:/Users/Usuario/Documents/playtest/audio/NNN_escena.wav`; el contador
    sigue los archivos que ya haya en la carpeta.
  - Junto a cada WAV hay un `.txt` con la escena, el tiempo de juego de
    inicio y de fin (segundos desde que se abrió el juego) y la frecuencia.
    Es el formato que pidió Sonido para su analizador.
- **Ayuda de ritmo:** `set_rhythm_assist(true)` pone `auto_play` en todos los
  `RhythmGame` (las canciones de Clara), también en los que se creen después.
  `FollowAlong` no tiene modo automático; está apagado desde el 2026-12-18.
- **Empezar en un capítulo:** `start_chapter(capítulo, idioma)` pone el estado
  de `GameManager` que dejaría una partida normal hasta ahí y cambia de
  escena con `FadeTransition`. El idioma solo cambia para esa partida, sin
  guardarse en `user://settings.cfg`. Capítulos, en orden:
  - `apartment`: `apartment.tscn`
  - `metro`: `metro_stations.tscn`
  - `train`: `metro_train_interior.tscn`
  - `unknown_station`: `unknown_station.tscn`
  - `street`: `street_zone_1.tscn`
  - `leo`: `leo_store.tscn` (a la plaza se llega saliendo de la tienda)
  - `plaza`: `plaza.tscn`
  - `plaza_metro`: `plaza_metro.tscn`
  - `clara`: `plaza_night.tscn`
  - `demo_end`: `demo_end.tscn`

- **Tiempo por turnos** (encendido por defecto, 2026-12-21, v2): el juego se
  queda quieto mientras el tester mira y piensa. Corre solo mientras hay una
  entrada pulsada, más una cola corta tras soltarla o tras un toque
  (`input_tail`, 0,25 s, ajustable desde un fragmento), o durante
  `wait(segundos)`, que deja pasar ese tiempo de juego como si el jugador
  esperara (una cinemática, un tren que llega).
  - Cómo se congela: `Engine.time_scale = 0` para tweens, timers,
    `AnimatedSprite2D`, la física, el texto de Dialogic, su avance automático,
    el cierre de `ThoughtBox` y los temporizadores de los puzzles. El audio
    se congela con `AudioServer.playback_speed_scale` casi a 0 (Godot no
    acepta 0): las pistas no se paran, así que `playing` sigue siendo
    verdadero y `get_playback_position()` queda quieto, y lo que se
    sincroniza con la música (canciones de Clara) sigue cuadrando. Lo único
    que no se para son los shaders que usan `TIME`.
  - Sigue corriendo solo, hasta 6 s, lo que acaba por sí mismo y no es turno
    del tester: texto de Dialogic escribiéndose, sus animaciones y esperas
    entre líneas, el momento en que Dialogic ignora las teclas tras mostrar
    una línea o unas opciones (si se congela ahí, el siguiente Espacio se
    pierde), un puzzle de ansiedad que no acepta teclas (abriéndose,
    cerrándose, con un tropiezo), un fundido a medias, el primer segundo de
    una escena nueva y el arranque de `start_chapter()`.
  - Mientras suena un `RhythmGame` el tiempo corre en tiempo real aunque el
    modo esté encendido: la canción no puede esperar. Con la ayuda de ritmo
    se toca sola; sin ella, el tester juega en tiempo real.
  - La espera (`wait`) de `simulate_input` no hace avanzar el juego con el
    tiempo congelado: para esperar se usa `wait()` de las herramientas.
  - `set_turn_based(false)` vuelve al tiempo real.
  - Los diálogos avanzan con la tecla Espacio (`key`), no con la acción
    `ui_accept`: Dialogic escucha su propia acción.
  - Probado el 2026-12-21: diálogo del metro, llegada del tren con `wait`,
    puzzle de la pareja de la calle (el reloj solo baja con una tecla
    pulsada; al agotarse, el diálogo se para en la primera línea y «¿Lo
    intento otra vez?» solo sale al pulsar Espacio) y el WAV (25,18 s de
    audio para 25,24 s de juego).
  - Grabación: la grabadora se pausa mientras el juego está congelado y el
    audio se junta sin huecos, así que el WAV es lo que sonó en el juego. En
    el `.txt`, `start_game_time_s`/`end_game_time_s` cuentan ahora solo el
    tiempo que el juego corrió (coinciden con la duración del WAV), y
    `start_real_time_s`/`end_real_time_s` dan el reloj real, con las pausas.
    El corte de 9 minutos cuenta tiempo de juego.
- **Tacto:** lo que siente el jugador al moverse, en propiedades de
  `/root/PlaytestTools` que el tester lee con `watch` de `simulate_input`,
  igual en todas las escenas:
  - `alice_pos`: posición de Alice en pantalla (píxeles del viewport de
    1280×768); `alice_world_pos`, en el mundo.
  - Por cada pulsación de movimiento (empieza al pulsar una dirección sin
    otra pulsada): `moved` y `moved_px` (cuánto caminó, en píxeles de
    pantalla: distancia en el mundo por el zoom de la cámara, porque la
    cámara la sigue y su sitio en pantalla apenas cambia),
    `bumped` (la entrada la empujaba y se paró), `slid` (se desvió al rozar
    algo), `controllable` (falso si no respondió: diálogo o escena al mando).
  - `feel`: todo lo anterior en una frase corta («pressed right: moved 48 px
    right, bumped into something»).
  - Se calcula comparando cada paso de física con el que daría a
    `Player.SPEED`. Nunca dice qué la paró ni dónde hay paredes,
    interactuables o cosas fuera de pantalla.
- **Captura ampliada:** `zoom_shot(zoom, medio_tamaño)` guarda un PNG de la
  pantalla alrededor de Alice, ampliado con píxeles nítidos (por defecto
  3× sobre 320×192 píxeles de pantalla, unos 107×64 del mundo), en
  `C:/Users/Usuario/Documents/playtest/shots/NNN_escena_zoom.png`. Solo lo
  que ya se ve en pantalla.

Los fragmentos de `run_script` que usa el tester (empezar a grabar,
escuchar, ayuda de ritmo, capítulo) devuelven solo una frase corta y la ruta
del archivo, nunca estado interno. Están en el informe a Admin del
2026-12-21. Si cambias la API, actualiza también esos fragmentos.

**Pasar la partida de un tester a otro:** con godot-runtime no se puede. Cada
sesión de Claude tiene su propio servidor, y `run_project` con `attach` solo
conecta con un Godot que arranque después de la llamada: probado el
2026-12-21, falla con un juego ya abierto («different session token»). Cada
tester lanza su propio juego y empieza con `start_chapter()`. El tester no
debe usar `get_debug_output`: muestra los `print()` del juego, que dejan ver
estado interno.

## 20. La calle de Rosa (`scenes/street_scenes/scenes/rosa_street.tscn` + `.gd`)

Calle de noche entre la plaza y el café de Rosa (2026-12-25). **Todavía no está conectada al juego**: se abre sola (F6). Sale del prototipo gris `rosa_street_blockout.tscn`, que se queda como referencia y no se toca. La distribución sigue los montajes de Arte que corrigió el usuario. El mirador es **provisional**: está montado para que el usuario lo camine antes de aprobarlo.

- **Construida como `street_zone_1`:** todo lo que se ve se pinta con tiles, con su orden de profundidad (`y_sort_origin`) y sus colisiones en los propios tiles. Siguen siendo nodos solo las luces, las zonas de interacción, los asientos, los marcadores, Alice, el fondo que se mueve y la rampa de la escalera. Los tilesets son copias en `scenes/street_scenes/tilesets/rosa_*.tres` de los que usa `street_zone_1` (que los lleva dentro de la escena), con fuentes añadidas para el arte nuevo, más `assets/rosa_street_tileset.tres` (el arte de Arte para la escalera, los bordillos, el muro y las barandillas). Cuando una pieza no empieza en la rejilla de 32 de su hoja, su fuente lleva `margins`: así cada edificio se corta entero, sin arte vecino.
- **Capas:**
  - `InferiorLayer` (suelo, por debajo de todo): `UnderFloor` (la calzada), `PavementBroken` (las losas), `RosaGround` (escalera, bordillos y muro), `Lookout` (suelo, murete y barandilla del fondo del mirador; desplazada (0, 4)) y `Alley` (el callejón; desplazada (4, −1)). También `Stairs`, la rampa (ver más abajo).
  - `MiddleLayer` (con y-sort, junto a Alice):
    - `Walls`: los árboles y los postes de las farolas, de `street_addons`; desplazada (12, 10). Dos árboles al fondo del mirador y tres farolas pintadas junto a la barandilla delantera de la acera alta (x ≈ 540, 765 y 1005), puestos por el usuario el 2026-12-25; esas tres farolas se encienden con `SidewalkLamp1`–`3` (ver «Luz»).
    - `Addons`: las bancas (tres en el mirador), la cabina de teléfono del mirador, la columna de anuncios arriba de la escalera, el contenedor del callejón, la terraza del café (macetero, pizarra, dos mesas con sus sillas), el parquímetro de la acera baja y las alcantarillas de la calzada, los mismos tiles que en `street_zone_1`; desplazada (4, 1). Casi todo lo puso el usuario el 2026-12-25. Alice queda bien por delante y por detrás de cada pieza y el paso sigue libre: entre las mesas llega a la puerta del café y la acera baja se recorre entera por delante de la terraza.
    - `RailingsBack`: la barandilla inclinada trasera, ordenada en y 206.
    - `RailingsLookout`: la barandilla del mirador sobre la escalera, ordenada en y 194; desplazada (0, 9).
    - `Buildings`, `Buildings2` y `Buildings3`: los edificios, desplazados (0, 20), (16, 24) y (16, 24). En `Buildings` van el edificio gris, el café y los edificios altos A y B; en `Buildings2`, solo la tienda azul, para que su columna izquierda (transparente) no pise la derecha de la torre, que está en `Buildings3` con el edificio de piedra. La tienda y la torre se tocan.
    - `RailingsFront`: la inclinada delantera, la esquina y la recta; `z_index` 1, siempre delante de Alice.
    - `Traffic`: una instancia de `PassingTraffic` con sus dos carriles, `LaneUpper` y `LaneLower` (ver «Calzada» y la pieza en §3).
    - Los nodos `LookoutLamp`, `StairsLamp`, `SidewalkLamp1`–`3` y `Player`.
  - `SuperiorLayer` (`z_index` 2, invisible): `StreetRoadColisions` (tiles de 32: no deja pisar la calzada) y `PavementEdgesColisions` (tiles de 4 px: el muro bajo la acera alta, el fondo del mirador, la barandilla sobre la escalera y la boca del callejón).
  - Además: `LightsContainer` (`NightFilter`, las luces de ventana del café y del edificio gris y `RoadLight`), `InteractableDetectors/CafeDoor` y `SceneAudio` (los grillos; ver «Calzada»).
  - Las capas desplazadas existen porque el arte de cada edificio no cae en la misma rejilla del mundo; para no cambiar el aspecto se movieron las piezas como mucho 4 px (el edificio gris y el café 2 px a la izquierda; árbol, farolas y bancas entre 1 y 4 px).
- **Recorrido y tamaño:** 1422 px, de x −318 a 1104, a ras de los edificios de los extremos. Alice entra caminando por la derecha (`SpawnPoints/StreetStart`, `walk_in`) y piensa «La cafetería de Rosa.». Cruzarla sin parar lleva unos 15,5 s (unos 11 s hasta la puerta del café). La cámara tiene sus límites en `CameraLimits/TopLeft` y `BottomRight`; cada uno lleva un muro invisible en el borde, que es lo que cierra la calle por los lados (sin texto). El límite de arriba lo pone el fondo (ver más abajo); el de abajo está en y 480, para que quepan los dos carriles y el bordillo de enfrente. Fuera del mirador la cámara va `street_drop` px (export del script, 12) por debajo de Alice, para enseñar más calzada; con 12, Alice en la puerta del café aún ve el letrero entero (le sobran 5 px).
- **Dos alturas:** el borde de arriba de la escalera está en y 192 (fila 6). Acera alta a la derecha: la torre, la tienda y el edificio de piedra tienen la base en y 216. Acera baja a la izquierda: el edificio gris, el café y los edificios altos A y B tienen la base en y 276. Bajo la acera alta hay un muro de ladrillo donde no se camina (desde y 280, justo detrás de los pies de la barandilla).
- **Calzada:** `UnderFloor`, filas 11 a 13 a todo lo ancho, con `street_road_normal`: dos carriles, la línea discontinua en la fila 12 y una alcantarilla al pie del muro. En la fila 14, `RosaGround` pone el bordillo de enfrente: el mismo tile del bordillo de Arte, volteado en vertical, con un poco de la acera de enfrente. Alice no pisa la calzada. `LightsContainer/RoadLight` la aclara un poco (energía 0,25: más subiría también las rayas, que son casi blancas): un `PointLight2D` con un degradado vertical que solo alumbra lo que tiene la capa de luz 2, y solo `UnderFloor` la tiene. Cuánto asoma: 67 px con Alice en la puerta del café (hasta pasada la línea), 98 en el extremo izquierdo, 128 con Alice en el bordillo (los dos carriles y el bordillo de enfrente), 50 a media escalera y nada en el mirador. **Tráfico (2026-12-25):** de vez en cuando pasa un coche por uno de los dos carriles: `MiddleLayer/Traffic`, una instancia de `PassingTraffic` (§3) con los nueve vehículos de la pieza. Se circula por la derecha: `LaneUpper` (ruedas en y 397) va de x 1220 a −430, hacia la izquierda, y `LaneLower` (ruedas en y 441) de −430 a 1220, hacia la derecha. Los dos extremos quedan fuera de los límites de la cámara (−318 y 1104) con sitio para el coche más largo y sus faros, así que nunca aparecen ni desaparecen a la vista. Un pase cada 8–20 s, a 150 px/s ±20 % (unos 11 s de punta a punta). La y del carril de arriba está elegida para que el techo del coche más alto (44 px) quede justo por debajo de los pies de Alice en el bordillo: no la tapa, ni al parquímetro, ni a las farolas, y `CharacterXray` no tiene nada que mostrar. Sin colisión: Alice no pisa la calzada (comprobado: en la acera baja se para en y 345 en x −300, −40 y 250; en la acera alta, en y 273). El auto aparcado que hubo junto al parquímetro se quitó el mismo día porque ocupaba el carril de arriba; con él se fueron la capa `Vehicles` y `tilesets/rosa_vehicles.tres`. **Sonido (2026-12-28):** cada coche suena con su bucle de ruedas (§3, `PassingTraffic`), a la altura de los grillos junto al café (como la muestra que aprobó el usuario), un par de dB menos en la acera alta y unos 10 dB menos en el mirador, porque allí la cámara sube y la calzada queda a unos 350 px del centro de la pantalla. De fondo, el nodo `SceneAudio` pone los grillos de la plaza de noche (`audio/ambience/plaza_night_crickets.ogg`, a 0 dB en el bus Ambience, igual que `plaza_night`), así que entre las dos escenas siguen sin corte. Sin música.
- **Mirador (provisional):** entre el edificio B y la torre la acera alta se alarga hacia atrás hasta y 135 y, en forma de L, sigue por encima de la escalera. Los pies no pasan del fondo (y 135) ni de la barandilla sobre la escalera (y 192), que va unida al cierre de la escalera en x 452–460; los lados los cierran la pared de B (x 320: los pies no pasan de x 328 a ninguna altura, así que no se puede pasar a los edificios) y la torre. Hay tres bancas (solo tiles de `Addons`, de adorno) y una farola cálida (`LookoutLamp`). Dentro de `LookoutZone` (un `Area2D` sobre el mirador) la cámara sube poco a poco según Alice se acerca a la barandilla del fondo: nada en el marcador `LookoutZone/LiftStart` (y 216), `lookout_lift` px (export del script, 83) en `LiftFull` (y 135). Asomada, el centro de la cámara queda en y 52 y se ve el horizonte. Al volver a la acera baja igual.
- **Fondo:** `Backdrop` es una instancia de `scenes/street_scenes/backdrops/rosa_backdrop_above.tscn`, la ciudad vista desde arriba (aprobada por el usuario). La raíz es un `CityBackdrop` (`backdrops/city_backdrop.gd`): un `CanvasLayer` en la capa −1 que sigue a la cámara, para que el `NightFilter` no tiña colores que ya vienen pintados de noche. Lleva un `Parallax2D` por plano, cada uno con su banda de 1440×388 (`Rect2(0, 388*i, 1440, 388)`) en (−224, −132): cielo y estrellas a 0,15, y seis filas de 0,30 (la más lejana) a 0,50 (la más cercana). Todas las capas coinciden con el dibujo cuando el centro de la cámara está en `aligned_center` (496, 52, Alice asomada): el script calcula el `scroll_offset` de cada plano para eso. Su export `camera_top` (−76) es el techo de la cámara de la calle. `NearRow2` y `NearRow1` (las dos a 1,0, fijas con la calle: no dibujan nada) son huecos vacíos: las filas cercanas de la izquierda no se aprobaron y la izquierda se decidirá más adelante. **Cambiar de fondo es cambiar esa instancia** por otra escena con un `CityBackdrop`.
- **Escalera:** la escalera ocupa las columnas 10–13 y las filas 6–10 (128 de recorrido, 64 de caída). La recta de `RailingsFront` alterna (8,3) y (6,3) desde la esquina (poste cada 64 px) y se corta en el borde de la pantalla, sin remate. Desde la escalera Alice siempre queda por delante de la trasera.
- **Cómo se sube y se baja:** `InferiorLayer/Stairs` (`BlockoutStairs`, `scenes/street_scenes/blockout/`, en (448, 214.5) con `width` 65.5) con `show_grey_art` apagado: solo deja su lógica y sus colisiones bajo los tiles. Su borde de arriba es la línea trasera que dio Arte, de (327, 275) a (455, 211), y el de abajo coincide con los pies de la barandilla delantera. Por abajo cierra el propio edificio B. En la escalera, caminar a la izquierda también la baja y a la derecha la sube, a la pendiente de la escalera; no hay animación automática (no es `global/stairs`). Arriba y abajo sale sin engancharse, también pegada a una barandilla.
- **Edificios, de izquierda a derecha:**
  - Edificio gris azulado de dos alas (`buildings_variants`): una sola ventana encendida (`LightsContainer/GreyBuildingWindowLight`). La colisión tapa también el porche transparente del centro.
  - Café (`buildings`).
  - Edificio alto A (`rosa_stairs_wall.aseprite`, `Rect2(0, 544, 160, 352)`, de x 64 a 224) y edificio alto B (`Rect2(160, 544, 96, 352)`, de x 224 a 320, pegado a la escalera), de Arte, con una ventana encendida dibujada cada uno. Sustituyen a la casa verde, cuyo tejado quedaba a la altura del mirador y parecía que se podía saltar a él. Toda la fachada colisiona, hasta la base. Desde 2026-12-25 son más bajos (el usuario los pidió así): A mide 226 px (arriba en y 50) y B 224 px (arriba en y 52; la pared empieza en y ≈ 109 y su tejado queda a la altura de la barandilla del fondo del mirador). Las filas 17-19 del atlas quedaron vacías y sus celdas se borraron de `Buildings`; por encima de A y B se ve el fondo de ciudad. La pared de B en x 320 sigue cerrando el mirador (Alice se para en x 328).
  - Escalera y mirador.
  - Torre (`buildings_variants`).
  - Tienda azul: la B, de ventanas, elegida por el usuario; es el dibujo de Arte en `rosa_stairs_wall.aseprite`, con fachada de 224 px y colisión de 160.
  - Callejón.
  - Edificio de piedra con ventanas en arco (`buildings`).
  - `buildings_variants.aseprite` se importa como textura (antes «noop»).
- **Bancas:** de adorno, como las demás del juego: sin aviso de Espacio, Alice no se sienta (el usuario lo quitó el 2026-12-25; ya no hay nodo `Benches` ni `SeatSpot`). Solo tienen la colisión de sus tiles.
- **Café:** `InteractableDetectors/CafeDoor`. El primer Espacio, Alice duda (un paso atrás y «Es aquí.»); el segundo, entra: por ahora recarga la escena para repetir la prueba. Delante del café quedan unos 70 px de acera para las mesitas del usuario y el paso. La puerta del café queda a unos 340 px del pie de la escalera (A y B ocupan los 256 px entre los dos): desde el último escalón su luz cálida ya tiñe la acera por la izquierda, y el café entra en pantalla unos 50 px después.
- **Luz (sin pulir):** `NightFilter` como en la plaza de noche, una farola fría en la acera baja, al pie de la escalera y mirando hacia ella (`StairsLamp`, poste en tiles volteados), una farola cálida y suave en el mirador, las tres farolas de dos brazos de la acera alta (`SidewalkLamp1`–`3`, `StreetLamp` en modo doble al pie de cada poste pintado, en x 540, 764 y 1003,5, y 281: la luz sale de las dos bombillas; `pool_radius` 40, `pool_energy` 0,16 y `cone_alpha` 0,1, mucho más flojas que la del mirador y sin que sus halos se toquen) y el café como lo más cálido (`LightsContainer/CafeWindowLight` y `CafeGlow`). `CafeGlow` (escala 4,2 × 1,6) se queda alrededor del café y se apaga hacia el edificio A; desde el pie de la escalera solo asoma su borde rosado por la izquierda, que es lo que lleva a Alice hacia el café. Desde las bancas el café no entra en la pantalla.
- Los dos pensamientos («La cafetería de Rosa.» y «Es aquí.») son provisionales y aún no están en los CSV.

---

## 21. El café de Rosa por dentro (`scenes/rosa_cafe_scene/scenes/rosa_cafe.tscn` + `.gd`)

Versión gris para caminar, ya con la estructura definitiva de los interiores, para que Arte cambie el arte sin rehacer nada. Es solo el lugar: no hay diálogos ni escena de Rosa todavía. Sale de los bocetos del usuario (`Documents/TakeUpSpace_tools/planes/cafe_rosa_plano_usuario.png` y `cafe_rosa_perspectiva_usuario.png`). El 2026-12-29 se rehízo más pequeña y compacta a petición del usuario (`cafe_rosa_medidas_usuario.png`): la escala la manda Alice, con mesas para dos. **Todavía no está conectada al juego**: se abre sola (F6).

**La sala** (suelo y paredes en tiles de 32 px; la sala va de la columna 0 a la 7 y de la fila 0 a la 8, es decir 256 × 288 px, con origen arriba a la izquierda):
- Filas 0–1 (y 0–64): la pared del fondo (`assets/cafe_wall.aseprite`, de Arte, con las mismas casillas y la colisión de la pared de la tienda de Leo), con un zócalo verde de 6 px, la misma medida que el friso azul del pasillo del apartamento. En ella, la **puerta** cerrada a la escalera de la casa de Rosa, de 28 × 36 px (copia exacta de `prologue_scene/assets/basic_door_texture.aseprite`, la del apartamento y la tienda de Leo), en x 96–128 (centro x 112), a la izquierda de la barra. No hace nada todavía.
- Filas 2–8 (y 64–288): el suelo (`assets/cafe_floor.aseprite`, de Arte, con las mismas casillas que la madera de Leo), 8 × 7 tiles.
- **Entrada:** abajo, en la columna 3 (x 96–128), algo a la izquierda del centro. Alice entra y sube por el pasillo.
- **Izquierda:** dos mesas para dos pegadas a la pared (tablero de 62 × 26 px; y 88–133 y 192–237), cada una con un banco arriba y otro abajo. El de abajo queda separado 7 px de la mesa, con suelo y patas a la vista.
- **Derecha:** la barra en vertical (x 161–191, 30 px de ancho; y 64–207, con su frente a la vista abajo). Tres taburetes en su lado izquierdo, separados 40 px. Detrás, el sitio de Rosa (44 px entre la barra y el mueble; Rosa en (213, 143)). Entre el extremo de la barra y el mueble, una portezuela baja (`bar_gate`) cierra el paso: Alice no puede pasar detrás de la barra.
- **Pared derecha:** un mueble bajo (x 236–256, 20 px de fondo) que termina a la altura de la barra (y 207), dibujado como ella: tablero visto desde arriba y frente en su extremo de abajo. Encima, pocas cosas y ordenadas (ver «Decoración»).
- **Esquina de abajo a la derecha:** una mesita redonda con dos sillas sobre una alfombra, y una planta en el rincón. Alice puede rodearla.
- **Pared del fondo, lado de Rosa:** una encimera (`back_counter`) con la cafetera (`coffee_machine`) y una taza, y encima una balda (`wall_shelf`) con tazas y platos. Está dibujada como la encimera de la cocina del apartamento (`waiting_room_asset_sheet`).
- **Perspectiva de los muebles:** todos enseñan la cara de arriba y la de delante. Los que tocan la pared del fondo suben por ella lo que miden de alto (16 px la barra, la encimera y el mueble de la derecha), como en la cocina del apartamento.
- **Huecos:** de la mesa a los taburetes, unos 83 px de pasillo; entre los dos grupos de mesa y bancos, 40 px; debajo de la última mesa, 40 px hasta la pared de abajo.

**Nodos** (los mismos de `leo_store.tscn` y `apartment.tscn`):

| Nodo | Tipo | Qué es |
|---|---|---|
| `RosaCafe` (raíz) | `Node2D` con `y_sort_enabled` | Script `rosa_cafe.gd`: solo pone a Alice en el `SpawnPoint` pedido (por defecto `FromStreet`). |
| `InferiorLayer` | `TileMapLayer` | Suelo y pared del fondo. TileSet copiado de la tienda de Leo dentro de la escena (cambiarlo aquí no afecta a Leo), con las texturas propias del café en las fuentes 0 (suelo) y 2 (pared). |
| `MiddleLayer` | `TileMapLayer` con y-sort | Contenedor, como en los otros interiores. |
| `MiddleLayer/AssetsLayerInferior` | `TileMapLayer` con y-sort | Puerta, mesas, barra, mueble bajo de la derecha (filas 8–25, columnas 28–31), cafetera (columnas 24–26, filas 5–7) y mesita redonda (`round_table`, columnas 23–27, filas 29–32). |
| `MiddleLayer/AssetsLayerSuperior` | `TileMapLayer` con y-sort | Bancos, taburetes, portezuela, encimera y estante de la pared del fondo (en otra capa para que no se pisen celdas con la barra y las mesas). Bancos de arriba (`bench_top`) en las filas 8–11 y 21–24, bancos de abajo (`bench_bottom`) en las 16–18 y 29–31, columnas 0–7; sillas de la mesita (`chair_left` en las columnas 21–23 y `chair_right` en las 28–30, filas 29–32); encimera (`back_counter`) en las columnas 20–31, filas 6–9; estante en las columnas 24–29, filas 2–5. |
| `MiddleLayer/DecorFloor` | `TileMapLayer` con y-sort | Decoración del suelo (alfombra y felpudo), orden 2: por encima del suelo y por debajo de todo lo demás. Sin colisión. |
| `MiddleLayer/DecorTop` | `TileMapLayer` con y-sort | Decoración de la pared y de encima de los muebles, y las plantas grandes (ver «Decoración»). |
| `MiddleLayer/NPCS/Rosa` | `StaticBody2D` + `AnimatedSprite2D` + `CollisionShape2D` + `CharacterShadow` | Figura gris del tamaño de Rosa en su sitio, mirando a la izquierda, como Leo en su tienda. Sin diálogo. |
| `MiddleLayer/Player` | instancia de `player.tscn` | Límites de cámara en `Player/Camera2D`: −86, −4, 341, 330 (ver «Cámara»). |
| `SuperiorLayer/WallBorders` | `TileMapLayer` con TileMapDual | Bordes negros, como en Leo, 5 tiles alrededor de la sala. |
| `SuperiorLayer/WallBorders/ColisonesDual` | `TileMapLayer` oculto | Colisiones de las paredes de los lados y de abajo, con el hueco de la entrada. |
| `LightsContainer` | `Node2D` | `WarmFilter` (`CanvasModulate` 0,86/0,8/0,72) y cuatro `PointLight2D` cálidas y suaves: `RoomLight` y `BarLight` (la sala y la barra) y `WallLampLeft` (48, 20; escala 0,55, energía 0,3) y `WallLampRight` (176, 20; escala 0,5, energía 0,18, más suave porque esa mitad ya tiene `BarLight`), en las bombillas de los dos focos de pared. |
| `InteractableDetectors/ExitToStreet` | instancia de `interactable_area.tscn` con `scene_transition_area.gd` | La salida ([Espacio] Salir) en (112, 304), **sin `target_scene_path`**: por ahora solo avisa en el registro. |
| `ThoughtTriggers` | `Node2D` | Vacío. |
| `SceneAudio` | `Node` (`scene_audio.gd`) | Vacío: sin música ni ambiente propios (los grillos de la calle se apagan al entrar). |
| `SpawnPoints/FromStreet` | `Marker2D` (`SpawnPoint`, mirando arriba) | Llegada desde la calle, en la entrada (112, 274). |
| `Seats/*` | `Marker2D` | Dónde va Alice al sentarse (ver abajo). Metadatos `facing` y `seat_height_px`. |
| `CutscenePoints/StairsDoor`, `RosaSpot`, `StoolTalkCamera` | `Marker2D` | La puerta del fondo, el sitio de Rosa y el punto de cámara para la charla en la barra. |

**Muebles** (`assets/cafe_furniture.aseprite`, capas con nombre por mueble y por detalle, cada mueble separado y con su medida final; tileset `tilesets/cafe_furniture.tres` con **rejilla de 8 px**, para poder colocar los muebles con precisión). Cada tile lleva su colisión (la huella del mueble en el suelo) y su `y_sort_origin` en la base del mueble (el borde de abajo menos 2 px). Excepciones: el mueble bajo de la derecha lleva −64, como lo que está contra las paredes de los lados en Leo, y la puerta se ordena en y 18 (con −64 quedaba debajo del suelo, porque comparte el orden por y con `InferiorLayer`). La colisión de cada mesa llega hasta su banco de arriba y casi hasta el de abajo, para que Alice no se meta entre banco y mesa.

| Mueble | Región en la hoja (px) | Medida del dibujo | Colisión (px dentro de la región) |
|---|---|---|---|
| `table` | (0,0), 64×48 | tablero 62×26 + canto fino de 3 + patas, con el hueco de debajo a la vista | x 1–63, y 6–45 |
| `bench_top` | (112,48), 64×32 | 48×28: espaldar de 16 + asiento | x 8–56, y 24–31 (solo la fila de abajo) |
| `bench_bottom` | (112,144), 64×24 | 48×23: el mismo banco girado, visto por detrás (espaldar de 16 + bajo y patas) | x 8–56, y 5–23 (cubre también el hueco con la mesa) |
| `stool` | (128,0), 16×16 | asiento ovalado de 12 de ancho + pata + base redonda | x 3–13, y 11–16 |
| `door` | (144,0), 32×48 | 28×36 | ninguna (la da la pared) |
| `bar` | (0,48), 32×144 | 30 de ancho: tablero de 128 + frente de 18 | x 1–31, y 0–143 |
| `bar_gate` | (32,48), 48×16 | 44×12 | x 0–48, y 8–15 |
| `side_counter` | (80,48), 32×144 | 20×144: tablero de 127 + frente de 17 (a la derecha de la región) | x 12–32, y 0–144 |
| `wall_shelf` | (112,96), 48×32 | 44 de ancho: una balda con su cara de arriba, tazas y platos | ninguna (va en la pared) |
| `back_counter` | (0,192), 96×32 | encimera de 45 de ancho (tablero de 14 + frente de 16) y los remates de la barra y del mueble de la derecha sobre la pared | ninguna (Alice no llega) |
| `coffee_machine` | (112,168), 24×24 | 21×19: cara de arriba + frente | ninguna |

Orden por y (la y final en el mundo): los bancos de arriba (`bench_top`, con espaldar) en y 93 y 197. Los de abajo (`bench_bottom`, espaldar visto por detrás, las tres filas, separados una fila de la mesa) en y 152 y 256, 1 px por debajo de su base (y 151 y 255), para que el espaldar tape las caderas de quien se sienta (marcadores en y 150 y 254); su colisión sube hasta la mesa (y 133 y 237), así que Alice no se mete entre los dos, y de pie justo debajo se para en y 154 y 258: queda por delante (comprobado). El estante (`wall_shelf`) y la encimera del fondo (`back_counter`) en y 18, como la puerta, salvo el remate de la barra (columnas de atlas 0–3, filas 24–25), en y 205 como la barra; la cafetera (`coffee_machine`) en y 19, encima de la encimera. El mueble de la derecha acaba donde acaba la barra (y 208): la esquina de abajo a la derecha (x 236–256, y 208–288) queda libre para Alice, y por ahí no se cuela detrás de la barra (la paran el mueble y la portezuela en y 210–211; comprobado). Copia de la versión anterior, por si hay que volver al mueble entero: `Documents/playtest/cafe_arte_respaldo_v2/`.

Si Arte cambia un mueble de tamaño, hay que rehacer su colisión y su `y_sort_origin` en el tileset.

**Decoración** (`assets/cafe_decor.aseprite`, fuente 1 del mismo tileset `cafe_furniture.tres`; cada objeto es un grupo de casillas que se puede mover en el editor). El orden es la y final en el mundo en el sitio donde está ahora: si se mueve un objeto a otra fila, su orden se mueve con él. Las dos servilleteras comparten tiles (las dos mesas están a la misma distancia de su servilletero), y los dos focos de pared también (los dos en la fila 2, a la misma altura).
- Pared, orden 18, sin colisión: los dos cuadros, el reloj, la pizarra y los dos focos (una bombilla sin pantalla sobre una placa de latón). Los focos están en las casillas (5,1) y (21,1), a la misma altura (el izquierdo, centrado en la pared entre la esquina y la puerta, sobre los dos cuadros; los dos a 64 px del centro de la puerta), con el dibujo entre y 11 y 24, y comparten tiles. **Regla:** los focos de pared van siempre enteros por encima del marco de la puerta (que empieza en y 28).
- Encima de los muebles, sin colisión: servilletero y taza con plato en la mesa de arriba (133), servilletero en la de abajo (237), jarrón en la mesita (262), bandeja de vasos y platillos en el mueble de la derecha (200), planta pequeña en la encimera (20).
- Mesita redonda (`AssetsLayerInferior`, 260) y sus dos sillas (`AssetsLayerSuperior`, 259): una sola huella de colisión para las tres, x 170–242, y 250–262. Alice pasa por encima (entre la mesita y la portezuela) y por debajo (entre la mesita y la pared de abajo), y sale de la esquina de abajo a la derecha por debajo de la mesita; por el lado derecho no cabe (comprobado).
- Plantas grandes (`DecorTop`, columnas 0–2 y 29–31, filas 32–35), orden 284; colisión solo del tiesto (x 5–18, y 20–29 de la región).
- Alfombra (columnas 20–30, filas 28–33) y felpudo en `DecorFloor` (orden 2).
- **La barra está vacía a propósito**: es el sitio de la taza, el azucarero, la ficha y la servilleta de la escena de Rosa. Por lo mismo, la decoración no lleva fotos, azul vivo ni textos.
- Origen (copias con el color apagado, los originales no se tocaron; según el usuario, los hizo él a mano): de `waiting_room_asset_sheet`, los dos cuadros; de `wall_clock_animated`, el reloj; de `bathroom_asset_sheet`, la alfombra (12 px más ancha que la original); de `hallway_sprite_sheet`, el felpudo; de `room_asset_sheet`, la planta pequeña; de `store_sprites` (tienda de Leo), la planta grande; de `street_addons_extra`, la pizarra de la taza, sin patas y con su color. Nuevo: la mesita, las sillas, los focos de pared, el servilletero, la taza con plato, el jarrón, la bandeja de copas y los platos.

**Asientos** (`Seats`, sin pose todavía; cada marcador está en el centro del asiento, a la altura del suelo, y `seat_height_px` dice a cuántos px del suelo queda el asiento). Alice solo tiene la pose sentada de frente.
- Taburetes (`StoolTop`, `StoolMiddle`, `StoolBottom`: x 152, y 103 / 143 / 183): Alice de lado, **mirando a la derecha** (hacia la barra y Rosa). Asiento de 12×5 px, a unos 10 px del suelo, separados 40 px. **Falta en Arte:** la pose sentada de lado, mirando a la derecha (con `flip_h` sirve también para la izquierda).
- Bancos (`BenchTable1Top` y `Bottom`, `BenchTable2Top` y `Bottom`: x 32, y 95 / 150 / 199 / 254): asiento de 48×7 px (caben dos), a unos 8 px del suelo. Los de arriba de cada mesa miran abajo (de frente: la pose actual sirve); los de abajo miran **arriba** (de espaldas: falta esa pose).
- Sillas de la mesita (`ChairLeft` en (180, 260), **mirando a la derecha**; `ChairRight` en (232, 260), **mirando a la izquierda**): asiento a unos 9 px del suelo (`seat_height_px` 9).

**Cámara.** La sala (256 px) es más estrecha que la pantalla (427 px): la cámara queda centrada en x 128 y quieta a los lados, con negro a los dos lados, como en los otros interiores. En vertical se mueve un poco (la sala con la pared mide 288 px y la pantalla 256). Para la charla en la barra, `CutscenePoints/StoolTalkCamera` (182, 124) deja a Alice en el taburete del medio, la barra y a Rosa entre los dos retratos y por encima de la caja de diálogo: `player.pan_camera_to(punto, t)` y luego `reset_camera(t)`. No hace falta tocar los límites: `pan_camera_to` mueve el `offset`, y los límites no lo frenan (comprobado). Los bordes negros llegan hasta x 416, de sobra para ese punto.

**Para conectarla a la calle** (no hecho: `rosa_street.tscn` no se tocó):
- En `rosa_street`, que `CafeDoor` cambie de escena a `res://scenes/rosa_cafe_scene/scenes/rosa_cafe.tscn` (hoy recarga la calle): con `FadeTransition.transition_to_scene` y, si hace falta, `GameManager.spawn_point = "FromStreet"`.
- Aquí, darle a `ExitToStreet` `target_scene_path = res://scenes/street_scenes/scenes/rosa_street.tscn` y un `spawn_point` de esa calle.
- En `rosa_street`, añadir bajo `SpawnPoints` un punto delante de la puerta del café (p. ej. `FromCafe`) y que `rosa_street.gd` lo lea con `GameManager.take_spawn_point()`.

**Probado (2026-12-29, versión compacta, en silencio):**
- Alice entra y llega caminando a los tres taburetes, a los dos lados de cada mesa, a la puerta del fondo y a la salida (que muestra su aviso), sin atascarse.
- No puede pasar detrás de la barra: por debajo la paran la barra, la portezuela y el mueble de la derecha (y 210–211, también desde la esquina libre), y entre los taburetes y la barra no cabe (se para en x 152,5). Tampoco cabe entre una mesa y sus bancos, ni atraviesa las paredes.
- Con el punto de charla y la caja abierta con dos retratos (Alice y Clara, que hace de Rosa), se ven Alice, la barra y Rosa.
- Capturas en `Documents/playtest/shots/2026-12-29_cafe_gris_v2/`.
- Con la decoración (ronda 3): la entrada, la puerta del fondo, los tres taburetes y la portezuela siguen igual; Alice pasa entre las dos mesas, no se mete entre una mesa y su banco de abajo (se para en x 64,5), rodea la mesita sin atascarse y no atraviesa las plantas. Capturas 12 y 13.
