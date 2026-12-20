# Clara v5: notas de la ronda 4 (propuesta, 2026-12-19)

*Guion. Sin tocar el juego. Pendiente de que el usuario elija.*

## 1. ¿Por qué falla Clara la nota?

**El problema:** con el arranque nuevo, la que se escapa es la voz de Alice. El fallo de Clara ya no lleva a nada, y casi nadie lo oye.

**Lo que hay que tener en cuenta:** el fallo sostiene una broma que vuelve tres veces:
- En la banca: «no me di cuenta de que estaba desafinando hasta que te oí» → «No estabas desafinando...» → «Bueno... no mucho.»
- En la foto: «Esta vez no desafiné, ¿verdad?» → «Bueno... no mucho.»

Si quitamos el fallo, hay que rehacer esa broma.

### A. Clara deja el hueco a propósito, para el público (recomendada)

**En escena:** Clara no falla. En el hueco deja de cantar, sonríe y abre la mano hacia la gente, como en un concierto: «esta parte, ustedes». Nadie canta. Un segundo de silencio. Y la voz de Alice lo llena sin querer.

- **La nube:** se quita «¿Fui yo? ...No. Fue ella.». Antes del hueco no hay ninguna nube; la sorpresa sigue intacta.
- **Por qué la recomiendo:** es el juego entero en un gesto. Un espacio que se ofrece a todos, que nadie ocupa, y que Alice ocupa sin quererlo. Además, los dos huecos de la escena pasan a ser invitaciones de Clara: en el primero Alice canta sin querer; en el segundo, elige cantar.
- **Banca:** cambian `875`–`879`:

| ES | EN |
|---|---|
| Clara: (acomoda la guitarra sobre las piernas) En realidad, me dio gusto. Siempre dejo esa parte para que la cante la gente, y nunca canta nadie. | (settles the guitar on her lap) Actually, I was glad. I always leave that part for the crowd to sing, and no one ever does. |
| Clara: Ya empezaba a pensar que mi público era de piedra. | I was starting to think my audience was made of stone. |
| Alice: (la mira un momento) No quería cantarla... | (looks at her for a moment) I didn't mean to sing it... |
| Clara: Pues para no querer, te salió muy bien. | Well, for not meaning to, it came out great. |
| Alice: Bueno... no tanto. | Well... not that great. |
| Clara: (se ríe) Lo que tú digas. | (laughs) If you say so. |

- **Foto:** cambian `«Esta vez no desafiné»` y su respuesta. La respuesta repite la verdad del minijuego («Yo... sí. Un poco.»), pero funciona aunque el jugador lo negara.

| ES | EN |
|---|---|
| Clara: Oye. Esta vez sí fue queriendo, ¿verdad? | Hey. This time you meant it, right? |
| Alice: Bueno... un poco. | Well... a little. |

- **Sonido:**
  - Una toma de Clara sin la nota fallada. Puede ser una toma limpia, o la misma con esa nota corregida o recortada.
  - Antes de que entre Alice, un hueco de 1 a 1,5 s solo con el murmullo, para que se note que nadie canta.
  - Si suena natural, la guitarra puede seguir rasgueando suave durante el hueco.
- **Código 2:** el gesto de Clara hacia el público (una pose o un frame) y esa pausa.

### B. A Clara se le olvida la letra

**En escena:** Clara no desafina: se queda en blanco a media frase («Mmm...»). Alice sigue la letra de memoria, como siempre que la escucha, y su voz llena el silencio.

- **La nube:** se quita «¿Fui yo? ...No. Fue ella.».
- **Banca:** la broma cambia muy poco:
  - «Siempre se me olvida esa parte, y esta vez alguien me la cantó.» / "I always forget that part, and this time someone sang it for me."
  - «No se te olvidó tanto...» / "You didn't forget that much..."
- **Foto:** «Esta vez no se me olvidó, ¿verdad?» / "I didn't forget this time, did I?" → «Bueno... no mucho.»
- **A favor:** es la opción más barata, y la broma casi no se toca.
- **En contra:** el hueco vuelve a ser un accidente. Y si el jugador no oye que Clara se queda en blanco, pasa lo mismo que con la nota fallada.
- **Sonido:** cortar la toma de Clara a media frase, sin la nota mala, con un «mmm» corto que salga de su propia voz, y luego un silencio breve antes de que entre Alice.

### C. Se mantiene el fallo, pero ahora tiene consecuencia

**En escena:** Clara falla, y Alice tararea bajito la nota correcta sin darse cuenta. Clara lo oye y busca con la mirada, sin encontrarla. Unas frases después deja el hueco a propósito, para descubrir quién era.

- **La nube:** «¿Fui yo? ...No. Fue ella.» pasa a ser «Así no era...» / "That's not how it goes...".
- **Banca:** la línea actual («no me di cuenta de que estaba desafinando hasta que te oí») se vuelve literal, y la broma se queda igual.
- **En contra:** depende por completo de que el fallo y el tarareo se oigan claros. Y con dos momentos de Alice antes del hueco, el hueco sorprende menos.
- **Sonido:**
  - Una nota fallada más evidente.
  - Un tarareo corto de Alice con la nota buena, que puede salir de sus stems.

**Recomendación:** la A. La B, si se quiere tocar lo mínimo.

## 2. «¿Está ocupado?»

Se lee como «¿estás ocupada?», y en inglés «Is this taken?» → «No...» → «So... can I sit?» suena redundante. Se descartan dos alternativas:
- «¿Está libre?» se rompe con la respuesta: «No...» querría decir que el sitio está ocupado.
- «¿Me puedo sentar?» choca con la línea siguiente, «¿Entonces... puedo sentarme?».

**Propuesta:** «¿Esperas a alguien?» / "Waiting for someone?"

- El resto queda igual: «No...» / «¿Entonces... puedo sentarme?» / «Supongo...». En inglés también se entiende.
- Además, el «No...» de Alice dice algo más: nadie la espera y no tiene a dónde ir, justo después de «No tengo a dónde ir.».
- Lleva id nuevo y retira el `86e`.
