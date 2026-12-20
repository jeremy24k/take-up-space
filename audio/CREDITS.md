# Créditos de audio

Todos los sonidos vienen de [Pixabay](https://pixabay.com/) (licencia de
contenido de Pixabay: uso comercial permitido, sin atribución obligatoria). Se
recortaron, se hicieron bucles y se igualó su volumen; el original está en la
columna "Origen" (autor-título-id de Pixabay).

| Archivo | Origen | Cambios |
|---|---|---|
| ambience/apartment.ogg | freesound_community — room-tone-int-living-room_poa_horns_trafic_kitchen-noises_m-18976 | 1:35–4:35 (sin el bocinazo de 1:27), bucle |
| ambience/metro_platform.ogg | vadim_makes_sound — muffled-subway-platform-ambience-546581 + freesound_community — crowd-ambience-27970 | mezcla de los dos, bucle de 57 s |
| ambience/train_ride.ogg | freesound_community — train-ride-inside-the-car-17382 | 0:20–2:20, bucle |
| ambience/unknown_station.ogg | vadim_makes_sound — muffled-subway-platform-ambience-546581 | solo el andén, sin gente; bucle de 54 s, bajo |
| ambience/street.ogg | km007 — city-ambience-9271 | bucle |
| ambience/leo_store.ogg | freesound_community — apartment-kitchen-ambience-19263 | 0:02–1:19 (nevera), bucle |
| sfx/meow.ogg | dragon-studio — cute-cat-meow-472372 | sin el silencio inicial, volumen |
| sfx/train_arrival.ogg | arunangshubanerjee — metro-train-arrival-at-platform-mind-the-gap-announcement-332673 | 0:03–0:14.5, sin el anuncio |
| sfx/train_departure.ogg | spinopel — a-subway-train-leaving-a-station-456315 | 0:05.5–0:24, fundido |
| sfx/train_chime.ogg | freesound_community — subway-station-chime-100558 | volumen |
| sfx/door_open.ogg | freesound_community — door-open-46756 | sin el silencio inicial |
| sfx/shop_bell.ogg | universfield — clear-bell-chime-487898 | volumen |
| sfx/ui_move.ogg | mr_berrydev — single-keypad-beep-433456 | volumen |
| sfx/heartbeat_loop.ogg | universfield — rapid-heartbeat-151928 | 7 latidos exactos, bucle |
| sfx/heartbeat_one.ogg y sfx/heartbeat_two_fast.ogg | universfield — rapid-heartbeat-151928 (cortados de heartbeat_loop.ogg) | Pánico de Alice antes del minijuego (plaza de noche v5): un latido, y dos más rápidos (~107 lpm); nivel ya bajado (−16 y −14 dB). Sin Loop |
| sfx/breathing_loop.ogg | lexieva — heavy-girl-breathing-149496 | bucle |
| sfx/footstep_1..4.ogg | freesound_community — pasos-steps-40285 (Pixabay) | 4 pasos sueltos (los de volumen más parejo), recortados, mismo volumen |

## Efectos de ElevenLabs (Sound Effects, generados por nosotros)

