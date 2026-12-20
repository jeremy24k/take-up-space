# Clara v5, ronda 5: la reacción de Alice antes del minijuego (propuesta, 2026-12-19)

*Guion. **Aprobada el 2026-12-19, sin las manos a la boca** (Alice está de espaldas) **y sin «Di algo».***

*Ronda 6 (2026-12-20): sin saltito; queda el paso atrás.*

**El problema:** ahora mismo van «Esa voz...» y «...Esa era yo.» y enseguida el minijuego. Es demasiado rápido. El usuario quiere dos tiempos: primero la sorpresa de oírse a sí misma, y luego el pánico.

**Dónde va:** después de «¿Te sabes esa parte?», cuando vuelven la luz y el ruido y un par de personas se giran.

## Los golpes

| # | Lo que pasa (Código 2) | Nube | EN |
|---|---|---|---|
| 1 | **Sorpresa.** Alice da un saltito, como si la despertaran. Se queda quieta. | Esa voz... | That voice... |
| 2 | Inmóvil, 1 s. | ...¿Esa era yo? | ...Was that me? |
| 3 | **Pánico.** Se gira alguien más. Suena un latido. Alice da un paso atrás. | No, no, no... ¿Qué hiciste, Alice? | No, no, no... What did you do, Alice? |
| 4 | Dos latidos, más rápidos. La cámara se cierra un poco sobre Alice. Pausa de 1 s y empieza el minijuego, con el latido todavía sonando bajo. | — | — |

- **«...¿Esa era yo?»** pasa a ser una pregunta. Así es sorpresa, no constatación. El eco de la foto se mantiene: allí dice «...Esa soy yo», en presente y sin dudar.
- **No repite «Todos me miran.»**, que sale después, en la huida.
- ~~Opcional: «Di algo. Di algo, Alice.»~~ Descartada por el usuario.

## Para Sonido
- El latido: uno en el golpe 3, dos más rápidos en el 4, y que siga bajo durante el minijuego. Si el minijuego ya tiene su propio latido de ansiedad, que sea el mismo.

## Para Código 2
- Poses de Alice: saltito, manos a la boca y paso atrás. Si alguna no existe, vale un sustituto: un tirón del sprite hacia arriba para el salto, o `face_direction` más un paso.
- Que se gire una persona más del público en el golpe 3.
- La cámara, con `pan_camera_to` o un zoom suave, en el golpe 4.
