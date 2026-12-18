# Escena de Clara, fase 2: líneas nuevas con su inglés (revisado por Guion)

El borrador en inglés es de Código 2 y lo revisó Guion el 2026-12-14. La columna `en` ya es la definitiva y se puede pasar al CSV tal cual. ✏️ marca las líneas que cambié; el motivo de cada cambio está al final.

## Diálogo (CSV `dialogic_timeline_translations.csv`)

### clara_verse_intro
- `833` (canta, muy bajito, con los ojos cerrados)
  - EN: (sings, very softly, eyes closed)

### clara_verse_end
- `834` (Silencio.)
  - EN: (Silence.)

### clara_open_eyes
- `835` (Alice abre los ojos.)
  - EN: (Alice opens her eyes.)
- `836` (Hay gente. No mucha. El chico de los auriculares, con uno en la mano. La corredora, con Toby sentado a sus pies. El señor de los helados, con un trapo todavía en la mano.)
  - EN ✏️: (There are people. Not many. The headphones guy, one earbud in his hand. The runner, Toby sitting at her feet. The ice-cream man, a rag still in his hand.)

### clara_look
- `837` (bajito, sin dejar de mirarla) Mira. No están aquí para juzgarte.
  - EN: (softly, still looking at her) Look. They're not here to judge you.
- `838` (El chico asiente una vez, como quien dice "estuvo bien". Toby mueve la cola. El heladero aplaude dos veces, despacito, como para no romper nada.)
  - EN ✏️: (The guy nods once, like he's saying "that was good." Toby wags his tail. The ice-cream man claps twice, slowly, as if trying not to break anything.)
- `839` Sostenerles la mirada un segundo
  - EN: Hold their gaze for a second
- `83a` (no baja la vista. Un segundo. Dos.)
  - EN: (doesn't look away. One second. Two.)
- `83b` (y entonces, sin pedirle permiso, le sale una sonrisa.)
  - EN ✏️: (and then, without asking her permission, a smile breaks through.)
- `83c` Bajar la vista al suelo
  - EN: Look down at the ground
- `83d` (baja la vista al suelo. Le arde la cara.)
  - EN ✏️: (looks down at the ground. Her face is burning.)
- `83e` (Toby se acerca y le apoya el hocico en la rodilla. Pesa. Está caliente. Como esta tarde.)
  - EN ✏️: (Toby comes over and rests his snout on her knee. He's heavy. And warm. Just like this afternoon.)
- `83f` (y aunque no quiere, se le escapa una sonrisa. Pequeña. Pero se le escapa.)
  - EN ✏️: (and even though she doesn't want it to, a smile slips out. A small one. But it slips out.)
- `840` (Clic.)
  - EN: (Click.)
- `841` (parpadea) ¿Q-qué...?
  - EN: (blinks) Wh-what...?
- `842` (agita la foto mientras se revela) Perdona. Tenía que guardar esa cara.
  - EN ✏️: (shakes the photo while it develops) Sorry. I had to save that face.
- `843` (En la foto, Alice sonríe con los auriculares en el cuello. Detrás, borroso, se ve a un perro moviendo la cola.)
  - EN: (In the photo, Alice is smiling with her headphones around her neck. Behind her, blurry, a dog is wagging its tail.)
- `844` (se la da) Mírala cuando vuelvas a pensar que no puedes hacer cosas difíciles.
  - EN ✏️: (hands it to her) Look at it the next time you think you can't do hard things.
- `845` (la toma con las dos manos. No sabe qué decir.) ...Gracias.
  - EN: (takes it with both hands. She doesn't know what to say.) ...Thank you.

## Pensamientos (nube, `game_text.csv`)

- Me están mirando.
  - EN: They're looking at me.
- Me están mirando todos.
  - EN: They're all looking at me.

---

## Acotaciones de mitad de canción (respuesta de Guion)

Las dos acotaciones que no salen durante el minijuego son «(La guitarra se calla. Alice no se da cuenta. Sigue.)» y «(Una pausa. Nadie respira.)».

**Recomendación: se pueden perder sin problema. No hay que recolocarlas.**

- **No como pensamiento.** La gracia de la primera es justo que Alice *no se da cuenta* de que la guitarra se calló. Una nube suya diría lo contrario.
- **No antes ni después del minijuego.** Antes adelantaría la sorpresa. Después llegaría tarde, porque el momento ya pasó, y «(Silencio.)» ya cierra la canción.
- **Ya se cuentan solas.** La grabación de Suno corta la guitarra en el puente y tiene la pausa antes de «Y si ocupo un poquito de este aire». El jugador lo oye, y eso dice más que el texto.

Para que se note sin texto, dos detalles visuales, si Código 2 puede:
1. Cuando la guitarra se calla (t = 28,0 s en `el_verso.json`), que Clara aparte la mano de las cuerdas, aunque sea un solo frame o un pequeño cambio de pose.
2. En la pausa, que los vecinos que se acercaban se queden quietos un momento.

Con eso basta. Si no se puede, el audio solo ya funciona.

---

## Qué cambió (resumen)

1. **836:** «a rag still in his hand» en vez de «still holding a rag», para que tenga el mismo ritmo que «one earbud in his hand».
2. **838:** «like he's saying» y «as if trying not to break anything». Así suena más natural que «like saying» y «as if not to».
3. **83b:** «without asking her permission, a smile breaks through». Ahora el permiso es de ella, como en «sin pedirle permiso», y la sonrisa *irrumpe*.
4. **83d, 83e y 83f:** ritmo de acotación en inglés: «Her face is burning», «And warm. Just like this afternoon», «A small one».
5. **842:** «I had to save that face». «Keep that face» suena a calco.
6. **844:** añadí «the» («the next time»), que es lo natural.
