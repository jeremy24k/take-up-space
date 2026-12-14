# Plaza de noche: pensamientos de los bordes del mapa (propuesta)

> Estado: **PROPUESTA**, pendiente de aprobación del usuario. No se ha tocado ningún archivo del juego.
> Para: `scenes/plaza_scene/scenes/plaza_night.tscn`, en el `thought_lines` de sus 3 BoundaryArea. Hoy heredan los pensamientos de la plaza de día («El metro está aquí, en la plaza» y «Ahora, a buscar el metro»), que de noche no tienen sentido.
> En la voz de Alice: se habla a sí misma y suena cansada, nunca como un tutorial. Ninguna línea le dice al jugador adónde ir: es Alice la que no tiene adónde ir, y la voz es lo único que la tira de vuelta a la plaza.

Hay 4 variantes, cada una de una línea corta en la nube. Cuál va en cada borde:

| Borde (hoy) | Propuesta |
|---|---|
| Borde 1: «No hace falta alejarme. El metro está aquí, en la plaza.» | **A** |
| Borde 2: «No hace falta alejarme. El metro está aquí, en la plaza.» | **B** |
| Borde 3, por donde vino: «Por ahí vine. Ahora, a buscar el metro.» | **C** |
| (reserva, si se quiere rotar o hay un cuarto borde) | **D** |

**A**
- es: `¿Y adónde vas a ir, Alice? Si no conoces nada de aquí.`
- en: "And where would you even go, Alice? You don't know anything here."

**B**
- es: `Ya no me dan las piernas para otra calle.`
- en: "My legs can't take another street."

**C** (el borde por donde vino, o sea, hacia el metro)
- es: `Abajo ya no queda ningún tren. Y la voz viene de la plaza.`
- en: "There's no train left down there. And the voice is coming from the plaza."

**D**
- es: `Afuera solo hay frío. Allá, por lo menos, alguien canta.`
- en: "Out there it's just cold. Back there, at least, someone's singing."

Notas:
- A sigue la línea de «¿Y ahora qué, Alice?», que el usuario aprobó en TRAIN_GONE: Alice se habla a sí misma, sin alarma.
- C y D son las únicas que nombran la voz. Así no se repite en cada borde, y la mención funciona como recordatorio, no como flecha.
- Si la plaza de noche guarda estado (por ejemplo, después de hablar con Clara), estas líneas solo valen **antes** de sentarse con ella. Para después de Clara habría que escribir otras (Alice ya tiene la dirección de la cafetería de Rosa). Lo dejo pendiente hasta que el usuario cierre el guion de Escena Clara v2.
- Todas son claves nuevas para `game_text.csv`.
