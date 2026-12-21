# Clara v5: líneas en español e inglés

*Guion, 2026-12-16. La escena está aprobada; el inglés, pendiente de revisión del usuario. Guion no ha tocado el juego ni los CSV. Orden de escena según `narrative/escena_clara_v5_lectura.md`; movimientos, silencios y señales, en `narrative/twee/escena_clara_v5.twee`.*

**Marcas**
- ✅ El texto no cambia: se conserva el id, o la clave, y su inglés.
- ✏️ Sustituye a una línea actual. **Lleva id nuevo**; el viejo se retira.
- 🆕 Línea nueva.

**Por qué no se reutiliza un id cuando cambia el texto:** el inglés va unido al id. Si se cambia el español y se deja el id, la línea nueva puede quedarse con la traducción vieja sin que nada avise.

**Ids nuevos:** de `865` a `8ca`, y de `902` a `90b` desde el 2026-12-17. Hoy no los usa ningún timeline y están dentro del rango reservado para la escena (`800`–`8ff`).

**Nombre:** hasta «Soy Clara.», quien habla es «Chica de la guitarra» / "Girl with the guitar", como ahora. Aquí pone Clara para abreviar.

**Resumen:** 6 ids se conservan, 46 se sustituyen, 56 líneas son nuevas y 44 ids actuales desaparecen sin sustituto.

## Limpieza del 2026-12-20: se borra la v3 y se renombran los timelines

- La escena es ahora `scenes/plaza_scene/scenes/plaza_night.tscn` / `.gd` (antes `plaza_night_v5`). La v3 de Clara ya no existe.
- Los timelines están en `dialogic/timeline/clara/` con el prefijo `clara_`: donde este documento dice `name`, `home`, `sits`... el archivo es `clara_name.dtl`, `clara_home.dtl`, `clara_sits.dtl`... Los #id no cambian.
- Se borraron de `dialogic_timeline_translations.csv` las 97 filas que solo usaba la v3 (91 ids, del `804` al `864`). Se quedan `818`, `840`, `84a` y `84b`, que usan los timelines nuevos. Las secciones de más abajo que hablan de la v3 («Cafetería de Rosa», «Qué se retira», «El texto sobre negro») son historia: lo que retiraban ya no está.
- Se borraron de `game_text.csv` 20 nubes que ya no usa nadie: las 17 del script de la v3 (entre ellas «¿Fui yo? ...No. Fue ella.» y las tres de `CLOSING_LINES`) y las tres de los bordes viejos («¿Y adónde vas a ir, Alice? Si no conoces nada de aquí.», «Ya no me dan las piernas para otra calle.», «Abajo ya no queda ningún tren. Y la voz viene de la plaza.»). Los tres bordes dicen ahora «¿Y si voy a ver quién canta? Solo a ver.».

## Cambios del 2026-12-19 (2): ronda 5

| Id | Timeline | Quién | ES | EN | Nota |
|---|---|---|---|---|---|
| `92a` ✅ en el juego | `name` | Clara | (señala la calle) ¿Ves la farola naranja de la esquina? Ve hasta ella y sigue derecho. No tiene pérdida. | (points down the street) See the orange streetlight on the corner? Walk to it and keep going straight. You can't miss it. | Retira `920`: la salida está en la acera, justo debajo de la farola |
| `84a` | `home` | Clara | ¿Todo eso hoy? | All that, today? | Mismo id; se quita «(silba bajito)» / "(whistles softly)" |

**Nube (`game_text.csv`, y la constante `NEAR_LINE` de `plaza_night.gd`, antes `plaza_night_v5.gd`):** «Hasta la farola naranja, Alice.» / "Over to the orange streetlight, Alice." Sustituye a «Pasando la farola, dijo Clara.».

**Reacción antes de `clara_caught` (aprobada; nubes de `FIRST_GAP_THOUGHTS`, `game_text.csv`):**

| Golpe | ES | EN | Nota |
|---|---|---|---|
| a | Esa voz... | That voice... | Se conserva |
| b | ...¿Esa era yo? | ...Was that me? | 🆕 Sustituye a «...Esa era yo.» |
| c | No, no, no... ¿Qué hiciste, Alice? | No, no, no... What did you do, Alice? | 🆕 |

## Cambios del 2026-12-19: ronda 4 (aprobado)

Opción A: Clara no falla ninguna nota. Deja el primer hueco a propósito (sin gesto desde la ronda 6); nadie canta y la voz de Alice lo llena sin querer. Y «¿Esperas a alguien?» sustituye a «¿Está ocupado?». Esta sección manda sobre las entradas de abajo marcadas con ⛔.

| Id | Timeline | Quién | ES | EN | Retira |
|---|---|---|---|---|---|
| `921` | `taken` | Clara | ¿Esperas a alguien? | Waiting for someone? | `86e` |
| `922` | `sits` | Clara | (acomoda la guitarra sobre las piernas) En realidad, me dio gusto. Siempre dejo esa parte para que la cante la gente, y nunca canta nadie. | (settles the guitar on her lap) Actually, I was glad. I always leave that part for the crowd to sing, and no one ever does. | `875` |
| `923` | `sits` | Clara | Ya empezaba a pensar que mi público era de piedra. | I was starting to think my audience was made of stone. | (nueva) |
| `924` | `sits` | Alice | (la mira un momento) No quería cantarla... | (looks at her for a moment) I didn't mean to sing it... | `876` |
| `925` | `sits` | Clara | Pues para no querer, te salió muy bien. | Well, for not meaning to, it came out great. | `877` |
| `926` | `sits` | Alice | Bueno... no tanto. | Well... not that great. | `878` |
| `927` | `sits` | Clara | (se ríe) Lo que tú digas. | (laughs) If you say so. | `879` |
| `928` | `photo` | Clara | Oye. Esta vez sí fue queriendo, ¿verdad? | Hey. This time you meant it, right? | `8a4` |
| `929` | `photo` | Alice | Bueno... un poco. | Well... a little. | `8a5` |

