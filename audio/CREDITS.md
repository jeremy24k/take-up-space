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
| sfx/breathing_loop.ogg | lexieva — heavy-girl-breathing-149496 | bucle |
| sfx/footstep_1..4.ogg | freesound_community — pasos-steps-40285 (Pixabay) | 4 pasos sueltos (los de volumen más parejo), recortados, mismo volumen |

## Efectos de ElevenLabs (Sound Effects, generados por nosotros)

| Archivo | Prompt | Cambios |
|---|---|---|
| sfx/lia_crying_loop.ogg | "A 7-year-old girl quietly crying to herself, soft whimpers, wet runny-nose sniffles and snorts, shaky breathing, small hiccup sobs, not loud, not wailing, close and intimate, natural" (v3, Loop On, 14.9 s; variante #2 de 4) | WAV 48 kHz → mono, −21.7 LUFS, pico −4 dB, sin recortar (es un bucle continuo); importado con Loop activado |
| ambience/plaza_night.ogg | "Quiet city plaza at night, ambience: distant sparse traffic hum far away, a car passing very far off now and then, soft crickets, light gentle breeze. Calm and spacious, nobody talking, no music, no footsteps." (v3, Loop On, 30 s; variante #3 de 4, la de nivel más estable) | Paso alto 40 Hz, fundido cruzado de 0,8 s en el empalme (bucle de 29,2 s), −27 LUFS, estéreo 48 kHz; importado con Loop. Ambiente de la plaza de noche (escena de Clara) |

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
| music/clara_bridge_acappella.ogg | Pista «Lead Vocals» | Puente, 154.5–181.6 s, solo la voz; −21 LUFS |
| music/clara_hum.ogg | Pistas «Lead Vocals» + «Backing Vocals» | Tarareo final, 201.1–215 s, sin instrumentos; fundido de salida de 2 s, −21 LUFS |
| music/clara_despacio.ogg | Suno: cover «Clara D (trova grave)» de la canción (otra voz, para Clara), con el tramo 0:44.35–0:48.85 rehecho en el Song Editor con la letra «Pero hoy voy a ocupar despacio» → «Ocupar espacio - Clara D (trova grave) (Edit).wav» | Chiste del guion (Clara canta mal la letra a propósito). Recorte 44.1–49.4 s, con su guitarra de nailon; fundidos 0,12/0,5 s; −20 LUFS |
| music/clara_street_song_ending.ogg | Suno: canción propia de Clara «Clara - canción de la plaza» (letra nuestra, Voice «Clara» = voz de la versión Clara D), pistas separadas «Lead Vocals» + «Guitar» | Final de la canción que Clara termina cuando llega Alice: 99.2–128.5 s, solo voz y guitarra (sin el público ni los demás instrumentos de la generación); fundido de salida de 3,8 s, −21 LUFS |
| music/clara_rhythm/verse_{voice,guitar,hum}.ogg + el_verso.json | Pistas separadas de «Ocupar espacio (Edit)» (Clara_stems) | Minijuego de ritmo de «El verso»: estribillo 43.15–71.5 s seguido del puente 154.5–186.5 s (incluye «Y aunque me aterra, lo intento… lo intento»), 60,35 s, las tres pistas alineadas en 0. voice = voz + coros de Alice; guitar = guitarra de Clara (silencio en el puente); hum = la voz con paso bajo de 650 Hz y −6 dB (estado de fallo). Misma ganancia por sección (estribillo −4,2 dB, la mezcla a −21 LUFS; puente −0,4 dB). Sin Loop. el_verso.json: notas en sílabas acentuadas, letra cantada con tiempos, BPM |
| sfx/rhythm_miss.ogg | Sintetizado por nosotros (Karplus-Strong en Python, sin muestras externas) | Fallo del minijuego de ritmo: cuerda apagada grave (La♯2) con un golpecito, 0,16 s, pico −18 dBFS. Sin Loop |
| sfx/rhythm_hit_alt_a.ogg | Sintetizado por nosotros (Python, sin muestras externas) | Acierto del minijuego de ritmo (elegido por el usuario entre 4 opciones): brillo aireado con las notas Si♭5–Re7 del acorde de Si♭ (la tonalidad de la canción) con trémolo + aire 5–11 kHz, 0,45 s, pico −18 dBFS. Sin Loop |

Las 8 pistas separadas (WAV) están fuera del repo, en `Downloads/Sonidos/Clara_stems/`.