| Archivo | Prompt | Cambios |
|---|---|---|
| sfx/lia_crying_loop.ogg | "A 7-year-old girl quietly crying to herself, soft whimpers, wet runny-nose sniffles and snorts, shaky breathing, small hiccup sobs, not loud, not wailing, close and intimate, natural" (v3, Loop On, 14.9 s; variante #2 de 4) | WAV 48 kHz → mono, −21.7 LUFS, pico −4 dB, sin recortar (es un bucle continuo); importado con Loop activado |
| ambience/plaza_night.ogg | "Quiet city plaza at night, ambience: distant sparse traffic hum far away, a car passing very far off now and then, soft crickets, light gentle breeze. Calm and spacious, nobody talking, no music, no footsteps." (v3, Loop On, 30 s; variante #3 de 4, la de nivel más estable) | Paso alto 40 Hz, fundido cruzado de 0,8 s en el empalme (bucle de 29,2 s), −27 LUFS, estéreo 48 kHz; importado con Loop. Ambiente de la plaza de noche (escena de Clara) |
| ambience/plaza_night_crickets.ogg | ambience/plaza_night.ogg como base + capas sintetizadas por nosotros (Python): grillos sueltos (tres ráfagas de 2–3,5 s por vuelta, a 15–25 s una de otra, desde dos puntos), rachas de viento suave, dos coches muy lejanos y cuatro roces de hojas suaves (granos de ruido de 6 ms, sin chasquidos) | Plaza de noche tranquila para la escena de Clara (v4, 2026-12-19, aprobada por el usuario). Bucle de 58,4 s, empalme sin salto, −29 LUFS (2 dB por debajo de los otros ambientes, para quedar bajo la música), estéreo 48 kHz; importado con Loop |
| sfx/polaroid_photo.ogg | "Vintage instant camera (Polaroid) taking a photo: a crisp plastic shutter click, then the short motorized whirr of the photo being ejected from the camera. Close, dry, quiet room, no flash charge whine, no voices." (v3, Loop Off, 4 s; variante #4 de 4) | 0–2,2 s, mono, fundido final de 0,3 s, pico −6 dBFS. Escena de Clara, fase 2 (la foto) |
| sfx/claps_two_slow.ogg | "One older man slowly clapping his hands exactly two times, soft and warm, outdoors in a quiet city plaza at night, a little distance away. Just two gentle claps, nothing else, no crowd, no voices." (v3, Loop Off, 4 s; variante #1 de 4) | 0–1,7 s (las dos primeras palmadas; la generación traía cuatro), mono, fundido final, pico −10 dBFS. El heladero aplaude en la escena de Clara |
| sfx/applause_sparse.ogg | "Three or four people politely clapping softly and briefly for a street musician in a quiet city plaza at night, heard from some distance. Sparse, gentle, a little uneven, fading out quickly. No cheering, no whistles, no voices, not a concert crowd." (v3, Loop Off, 4 s; variante #1 de 4, la más escasa) | 0,3–3,1 s, mono, fundido de salida de 0,8 s, pico −12 dBFS. Aplausos flojitos al acabar la canción de Clara en la plaza |
| sfx/clara_whistle.ogg | Sintetizado por nosotros (Python): melodía de la voz de Alice en el inicio del estribillo de «Ocupar espacio» (43,15–49,15 s, pista «Lead Vocals»), detectada nota a nota y ajustada a Si♭ mayor | Silbido una octava por encima (seno + algo de aire + vibrato suave), 6 s; se aleja: −12 dB y filtro que se cierra a lo largo del clip, eco corto, fundido final. Mono, pico −8 dBFS. Clara se va silbando (y «(silba bajito) ¿Todo eso hoy?») |
| sfx/coin_in_guitar_case.ogg | Sintetizado por nosotros (Python) | Una moneda cae en el estuche abierto de la guitarra de Clara, forrado de tela: tintineo corto apagado por el forro, golpe sordo y dos pequeños rebotes. 0,9 s, mono, pico −6 dBFS |

## Efectos de Freesound (CC0, dominio público, sin atribución)

| Archivo | Origen | Cambios |
|---|---|---|
| sfx/pigeon_coo_1.ogg | 5ro4 — pigeon walking and cooing (freesound.org/s/701282, CC0) | 6.00–7.75 s, filtro 180 Hz–3.5 kHz + reducción de ruido (pasos), fundidos, −20 LUFS |
| sfx/pigeon_coo_2.ogg | ídem | 19.55–21.20 s, mismo proceso |
| sfx/pigeon_coo_3.ogg | ídem | 8.10–11.75 s (doble arrullo), mismo proceso |
| sfx/pigeon_takeoff.ogg | Kinoton — Pigeon, Flies Away, Flapping Wings (freesound.org/s/689998, CC0) | 0.10–3.60 s, fundido de salida 0.6 s, −18 LUFS |
| ambience/plaza_fountain_loop.ogg | Legnalegna55 — AQUARIUM sound (freesound.org/s/554127, CC0; elegido por el usuario en Pixabay como freesound_community — aquarium-sound-6891, licencia de contenido de Pixabay) | Sustituye a la fuente anterior (2026-11-15, más sutil). Mono, paso alto 70 Hz, 217–267 s → bucle de 50 s con fundido cruzado de 4 s, −28 LUFS (24 kHz, como el original); importado con Loop |

Bajados de la vista previa pública HQ de Freesound (MP3 ~128 kbps), no del original.

## Música

Toda la música es propia, creada con ElevenLabs Music (2026-11-11). Se pasó de
WAV a OGG con FFmpeg (Vorbis q5, 48 kHz), se quitó el silencio de las puntas,
se igualó el volumen a −21 LUFS (`loudnorm` en dos pasadas, lineal, pico
−2 dBTP; la música anterior estaba en ~−21 LUFS) y se le puso un fundido de
entrada de 0,3 s y de salida de 3 s. No son bucles: cada momento tiene una lista
(`audio/music/playlists/*.tres`, `AudioStreamPlaylist` en orden aleatorio,
con fundido de 2 s entre pistas).

| Lista | Pistas (archivo ← original de ElevenLabs) |
|---|---|
| theme (menú, fin de la demo) | theme_quiet_little_smile ← Quiet_Little_Smile; theme_smiling_to_myself ← Smiling_to_Myself |
| apartment | apartment_dusk_loop_a ← Dusk_Apartment_Loop; apartment_dusk_loop_b ← Dusk_Apartment_Loop (1) |
| street (calle y plaza) | street_first_steps_a–d ← First_Steps_Outside, (1), (2), (3) |
| leo_store | leo_nervous_little_heart ← Nervous_Little_Heart; leo_butterfly_timing ← Butterfly_Timing |
| lia (plaza, mientras Lía va con Alice) | lia_pocketful_of_wonder ← Pocketful_Of_Wonder; lia_little_wanderer ← Little_Wanderer |

### Canción de Clara: «Grito en voz baja» (Suno)

Cantada, generada con **Suno** (2026-11-25), no con ElevenLabs: Suno canta en
español mucho mejor. Proyecto de Suno «Ocupar espacio», editado en su Song Editor
(dos tramos con la letra corregida). Letra en `audio/music/lyrics/`. El uso
comercial exige un plan de pago de Suno al generar la canción.

| Archivo | Origen | Cambios |
|---|---|---|
| music/clara_ocupar_espacio.ogg | Suno — «Ocupar espacio (Edit).wav» (3:36, 48 kHz estéreo, −17,1 LUFS) | Canción completa sin recortar (ya acaba en fundido); −21 LUFS (`loudnorm` en dos pasadas, lineal), Vorbis q5. Sin Loop. Los cortes para el juego (guitarra en bucle, tarareo, puente a cappella) saldrán de las pistas separadas |
| music/clara_guitar_loop.ogg | Pista separada «Guitar» (Suno, Get Stems → Auto split, WAV) | Intro de guitarra sola, 0.15–9.774 s (4 compases; la guitarra va algo libre, el periodo medido es 9,624 s), fundido cruzado de 0,5 s en el empalme, −21 LUFS. Importado con Loop |
| music/clara_chorus_guitar.ogg | Pistas «Lead Vocals» + «Backing Vocals» + «Guitar» | Primer estribillo, 43.15–71.5 s, sin batería ni bajo; fundido de salida de 2 s, −21 LUFS |
| music/clara_bridge_acappella.ogg | Pista «Lead Vocals» | Segunda mitad del puente («Y si ocupo un poquito de este aire…») y las dos primeras frases del último estribillo, 154.5–181.6 s, solo la voz; −21 LUFS |
| music/clara_hum.ogg | Pistas «Lead Vocals» + «Backing Vocals» | Tarareo final, 201.1–215 s, sin instrumentos; fundido de salida de 2 s, −21 LUFS |
| music/metro_headphones_song.ogg | Pista «Guitar» de «Ocupar espacio (Edit)» (Suno); melodía: Freesound, oliverharlan, «Munich Nylon Guitar» note 1 (785484, CC0) | Lo que Alice oye en los auriculares en el vagón: primer estribillo (42,70–58,60 s) en instrumental, con la melodía de la voz tocada nota a nota en guitarra de nailon. Filtrado como auriculares (420 Hz–5,2 kHz, realce en 2,4 kHz), mono, 15,9 s, pico −4 dBFS. Sin la voz de Clara. Sin Loop |
| music/clara_despacio.ogg | Suno: cover «Clara D (trova grave)» de la canción (otra voz, para Clara), con el tramo 0:44.35–0:48.85 rehecho en el Song Editor con la letra «Pero hoy voy a ocupar despacio» → «Ocupar espacio - Clara D (trova grave) (Edit).wav» | Chiste del guion (Clara canta mal la letra a propósito). Recorte 44.1–49.4 s, con su guitarra de nailon; fundidos 0,12/0,5 s; −20 LUFS |
| music/clara_rhythm/verse_{voice,guitar,hum}.ogg + el_verso.json | Pistas separadas de «Ocupar espacio (Edit)» (Clara_stems) | Minijuego de ritmo de «El verso», 151,7 s, las tres pistas alineadas en 0, sin Loop. Del máster: 38,11–139,25 s seguido (entrada de guitarra, estribillo 1, interludio, estrofa 2, estribillo 2 y primera mitad del puente); 154,25–169,45 s (sin el instrumental de en medio: el único empalme, a dos compases); último estribillo 171,90–200,95 s. El último acorde de Clara cae en «No soy» y se apaga solo; su guitarra vuelve un compás antes del último estribillo: como en la toma casi no toca ahí, es la del estribillo 1 (40,42–71,75 s) un 2,8 % más lenta (rubberband) para seguir a la voz, con una cola de resonancia añadida al final. hum = la voz con paso bajo de 650 Hz y −6 dB (estado de fallo). Ganancias de la voz: −4,2 dB hasta el estribillo 2, sube despacio a −0,4 dB al entrar en el puente, −1,9 y −1,5 dB al final; guitarra −4,2 y −1,9 dB; mezcla a −21,1 LUFS. el_verso.json: 70 notas con dificultad creciente, secciones y letra con tiempos (comprobada con una transcripción de la voz, ElevenLabs Speech to Text) |
| music/clara_opening/opening_{voice,guitar,guitar_wrong}.ogg + opening.json | Suno: cover «Clara D (trova grave) (Edit)», pistas separadas «Lead Vocals» y «Guitar» + «Percussion» (la separación repartió la guitarra entre las dos); notas falladas: Freesound, oliverharlan, «Munich Nylon Guitar» (CC0) | Apertura de la escena de Clara sin saltos: 142,85 s, tres pistas alineadas, importadas con Loop. De la toma: 0–98,64 s seguido y 126,93–171,12 s (se salta el estribillo con batería y bajo, porque Clara toca sola). La frase del chiste («ocupar despacio») se cambió por la original de «Clara D (trova grave)». guitar es la guitarra de la toma, intacta. guitar_wrong es la misma con 23 fallos mezclados encima, sin mover nada en el tiempo: la nota correcta se atenúa, la guitarra baja unos 4 dB un instante y suena una nota real de guitarra de nailon un semitono más aguda, apagada con la mano. Las notas salen de «Munich Nylon Guitar» de oliverharlan (Freesound, paquete 42658, CC0): note 4 (785489), note 1 (785484) y note 11 (785486), cambiadas de tono por velocidad e igualadas en timbre. Los originales no están en el repo. Paso alto 70 Hz y eco corto de calle; mezcla a −18,1 LUFS, pico −1,8 dBFS. |
| music/clara_v5/opening_{voice,guitar,guitar_wrong}.ogg + opening.json | Suno v6.1: cover id fe557e2b-0c16-48c2-bbcc-5f2192bc2917 («Clara nueva»); pistas separadas en local con Demucs (htdemucs_ft), percusión y bajo eliminados; notas falladas: Freesound, oliverharlan, «Munich Nylon Guitar» (CC0), note 4 (785489) y note 1 (785484) | Apertura v5 de la escena de Clara: 0–114,90 s de la toma (hasta el final del segundo estribillo, sin el puente), en bucle (Loop). guitar_wrong lleva cinco fallos, uno antes de cada hueco; fuera de ellos es idéntica a guitar. Paso alto 70 Hz y eco corto de calle |
| music/clara_v5/gap_{1–5}.ogg y gap_{1–5}_tail.ogg | Suno: «Ocupar espacio (Edit)», pista «Lead Vocals» (Alice); las colas, de opening_guitar | Alice sola en los cinco huecos: su voz seca y sin estirar, con las eses y los agudos suavizados y algo más cálida (la «B» que eligió el usuario). _tail es el último acorde de Clara, que se queda sonando bajo toda la frase y se apaga (calculado a partir de sus propias cuerdas; más corto en el hueco 2, donde chocaría con la melodía). En los huecos 3 y 5 lleva además un poco de eco de calle de la última palabra de Clara. En el hueco 1 la frase acaba en 27,30 s del original, antes de que empiece «diciéndome». Sin Loop |
| music/clara_v5/bridge_clara.ogg y last_chorus_clara.ogg (+ .json) | Suno v6.1: cover id fe557e2b-0c16-48c2-bbcc-5f2192bc2917 («Clara nueva»); pistas separadas en local con Demucs (htdemucs_ft), percusión y bajo eliminados | Rama «No me sale la voz»: puente solo con voz (115,50–122,05 s) y último estribillo con su guitarra (137,13–173,20 s). Desde el 2026-12-18 sigue hasta el final del «Mmm, la la la» de Clara (180,2 s del original) y sigue con todo el final de guitarra hasta el final real de la canción (200 s del original; clip de 62,9 s), para que no se corte de golpe. Sin Loop |
| music/clara_v5/alice_aqui_estoy.ogg (+ .json) | Suno: «Ocupar espacio (Edit)», pista «Lead Vocals» (Alice) | «...aquí estoy» (135,14–139,25 s), con el mismo tratamiento, al volumen del puente de Clara. voice_fails_ending.json la une con last_chorus_clara. Sin Loop |
| music/clara_v5/bench_hum.ogg | Suno: «Ocupar espacio (Edit)», pista «Lead Vocals» (Alice) | Tarareo real de Alice con la boca cerrada, del final de su canción (205,80–213,35 s), para la banca. Sin cambio de tono ni de tiempo. Dura una vuelta exacta de music/clara_guitar_loop.ogg (9,624 s) y empieza en su segundo 1,04: el tarareo de 0,06 a 7,61 s y luego una respiración. El juego lo relanza en cada vuelta. 1 dB por encima de la guitarra. Sin Loop |
| music/clara_v5/clara_whistle_away.ogg | Sintetizado por nosotros (Python): melodía de la voz de Alice en el estribillo (43,15–56,80 s), dos octavas por encima | Clara se va silbando: 13,65 s, se aleja y se apaga sola (−22 dB y un filtro que se va cerrando). Versión «A» (2026-12-17), elegida por el usuario frente a la anterior, que sonaba a ocarina: tono casi puro hacia 1,5 kHz, soplo de aire (rebajado 7 dB el 2026-12-17, porque aun sonaba raro), ataques con una pequeña subida y vibrato leve en las notas largas. Mono, pico −8 dBFS. Sin Loop |
| music/clara_v5/verse_{voice,guitar,hum}.ogg + el_verso_v5.json | Las de music/clara_rhythm (Suno: «Ocupar espacio (Edit)») | El verso con sitio para el segundo hueco: «hablar» termina solo, el último acorde se apaga y el resto va 3,41 s después. Mismas 70 notas. Final (2026-12-19, el B que eligió el usuario): tras «hablar» sigue el máster de Alice hasta su final natural, su vocalización con los coros y su guitarra apagándose (pistas «Lead Vocals», «Backing Vocals» y «Guitar»; 167,5 s). La voz es el máster todo el rato; solo la guitarra pasa a la del máster, en la respiración antes de «No es que grite». Sin Loop |
| sfx/rhythm_miss.ogg | Sintetizado por nosotros (Karplus-Strong en Python, sin muestras externas) | Fallo del minijuego de ritmo: cuerda apagada grave (La♯2) con un golpecito, 0,16 s, pico −18 dBFS. Sin Loop |
| sfx/rhythm_hit_alt_a.ogg | Sintetizado por nosotros (Python, sin muestras externas) | Acierto del minijuego de ritmo (elegido por el usuario entre 4 opciones): brillo aireado con las notas Si♭5–Re7 del acorde de Si♭ (la tonalidad de la canción) con trémolo + aire 5–11 kHz, 0,45 s, pico −18 dBFS. Sin Loop |

Las 8 pistas separadas (WAV) están fuera del repo, en `Downloads/Sonidos/Clara_stems/`.