`86f`–`871` («No...» / «¿Entonces... puedo sentarme?» / «Supongo...») y `87a` («(sonríe apenas)») se conservan.

**Rótulos del primer hueco** (`game_text.csv`, clave = el español; barra de subtítulos de la canción, gris neutro, ~1 s cada uno; sin murmullo del público):

| Orden | ES | EN |
|---|---|---|
| 1 | (Clara deja la frase al público) | (Clara leaves the line to the crowd) |
| 2 | (Nadie canta) | (No one sings) |
| 3 | (Alice canta sin darse cuenta) | (Alice sings without realizing) |

**Nube que se quita:** «¿Fui yo? ...No. Fue ella.» (estaba en `FIRST_BREAK_THOUGHTS`; quitada, y su fila borrada el 2026-12-20).

## Cambios del 2026-12-18 (2): la huida a la banca y la farola

Orientación de la plaza de noche aprobada por el usuario: vale cualquier banca libre de la zona alejada, y la salida a El Refugio la marca una farola cálida de calle, no el café. Manda sobre las entradas de abajo marcadas con ⛔.

**Caja**

| Id | Timeline | Quién | ES | EN | Nota |
|---|---|---|---|---|---|
| `920` (propuesto) | `name`, después de `8c7` | Clara | (señala la calle) Es por ahí, pasando la farola. No tiene pérdida. | (points down the street) It's that way, past the streetlight. You can't miss it. | Nueva. Código empieza en `910`, por eso se propone `920`; si Código 2 prefiere el siguiente del `id_counter`, vale, pero que no choque con el bloque de Código. |

**Nubes (`game_text.csv`, clave = el español)**

| Momento | ES | EN | Nota |
|---|---|---|---|
| Huida, al recuperar el control (1) | Me tiemblan las piernas... | My legs are shaking... | 🆕 Sustituye a «Lejos. Donde no me vea nadie.» |
| Huida, al recuperar el control (2) | Necesito sentarme. Lejos de aquí. | I need to sit down. Away from here. | 🆕 |
| Huida, banca cerca de Clara o de la gente que la miró | Aquí no... Aquí me ven. | Not here... They can see me here. | 🆕 |
| Huida, si tarda en encontrar banca | Busca dónde sentarte, Alice. Lejos de todos. | Find somewhere to sit, Alice. Away from everyone. | 🆕 |
| Cierre con control, si da vueltas un rato | Pasando la farola, dijo Clara. | Past the streetlight, Clara said. | 🆕 Sustituye a «Clara dijo que estaba cerca...» |

Se conservan: «No. Por ahí no.», «¿Y a dónde voy, si no sé volver?», «Aquí no me ve nadie.» (ahora en cualquier banca de la zona alejada) y «El metro ya cerró, Alice.».

**Sin nube nueva al recuperar el control en el cierre:** «Clara.» sigue siendo la única palabra que Alice piensa sin que nadie la empuje. La farola la nombra Clara, y Alice la repite solo si el jugador da vueltas.

**Nubes que deja de usar la escena:** «Lejos. Donde no me vea nadie.» y «Clara dijo que estaba cerca...».

## Cambios del 2026-12-18: el arranque sin flechas (aprobado)

Del hueco a la huida. Ids nuevos `90c`–`90f`, reservados ante Código y Código 2. Manda sobre las entradas de abajo marcadas con ⛔.

**Caja**

| Id | Timeline | Quién | ES | EN | Nota |
|---|---|---|---|---|---|
| `866` | `caught` | Clara | ¿Te sabes esa parte? | (sin cambios) | Se conserva. El tono suave lo da la escena, no el texto. |
| `90c` | `caught`, rama `truth` | Alice | Yo... sí. Un poco. | I... yes. A little. | Nueva |
| `90d` | `caught`, rama `truth` | Clara | (sonríe) ¡Lo sabía! | (smiles) I knew it! | Nueva |
| `90e` | `caught`, rama `deny` | Alice | No, yo no... | No, I don't... | Nueva |
| `90f` | `caught`, rama `deny` | Clara | (levanta una ceja, divertida) | (raises an eyebrow, amused) | Nueva |
| `869` | `caught`, rama silencio | Alice | Yo... es que... | (sin cambios) | Se conserva, ahora solo en el silencio |
| `86a`, `86b`, `86c` | `caught`, en las tres | | | (sin cambios) | Se conservan |

**Ids que se retiran:** `867` («¿Eh?»: ahora reacciona la plaza, no ella) y `868` (la narración de la gente que se gira: ahora solo se ve).

**Nube nueva:** «...Esa era yo.» / "...That was me." Sustituye a «...Esa soy yo.» después de «Esa voz...». «...Esa soy yo.» se conserva para la foto.

**Puzzle `clara_caught`** (archivos `scenes/plaza_scene/puzzles/clara_caught.tres` y `clara_caught_en.tres`; las claves de respuesta coinciden):

|  | ES | EN |
|---|---|---|
| Pregunta | ¿Qué le digo, Alice? | What do I say, Alice? |
| `truth` | `"Yo...", "sí.", "Un poco."` | `"I...", "yes.", "A little."` |
| `deny` | `"No,", "yo", "no..."` | `"No,", "I don't..."` |
| Sobrantes | `"perdón", "todos", "miran"` | `"sorry", "everyone", "staring"` |

