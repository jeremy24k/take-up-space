# Escena de Clara, fase 3: líneas nuevas con su inglés (revisado por Guion)

El inglés lo escribió Código 2 como borrador y Guion lo revisó el 2026-12-14. La columna `en` ya es la definitiva y se puede pasar al CSV y a los `.tres` tal cual.
✏️ marca cada línea que cambié. Al final hay un resumen y las dos respuestas para el usuario.

## Rompecabezas de la ansiedad `clara_why_here` (La Pregunta)

Archivos: `scenes/plaza_scene/puzzles/clara_why_here.tres` y `clara_why_here_en.tres`. Las claves (`truth`, `basic`) tienen que coincidir en los dos.

- ✏️ Consigna (pensamiento de Alice, arriba): «¿Se lo cuento todo, Alice? ¿O solo lo básico?»
  - EN ✏️: Do I tell her everything, Alice? Or just the basics?
- `truth`: «Perdí... / el / último / tren.» (sin cambios)
  - EN: «I missed... / the / last / train.»
- `basic`: «Nada. / Me / perdí.» (sin cambios)
  - EN: «Nothing. / I / got lost.»
- ✏️ Distractores: **perdón, Wilson, sola**
  - EN ✏️: **sorry, Wilson, alone**
- Tiempo: 16 s, con 2 s de penalización por error (sin cambios, igual que Lía).

**Por qué estos distractores.** La regla del minijuego pide palabras que tienten porque pesan, no palabras neutras.
- «Lía», «teléfono» y «canción» eran solo un resumen del día, sin carga.
- «perdón» se queda: es su reflejo de disculparse por todo.
- «Wilson»: el gato es el motivo por el que salió de casa, y sigue sin comida. Es lo que de verdad le preocupa y no se atreve a decir.
- «sola»: es cómo se siente, y lo último que diría en voz alta a una desconocida.

Con tres distractores el puzle queda en la carga de los de Lía y Leo. Si se quiere más presión, el cuarto sería «miedo» / «scared».

Un detalle que ya funciona bien: «Perdí...» (`truth`) y «perdí.» (`basic`) son la misma palabra en las dos respuestas. Alice se confunde entre contarlo todo y quedarse corta, que es justo la duda de la consigna.

## Diálogo (CSV `dialogic_timeline_translations.csv`)

### clara_question
- `846` Oye. ¿Y tú qué haces aquí a estas horas? No pareces de las que salen de noche.
  - EN ✏️: Hey. So what are you doing out here at this hour? You don't seem like the type who goes out at night.
- `847` Perdí... el último tren.
  - EN: I missed... the last train.
- `848` Me dormí en el metro. Me desperté en la terminal. Perdí el teléfono. Encontré una tienda. Y luego había una niña que se había perdido, y... y me quedé con ella hasta que vino su mamá.
  - EN ✏️: I fell asleep on the metro. Woke up at the end of the line. Lost my phone. Found a shop. And then there was a little girl who was lost, and... and I stayed with her until her mom came.
- `849` Y luego oí mi canción. Desde abajo, en el andén. Y... la seguí.
  - EN ✏️: And then I heard my song. From down on the platform. And... I followed it.
- `84a` (silba bajito) ¿Todo eso hoy?
  - EN ✏️: (whistles softly) All that, today?
- `84b` (asiente)
  - EN: (nods)
- `84c` Y yo aquí, quejándome de que hoy nadie me echó monedas.
  - EN ✏️: And here I am, complaining that nobody tossed me a coin today.
- `84d` (se ríe. Una risa de verdad, corta, que le sale sola.)
  - EN ✏️: (laughs. A short, real laugh that comes out on its own.)
- `84e` Nada. Me... me perdí.
  - EN: Nothing. I... I got lost.