20 s, penalización 2. En inglés, `deny` va en dos piezas para que «I» no se confunda con «I...» de `truth`.

## Cambios del 2026-12-17 (notas del usuario, aprobadas)

Esta sección manda sobre las entradas de abajo marcadas con ⛔. Ids nuevos: de `902` a `90b` (el `901` es la línea del gimnasio en la tienda de Leo).

**Líneas de caja (timeline, id)**

| Id | Timeline | Quién | ES | EN | Sustituye a |
|---|---|---|---|---|---|
| `902` | `refugio` | Clara | Hay una cafetería aquí cerca, El Refugio. Hoy cierra tarde. | There's a café near here, El Refugio. It's open late tonight. | `8b7` |
| `903` | `refugio` | Alice | Yo... solo quiero volver a casa. | I... just want to go home. | (nueva) |
| `904` | `refugio` | Clara | Por eso. La dueña, Rosa, lleva toda la vida en este barrio. Si alguien sabe cómo sacarte de aquí, es ella. | That's why. The owner, Rosa, has lived in this neighborhood her whole life. If anyone knows how to get you out of here, it's her. | `8b8` |
| `905` | `refugio` | Clara | Y no suele quejarse si te quedas demasiado tiempo. | And she doesn't usually mind if you stay too long. | (nueva) |
| `906` | nuevo (la moneda) | Clara | Mira. La primera moneda de la noche. | Look. First coin of the night. | `8a3` (los vecinos) |
| `907` | nuevo (la moneda), rama «Seguir cantando» | Clara | Y esa es tuya. Yo no estaba cantando. | And that one's yours. I wasn't the one singing. | (nueva) |
| `908` | nuevo (la moneda), rama «No me sale la voz...» | Clara | La mitad es tuya. | Half of it's yours. | (nueva) |
| `909` | `home`, rama `truth` | Clara | Y yo aquí, quejándome de que hoy solo me echaron una moneda. | And here I am, complaining that I only got one coin today. | `84c` |
| `90a` | `to_cafe`, con `leo_number` | Alice | (mira la foto una vez más y la guarda con cuidado en el bolsillo de dentro, junto al dibujo de Lía y el número de Leo.) | (looks at the photo one more time and carefully tucks it into her inside pocket, next to Lía's drawing and Leo's number.) | `8c9` |
| `90b` | `to_cafe`, sin `leo_number` | Alice | (mira la foto una vez más y la guarda con cuidado en el bolsillo de dentro, junto al dibujo de Lía.) | (looks at the photo one more time and carefully tucks it into her inside pocket, next to Lía's drawing.) | `8ca` |

`8b9` («¿De verdad?») y `8ba` (las migas) se conservan, detrás de `905`.

**Nubes nuevas (`game_text.csv`, clave = el español)**

| Momento | ES | EN |
|---|---|---|
| Llegada, nada más salir del andén (automática) | ¿Música? ¿A estas horas? | Music? At this hour? |
| Llegada, ThoughtTrigger a medio camino | Yo conozco esa melodía... | I know that melody... |
| Llegada, bordes si se aleja de la música | ¿Y si voy a ver quién canta? Solo a ver. | What if I go see who's singing? Just to see. |
| Primer hueco, antes de «...Esa soy yo.» | Esa voz... | That voice... |
| ⛔ Huida, al recuperar el control | Lejos. Donde no me vea nadie. | Away. Somewhere no one can see me. |
| ⛔ Huida, mientras camina (quitada en la ronda 6) | Me oyeron. | They heard me. |
| Huida, si vuelve hacia Clara | No. Por ahí no. | No. Not that way. |
| Huida, bordes | ¿Y a dónde voy, si no sé volver? | And where would I even go, if I don't know the way back? |
| Huida, al llegar a la banca | Aquí no me ve nadie. | No one can see me here. |
| Banca, ya sentada, antes de suspirar | Nadie tenía que saber que me la sé. | No one was supposed to know I know it. |
| Banca, después de suspirar | Qué vergüenza, Alice... | So embarrassing, Alice... |
| Banca, después del silencio largo | Y encima, ni siquiera sé cómo volver a casa. | And on top of that, I don't even know how to get home. |
| La moneda, después de Clara | ...Y no pasó nada malo. | ...And nothing bad happened. |
| Antes del minijuego, Clara cierra el estuche (1) | Se va. | She's leaving. |
| Antes del minijuego (2) | ...Y yo, ¿qué hago ahora, Alice? | ...And what do I do now, Alice? |
| Cierre, tras girarse hacia donde se fue Clara | Clara. | Clara. |
| Cierre con control, si va hacia el metro | El metro ya cerró, Alice. | The metro's already closed, Alice. |
| ⛔ Cierre con control, si da vueltas un rato | Clara dijo que estaba cerca... | Clara said it was close... |

«No tengo a dónde ir.» se conserva (sigue a «Y encima...»). «Clara.», con punto, es una clave distinta de «Clara», que ya existe.

**Nubes que deja de usar la escena:** «Qué vergüenza...», «¿Cómo voy a volver a casa ahora?», «¿Desde cuándo están ahí?», «...Y yo sigo aquí.».

**Ids que se retiran:** `8a3`, `8b7`, `8b8`, `84c`, `8c9`, `8ca`.

## 1. La canción

- ✅ `801` se conserva · **Narración**
  - ES: (La voz viene del otro lado de la plaza. Una chica con una guitarra gastada. Tres o cuatro personas la escuchan de pie.)
  - EN: (The voice is coming from across the plaza. A girl with a beat-up guitar. Three or four people stand there, listening.)
- ✅ ya está · **💭 Nube**
  - ES: Esa canción...
  - EN: That song...
- ✅ ya está · **💭 Nube**
  - ES: No. No puede ser.
  - EN: No. It can't be.
- 🆕 clave nueva · **💭 Nube**
  - ES: Es la que escucho siempre.
  - EN: It's the one I always listen to.
- 🆕 clave nueva · **💭 Nube**
  - ES: Nadie la conoce, Alice. Nadie.
  - EN: Nobody knows it, Alice. Nobody.
- ✏️ `865` (retira `863`) · **Alice**
  - ES: (se queda detrás de todos, siguiendo la melodía con los labios. Sin darse cuenta, empieza a tararear.)
  - EN: (she stays at the back, following the melody with her lips. Without realizing it, she starts to hum.)
- ⛔ ✅ ya está · **💭 Nube** (se quita, ronda 4)
  - ES: ¿Fui yo? ...No. Fue ella.
  - EN: Was that me? ...No. It was her.
- 🆕 clave nueva · **💭 Nube**
  - ES: ...Esa soy yo.
  - EN: ...That's me.
  - *Sale dos veces, aquí y al ver la foto. Misma clave y mismo inglés: el eco depende de que sea idéntico.*
- 🆕 `866` · **Clara**
  - ES: ¿Te sabes esa parte?
  - EN: You know that part?
- 🆕 `867` · **Alice** ⛔ retirada el 2026-12-18
  - ES: ¿Eh?
  - EN: Huh?
- ✏️ `868` (retira `805`) · **Narración** ⛔ retirada el 2026-12-18
  - ES: (La chica sonríe. Un par de personas del público se giran hacia Alice.)
  - EN: (The girl smiles. A couple of people in the crowd turn to look at Alice.)
- 🆕 `869` · **Alice**
  - ES: Yo... es que...
  - EN: I... it's just...
- 🆕 `86a` · **Alice**
  - ES: (mira a las personas que la observan. Baja la cabeza.) Lo siento.
  - EN: (looks at the people watching her. Lowers her head.) I'm sorry.
- 🆕 `86b` · **Clara**
  - ES: ¿Eh? ¡No, no! Si...
  - EN: Huh? No, no! That was...
- 🆕 `86c` · **Narración**
  - ES: (Pero Alice ya se está alejando.)
  - EN: (But Alice is already walking away.)
- ✅ ya está · **💭 Nube**
  - ES: Todos me miran.
  - EN: Everyone's looking at me.
- ✅ ya está · **💭 Nube**
  - ES: ...Mejor me voy.
  - EN: ...I should go.

## 2. La banca

- ✏️ `86d` (retira `80a`) · **Alice**
  - ES: (suspira. Se acomoda los auriculares alrededor del cuello. No suena nada.)
  - EN: (sighs. Settles her headphones around her neck. They aren't playing anything.)
- 🆕 clave nueva · **💭 Nube**
  - ES: Qué vergüenza... ⛔ retirada el 2026-12-17
  - EN: So embarrassing...
- 🆕 clave nueva · **💭 Nube**
  - ES: ¿Cómo voy a volver a casa ahora? ⛔ retirada el 2026-12-17
  - EN: How am I going to get home now?
- 🆕 clave nueva · **💭 Nube**
  - ES: No tengo a dónde ir.
  - EN: I have nowhere to go.
- ⛔ ✏️ `86e` (retira `80d`) · **Clara**
  - ES: ¿Está ocupado?
  - EN: Is this taken?
- 🆕 `86f` · **Alice**
  - ES: No...
  - EN: No...
- 🆕 `870` · **Clara**
  - ES: ¿Entonces... puedo sentarme?
  - EN: So... can I sit?
- 🆕 `871` · **Alice**
  - ES: Supongo...
  - EN: I guess...
- ✏️ `872` (retira `80f`) · **Clara**
  - ES: Oye... ¿lo de antes?
  - EN: Hey... about earlier?
- ✏️ `873` (retira `810`) · **Alice**
  - ES: (se tensa) Lo siento. No quería...
  - EN: (tenses up) I'm sorry. I didn't mean to...
- 🆕 `874` · **Clara**
  - ES: ¡No, tranquila!
  - EN: No, it's fine!
- ⛔ ✏️ `875` (retira `811`) · **Clara**
  - ES: (acomoda la guitarra sobre las piernas) En realidad, me dio risa. Llevaba un buen rato tocando esa canción y no me di cuenta de que estaba desafinando hasta que te oí.
  - EN: (settles the guitar on her lap) Actually, it made me laugh. I'd been playing that song for a good while, and I didn't realize I was off-key until I heard you.
- ⛔ 🆕 `876` · **Alice**
  - ES: (la mira un momento) No estabas desafinando...
  - EN: (looks at her for a moment) You weren't off-key...
- ⛔ 🆕 `877` · **Clara**
  - ES: ¿Ah, no?
  - EN: I wasn't?
- ⛔ 🆕 `878` · **Alice**
  - ES: Bueno... no mucho.
  - EN: Well... not much.
  - *Se repite en la foto: mismo inglés las dos veces.*
- ⛔ 🆕 `879` · **Clara**
  - ES: (se ríe) Fiuuu. Qué alivio. Mi reputación sigue intacta.
  - EN: (laughs) Phew. What a relief. My reputation's still intact.
- 🆕 `87a` · **Alice**
  - ES: (sonríe apenas)
  - EN: (barely smiles)
- ✏️ `87b` (retira `812`) · **Clara**
  - ES: ¿Te gusta esa canción?
  - EN: Do you like that song?

**Menú: «Es mi favorita.»**

- ✅ `818` se conserva · **🎮 Opción**
  - ES: «Es mi favorita.»
  - EN: "It's my favorite."
- ✏️ `87c` (retira `819`) · **Alice**
  - ES: Es... mi favorita.
  - EN: It's... my favorite.

**Menú: «Sí.»**

- ✏️ `87d` (retira `813`) · **🎮 Opción**
  - ES: «Sí.»
  - EN: "Yes."
- ✏️ `87e` (retira `814`) · **Alice**
  - ES: Sí.
  - EN: Yes.
- 🆕 `87f` · **Clara**
  - ES: ¿Mucho?
  - EN: A lot?
- 🆕 `880` · **Alice**
  - ES: ...Es mi favorita.
  - EN: ...It's my favorite.

**Menú: asentir**

- ✏️ `881` (retira `81c`) · **🎮 Opción**
  - ES: Asentir, sin decir nada
  - EN: Nod, without saying anything
- ✏️ `882` (retira `81d`) · **Alice**
  - ES: (asiente)
  - EN: (nods)
- 🆕 `883` · **Clara**
  - ES: ¿Mucho?
  - EN: A lot?
- 🆕 `884` · **Alice**
  - ES: (asiente otra vez, más rápido)
  - EN: (nods again, faster)
- 🆕 clave nueva · **💭 Nube**
  - ES: Es mi favorita.
  - EN: It's my favorite.

**Sigue, común a las tres**

- 🆕 `885` · **Clara**
  - ES: ¿Dónde la encontraste?
  - EN: Where did you find it?
- 🆕 `886` · **Alice**
  - ES: No me acuerdo.
  - EN: I don't remember.
- 🆕 `887` · **Alice**
  - ES: La puse una noche. Y... la volví a poner.
  - EN: I put it on one night. And... I put it on again.
- 🆕 `888` · **Clara**
  - ES: Entonces espero haber estado a la altura.
  - EN: Then I hope I did it justice.
- 🆕 `889` · **Clara**
  - ES: La aprendí hace bastante tiempo. Así que nunca recuerdo cómo tocarla bien.
  - EN: I learned it a long time ago. So I never remember how to play it right.
- 🆕 `88a` · **Alice**
  - ES: A mí me gusta como la tocas.
  - EN: I like how you play it.
- 🆕 `88b` · **Clara**
  - ES: (levanta una ceja, sorprendida) ¿Sí?
  - EN: (raises an eyebrow, surprised) Yeah?
- 🆕 `88c` · **Alice**
  - ES: Quiero decir... la canción.
  - EN: I mean... the song.
- 🆕 `88d` · **Clara**
  - ES: Sí, sí. No te preocupes. Creo que te entendí.
  - EN: Sure, sure. Don't worry. I think I know what you meant.
  - *Clara le toma el pelo: entendió lo que Alice quiso tapar. "Sure, sure" lleva la broma; no cambiarlo por "Yes, yes".*

## 3. Un momento compartido

- 🆕 `88e` · **Alice**
  - ES: (lo nota, pero no dice nada)
  - EN: (notices, but doesn't say anything)
- ✏️ `88f` (retira `825`) · **Clara**
  - ES: Puedes cantar si quieres.
  - EN: You can sing, if you want.
- 🆕 `890` · **Alice**
  - ES: ¿Yo?
  - EN: Me?
- ✏️ `891` (retira `864`) · **Clara**
  - ES: Bueno, antes parecías saberte la canción.
  - EN: Well, you seemed to know the song earlier.
- 🆕 `892` · **Alice**
  - ES: No, yo no...
  - EN: No, I don't...
- 🆕 `893` · **Clara**
  - ES: Está bien.
  - EN: That's okay.
- ✏️ `894` (retira `832`) · **Narración**
  - ES: (Al principio apenas se escucha un tarareo.)
  - EN: (At first, it's barely a hum.)
- 🆕 `895` · **Narración**
  - ES: (La chica lo nota, pero no la mira. Solo la acompaña.)
  - EN: (The girl notices, but doesn't look at her. She just plays along.)
- ✏️ `896` (retira `833`) · **Alice**
  - ES: (cierra los ojos)
  - EN: (closes her eyes)

## 4. El segundo hueco

- 🆕 clave nueva · **💭 Nube**
  - ES: ...No suena la guitarra.
  - EN: ...The guitar stopped.
- ✏️ `897` (retira `835`) · **Narración**
  - ES: (Alice abre los ojos. La chica la está mirando. Tiene la mano quieta sobre las cuerdas.)
  - EN: (Alice opens her eyes. The girl is looking at her. Her hand rests on the strings, not moving.)
- 🆕 clave nueva · **💭 Nube**
  - ES: Me está esperando.
  - EN: She's waiting for me.

**Menú: «Seguir cantando»**

- ✏️ `898` (retira `839`) · **🎮 Opción**
  - ES: Seguir cantando
  - EN: Keep singing
- ✏️ `899` (retira `83a`) · **Alice**
  - ES: (toma aire. No cierra los ojos.)
  - EN: (takes a breath. Doesn't close her eyes.)

**Menú: «No me sale la voz...»**

- ✏️ `89a` (retira `83c`) · **🎮 Opción**
  - ES: No me sale la voz...
  - EN: My voice won't come out...
- ✏️ `89b` (retira `83d`) · **Alice**
  - ES: (abre la boca. No sale nada.)
  - EN: (opens her mouth. Nothing comes out.)
- 🆕 clave nueva · **💭 Nube**
  - ES: Puedo irme.
  - EN: I could leave.
- 🆕 clave nueva · **💭 Nube**
  - ES: ...No quiero.
  - EN: ...I don't want to.
- 🆕 `89c` · **Narración**
  - ES: (Alice la sigue con los labios, hasta el final. Esta vez no baja la cabeza.)
  - EN: (Alice follows along with her lips, all the way to the end. This time, she doesn't lower her head.)

**Después, en las dos**

- 🆕 `89d` · **Alice**
  - ES: Yo... lo siento. No sé por qué...
  - EN: I... I'm sorry. I don't know why...
- 🆕 `89e` · **Clara**
  - ES: Me gustó escucharte.
  - EN: I liked listening to you.
- 🆕 `89f` · **Alice**
  - ES: Pero apenas...
  - EN: But I barely...
- 🆕 `8a0` · **Clara**
  - ES: (sonríe) Ya lo sé.
  - EN: (smiles) I know.
- 🆕 `8a1` · **Clara**
  - ES: Aun así, me gustó.
  - EN: I still liked it.
- 🆕 `8a2` · **Narración**
  - ES: (Alice baja la mirada, pero esta vez no se marcha.)
  - EN: (Alice looks down, but this time she doesn't leave.)

**Vecinos (bloque quitable)**

- ✏️ `8a3` (retira `836`) · **Narración** ⛔ sustituida el 2026-12-17
  - ES: (Al otro lado de la plaza, un chico tiene un auricular en la mano. Más lejos, una corredora se detuvo con su perro.)
  - EN: (Across the plaza, a guy has one earbud in his hand. Farther off, a runner has stopped with her dog.)
- 🆕 clave nueva · **💭 Nube**
  - ES: ¿Desde cuándo están ahí? ⛔ retirada el 2026-12-17
  - EN: How long have they been there?
- 🆕 clave nueva · **💭 Nube**
  - ES: ...Y yo sigo aquí. ⛔ retirada el 2026-12-17
  - EN: ...And I'm still here.

## 5. La fotografía

- ⛔ 🆕 `8a4` · **Clara**
  - ES: Oye. Esta vez no desafiné, ¿verdad?
  - EN: Hey. I wasn't off-key this time, was I?
- ⛔ 🆕 `8a5` · **Alice**
  - ES: Bueno... no mucho.
  - EN: Well... not much.
- 🆕 `8a6` · **Narración**
  - ES: (La chica se ríe. Alice también, sin darse cuenta.)
  - EN: (The girl laughs. So does Alice, without realizing it.)
- ✅ `840` se conserva · **Narración**
  - ES: (Clic.)
  - EN: (Click.)
- ✏️ `8a7` (retira `841`) · **Alice**
  - ES: (parpadea) ¿Una foto?
  - EN: (blinks) A photo?
- ✏️ `8a8` (retira `842`) · **Clara**
  - ES: No todos los días encuentro a alguien que se sepa esta canción mejor que yo.
  - EN: It's not every day I meet someone who knows this song better than I do.
- 🆕 `8a9` · **Clara**
  - ES: (agita la foto y la mira) Mira, no salió nada mal.
  - EN: (shakes the photo and looks at it) Look, it didn't come out bad at all.
- ✏️ `8aa` (retira `843`) · **Narración**
  - ES: (No es una sonrisa forzada ni una pose. En la foto, Alice parece estar realmente tranquila.)
  - EN: (It isn't a forced smile, or a pose. In the photo, Alice looks truly at ease.)
- 🆕 clave nueva · **💭 Nube**
  - ES: ...Esa soy yo.
  - EN: ...That's me.
- ✏️ `8ab` (retira `845`) · **Alice**
  - ES: ¿Me... me la puedo quedar?
  - EN: Can I... can I keep it?
- ✏️ `8ac` (retira `844`) · **Clara**
  - ES: Claro. Guárdala. Así tendrás pruebas de que una noche saliste de casa y pasaron cosas interesantes.
  - EN: Of course. Keep it safe. That way you'll have proof that one night you left the house and interesting things happened.
- 🆕 `8ad` · **Alice**
  - ES: (se ríe suavemente)
  - EN: (laughs softly)

## 6. El Refugio

- ✏️ `8ae` (retira `846`) · **Clara**
  - ES: ¿Te queda lejos tu casa?
  - EN: Is home far from here?

**Minijuego: "truth"**

- ✏️ `8af` (retira `847`) · **Alice**
  - ES: No sé cómo volver.
  - EN: I don't know how to get home.
- ✏️ `8b0` (retira `848`) · **Alice**
  - ES: Me dormí en el metro. Perdí el teléfono. Y... el último tren.
  - EN: I fell asleep on the metro. Lost my phone. And... missed the last train.
- ✅ `84a` se conserva · **Clara**
  - ES: ¿Todo eso hoy?
  - EN: All that, today?
- ✅ `84b` se conserva · **Alice**
  - ES: (asiente)
  - EN: (nods)
- ✅ `84c` se conserva · **Clara** ⛔ sustituida el 2026-12-17
  - ES: Y yo aquí, quejándome de que hoy nadie me echó monedas.
  - EN: And here I am, complaining that nobody tossed me a coin today.
- ✏️ `8b1` (retira `84d`) · **Alice**
  - ES: (se le escapa una risa corta)
  - EN: (a short laugh slips out)

**Minijuego: "basic"**

- ✏️ `8b2` (retira `84e`) · **Alice**
  - ES: No sé. Me... me perdí.
  - EN: I don't know. I... I got lost.
- ✏️ `8b3` (retira `84f`) · **Clara**
  - ES: Le pasa a cualquiera.
  - EN: Could happen to anyone.

**Minijuego: silencio**

- ✏️ `8b4` (retira `850`) · **Alice**
  - ES: (no contesta. Mira la foto.)
  - EN: (doesn't answer. Looks at the photo.)
- 🆕 `8b5` · **Alice**
  - ES: ...No sé volver.
  - EN: ...I don't know the way back.
- ✏️ `8b6` (retira `851`) · **Clara**
  - ES: (asiente. No pregunta más.)
  - EN: (nods. Doesn't ask anything else.)

**Sigue, común a las tres**

- ✏️ `8b7` (retira `854`) · **Clara** ⛔ sustituida el 2026-12-17
  - ES: Hay una cafetería bastante agradable por aquí cerca. Hoy cierra tarde.
  - EN: There's a pretty nice café near here. It's open late tonight.
- 🆕 `8b8` · **Clara** ⛔ sustituida el 2026-12-17
  - ES: Se llama El Refugio. La dueña es Rosa. Hace un café muy bueno y no suele quejarse si te quedas demasiado tiempo.
  - EN: It's called El Refugio. Rosa owns it. She makes really good coffee, and she doesn't usually complain if you stay too long.
- 🆕 `8b9` · **Alice**
  - ES: ¿De verdad?
  - EN: Really?
- 🆕 `8ba` · **Clara**
  - ES: Bueno... conmigo ya se quejó alguna vez, pero creo que es porque siempre dejo migas por todas partes.
  - EN: Well... she's complained about me before, but I think it's because I always leave crumbs everywhere.
- ✏️ `8bb` (retira `855`) · **Narración**
  - ES: (La chica le pide la foto un momento y escribe una dirección por detrás.)
  - EN: (The girl asks for the photo for a moment and writes an address on the back.)
- 🆕 `8bc` · **Clara**
  - ES: Dile que vas de mi parte.
  - EN: Tell her I sent you.
- 🆕 `8bd` · **Narración**
  - ES: (Va a devolverle la foto. Se detiene. Escribe algo más.)
  - EN: (She goes to hand the photo back. Stops. Writes something else.)
- ✏️ `8be` (retira `856`) · **Clara**
  - ES: También te dejo mi número.
  - EN: I'm leaving you my number, too.
- 🆕 `8bf` · **Clara**
  - ES: Por si algún día tienes ganas de volver a escuchar música.
  - EN: In case you ever feel like listening to music again.
- 🆕 `8c0` · **Alice**
  - ES: (mira lo que escribió) Gracias.
  - EN: (looks at what she wrote) Thank you.

## 7. Antes de despedirse

- ✏️ `8c1` (retira `858`) · **Clara**
  - ES: (se cuelga la guitarra al hombro) Bueno, creo que ya es hora de irme. Fue agradable conocerte.
  - EN: (slings the guitar over her shoulder) Well, I think it's time I got going. It was nice meeting you.
- 🆕 clave nueva · **💭 Nube**
  - ES: De parte de... ¿quién?
  - EN: Tell her... who sent me?
  - *Tiene que enlazar con "Tell her I sent you."*
- 🆕 `8c2` · **Alice**
  - ES: ¡Espera!
  - EN: Wait!
- 🆕 `8c3` · **Clara**
  - ES: (se gira) ¿Sí?
  - EN: (turns around) Yeah?
- 🆕 `8c4` · **Alice**
  - ES: No sé cómo te llamas...
  - EN: I don't know your name...
- ✏️ `8c5` (retira `85c`) · **Clara**
  - ES: ¡Ah! Es verdad. Soy Clara.
  - EN: Oh! Right. I'm Clara.
- ✏️ `8c6` (retira `85d`) · **Alice**
  - ES: Alice.
  - EN: Alice.
- ✏️ `8c7` (retira `85e`) · **Clara**
  - ES: Mucho gusto, Alice.
  - EN: Nice to meet you, Alice.
- ✏️ `8c8` (retira `85f`) · **Narración**
  - ES: (Clara se marcha silbando la melodía de antes.)
  - EN: (Clara walks off, whistling the melody from before.)

**Cierre, sin nube**

- ✏️ `8c9` (retira `860`) · **Alice** ⛔ sustituida el 2026-12-17
  - ES: (guarda la foto con cuidado en el bolsillo de dentro, junto al dibujo de Lía y el número de Leo.)
  - EN: (carefully tucks the photo into her inside pocket, next to Lía's drawing and Leo's number.)
  - *Solo si tiene `leo_number`.*
- ✏️ `8ca` (retira `861`) · **Alice** ⛔ sustituida el 2026-12-17
  - ES: (guarda la foto con cuidado en el bolsillo de dentro, junto al dibujo de Lía.)
  - EN: (carefully tucks the photo into her inside pocket, next to Lía's drawing.)
  - *Si no tiene `leo_number`. Variante nueva: la v5 solo la describe en una nota.*

---

## Minijuego de ansiedad (`clara_why_here`)

Se mantienen las claves `truth` y `basic`, el tiempo, la penalización y las palabras sobrantes. Cambian las respuestas.

|  | ES | EN |
|---|---|---|
| Pregunta (no cambia) | ¿Se lo cuento todo, Alice? ¿O solo lo básico? | Do I tell her everything, Alice? Or just the basics? |
| `truth` | `"No", "sé cómo", "volver."` | `"I don't", "know how", "to get", "home."` |
| `basic` | `"No sé.", "Me", "perdí."` | `"I don't know.", "I", "got lost."` |
| Sobrantes (no cambian) | `"perdón", "Wilson", "sola"` | `"sorry", "Wilson", "alone"` |

Las dos respuestas empiezan parecido, así que las corté para que la primera pieza sea distinta: «No» y «No sé.». Si al jugar confunde, la alternativa es que `basic` sea solo «Me» + «perdí.» / "I" + "got lost.".

La confianza cambia: el silencio ya no resta (antes −1), porque Alice acaba admitiendo que está perdida. `truth` sigue en +1 y `basic` en +0.

## La canción: «Grito en voz baja» / "Quietly Loud"

La voz sigue en español, con subtítulos. Las 16 líneas que canta Alice **no cambian** y ya están traducidas en `game_text.csv`.

Solo hay dos claves nuevas, para la rama «No me sale la voz...», donde la línea «solo soy yo, aquí estoy.» se parte en dos:

| Quién | ES | EN |
|---|---|---|
| Clara | solo soy yo... | I'm just me... |
| Alice | ...aquí estoy. | ...here I am. |

El resto de lo que canta Clara en esa rama usa las claves que ya existen. Si estas líneas salen en la caja de diálogo y no como subtítulo, necesitan id: usar los siguientes a `8ca`.

La acotación «(con los ojos abiertos, muy bajito)» del twee es para la animación, no texto en pantalla.

## Subtítulos de la canción de la llegada (`opening.json`)

Pedidos por Código 2 el 2026-12-17 para la nota 7. Esta letra está partida de otra forma que la del minijuego. La clave es el español exacto. Las líneas que coinciden con claves ya traducidas siguen su inglés.

| # | ES | EN | Quién |
|---|---|---|---|
| 1 | A veces me acobardo. | Sometimes I lose my nerve. | Clara |
| 2 | A veces me tiemblan las manos. | Sometimes my hands start shaking. | Clara |
| 3 | Me quedo paralizada allí sentada, | I freeze, just sitting there, | Alice (hueco 1) |
| 4 | diciéndome: no pasa nada. | telling myself: it's okay. | Clara |
| 5 | Pensando si alguien me ha visto, | Wondering if anyone has seen me, | Alice (hueco 2) |
| 6 | si importo más allá de una hora. | if I matter for more than an hour. | Clara |
| 7 | un poquito, solo un poco, | just a little, just a bit, | Clara |
| 8 | nada más. No es que grite, | nothing more. It's not that I shout, | Clara |
| 9 | no es que gane, | not that I win, | Clara |
| 10 | no es que baile: | not that I dance: | Clara |
| 11 | No es que odie a la gente, | It's not that I hate people, | Clara |
| 12 | ¿sabes?, es que me aterra lo que dirán. | you know? I'm just terrified of what they'll say. | Alice (hueco 4) |

## El vagón del prólogo

Dos nubes nuevas en `game_text.csv`. Van en `metro_train_interior.gd`, en `_fall_asleep()`, después de ponerle los auriculares y antes de `sleepy_delay`.

| ES | EN |
|---|---|
| Otra vez esta. | This one again. |
| ...Siempre esta. | ...Always this one. |

"Always this one" prepara "It's the one I always listen to", al oír a Clara.

## «Cafetería de Rosa» → El Refugio

En inglés también es **El Refugio**, sin traducir: es un nombre propio y se entiende.

Dónde aparece hoy el nombre viejo, en texto que ve el jugador:

| Dónde | Línea | Qué pasa en la v5 |
|---|---|---|
| `dialogic/timeline/plaza_night/clara_goodbye.dtl:5` (v3, borrado) | `854` «...una cafetería. La de Rosa...» | Se sustituye |
| `dialogic/timeline/plaza_night/clara_goodbye.dtl:8` (v3, borrado) | `857` «Cafetería de Rosa — Calle de los Árboles» | Desaparece: ya no se lee lo que pone detrás de la foto |
| `translations/dialogic_timeline_translations.csv` | Filas `854` y `857` (ES y EN) | Se retiran con sus ids |

No hay más. En el código solo sale en comentarios y nombres internos (`plaza_night.gd`, `demo_end.gd`, `ToRosaCafe`), que siguen valiendo: la cafetería es de Rosa. «Se busca personal para cafetería» (`154`, tablón del metro) no la nombra.

## Qué se retira

**Ids que desaparecen sin sustituto (44):** `804`, `806`, `807`, `809`, `80b`, `80c`, `80e`, `815`, `816`, `817`, `81a`, `81b`, `81e`, `81f`, `820`, `821`, `822`, `824`, `826`, `827`, `828`, `829`, `82a`, `82b`, `82c`, `82d`, `82e`, `82f`, `830`, `831`, `834`, `837`, `838`, `83b`, `83e`, `83f`, `849`, `852`, `853`, `857`, `859`, `85a`, `85b`, `862`

**Nubes que deja de usar esta escena** (antes de borrar la fila del CSV, comprobar que nadie más la use):
- Es la mía. Nadie se sabe esa canción, Alice. Nadie.
- ¿Lo dije en voz alta?
- Alice. Lo dijiste en voz alta.
- ...¿Para qué, Alice? Si no suena nada.
- No. No, no, no.
- ...Pero ya no queda nadie. Solo ella.
- ¿De dónde salió eso?
- ...Me engañó.
- Dos veces en una noche, Alice.
- Bueno. Ya empecé.
- Me están mirando.
- Me están mirando todos.
- Me escucharon.
- Y no pasó nada malo.

**Nubes que se conservan:** «Esa canción...», «No. No puede ser.», «Todos me miran.», «...Mejor me voy.»

## El texto sobre negro: se quita

Aprobado el 2026-12-16. Las tres líneas de `CLOSING_LINES` (en el `plaza_night.gd` de la v3, ya borrado) ya no salen después de la escena:

1. Alice cruza la plaza hacia la luz de la esquina.
2. Todavía no sabe cómo va a volver a casa. Wilson sigue esperando.
3. Pero esta noche, alguien la escuchó.