- `84f` (asiente. No pregunta más.) Le pasa a cualquiera.
  - EN ✏️: (nods. Doesn't ask anything else.) Could happen to anyone.
- `850` (no contesta. Aprieta la foto.)
  - EN ✏️: (doesn't answer. Grips the photo.)
- `851` Está bien. No me tienes que contar nada.
  - EN: That's okay. You don't have to tell me anything.

### clara_goodbye
- `852` ¿Tienes dónde pasar la noche?
  - EN ✏️: Do you have somewhere to stay tonight?
- `853` (niega con la cabeza)
  - EN: (shakes her head)
- `854` En la esquina hay una cafetería. La de Rosa. Cierra tarde, y Rosa es buena gente. Si le dices que vas de mi parte, te deja quedarte un rato.
  - EN ✏️: There's a café on the corner. Rosa's. It closes late, and Rosa's good people. If you tell her I sent you, she'll let you stay for a while.
- `855` (La chica saca un bolígrafo y escribe algo en el dorso de la foto.)
  - EN: (The girl takes out a pen and writes something on the back of the photo.)
- `856` La dirección. Y mi número, por si te vuelves a perder.
  - EN: The address. And my number, in case you get lost again.
- `857` (Por detrás de la foto: «Cafetería de Rosa — Calle de los Árboles». Y un número.)
  - EN ✏️: (On the back of the photo: "Rosa's Café — Calle de los Árboles." And a number.)
- `858` (se cuelga la guitarra al hombro) Ah, y una cosa.
  - EN: (slings the guitar over her shoulder) Oh, and one thing.
- `859` La próxima vez que pases por aquí, me cantas la canción entera.
  - EN ✏️: Next time you're around here, you're singing me the whole song.
- `85a` (abre la boca para decir que no. La cierra.) ...Lo intentaré.
  - EN: (opens her mouth to say no. Closes it.) ...I'll try.
- `85b` Con eso me basta.
  - EN ✏️: That's all I need.
- `85c` (ya con la guitarra al hombro, se gira a medio camino) Por cierto, soy Clara.
  - EN ✏️: (guitar already on her shoulder, she turns back halfway) By the way, I'm Clara.
- `85d` (tarda un segundo) ...Alice.
  - EN: (takes a second) ...Alice.
- `85e` Alice. (sonríe) Hasta la próxima, Alice.
  - EN: Alice. (smiles) See you next time, Alice.
- `85f` (Clara se aleja silbando la canción. Bajito. Con la tercera nota bien.)
  - EN ✏️: (Clara walks off whistling the song. Softly. The third note right.)

### clara_to_cafe
- `860` (guarda la foto en el bolsillo de dentro. Junto al dibujo de Lía. Junto al número de Leo.) → ver la pregunta 1: queda solo para quien tiene el número de Leo.
  - EN ✏️: (tucks the photo into her inside pocket. Next to Lía's drawing. Next to Leo's number.)

## Nombres y pensamientos (`game_text.csv`)

- Chica de la guitarra
  - EN: Girl with the guitar (ya aprobado)
- Clara
  - EN: Clara
- Me escucharon.
  - EN ✏️: They heard me.
- Y no pasó nada malo.
  - EN: And nothing bad happened.

---

## Pregunta 1: «...Junto al número de Leo.» sale aunque no tenga el número

**Recomendación: sí, hacer la variante.** Es una sola línea y el `if` ya existe en el juego (`GameManager.has_item("leo_number")`). Si un jugador no le pidió el número a Leo y lee que lo guarda, siente que el juego no le prestó atención. Y en una escena sobre que te vean, eso pesa.

Lo comprobé en el código: el dibujo de Lía sale en las dos ramas de la fuente (`plaza_lia_fountain.dtl`), así que siempre lo tiene. Lo único que varía es el número de Leo, así que bastan **dos versiones**:

- Con el número de Leo (la `860` actual):
  - «(guarda la foto en el bolsillo de dentro. Junto al dibujo de Lía. Junto al número de Leo.)»
  - EN: (tucks the photo into her inside pocket. Next to Lía's drawing. Next to Leo's number.)
- **Nueva, sin el número de Leo:**
  - «(guarda la foto en el bolsillo de dentro. Junto al dibujo de Lía. Con cuidado, para que no se doble.)»
  - EN: (tucks the photo into her inside pocket. Next to Lía's drawing. Carefully, so it doesn't bend.)

La coletilla «Con cuidado, para que no se doble» mantiene el ritmo de tres frases, así que la versión sin Leo no se queda corta.

**El interludio del andén tiene el mismo problema.** `ENDING_LINES` en `plaza.gd` dice siempre «Tiene el número de Leo y el dibujo de Lía en el bolsillo.». Propongo la misma condición:
- Con el número: se queda como está.
- Sin el número: «Tiene el dibujo de Lía en el bolsillo.» / EN: "She has Lía's drawing in her pocket."

## Pregunta 2: ¿un texto de cierre antes de «Continuará...»?

**Recomendación: sí, pero muy corto.** Las nubes «Me escucharon. / Y no pasó nada malo.» cierran a Alice por dentro. Falta un respiro que la deje en camino, hacia Rosa y hacia casa, para que el «Continuará...» no corte en seco. Iría con el mismo formato que el interludio del andén: texto sobre negro, narrado, antes de `demo_end`.

Propuesta (3 líneas):
1. «Alice cruza la plaza hacia la luz de la esquina.»
   - EN: "Alice crosses the plaza toward the light on the corner."
2. «Todavía no sabe cómo va a volver a casa. Wilson sigue esperando.»
   - EN: "She still doesn't know how she'll get home. Wilson is still waiting."
3. «Pero esta noche, alguien la escuchó.»
   - EN: "But tonight, someone heard her."

- La 2 trae de vuelta a Wilson, que era el motivo de todo el día, y deja la demo con una pregunta abierta.
- La 3 recoge el «Me escucharon» en tercera persona, como cierre de capítulo.
- Si se prefiere solo una línea, la 3 basta.

---

## Qué cambió (resumen)

1. **Rompecabezas:** la consigna ahora es en la voz de Alice («¿Se lo cuento todo, Alice? ¿O solo lo básico?»). Los distractores pasan a ser «perdón», «Wilson» y «sola», que pesan de verdad; antes eran Lía, teléfono, perdón y canción. Las respuestas no cambian.
2. **848:** la lista sin «I» delante de cada verbo («Woke up... Lost my phone... Found a shop») suena atropellada, como habla Alice nerviosa.
3. **Naturalidad:** «So what are you doing out here», «You don't seem like the type», «tossed me a coin», «Could happen to anyone», «somewhere to stay tonight», «That's all I need», «you're singing me the whole song».
4. **Acotaciones:** «Grips the photo», «A short, real laugh that comes out on its own», «turns back halfway».
5. **Pensamiento:** «They heard me» en vez de «They listened to me». En inglés tiene el doble sentido de «me hicieron caso», que es el tema de la escena.
6. **857:** comillas inglesas ("...") en vez de «...».
