extends Node2D

# =========================
# Plaza at night (Clara's scene)
# =========================
## The plaza after Alice misses the last train: night, almost empty, and
## Clara singing "Grito en voz baja" (Alice's song) across the plaza.
## Script: narrative/escena_clara_v5_lectura.md. Dialogue lives in
## dialogic/timeline/clara/clara_*, one timeline per stretch between two
## silences or thoughts; the thoughts (ThoughtBox) are in this script.
##
## Clara leaves a gap in the song twice: the first time Alice fills it without
## meaning to, is looked at and runs; the second time she notices, opens her
## eyes and chooses.
##
## Flow:
##   1. La cancion: Alice comes up from the metro and the player walks her
##      towards the music (two thoughts on the way); when Clara comes into
##      view she joins the back of the crowd (CutscenePoints/CrowdEdge).
##   2. El hueco: she follows the song with the arrows (with subtitles,
##      SongSubtitles), Clara stops, and the line that goes on is Alice's.
##      They look at her; she hurries off and the player takes her, away
##      from everyone, to the bench at the far end (the only bench that
##      answers, and only here).
##   3. La banca: the plaza empties; Clara asks if she can sit down.
##   4. Un momento compartido: Clara plays and Alice ends up singing.
##   5. El segundo hueco: the verse stops before the bridge. The choice.
##   6. La moneda, la fotografia, El Refugio: a passer-by drops a coin, the
##      photo, Clara packing up and the anxiety puzzle.
##   7. La despedida: "¡Espera!", and only then Clara's name.
##   8. Cierre: the whistle dies away; Alice turns to where Clara went
##      ("Clara.") and the player walks her out of the plaza, west along the
##      street, towards El Refugio; demo_end.
## Every place comes from a Marker2D of the scene, never from fixed
## coordinates.

const TIMELINES := "res://dialogic/timeline/clara/clara_%s.dtl"
## Alice's walking speed while the scene moves her.
const ALICE_CUTSCENE_SPEED: float = 60.0
const CLARA_WALK_SPEED: float = 38.0
## The step between the bench and the paving in front of it, and the beat
## after standing up.
const BENCH_STEP_TIME: float = 0.6
const BENCH_PAUSE_TIME: float = 0.35
## A little before Clara is at the edge of the screen, the cutscene starts.
const CLARA_SEEN_MARGIN := Vector2(40, 30)
## They end on their last frame.
const CLARA_ONE_SHOTS: Array[String] = ["photo_give_sit", "photo_hesitate_sit", "pack_sit"]
const DEMO_END_SCENE := "res://scenes/demo_end/demo_end.tscn"
## Clara's name in the dialogue box: clara.dch shows {ClaraName}. Until she
## introduces herself (Despedida) it is "Chica de la guitarra".
const CLARA_NAME_VARIABLE := "ClaraName"
## Song subtitles take each singer's colour from their Dialogic character,
## so they match the name in the dialogue box.
const CLARA_CHARACTER := "res://dialogic/characters/clara.dch"
const ALICE_CHARACTER := "res://dialogic/characters/alice.dch"
const ALICE_NAME := "Alice"
const CLARA_UNKNOWN_NAME := "Chica de la guitarra"
const CLARA_NAME := "Clara"
## "Rompecabezas de la Ansiedad" played from the timelines with
## [signal arg="anxiety_puzzle:<id>"]. The result goes to {anxiety_result}.
const ANXIETY_PUZZLES := {
	"clara_lost": preload("res://scenes/plaza_scene/puzzles/clara_lost.tres"),
	"clara_caught": preload("res://scenes/plaza_scene/puzzles/clara_caught.tres"),
}

# =========================
# Thoughts (💭 in the twee)
# =========================
const ARRIVAL_THOUGHTS: Array[String] = [
	"Esa canción...", "No. No puede ser.", "Es la que escucho siempre.", "Nadie la conoce, Alice. Nadie."]
## How long one thought takes on its own (ThoughtBox.say), measured, to time
## the flight.
const THOUGHT_BASE_TIME := 2.55
const THOUGHT_CHAR_TIME := 0.03
## The section of the chart Clara stops before, to leave Alice the gap.
const GAP_SECTION := "bridge"
const GAP_THOUGHTS: Array[String] = ["...No suena la guitarra."]
const WAITING_THOUGHTS: Array[String] = ["Me está esperando."]
const STAY_THOUGHTS: Array[String] = ["Puedo irme.", "...No quiero."]
## Confidence for the choice, on top of what the verse itself gives. Not
## finding her voice is not a failure.
const SING_CONFIDENCE := 2
const NO_VOICE_CONFIDENCE := 1
## On the way from the metro: as soon as she is up, and halfway
## (CutscenePoints/MelodyThought, a band across the street she has to cross).
const MUSIC_THOUGHTS: Array[String] = ["¿Música? ¿A estas horas?"]
const MELODY_THOUGHTS: Array[String] = ["Yo conozco esa melodía..."]
## The first gap: the voice that is left is hers. One line per beat of her
## reaction (_alice_realises()): surprise, stillness, panic.
const SURPRISE_THOUGHTS: Array[String] = ["Esa voz..."]
const STILL_THOUGHTS: Array[String] = ["...¿Esa era yo?"]
const PANIC_THOUGHTS: Array[String] = ["No, no, no... ¿Qué hiciste, Alice?"]
const FLEE_THOUGHTS: Array[String] = ["Todos me miran.", "...Mejor me voy."]
## The player takes her to the bench: when they get her back, while she
## walks, if she goes back towards Clara, and once she is there.
const AWAY_THOUGHTS: Array[String] = ["Me tiemblan las piernas...", "Necesito sentarme. Lejos de aquí."]
const NOT_THAT_WAY_LINE := "No. Por ahí no."
## A turn back says its line again only this long after the last one.
const TURN_BACK_QUIET := 4.0
const HIDDEN_THOUGHTS: Array[String] = ["Aquí no me ve nadie."]
## Points that belong to the bench Alice sits on (see _bench_shift).
const BENCH_POINTS: Array[String] = ["AliceBench", "ClaraBenchSeat", "ClaraBenchFront", "CoinSpot"]
## Listeners with no walk cycle (BaseNPC) step off at this speed, bobbing
## this many pixels each step, every BYSTANDER_STEP_TIME seconds.
const BYSTANDER_SPEED := 40.0
const BYSTANDER_BOB := 1.0
const BYSTANDER_STEP_TIME := 0.16
## Past the edge of the view by this much, a walker is out of sight (more
## than _on_screen()'s margin).
const OFFSTAGE_MARGIN := 48.0
const OFFSTAGE_TRIES := 6
const COIN_WAIT_LIMIT := 20.0
## The benches near Clara and her listeners (once each, she goes on), and
## if she takes long to sit. Why she wants a bench is in AWAY_THOUGHTS.
const SEEN_HERE_LINE := "Aquí no... Aquí me ven."
const SIT_REMINDER_THOUGHTS: Array[String] = ["Busca dónde sentarte, Alice. Lejos de todos."]
## On the bench: before the sigh, after it, and after the long silence.
const SECRET_THOUGHTS: Array[String] = ["Nadie tenía que saber que me la sé."]
const SHAME_THOUGHTS: Array[String] = ["Qué vergüenza, Alice..."]
const NOWHERE_THOUGHTS: Array[String] = [
	"Y encima, ni siquiera sé cómo volver a casa.", "No tengo a dónde ir."]
## After the coin and what Clara says about it.
const NOTHING_BAD_THOUGHTS: Array[String] = ["...Y no pasó nada malo."]
const PHOTO_THOUGHTS: Array[String] = ["...Esa soy yo."]
## Clara packing up, before "¿Te queda lejos tu casa?".
const SHE_LEAVES_THOUGHTS: Array[String] = ["Se va.", "...Y yo, ¿qué hago ahora, Alice?"]
## The closing: turned to where Clara went. "Clara." (with the full stop) is
## not the same key as "Clara", her name in the dialogue box.
const HER_NAME_THOUGHTS: Array[String] = ["Clara."]
const WHO_THOUGHTS: Array[String] = ["De parte de... ¿quién?"]
## Thoughts at the end of a menu branch: the timeline asks for them with
## [signal arg="clara_think:<key>"] and they play once it has ended.
const BRANCH_THOUGHTS := {
	"favorite": ["Es mi favorita."],
}

# =========================
# Map edges
# =========================
## What Alice thinks at a map edge depends on when (_edge_lines()). On her
## way to the music the edges take turns with EDGE_SECOND_LINE, so the same
## thought is not repeated.
const ARRIVAL_EDGE_LINE := "¿Y si voy a ver quién canta? Solo a ver."
const EDGE_SECOND_LINE := "Afuera solo hay frío. Allá, por lo menos, alguien canta."
const FLEE_EDGE_LINE := "¿Y a dónde voy, si no sé volver?"
## On her way to El Refugio: towards the metro (BoundaryEntry or its mouth,
## CutscenePoints/MetroMouth), and anywhere else; the latter also when she
## has been walking round a while.
const METRO_CLOSED_LINE := "El metro ya cerró, Alice."
const NEAR_LINE := "Hasta la farola naranja, Alice."

# =========================
# Audio
# =========================
@export_group("Opening song")
## Clara singing "Grito en voz baja" (Sonido): tracks and bars of the song
## she plays while Alice arrives. See ClaraOpeningSong: it plays straight
## through and only the guitar changes, in some bars.
@export_file("*.json") var opening_data: String = "res://audio/music/clara_v5/opening.json"
## The play-along arrows over the song (FollowAlong). Off since 2026-12-18
## (only looking and listening); the song still schedules the gap through
## it, unseen.
@export var follow_arrows: bool = false
@export_subgroup("Clara leaves the line")
## How long Alice listens before Clara stops, from the moment she is still and
## the box is closed: the gap closest to gap_wait, never before gap_wait_min
## or with fewer than gap_lines_min of Clara's lines heard, whatever part of
## the song she arrives at.
@export var gap_wait: float = 11.0
@export var gap_wait_min: float = 7.0
@export var gap_lines_min: int = 2
## Since round 4 (2026-12-19) Clara misses no note: in the first gap she
## stops on purpose and offers the line to the crowd: her hand goes still on
## the strings (no lift: seen from above it read as floating, round 6). The
## pause is told in grey captions in the
## subtitle bar (game_text keys), each from its time after she stops; then,
## from gap_captions_end, Alice's line.
@export var gap_captions: Array[String] = ["(Clara deja la frase al público)", "(Nadie canta)",
	"(Alice canta sin darse cuenta)"]
@export var gap_caption_times: PackedFloat32Array = PackedFloat32Array([0.0, 0.7, 1.4])
@export var gap_captions_end: float = 2.4
@export_subgroup("")
## Silence after Alice's phrase, still in the dark, before Clara speaks.
@export var first_gap_beat: float = 1.0
@export_subgroup("The instant")
## While Alice's voice is the only one in the first gap: the plaza goes dark
## around her (only her light), the ambience goes quiet and the camera comes
## closer. Back all at once after Clara's question. It starts
## instant_after_voice after Alice's voice comes in (the gap's hum_at):
## the second of night before it stays heard.
@export var instant_after_voice: float = 0.3
@export var instant_dark_time: float = 2.5
@export var instant_light_level: float = 0.6
@export var instant_ambience_db: float = -40.0
## Camera zoom, as a factor of the normal one, reached slowly.
@export var instant_zoom: float = 1.3
@export var instant_zoom_time: float = 7.0
## Back to the plaza: light, noise and camera.
@export var instant_back_time: float = 0.12
@export_subgroup("")
## While her voice is the one left in the first gap: notes rising from her
## head (Arte, animation "rise"; the fading is in the pixels). The bottom of
## the art goes this far from her feet (her crown, a little to one side).
@export var singing_notes: SpriteFrames = preload("res://global/effects/singing_notes.aseprite")
@export var singing_notes_offset: Vector2 = Vector2(5, -28)
## The voice gets louder as Alice gets closer to Clara.
@export var opening_far_db: float = -18.0
@export var opening_near_db: float = 0.0
@export var opening_far_distance: float = 900.0
@export var opening_near_distance: float = 200.0
## The band across the street of CutscenePoints/MelodyThought (centred on
## it): every way up from the metro crosses it.
@export var melody_thought_size: Vector2 = Vector2(1400, 40)

@export var night_ambience: AudioStream = preload("res://audio/ambience/plaza_night_crickets.ogg")
## The night never covers the music (Sonido): while music sounds (the Music
## bus over duck_threshold_db, or a sung or whistled clip of the scene) the
## Ambience bus goes duck_db lower, and back duck_hold seconds after the last
## of it. Not while Alice is still far from Clara: that has to sound far.
@export var duck_db: float = -6.0
@export var duck_threshold_db: float = -50.0
@export var duck_hold: float = 1.0
@export var duck_down_time: float = 1.5
@export var duck_up_time: float = 2.0

@export_group("Alice's big moment")
## Right after «¿Te sabes esa parte?», the light and the noise back
## (_alice_realises()): a beat, and she freezes (no hop: seen from above it
## read as floating, round 6).
@export var realise_delay: float = 0.3
## Still, no gesture (she is seen from behind), before «...¿Esa era yo?».
@export var still_time: float = 1.0
## Panic: one more of the crowd turns, a heartbeat, and she steps back
## toward the camera.
@export var heartbeat_one: AudioStream = preload("res://audio/sfx/heartbeat_one.ogg")
@export var step_back_distance: float = 6.0
@export var step_back_time: float = 0.35
## Two faster beats, the camera closes in on her, a hold, then the puzzle
## (which keeps its own heartbeat under it).
@export var heartbeat_two_fast: AudioStream = preload("res://audio/sfx/heartbeat_two_fast.ogg")
@export var panic_zoom: float = 1.15
@export var panic_zoom_time: float = 1.2
@export var panic_hold_time: float = 1.0
## Back to the normal camera when she turns away (alice_flees).
@export var panic_zoom_back_time: float = 1.0

@export_group("The flight")
## The first steps away from the crowd, before the player has her: the
## Marker2Ds under CutscenePoints/FleeRoute, in order (down the right of the
## fountain, then left to just below it), routed by CutsceneNav.
## She walks this slowly while the player reads Clara calling her back, and
## never goes so far that less than `flee_reserve` px of the way are left for
## the two thoughts (she walks those at the pace that ends the way with them).
@export var flee_slow_speed: float = 32.0
@export var flee_reserve: float = 80.0
## Into CutscenePoints/TooCloseZone (an Area2D round Clara and her
## listeners) she turns back ("No. Por ahí no."), to the last place she was
## out of it, in turn_back_time.
@export var turn_back_time: float = 0.4
## She sits where the player chooses, with Space (the one place where benches
## respond: only while she looks for one here): the SeatSpots under Seats,
## one per front-facing bench. On those not `sittable` (the two near the
## crowd) she says "Aquí no... Aquí me ven." and stays up. The scene's bench
## points (BENCH_POINTS) are set at AliceBench's bench and move with the
## seat she picks.
## If she has not sat in this long: a reminder and the camera shows her the
## nearest bench she may sit on (and again every time this long goes by).
@export var flee_hint_time: float = 50.0
@export var hint_look_time: float = 1.2

@export_group("On the bench")
## Clara playing the opening, softly, while she talks.
@export var soft_guitar: AudioStream = preload("res://audio/music/clara_guitar_loop.ogg")
@export var soft_guitar_db: float = -5.0
## Alice's first hum on the bench, over Clara's guitar: one turn of
## soft_guitar's loop long (Sonido), from this second of the loop on, so it
## waits for it, after at least bench_hum_wait. bench_hum_db is lower than
## the guitar because it goes through the SFX bus (0 dB) and the guitar
## through Music (-2 dB): she is 1 dB over it.
@export var bench_hum: AudioStream = preload("res://audio/music/clara_v5/bench_hum.ogg")
@export var bench_hum_db: float = -7.0
## Her voice starts 0.06 s into the clip and fits the chord at 1.10 (Sonido):
## 0.96 lands it there, give or take a frame (the position comes in steps).
@export var bench_hum_at: float = 0.96
@export var bench_hum_wait: float = 1.5
## The hum starts again on every turn of the loop, on that same chord, until
## the player moves on; then it fades out in this long.
@export var bench_hum_out_time: float = 1.5
## The camera looks this far below the bench, so the menus (middle of the
## screen) do not cover their faces.
@export var bench_camera_drop: float = 48.0
## Silences: Alice looking at the ground; before Clara arrives; the two of
## them sitting; a couple of chords; some bars of guitar.
@export var plaza_empties_time: float = 4.0
@export var nowhere_time: float = 4.0
@export var sitting_time: float = 2.5
@export var chords_time: float = 4.0
@export var bars_time: float = 5.0
## Clara's sitting frames are drawn for a lower seat: her art goes up this
## much while she is on the bench (her origin stays at the seat, for sorting).
@export var clara_seat_raise: float = 9.0

@export_group("The verse")
@export var rhythm_scene: PackedScene = preload("res://scenes/plaza_scene/rhythm/rhythm_game.tscn")
@export var bench_light_scene: PackedScene = preload("res://scenes/plaza_scene/rhythm/bench_light.tscn")
@export_file("*.json") var verse_chart: String = "res://audio/music/clara_v5/el_verso_v5.json"
## Ending B (round 5): after «...sin poder hablar» Alice's voice goes on
## with no words (a vocalise, in the verse's own files) over this stretch of
## the verse's clock: her mouth moves, no lyric shows.
@export var verse_vocalise: Vector2 = Vector2(152.47, 164.12)
## The silence after the guitar stops, and the look between the two thoughts.
@export var gap_silence_time: float = 3.0
@export var gap_look_time: float = 1.2
## "Alice abre la boca. No sale nada."
@export var voice_fails_time: float = 2.5
## The way back in when her voice fails: Clara's bridge, with two arrows
## coming in while she sings and the last one, alone, for Alice. Her answer
## and the last chorus share one clock (alice_and_chorus), so the guitar
## comes in on the beat.
@export_file("*.json") var clara_bridge: String = "res://audio/music/clara_v5/bridge_clara.json"
@export var bridge_arrow_times: Array[float] = [4.5, 5.45, 6.48]
@export_file("*.json") var alice_and_chorus: String = "res://audio/music/clara_v5/voice_fails_ending.json"
@export var polaroid_sfx: AudioStream = preload("res://audio/sfx/polaroid_photo.ogg")
@export var polaroid_db: float = -2.0
## While she sings the plaza goes dark: only Alice and her light, as if she
## were alone. The night tint goes to this and the street lamps go out.
@export var verse_dark_color: Color = Color(0.04, 0.04, 0.07, 1.0)
@export var verse_dark_time: float = 2.0
## After the song, still in the dark, before anyone speaks.
@export var after_song_time: float = 1.8
## How long the night takes to come back once Clara has said it.
@export var night_back_time: float = 6.0
## The bench guitar fades out this long before the verse starts on its own
## guitar lead-in.
@export var soft_guitar_out_time: float = 1.0
## One light for the two of them (BenchLight): on Alice while she sings with
## her eyes closed; when she opens them and sees Clara waiting, it moves this
## far towards holding both (1: all the way), and all the way when the guitar
## comes back.
## "...aquí estoy": the light goes back to Alice alone, this big (0..1).
@export_range(0.0, 1.0) var alone_answer_level: float = 0.45
@export_range(0.0, 1.0) var clara_waiting_level: float = 0.6

@export_group("The coin")
## A passer-by (Neighbours/StrollerCap) walks past in front of the bench,
## from CutscenePoints/PasserbyFrom to PasserbyTo, without stopping, and
## tosses a coin into Clara's gig bag (CoinSpot) on the way.
## The soft bag (Arte), open on the ground at CoinSpot while she is on the
## bench: "open" there, then gone when she picks it up (pack_sit).
@export var gig_bag_frames: SpriteFrames = preload("res://global/npcs/assets/clara_gig_bag.aseprite")
## Where in the bag the coin lands (the red lining, below the open flap).
@export var coin_in_bag_shift: Vector2 = Vector2(3, 0)
@export var coin_sfx: AudioStream = preload("res://audio/sfx/coin_in_guitar_case.ogg")
@export var coin_db: float = -13.0
@export var passerby_speed: float = 50.0
@export var coin_toss_time: float = 0.35
## From the coin to Clara's line, the passer-by still walking away.
@export var after_coin_time: float = 1.2

## Clara about to give the photo back, stopping, and the beat after it.
@export var hesitate_time: float = 2.0
## Clara packing up before "¿Te queda lejos tu casa?": a silence, with Alice
## looking at her while Clara zips the guitar into the bag (pack_sit).
@export var packing_time: float = 2.5

@export_group("The goodbye")
## Clara whistling as she leaves (Sonido): it moves away and dies out by
## itself, and outlasts her on screen.
@export var whistle_away_sfx: AudioStream = preload("res://audio/music/clara_v5/clara_whistle_away.ogg")
@export var whistle_db: float = 0.0
## Clara walks away at this speed while Alice watches her, and how long until
## Alice realises she does not know who sent her.
@export var clara_leaving_speed: float = 20.0
@export var watch_her_go_time: float = 1.5
## Her last steps, slow, so the whistle is heard going away.
@export var clara_whistling_speed: float = 20.0
## The camera moves this much towards her when Alice stands up.
@export var goodbye_camera_shift: Vector2 = Vector2(60, 0)
## While they talk after "¡Espera!", Alice's portrait covers the left of the
## screen and Clara's the right (from x 905): the camera keeps both of them
## right of this screen x (px), and the one on the right left of
## `pair_screen_right`. With no room for both, the left one wins.
@export var pair_screen_left: float = 340.0
@export var pair_screen_right: float = 840.0
@export var pair_frame_time: float = 0.8

@export_group("The closing")
## Before she walks off, Alice puts her headphones on for a moment and takes
## them down again. Off (the user's choice, 2026-12-17: it may read as a bug):
## she just stays closing_stay_time.
@export var headphones_gesture: bool = false
## The beat before it, how long they stay on, and the beat after it (the
## change itself is instant).
@export var headphones_before_time: float = 1.5
@export var headphones_on_time: float = 2.0
@export var headphones_after_time: float = 1.0
@export var closing_stay_time: float = 2.0
## The beat before "Clara.", turned to where she went.
@export var turn_to_her_time: float = 0.8
## This near the metro (CutscenePoints/MetroMouth, in front of its mouth and
## where she came up) she turns back.
@export var metro_radius: float = 70.0
## After this long walking round: NEAR_LINE and the camera shows the way out
## for a moment (again every time this long goes by), this far into the
## plaza from it, so the camera does not look past the edge of the map.
@export var wander_hint_time: float = 30.0
@export var exit_look_shift: Vector2 = Vector2(140, -10)
## The street lamp at the way out (LightsContainer/StreetLamps/<name>):
## warmer and brighter than the rest, "this way". When she gets control back
## the camera goes to it for a moment (exit_lamp_look_time).
@export var exit_lamp_name: String = "StreetLamp18"
@export var exit_lamp_color: Color = Color(1.0, 0.45, 0.12)
@export var exit_lamp_energy: float = 1.5
@export var exit_lamp_look_time: float = 1.5
@export var closing_steps_time: float = 1.5
@export var closing_dark_time: float = 2.5
## Off for now (the user's choice): a hum of hers while she walks, the last
## thing to fade. To bring it back, set the clip here.
@export var closing_hum: AudioStream
@export var closing_hum_db: float = -9.0
@export var closing_hum_out_time: float = 2.5
## Silence over black before demo_end and its song.
@export var closing_silence_time: float = 2.0
@export_group("")

## FLEEING and LEAVING: the player has Alice (to the bench, out of the plaza).
enum Stage { WAITING, MEETING, FLEEING, VERSE, QUESTION, GOODBYE, ENDING, LEAVING }

## She sat down on the far bench; she reached the way out to El Refugio.
signal bench_reached
signal plaza_left

var _stage: Stage = Stage.WAITING
var _edge_touches: int = 0
## Alice is walking by _stroll(); off, she stops.
var _strolling: bool = false
## Px of the way still ahead of her.
var _stroll_left: float = 0.0
## 0 until the two thoughts of the flight: before them she only drifts away.
var _flee_hurry_speed: float = 0.0
var _camera_moving: bool = false
var _clara_standing_up: bool = false
var _clara_leaving: bool = false
var _pending_thoughts: Array[String] = []
var _opening: ClaraOpeningSong
## Night tint and lamp energies, to bring them back after the verse.
var _night_color: Color
var _lamp_energy: Dictionary = {}
var _light: BenchLight
## The instant (_the_instant()): what comes back after it.
## The Ambience bus as the scene found it; left so on exit.
var _ambience_db: float = 0.0
## The scene moves the bus itself (the instant, the closing): no ducking.
var _ambience_held: bool = false
var _ducked: bool = false
var _music_heard_at: float = -INF
var _duck_tween: Tween
## Sung or whistled clips that go through SFX (_musical()).
var _musical_sfx: Array[AudioStreamPlayer] = []
var _camera_zoom: Vector2 = Vector2.ZERO
var _zoom_tween: Tween
## Alice's hum on the bench goes round while this is on.
var _humming: bool = false
## The choice of the second gap.
var _keeps_singing: bool = false
## While the player has her: the last place she was clear of where she must
## not go (she is walked back there), and when the camera next shows her
## the way.
var _last_safe: Vector2
var _hint_at: float = INF
var _quiet_until: float = 0.0
## Seats she tried that are not hers to take. _bench_shift: from
## AliceBench's bench to the one she sat on; it moves every point in
## BENCH_POINTS.
var _benches_refused: Dictionary = {}
var _bench_shift: Vector2 = Vector2.ZERO
var _seen_here_waiting: bool = false
## The last listener walked off when Alice sat (she was in view).
var _blonde_gone: bool = false
## Clara is back at the bench: her walk off from the song is over.
var _clara_back: bool = false
## Where Clara comes in from, and goes off to, out of the bench's view.
var _clara_way_in: Vector2
var _clara_gone_at: Vector2
var _melody_trigger: ThoughtTrigger
## The passer-by's coin, at Clara's feet until she gets up.
var _coin: Sprite2D
var _gig_bag: AnimatedSprite2D
## Alice's eyes are closed (the hum and the first part of the verse).
var _eyes_closed: bool = false
## SpriteFrames by how she carries the guitar (_clara_carries()).
var _clara_frames: Dictionary[String, SpriteFrames] = {}
## Clara's last whistle; freed by itself when it ends.
var _whistle_away: AudioStreamPlayer

# =========================
# Nodes
# =========================
@onready var player: Player = $MiddleLayer/Player
@onready var map_boundaries: Node2D = $MapBoundaries
@onready var cutscene_nav: CutsceneNav = $CutsceneNav
@onready var points: Node2D = $CutscenePoints
@onready var seats: Node2D = $Seats
@onready var way_out: ExitArea = $WayOut
@onready var too_close_zone: Area2D = $CutscenePoints/TooCloseZone
@onready var clara: WalkingNPC = $MiddleLayer/NPCS/Clara
@onready var audience: Node2D = $MiddleLayer/NPCS/Audience
@onready var listener_blonde: WalkingNPC = $MiddleLayer/NPCS/Audience/ListenerBlonde
## The people of the day plaza: all of them hidden, except StrollerCap, who
## comes by with the coin.
@onready var neighbours: Node2D = $MiddleLayer/NPCS/Neighbours
@onready var passerby: WalkingNPC = $MiddleLayer/NPCS/Neighbours/StrollerCap
@onready var night_filter: CanvasModulate = $LightsContainer/NightFilter
@onready var street_lamps: Node2D = $LightsContainer/StreetLamps

# =========================
# Setup
# =========================
## v5's night sounds (Sonido): plaza_night.ogg with crickets, a soft wind
## and far-off cars, swapped into SceneAudio here, before its own _ready
## starts it.
func _enter_tree() -> void:
	if night_ambience:
		($SceneAudio as SceneAudio).ambience = night_ambience

func _ready() -> void:
	_ambience_db = AudioServer.get_bus_volume_db(_ambience_bus())
	Dialogic.signal_event.connect(_on_dialogic_signal)
	Dialogic.VAR.set_variable(CLARA_NAME_VARIABLE, tr(CLARA_UNKNOWN_NAME))
	# Opened on its own (F6) she has picked up nothing: dress her as she left
	# home. In the game she cannot get here without these.
	if GameManager.collected_items.is_empty():
		for item_id in GameManager.missing_prep_items:
			GameManager.add_item(item_id)
	# She lost her phone: the headphones stay around her neck until the closing.
	GameManager.set_headphones_on_head(false)
	_setup_map_edges()
	for seat in _seats():
		seat.chosen.connect(_on_bench_chosen)
	_light_the_way_out()
	_set_the_stage()
	_hide_neighbours()
	_add_melody_thought()
	_start_opening_song()
	_arrive()

## Alice arrives at the Marker2D under SpawnPoints that the previous scene
## asked for (GameManager.take_spawn_point()); by default FromMetro, where
## she walks up out of the metro entrance (SpawnPoint.walk_in). Once she is
## up, she hears the music.
func _arrive() -> void:
	var point_name := GameManager.take_spawn_point()
	if point_name.is_empty():
		point_name = "FromMetro"
	var point := get_node_or_null("SpawnPoints/" + point_name) as Marker2D
	if point:
		await SpawnPoint.arrive(player, point, Vector2.UP)
	if _stage == Stage.WAITING:
		ThoughtBox.say(MUSIC_THOUGHTS)

## Halfway to the music. It waits for "¿Música?" if that is still up.
func _add_melody_thought() -> void:
	_melody_trigger = preload("res://global/thought_trigger.tscn").instantiate()
	_melody_trigger.thought_lines.assign(MELODY_THOUGHTS)
	_melody_trigger.wait_for_current = true
	var band := RectangleShape2D.new()
	band.size = melody_thought_size
	(_melody_trigger.get_node("CollisionShape2D") as CollisionShape2D).shape = band
	add_child(_melody_trigger)
	_melody_trigger.global_position = _point("MelodyThought")

## Clara plays standing, facing the plaza; the crowd looks at her.
func _set_the_stage() -> void:
	_build_clara_frames()
	clara.sprite.play("play_stand")
	listener_blonde.face_direction(Vector2.UP)
	for listener in audience.get_children():
		if not listener is WalkingNPC:
			_face(listener, clara.global_position)

## The neighbours are only seen once the night comes back after the song.
func _hide_neighbours() -> void:
	for neighbour in neighbours.get_children():
		_set_npc_active(neighbour, false)

func _point(point_name: String) -> Vector2:
	var at := (points.get_node(point_name) as Marker2D).global_position
	return at + _bench_shift if point_name in BENCH_POINTS else at

# =========================
# Map edges
# =========================
## The BoundaryAreas in the scene carry the arrival line; each touch gets
## the line for the moment from _edge_line(). "interacted" fires before the
## edge reads thought_lines, so swapping them here is in time.
func _setup_map_edges() -> void:
	for edge in map_boundaries.get_children():
		if edge is BoundaryArea:
			edge.interacted.connect(_on_edge_touched.bind(edge))

func _on_edge_touched(edge: BoundaryArea) -> void:
	_edge_touches += 1
	edge.thought_lines.assign([_edge_line(edge)])

func _edge_line(edge: BoundaryArea) -> String:
	match _stage:
		Stage.FLEEING:
			return FLEE_EDGE_LINE
		Stage.LEAVING:
			return METRO_CLOSED_LINE if edge.name == "BoundaryEntry" else NEAR_LINE
	return EDGE_SECOND_LINE if _edge_touches % 2 == 0 else ARRIVAL_EDGE_LINE

# =========================
# Opening song
# =========================
## Its own player (not SoundManager's music) because the scene needs to know
## where it is, for the wrong note, and to fade it with Alice's distance.
func _start_opening_song() -> void:
	_opening = ClaraOpeningSong.new()
	add_child(_opening)
	_update_opening_volume()
	_opening.start(opening_data)

func _exit_tree() -> void:
	if _duck_tween:
		_duck_tween.kill()
	AudioServer.set_bus_volume_db(_ambience_bus(), _ambience_db)

# =========================
# The night under the music
# =========================
func _ambience_bus() -> int:
	return AudioServer.get_bus_index(&"Ambience")

## A clip that counts as music for the ducking.
func _musical(sound: AudioStreamPlayer) -> AudioStreamPlayer:
	if sound:
		_musical_sfx.append(sound)
	return sound

func _music_sounding() -> bool:
	var music := AudioServer.get_bus_index(&"Music")
	if AudioServer.get_bus_peak_volume_left_db(music, 0) > duck_threshold_db:
		return true
	_musical_sfx.assign(_musical_sfx.filter(func(p) -> bool: return is_instance_valid(p)))
	return _musical_sfx.any(func(p: AudioStreamPlayer) -> bool: return p.playing)

func _duck_ambience() -> void:
	if _ambience_held or _stage == Stage.WAITING:
		return
	if _music_sounding():
		_music_heard_at = _now()
	var duck := _now() - _music_heard_at < duck_hold
	if duck != _ducked:
		_ducked = duck
		_move_ambience(_ambience_target(), duck_down_time if duck else duck_up_time)

## Where the bus goes now: lower if music sounds.
func _ambience_target() -> float:
	return _ambience_db + (duck_db if _ducked else 0.0)

func _move_ambience(db: float, time: float) -> void:
	if _duck_tween:
		_duck_tween.kill()
	var bus := _ambience_bus()
	_duck_tween = create_tween()
	_duck_tween.tween_method(func(v: float) -> void: AudioServer.set_bus_volume_db(bus, v),
		AudioServer.get_bus_volume_db(bus), db, maxf(time, 0.01))

func _process(_delta: float) -> void:
	_duck_ambience()
	if _stage == Stage.WAITING:
		_update_opening_volume()

func _update_opening_volume() -> void:
	var distance := player.global_position.distance_to(clara.global_position)
	var k := inverse_lerp(opening_far_distance, opening_near_distance, distance)
	_opening.volume_db = lerpf(opening_far_db, opening_near_db, clampf(k, 0.0, 1.0))

## Alice listens, with the lyrics below (SongSubtitles). Two or three lines
## later (gap_wait) Clara stops, singing and playing: what is left is
## Alice's voice, and the subtitle turns hers. The plaza goes dark around her
## (_the_instant()) and stays so, through a beat of silence, until Clara asks
## (caught). FollowAlong chooses and schedules the gap; its arrows only
## show with follow_arrows.
func _follow_the_song() -> void:
	var follow := FollowAlong.new()
	follow.lanes_shown = follow_arrows
	follow.gap_wait = gap_wait
	follow.gap_wait_min = gap_wait_min
	follow.gap_lines_min = gap_lines_min
	add_child(follow)
	follow.setup(_opening)
	_look_at_clara(3.0)
	if not follow.follow_to_gap(false):
		follow.queue_free()
		_opening.fade_to(ClaraOpeningSong.SILENT_DB, 1.0)
		_clara_hand_still("play_stand")
		return
	var subtitles := SongSubtitles.new()
	subtitles.low = not follow_arrows
	for i in mini(gap_captions.size(), gap_caption_times.size()):
		subtitles.captions.append({"at": gap_caption_times[i], "text": gap_captions[i]})
	subtitles.captions_end = gap_captions_end
	add_child(subtitles)
	subtitles.setup(_opening, opening_data,
		_voice(CLARA_CHARACTER, Dialogic.VAR.get_variable(CLARA_NAME_VARIABLE)),
		_voice(ALICE_CHARACTER, ALICE_NAME))
	await _opening.gap_started
	# Clara stops and leaves the line to the crowd; nobody sings, and then
	# Alice does: the camera goes to her with her voice.
	var gap := _opening.current_gap()
	_clara_offers_the_line()
	await _until_song_clock(float(gap.get("hum_at", 0.0)))
	_look_back_at_alice()
	var notes := _notes_over_alice()
	_the_instant()
	await _opening.gap_ended
	if notes:
		notes.queue_free()
	follow.leave()
	get_tree().create_timer(1.0).timeout.connect(follow.queue_free)
	await get_tree().create_timer(first_gap_beat).timeout

## Only Alice and her voice: the night goes almost black but for her light,
## the ambience (the crowd's murmur in it) goes quiet and the camera comes
## closer, slowly. _the_plaza_comes_back() undoes it at once.
func _the_instant() -> void:
	await get_tree().create_timer(instant_after_voice).timeout
	_night_color = night_filter.color
	var tween := create_tween().set_parallel()
	tween.tween_property(night_filter, "color", verse_dark_color, instant_dark_time)
	tween.tween_property(street_lamps, "modulate:a", 0.0, instant_dark_time)
	for light in street_lamps.find_children("*", "PointLight2D", true, false):
		_lamp_energy[light] = light.energy
		tween.tween_property(light, "energy", 0.0, instant_dark_time)
	_ambience_held = true
	_move_ambience(_ambience_db + instant_ambience_db, instant_dark_time)
	_light = bench_light_scene.instantiate()
	add_child(_light)
	_light.setup(player.global_position, player.global_position)
	_light.focus_alice(instant_light_level)
	while _camera_moving:
		await get_tree().process_frame
	var camera := get_viewport().get_camera_2d()
	if camera:
		_camera_zoom = camera.zoom
		_zoom_tween = create_tween()
		_zoom_tween.tween_property(camera, "zoom", _camera_zoom * instant_zoom, instant_zoom_time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## [signal arg="plaza_back"], right after Clara's question: light and noise
## all at once, and a couple of the crowd already turned to Alice.
func _the_plaza_comes_back() -> void:
	if _zoom_tween:
		_zoom_tween.kill()
	var camera := get_viewport().get_camera_2d()
	if camera and _camera_zoom != Vector2.ZERO:
		camera.zoom = _camera_zoom
	# Back where the ducking would have it, fast but not in one frame (a click).
	_ducked = _music_sounding()
	_move_ambience(_ambience_target(), instant_back_time)
	_ambience_held = false
	_restore_night(instant_back_time)
	_crowd_turns()

## She heard herself. Surprise (frozen), stillness, panic (one
## more turns, a heartbeat, a step back), then two faster beats and the
## camera closes in before the puzzle. Guion's beats, round 5.
func _alice_realises() -> void:
	await _pause(realise_delay)
	await _think(SURPRISE_THOUGHTS)
	await _pause(still_time)
	await _think(STILL_THOUGHTS)
	_face(audience.get_node("ListenerMan"), player.global_position)
	if heartbeat_one:
		SoundManager.play_sfx(heartbeat_one)
	# Back toward the camera, still facing the crowd.
	player.play_animation_backwards("walk_back", "idle_back")
	var step := create_tween()
	step.tween_property(player, "global_position:y", player.global_position.y + step_back_distance,
		step_back_time)
	await step.finished
	player.face_direction(Vector2.UP)
	await _think(PANIC_THOUGHTS)
	if heartbeat_two_fast:
		SoundManager.play_sfx(heartbeat_two_fast)
	var camera := get_viewport().get_camera_2d()
	if camera:
		if _camera_zoom == Vector2.ZERO:
			_camera_zoom = camera.zoom
		_zoom_tween = create_tween()
		_zoom_tween.tween_property(camera, "zoom", _camera_zoom * panic_zoom, panic_zoom_time) \
			.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	await player.pan_camera_to(player.global_position, panic_zoom_time)
	await _pause(panic_hold_time)

## When she turns away: the camera as it was, on her.
func _panic_camera_back() -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null or _camera_zoom == Vector2.ZERO:
		return
	if _zoom_tween:
		_zoom_tween.kill()
	_zoom_tween = create_tween()
	_zoom_tween.tween_property(camera, "zoom", _camera_zoom, panic_zoom_back_time) \
		.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	player.reset_camera(panic_zoom_back_time)

## On the player (it moves with her), over her own sprite.
func _notes_over_alice() -> AnimatedSprite2D:
	if singing_notes == null or not singing_notes.has_animation(&"rise"):
		return null
	var notes := AnimatedSprite2D.new()
	notes.sprite_frames = singing_notes
	notes.centered = false
	var size := singing_notes.get_frame_texture(&"rise", 0).get_size()
	notes.position = singing_notes_offset - Vector2(size.x * 0.5, size.y)
	notes.z_index = 1
	player.add_child(notes)
	notes.play(&"rise")
	return notes

## Clara stops playing and leaves the line to the crowd: her art has no
## open-hand frame, so the gesture is the strumming stopping, her hand still
## on the strings.
func _clara_offers_the_line() -> void:
	_clara_hand_still("play_stand")

## Until the song (song_clock()) gets to `time`.
func _until_song_clock(time: float) -> void:
	while _opening.playing and _opening.song_clock() < time:
		await get_tree().process_frame

## Names and colours over a sung stretch's lyrics, as in the opening:
## `singer` for the whole song, and the sections named after a singer
## ("alice", "clara", as in voice_fails_ending) for theirs.
func _give_voices(song: RhythmGame, singer: String) -> void:
	var clara_voice := _voice(CLARA_CHARACTER, Dialogic.VAR.get_variable(CLARA_NAME_VARIABLE))
	var alice_voice := _voice(ALICE_CHARACTER, ALICE_NAME)
	song.voice = clara_voice if singer == CLARA_CHARACTER else alice_voice
	song.voices = {"clara": clara_voice, "alice": alice_voice}

## {name, color} for SongSubtitles.
func _voice(character_path: String, voice_name: String) -> Dictionary:
	var character := load(character_path) as DialogicCharacter
	var color: Color = character.color if character else Color.WHITE
	return {"name": voice_name, "color": color}

func _look_at_clara(time: float) -> void:
	_camera_moving = true
	await player.pan_camera_to(clara.global_position + Vector2(0, 30), time)
	_camera_moving = false

## Waits for a pan still going: two at once would fight over the camera.
func _look_back_at_alice() -> void:
	while _camera_moving:
		await get_tree().process_frame
	await player.reset_camera(0.8)

# =========================
# 1. Llegada a la plaza
# =========================
func _physics_process(_delta: float) -> void:
	if player.is_control_locked:
		return
	match _stage:
		Stage.WAITING:
			if _clara_on_screen():
				_meet_clara()
		Stage.FLEEING:
			_watch_the_flight()
		Stage.LEAVING:
			_watch_the_way_out()

func _clara_on_screen() -> bool:
	var on_screen := get_viewport().get_canvas_transform() * clara.global_position
	var rect := get_viewport().get_visible_rect().grow_individual(
		-CLARA_SEEN_MARGIN.x, -CLARA_SEEN_MARGIN.y, -CLARA_SEEN_MARGIN.x, -CLARA_SEEN_MARGIN.y)
	return rect.has_point(on_screen)

## The whole scene, in order.
func _meet_clara() -> void:
	_stage = Stage.MEETING
	player.lock_control()
	_melody_trigger.set_deferred("monitoring", false)
	_opening.fade_to(opening_near_db, 1.2)
	await player.pan_camera_to(clara.global_position + Vector2(0, 30), 1.2)
	await _talk("arrival")
	await _think(ARRIVAL_THOUGHTS)
	_look_back_at_alice()
	await _walk_player(_point("CrowdEdge"))
	player.face_direction(Vector2.UP)
	await _talk("follow")
	if _opening.has_groups():
		await _follow_the_song()
	await _talk("caught")
	await _alice_realises()
	await _talk("caught_reply")
	await _flee_to_bench()
	await _alone_on_the_bench()
	await _clara_comes_over()
	await _a_shared_moment()
	await _the_verse()
	await _after_the_song()
	await _the_coin()
	await _the_photo()
	await _the_way_home()
	await _the_goodbye()
	await _the_closing()

# =========================
# 2. El hueco / La huida
# =========================
## "Un par de personas del publico se giran hacia Alice": not the whole crowd.
func _crowd_turns() -> void:
	listener_blonde.face_direction(player.global_position - listener_blonde.global_position)
	_face(audience.get_node("ListenerWoman"), player.global_position)

## She turns round as soon as her own box closes ([signal
## arg="alice_flees"]): Clara's line comes with Alice already walking away.
## The player reads at their own pace, so until her thoughts start she only
## drifts off, keeping enough of the way for them.
func _alice_flees() -> void:
	_look_back_at_alice()
	_flee_hurry_speed = 0.0
	_stroll(_route_through(_flee_route()), _flee_speed)

func _flee_speed(left: float) -> float:
	if _flee_hurry_speed <= 0.0:
		return flee_slow_speed * clampf((left - flee_reserve) / 40.0, 0.0, 1.0)
	return _flee_hurry_speed

## Seconds these thoughts are up, one after the other (ThoughtBox.say).
func _thoughts_time(lines: Array[String]) -> float:
	var time := 0.0
	for line in lines:
		time += THOUGHT_BASE_TIME + tr(line).length() * THOUGHT_CHAR_TIME
	return time

## She thinks it while she walks the rest of the flee route; then the player has
## her and takes her to the far bench (_watch_the_flight()).
func _flee_to_bench() -> void:
	_flee_hurry_speed = maxf(_stroll_left / _thoughts_time(FLEE_THOUGHTS), flee_slow_speed)
	await _think(FLEE_THOUGHTS)
	_strolling = false
	await get_tree().process_frame
	_last_safe = player.global_position
	_offer_seats(true)
	_hint_at = _now() + flee_hint_time
	_stage = Stage.FLEEING
	player.unlock_control()
	_flight_thoughts()
	await bench_reached

func _flight_thoughts() -> void:
	await _think(AWAY_THOUGHTS)

## Every physics frame while the player has her looking for a bench.
func _watch_the_flight() -> void:
	var at := player.global_position
	if _in_zone(too_close_zone, at):
		_turn_back(NOT_THAT_WAY_LINE)
		return
	_last_safe = at
	if _now() >= _hint_at:
		_hint_at = _now() + flee_hint_time
		_remind_to_sit()

## "Necesito sentarme en algún sitio...", and the camera shows the nearest
## bench she may sit on.
func _remind_to_sit() -> void:
	ThoughtBox.say(SIT_REMINDER_THOUGHTS)
	_show_the_way(_front_of(_nearest_free_seat()))

## In front of the bench she sits on, on the paving, a step down from the seat.
func _bench_front() -> Vector2:
	return Vector2(_point("AliceBench").x, _point("ClaraBenchFront").y)

## The same place for any seat.
func _front_of(seat: SeatSpot) -> Vector2:
	var seat_at := (points.get_node("AliceBench") as Marker2D).global_position
	var front := (points.get_node("ClaraBenchFront") as Marker2D).global_position
	return seat.sit_point() + Vector2(0, front.y - seat_at.y)

## Whether `at` (her feet) is inside the zone's shapes (rectangles or
## circles). Tested on the point and not with overlaps_body(): that one is a
## physics step late, so the place she is walked back to could already be
## inside, and she would be walked back there for ever.
func _in_zone(zone: Area2D, at: Vector2) -> bool:
	for child in zone.get_children():
		var shape_node := child as CollisionShape2D
		if shape_node == null or shape_node.disabled:
			continue
		var local := shape_node.global_transform.affine_inverse() * at
		if shape_node.shape is RectangleShape2D:
			var size := (shape_node.shape as RectangleShape2D).size
			if Rect2(-size * 0.5, size).has_point(local):
				return true
		elif shape_node.shape is CircleShape2D:
			if local.length() <= (shape_node.shape as CircleShape2D).radius:
				return true
	return false

## The flee route's points, in order.
func _flee_route() -> PackedVector2Array:
	var route := PackedVector2Array()
	for marker in points.get_node("FleeRoute").get_children():
		if marker is Marker2D:
			route.append((marker as Marker2D).global_position)
	return route

func _seats() -> Array[SeatSpot]:
	var found: Array[SeatSpot] = []
	for child in seats.get_children():
		if child is SeatSpot:
			found.append(child)
	return found

## The seat the scene's points are set at (its SitPoint on AliceBench).
func _default_seat() -> SeatSpot:
	var seat_at := (points.get_node("AliceBench") as Marker2D).global_position
	for seat in _seats():
		if seat.sit_point().distance_to(seat_at) < 1.0:
			return seat
	return null

## The nearest seat she may take.
func _nearest_free_seat() -> SeatSpot:
	var best: SeatSpot = _default_seat()
	for seat in _seats():
		if seat.sittable and (best == null or player.global_position.distance_to(seat.global_position)
				< player.global_position.distance_to(best.global_position)):
			best = seat
	return best

## Clara and her listeners, as they stand.
func _crowd() -> Array[WalkingNPC]:
	var people: Array[WalkingNPC] = [clara]
	for listener in audience.get_children():
		if listener is WalkingNPC and listener.visible:
			people.append(listener)
	return people

## The listeners with no walk cycle (BaseNPC), as they stand.
func _bystanders() -> Array[Node2D]:
	var people: Array[Node2D] = []
	for listener in audience.get_children():
		if listener is Node2D and not listener is WalkingNPC and listener.visible:
			people.append(listener)
	return people

## "[Espacio] Sentarse" on every seat, only while she looks for one.
func _offer_seats(on: bool) -> void:
	for seat in _seats():
		seat.offer(on)

func _on_bench_chosen(seat: SeatSpot) -> void:
	if _stage != Stage.FLEEING:
		return
	if seat.sittable:
		_bench_shift = seat.sit_point() - (points.get_node("AliceBench") as Marker2D).global_position
		_sit_down_alone()
		return
	_benches_refused[seat] = true
	_seen_here()

## "Aquí no... Aquí me ven.", after any thought on screen (cutting a cloud
## mid-line breaks Dialogic).
func _seen_here() -> void:
	if _seen_here_waiting:
		return
	_seen_here_waiting = true
	await _thoughts_gone()
	_seen_here_waiting = false
	if _stage == Stage.FLEEING:
		ThoughtBox.say([SEEN_HERE_LINE])

## "Aquí no me ve nadie." She steps back onto the seat (as Clara does) and
## sits. The plaza, behind her, off screen: Clara and her listeners go.
func _sit_down_alone() -> void:
	_stage = Stage.MEETING
	player.lock_control()
	_offer_seats(false)
	await _walk_player(_bench_front())
	await _thoughts_gone()
	_think(HIDDEN_THOUGHTS)
	_seat_on_bench(player, true)
	player.face_direction(Vector2.DOWN)
	player.play_animation_backwards("walk_front", "idle_front")
	var step := create_tween()
	step.tween_property(player, "global_position", _point("AliceBench"), BENCH_STEP_TIME)
	await step.finished
	# Facing right first: the seated poses are drawn turned to Clara.
	player.face_direction(Vector2.RIGHT)
	player.play_animation("sit_down", "idle_front")
	await _look_at_bench(1.2)
	await _thoughts_gone()
	_opening.stop()
	# Clara comes and goes on the bench's own path, out of its view.
	var front := _bench_front()
	_clara_way_in = _offstage(front, _point("ClaraEntry"))
	_clara_gone_at = _offstage(front, _point("ClaraGone"))
	# Whoever is out of view goes at once; whoever she can see walks off.
	for npc in _crowd():
		if _on_screen(npc):
			_slip_away(npc)
		elif npc != listener_blonde:
			_set_npc_active(npc, false)
	for npc in _bystanders():
		if _on_screen(npc):
			_step_off(npc)
		else:
			_set_npc_active(npc, false)
	bench_reached.emit()

## Someone of the crowd in view when she sits (a bench near them): walks off
## along the paving, out of view, and is gone.
func _slip_away(npc: WalkingNPC) -> void:
	if npc == clara:
		_clara_carries("hand_")
	if npc == listener_blonde:
		_blonde_gone = true
	await _walk_npc(npc, _offstage(npc.global_position, npc.global_position))
	if npc != clara or not _clara_back:
		_set_npc_active(npc, false)

## A listener with no walk cycle (BaseNPC: one sprite-sheet column) leaves
## the same way: along the paving, out of view, with a small bob per step
## and the sprite turned to where it goes. Then it is gone.
func _step_off(npc: Node2D) -> void:
	var sprite := npc.get_node_or_null("Sprite2D") as Sprite2D
	var route := cutscene_nav.route(npc.global_position, _offstage(npc.global_position, npc.global_position), true)
	var bob: Tween = null
	if sprite:
		var rest := sprite.offset.y
		bob = create_tween().set_loops()
		bob.tween_property(sprite, "offset:y", rest - BYSTANDER_BOB, BYSTANDER_STEP_TIME * 0.5)
		bob.tween_property(sprite, "offset:y", rest, BYSTANDER_STEP_TIME * 0.5)
	for i in range(1, route.size()):
		var leg := route[i] - npc.global_position
		if sprite and absf(leg.x) > 0.5:
			sprite.flip_h = leg.x < 0.0
		var tween := create_tween()
		tween.tween_property(npc, "global_position", route[i], leg.length() / BYSTANDER_SPEED)
		await tween.finished
	if bob:
		bob.kill()
	_set_npc_active(npc, false)

## What the camera shows now, in world coordinates.
func _view_rect() -> Rect2:
	return get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()

func _point_on_screen(at: Vector2) -> bool:
	return _view_rect().grow(30.0).has_point(at)

## A walkable place on `at`'s row just out of view, on the side of `toward`
## (further out if something stands there, like the fountain; the other
## side if that one has no room). For people who come and go while the
## camera stays on the bench.
func _offstage(at: Vector2, toward: Vector2) -> Vector2:
	var view := _view_rect()
	var first := -1.0 if toward.x < view.get_center().x else 1.0
	for side: float in [first, -first]:
		for step in OFFSTAGE_TRIES:
			var x := view.position.x - OFFSTAGE_MARGIN * (step + 1) if side < 0.0 \
				else view.end.x + OFFSTAGE_MARGIN * (step + 1)
			var spot := cutscene_nav.closest(Vector2(x, at.y))
			var outside := spot.x < view.position.x if side < 0.0 else spot.x > view.end.x
			if outside and not _point_on_screen(spot):
				return spot
	return toward

## Where she must not go: walked back to the last place she was clear of it,
## thinking `line` on the way (not again if she keeps trying: only after
## TURN_BACK_QUIET seconds).
func _turn_back(line: String) -> void:
	var stage := _stage
	player.lock_control()
	if _now() >= _quiet_until:
		ThoughtBox.say([line])
	_quiet_until = _now() + TURN_BACK_QUIET
	var back := _last_safe - player.global_position
	if back.length() > 0.5:
		var suffix := player.get_direction_suffix(back)
		player.play_animation("walk_" + suffix, "idle_" + suffix)
		var tween := create_tween()
		tween.tween_property(player, "global_position", _last_safe, turn_back_time)
		await tween.finished
		player.face_direction(back)
	player.update_interaction_detector_position()
	if _stage == stage:
		player.unlock_control()

## The camera goes to `place` for a moment and back: where she was looking for.
func _show_the_way(place: Vector2) -> void:
	var stage := _stage
	player.lock_control()
	await player.pan_camera_to(_framed(place), hint_look_time)
	await _pause(hint_look_time)
	await player.reset_camera(hint_look_time)
	if _stage == stage:
		player.unlock_control()

## `point` moved just enough for the view around it to stay inside the
## camera's limits: pan_camera_to() moves the camera's offset, which the
## limits do not hold (a bench by the map's edge showed the grey outside).
func _framed(point: Vector2) -> Vector2:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return point
	var half := get_viewport().get_visible_rect().size / camera.zoom * 0.5
	return Vector2(
		clampf(point.x, camera.limit_left + half.x, maxf(camera.limit_right - half.x, camera.limit_left + half.x)),
		clampf(point.y, camera.limit_top + half.y, maxf(camera.limit_bottom - half.y, camera.limit_top + half.y)))

func _now() -> float:
	return Time.get_ticks_msec() / 1000.0

# =========================
# 3. La banca
# =========================
func _look_at_bench(time: float) -> void:
	var middle := (_point("AliceBench") + _point("ClaraBenchSeat")) * 0.5
	await player.pan_camera_to(_framed(middle + Vector2(0, bench_camera_drop)), time)

func _pause(time: float) -> void:
	await get_tree().create_timer(time).timeout

func _alone_on_the_bench() -> void:
	await _think(SECRET_THOUGHTS)
	await _talk("bench")
	await _think(SHAME_THOUGHTS)
	_last_listener_leaves()
	await _pause(plaza_empties_time)
	await _think(NOWHERE_THOUGHTS)
	await _pause(nowhere_time)

## "La plaza se vacía": the last one of the crowd crosses the far side.
func _last_listener_leaves() -> void:
	if _blonde_gone:
		return
	var from := _point("CrowdLeavesFrom")
	var to := _point("CrowdLeavesTo")
	# Another bench: she never appears or vanishes in view.
	if _point_on_screen(from):
		from = _offstage(from, from)
	if _point_on_screen(to):
		to = _offstage(to, to)
	listener_blonde.global_position = from
	await _walk_npc(listener_blonde, to)
	_set_npc_active(listener_blonde, false)

## She stops in front of the bench and asks; she only sits once Alice says so.
func _clara_comes_over() -> void:
	_set_npc_active(clara, true)
	_clara_carries("hand_")
	_clara_back = true
	clara.global_position = _clara_way_in
	await _walk_clara(_point("ClaraBenchFront"))
	_face(clara, player.global_position)
	await _pause(0.6)
	await _talk("taken")
	await _clara_sits_down()
	await _pause(sitting_time)
	await _talk("sits")
	await _think_pending()
	await _talk("found")
	await _clara_tries_chords()
	await _talk("as_you_play")

# =========================
# 4. Un momento compartido
# =========================
func _clara_plays_softly() -> void:
	clara.sprite.play("play_sit")
	SoundManager.set_music(soft_guitar, soft_guitar_db)

func _clara_tries_chords() -> void:
	_clara_plays_softly()
	await _pause(chords_time)
	SoundManager.set_music(null)
	clara.sprite.play("sit_hold_look")
	await _pause(0.8)

## How Clara carries her guitar on foot: "hand_", "shoulder_" or "" (as on
## the bench and singing). Those tags of clara.aseprite become the plain
## idle_*/walk_* that WalkingNPC asks for. There is no back view: it falls back
## to the side.
func _clara_carries(prefix: String) -> void:
	clara.frames = _clara_frames[prefix]

func _build_clara_frames() -> void:
	var source := clara.frames
	for prefix: String in ["", "hand_", "shoulder_"]:
		var made := SpriteFrames.new()
		made.remove_animation(&"default")
		for tag in source.get_animation_names():
			if not tag.begins_with(prefix):
				continue
			var anim := tag.trim_prefix(prefix)
			made.add_animation(anim)
			made.set_animation_speed(anim, source.get_animation_speed(tag))
			# The importer loops everything.
			made.set_animation_loop(anim, not tag in CLARA_ONE_SHOTS)
			for i in source.get_frame_count(tag):
				made.add_frame(anim, source.get_frame_texture(tag, i), source.get_frame_duration(tag, i))
		_clara_frames[prefix] = made
	_clara_carries("")

## The guitar in her hands and nothing sounding.
func _clara_hand_still(animation: String) -> void:
	clara.sprite.play(animation)
	clara.sprite.pause()

## She plays the song again, slower, and does not insist.
func _a_shared_moment() -> void:
	_clara_plays_softly()
	await _pause(1.5)
	await _talk("notices")
	await _pause(bars_time)
	await _talk("you_can_sing")
	if bench_hum == null:
		await _pause(bars_time)
		await _talk("hum")
		_alice_eyes_closed(false)
		return
	await _pause(bench_hum_wait)
	var hums: Array[AudioStreamPlayer] = []
	_hum_on_the_bench(hums)
	while hums.is_empty():
		await get_tree().process_frame
	await _talk("hum")
	_alice_eyes_closed(false)
	_humming = false
	await _fade_out_all(hums, bench_hum_out_time)

## With her mouth closed, when Clara's loop comes round to the right chord,
## and again on every turn after that while _humming. Each turn is a new
## one-shot, so the hum never drifts off the guitar and a tail overlaps the
## next start instead of being cut. `hums` gets every player that sounds.
func _hum_on_the_bench(hums: Array[AudioStreamPlayer]) -> void:
	_humming = true
	# Each turn plays it once: a clip imported with Loop on is copied without it.
	var once := bench_hum
	if once.get("loop"):
		once = bench_hum.duplicate()
		once.set("loop", false)
	var guitar := _bench_guitar()
	if guitar == null:
		hums.append(_musical(SoundManager.play_sfx(once, bench_hum_db)))
		return
	var last := guitar.get_playback_position()
	while _humming and is_instance_valid(guitar) and guitar.playing:
		await get_tree().process_frame
		var now := guitar.get_playback_position()
		# now < last: the loop has started again.
		if now >= bench_hum_at and (last < bench_hum_at or now < last):
			if not _humming:
				break
			hums.append(_musical(SoundManager.play_sfx(once, bench_hum_db)))
		last = now

func _fade_out_all(sounds: Array[AudioStreamPlayer], time: float) -> void:
	var fade := create_tween().set_parallel()
	var any := false
	for sound in sounds:
		if is_instance_valid(sound):
			any = true
			fade.tween_property(sound, "volume_db", -60.0, time)
	if not any:
		fade.kill()
		return
	await fade.finished
	for sound in sounds:
		if is_instance_valid(sound):
			sound.stop()
			sound.queue_free()

## The player SoundManager is using for the bench guitar.
func _bench_guitar() -> AudioStreamPlayer:
	for child in SoundManager.get_children():
		if child is AudioStreamPlayer and child.playing and child.stream == soft_guitar:
			return child
	return null

# =========================
# 5. The verse and the second gap
# =========================
## Alice sings with her eyes closed (the rhythm minigame) and her light grows
## with her streak. Before the bridge Clara stops playing and waits: the
## second gap, and the choice of the scene. The dark stays until they talk.
func _the_verse() -> void:
	_stage = Stage.VERSE
	# Clara lets the bench guitar die away and starts the song's own intro.
	SoundManager.set_music(null)
	_darken_for_verse()
	await get_tree().create_timer(soft_guitar_out_time).timeout
	_light = bench_light_scene.instantiate()
	add_child(_light)
	_light.setup(player.global_position, clara.global_position)
	var rhythm: RhythmGame = rhythm_scene.instantiate()
	rhythm.chart_path = verse_chart
	_give_voices(rhythm, ALICE_CHARACTER)
	rhythm.hold_section = GAP_SECTION
	rhythm.wordless_spans.assign([verse_vocalise])
	add_child(rhythm)
	rhythm.space_changed.connect(_light.set_level)
	rhythm.section_started.connect(_on_verse_section)
	rhythm.line_sung.connect(_alice_mouth.bind("sit_sing"))
	clara.sprite.play("play_sit")
	if not rhythm.start():
		rhythm.queue_free()
		return
	var result := {}
	rhythm.finished.connect(func(accuracy: float, gain: int) -> void:
		result.accuracy = accuracy
		result.gain = gain)
	await rhythm.held
	clara.sprite.play("sit_hold_look")
	await _the_second_gap()
	if _keeps_singing:
		rhythm.continue_song()
		if result.is_empty():
			await rhythm.finished
	else:
		rhythm.stop_here()
		await _voice_fails()
	clara.sprite.play("sit_hold_look")
	GameManager.clara_verse_accuracy = result.accuracy
	GameManager.clara_confidence += result.gain + (SING_CONFIDENCE if _keeps_singing else NO_VOICE_CONFIDENCE)
	rhythm.queue_free()

## Silence, longer than comfortable. Alice notices it, opens her eyes and
## finds Clara waiting. No time limit.
func _the_second_gap() -> void:
	await get_tree().create_timer(gap_silence_time).timeout
	await _think(GAP_THOUGHTS)
	_light.hold_both(clara_waiting_level)
	_alice_opens_eyes()
	await _talk("opens_eyes")
	await get_tree().create_timer(gap_look_time).timeout
	await _think(WAITING_THOUGHTS)
	await _talk("second_gap")

## "No me sale la voz...": Clara makes the gap smaller, until it fits her.
## She sings the bridge up to "solo soy yo..." and stops; the player fills
## the rest with a few arrows that wait. Then Clara holds the song for both.
func _voice_fails() -> void:
	await get_tree().create_timer(voice_fails_time).timeout
	await _think(STAY_THOUGHTS)
	# Loaded now, so Alice answers on the very frame of the last arrow.
	var ready_clips := _load_clips(alice_and_chorus)
	var bridge := _song_stretch(clara_bridge)
	bridge.start()
	var arrows := WaitingArrows.new()
	arrows.arrive_at = bridge_arrow_times
	add_child(arrows)
	await arrows.filled
	bridge.hide()
	get_tree().create_timer(2.0).timeout.connect(bridge.queue_free)
	# "...aquí estoy": hers alone.
	_light.focus_alice(alone_answer_level)
	await _listen(alice_and_chorus)
	ready_clips.clear()
	player.play_animation("sit_look", "sit_down")
	await _talk("lips_along")

func _clara_takes_over() -> void:
	clara.sprite.play("play_sit")
	_light.hold_both()

## A stretch of the song with its lyrics and no arrows. Alice's lips follow
## the words.
func _listen(chart: String) -> void:
	var song := _song_stretch(chart)
	song.section_started.connect(func(section_name: String, _a_cappella: bool) -> void:
		if section_name == "clara":
			_clara_takes_over())
	song.line_sung.connect(_alice_mouth.bind("sit_sing"))
	if song.start():
		await song.finished
		get_tree().create_timer(1.0).timeout.connect(song.queue_free)
	else:
		song.queue_free()

func _song_stretch(chart: String) -> RhythmGame:
	var song: RhythmGame = rhythm_scene.instantiate()
	song.chart_path = chart
	_give_voices(song, CLARA_CHARACTER if chart == clara_bridge else ALICE_CHARACTER)
	# The bridge plays over WaitingArrows: its lyrics stay above them.
	song.low_lyrics_without_notes = chart != clara_bridge
	add_child(song)
	return song

## The streams of a chart, kept in memory while the array lives.
func _load_clips(chart: String) -> Array[Resource]:
	var found: Array[Resource] = []
	var json := load(chart) as JSON if ResourceLoader.exists(chart) else null
	if json == null:
		return found
	found.append(json)
	for clip in json.data.get("clips", []):
		found.append(load(clip.stream))
	return found

## Alice on the bench, by the lyrics: singing (`pose`) while a line sounds and
## her mouth still between them. `_eyes_closed`: the first part of the verse.
func _alice_mouth(is_singing: bool, pose: String) -> void:
	if is_singing:
		player.play_animation("sit_eyes_closed" if _eyes_closed else pose, "sit_down")
	elif _eyes_closed:
		_alice_eyes_closed(false)
	else:
		player.play_animation("sit_look", "sit_down")

## Her eyes closed and, unless she sings, her mouth still.
func _alice_eyes_closed(is_singing: bool) -> void:
	_eyes_closed = true
	player.play_animation("sit_eyes_closed" if is_singing else "sit_eyes_closed_still", "sit_down")

func _alice_opens_eyes() -> void:
	_eyes_closed = false
	player.play_animation("sit_look", "sit_down")

## Only the two of them and their light: the night tint goes almost black and the
## street lamps (their lights, cones and halos) go out.
func _darken_for_verse() -> void:
	_night_color = night_filter.color
	var tween := create_tween().set_parallel()
	tween.tween_property(night_filter, "color", verse_dark_color, verse_dark_time)
	tween.tween_property(street_lamps, "modulate:a", 0.0, verse_dark_time)
	for light in street_lamps.find_children("*", "PointLight2D", true, false):
		_lamp_energy[light] = light.energy
		tween.tween_property(light, "energy", 0.0, verse_dark_time)

## The night as it was, little by little, while their light goes out in it.
func _restore_night(time: float) -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(night_filter, "color", _night_color, maxf(time, 0.01))
	tween.tween_property(street_lamps, "modulate:a", 1.0, maxf(time, 0.01))
	for light in _lamp_energy:
		if is_instance_valid(light):
			tween.tween_property(light, "energy", _lamp_energy[light], maxf(time, 0.01))
	if _light:
		_light.fade_away(time)
		_light = null
	await tween.finished

## When the guitar comes back for the last chorus, Clara plays again and the
## light holds the two of them.
func _on_verse_section(_section_name: String, a_cappella: bool) -> void:
	if not a_cappella and clara.sprite.animation != &"play_sit":
		clara.sprite.play("play_sit")
		_light.hold_both()

# =========================
# 6. Después de la canción / La fotografía
# =========================
## Still in the dark. The night only starts to come back once Clara has said
## she liked it ([signal arg="night_returns"]).
func _after_the_song() -> void:
	await _pause(after_song_time)
	await _talk("after_song")

## Someone walks past and tosses Clara a coin, without stopping. What Clara
## says depends on the choice: Alice sang (coin_yours) or her voice failed
## (coin_half).
func _the_coin() -> void:
	await _pause(night_back_time * 0.5)
	await _passerby_tosses_a_coin()
	await _pause(after_coin_time)
	await _talk("coin")
	await _talk("coin_yours" if _keeps_singing else "coin_half")
	await _think(NOTHING_BAD_THOUGHTS)

## Across the screen in front of the bench, the coin on the way.
func _passerby_tosses_a_coin() -> void:
	var spot := _point("CoinSpot")
	# On the paving in front of the bench, from out of view on one side to out
	# of view on the other (at AliceBench's bench: PasserbyFrom, PasserbyTo).
	var row := spot.y + _point("PasserbyFrom").y - (_point("CoinSpot") - _bench_shift).y
	var from := _offstage(Vector2(spot.x, row), _point("PasserbyFrom"))
	var to := _offstage(Vector2(spot.x, row), spot + (spot - from))
	_set_npc_active(passerby, true)
	passerby.global_position = from
	_passerby_walks_off(to)
	var side := signf(from.x - spot.x)
	# Never waits for ever (a route that does not cross the bag): the coin
	# flies from wherever the passer-by is after coin_wait_limit.
	var waited := 0.0
	while signf(passerby.global_position.x - spot.x) == side and waited < COIN_WAIT_LIMIT:
		waited += get_process_delta_time()
		await get_tree().process_frame
	await _toss_coin(passerby.global_position + Vector2(0, -12), spot + coin_in_bag_shift)

func _passerby_walks_off(to: Vector2) -> void:
	var route: Array[Vector2] = []
	route.assign(cutscene_nav.route(passerby.global_position, to).slice(1))
	await passerby.walk_path(route, passerby_speed)
	_set_npc_active(passerby, false)

## A small coin (drawn here: no art of its own) in an arc, and its sound when
## it lands.
func _toss_coin(from: Vector2, to: Vector2) -> void:
	var image := Image.create(3, 2, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.95, 0.78, 0.36))
	image.set_pixel(0, 0, Color(1.0, 0.95, 0.7))
	_coin = Sprite2D.new()
	_coin.texture = ImageTexture.create_from_image(image)
	_coin.z_index = 2
	add_child(_coin)
	_coin.global_position = from
	var flight := create_tween()
	flight.tween_method(func(k: float) -> void:
		_coin.global_position = from.lerp(to, k) + Vector2(0, -10.0 * sin(k * PI)),
		0.0, 1.0, coin_toss_time)
	await flight.finished
	_coin.z_index = 0
	if coin_sfx:
		SoundManager.play_sfx(coin_sfx, coin_db)

## Clara gives no warning; keeping it is Alice's idea.
func _the_photo() -> void:
	await _talk("photo")
	await _pause(1.5)
	await _think(PHOTO_THOUGHTS)
	await _talk("keep_photo")

## Clara takes the photo: a white flash and the instant camera.
func _take_photo() -> void:
	if polaroid_sfx:
		SoundManager.play_sfx(polaroid_sfx, polaroid_db)
	var layer := CanvasLayer.new()
	layer.layer = 50
	var flash := ColorRect.new()
	flash.color = Color(1, 1, 1, 0.85)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(flash)
	add_child(layer)
	var tween := create_tween()
	tween.tween_property(flash, "color:a", 0.0, 0.5)
	tween.tween_callback(layer.queue_free)
	clara.sprite.play("photo_hold_sit")

# =========================
# 7. El Refugio
# =========================
## The puzzle clara_lost is the only one of the scene: admitting she is lost.
## In its three endings she does.
func _the_way_home() -> void:
	_stage = Stage.QUESTION
	await _clara_packs_up()
	await _think(SHE_LEAVES_THOUGHTS)
	await _talk("home")
	await _talk("refugio")
	await _clara_hesitates()
	await _talk("number")

## "Alice la mira cerrar el estuche de la guitarra": the bag (and its coin)
## goes from the ground to her lap, and she zips the guitar in.
func _clara_packs_up() -> void:
	player.play_animation("sit_look", "sit_down")
	_pick_up_gig_bag()
	if clara.sprite.sprite_frames.has_animation(&"pack_sit"):
		clara.sprite.play("pack_sit")
	else:
		clara.sprite.play("sit_hold_look")
	await _pause(packing_time)

## She goes to give the photo back, and stops. Seen before it is told.
func _clara_hesitates() -> void:
	await _pause(0.8)
	clara.sprite.play("photo_hesitate_sit")
	await _pause(hesitate_time)

func _play_anxiety_puzzle(puzzle_id: String) -> void:
	var data: AnxietyPuzzleData = ANXIETY_PUZZLES.get(puzzle_id)
	if data == null:
		push_warning("Unknown anxiety puzzle '%s'" % puzzle_id)
		return
	AnxietyPuzzle.play_from_dialogic(self, data)

# =========================
# 8. Despedida
# =========================
## Clara goes without turning back. Nobody asks Alice to stand up.
func _the_goodbye() -> void:
	_stage = Stage.GOODBYE
	await _talk("time_to_go")
	while _clara_standing_up:
		await get_tree().process_frame
	_clara_walks_away()
	await _pause(watch_her_go_time)
	await _think(WHO_THOUGHTS)
	var middle := (_point("AliceBench") + _point("ClaraBenchSeat")) * 0.5
	player.pan_camera_to(_framed(middle + Vector2(0, bench_camera_drop) + goodbye_camera_shift), 1.5)
	await _alice_stands()
	player.face_direction(clara.global_position - player.global_position)
	await _talk("name")

## "Se cuelga la guitarra al hombro": up from the bench, a step to the front
## of it, a beat, and she turns to Alice. The dialogue goes on meanwhile.
func _clara_stands() -> void:
	_clara_standing_up = true
	# The bag, with the guitar and the coin, goes on her shoulder.
	_pick_up_gig_bag()
	_clara_carries("shoulder_")
	clara.sprite.play("idle_front")
	await get_tree().create_timer(BENCH_PAUSE_TIME).timeout
	clara.sprite.play("walk_front")
	await _step_clara(_point("ClaraBenchFront"), clara_seat_raise)
	clara.sprite.play("idle_front")
	_seat_on_bench(clara, false)
	await get_tree().create_timer(BENCH_PAUSE_TIME).timeout
	_face(clara, player.global_position)
	_clara_standing_up = false

## Along the paving, round the fountain; _clara_stops() can stop her.
func _clara_walks_away() -> void:
	_clara_leaving = true
	await _walk_npc(clara, _clara_way_in, clara_leaving_speed)
	_clara_leaving = false

## "¡Espera!": she stops where she is, still looking ahead.
func _clara_stops() -> void:
	if _clara_leaving:
		clara.stop_patrol()
		_clara_leaving = false
	clara.face_direction(Vector2.RIGHT)
	_frame_the_pair()

## Clara stopped on her way out, a few steps from Alice (toward the
## fountain, on her left): the camera moves so that both are right of the
## portrait, which covers the left of the screen in the dialogue.
func _frame_the_pair() -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return
	var zoom := camera.zoom.x
	var half_width := get_viewport().get_visible_rect().size.x * 0.5
	var left := minf(clara.global_position.x, player.global_position.x)
	var right := maxf(clara.global_position.x, player.global_position.x)
	var center := camera.get_screen_center_position()
	# Screen x = (world x - centre x) * zoom + half width.
	var most := left - (pair_screen_left - half_width) / zoom
	var least := right - (pair_screen_right - half_width) / zoom
	center.x = clampf((left + right) * 0.5, least, most) if least <= most else most
	player.pan_camera_to(_framed(center), pair_frame_time)

## Off along the paving, whistling. The whistle goes on when she is out of
## sight (_the_closing() waits for it).
func _clara_leaves() -> void:
	if whistle_away_sfx:
		_whistle_away = _musical(SoundManager.play_sfx(whistle_away_sfx, whistle_db))
	_clara_gone_at = _offstage(_bench_front(), _clara_gone_at)
	_walk_npc(clara, _clara_gone_at, clara_whistling_speed)
	while _on_screen(clara):
		await get_tree().process_frame
	_set_npc_active(clara, false)

func _on_screen(npc: Node2D) -> bool:
	var at := get_viewport().get_canvas_transform() * npc.global_position
	return get_viewport().get_visible_rect().grow(30.0).has_point(at)

func _walk_clara(target: Vector2) -> void:
	await _walk_npc(clara, target, CLARA_WALK_SPEED)

## Along the paving: no lawns, no hedges.
func _walk_npc(npc: WalkingNPC, target: Vector2, speed: float = 40.0) -> void:
	var route: Array[Vector2] = []
	route.assign(cutscene_nav.route(npc.global_position, target, true).slice(1))
	if not route.is_empty():
		await npc.walk_path(route, speed)

# =========================
# 8. Cierre
# =========================
## The whistle dies away, she puts the photo away, turns to where Clara
## went and thinks her name. Then the player walks her out of the plaza
## (_watch_the_way_out()); once she is on the way to El Refugio, black and
## demo_end.
func _the_closing() -> void:
	_stage = Stage.ENDING
	while clara.visible or is_instance_valid(_whistle_away):
		await get_tree().process_frame
	await _talk("to_cafe")
	if headphones_gesture:
		await _headphones_on_and_off()
	player.face_direction(_clara_gone_at - player.global_position)
	await _pause(turn_to_her_time)
	await _think(HER_NAME_THOUGHTS)
	# Where Clara said: the warm lamp on the corner.
	await player.pan_camera_to(_framed(_way_out_view()), exit_lamp_look_time)
	await _pause(exit_lamp_look_time)
	await player.reset_camera(exit_lamp_look_time)
	_last_safe = player.global_position
	_hint_at = _now() + wander_hint_time
	_stage = Stage.LEAVING
	_open_the_way_out()
	player.unlock_control()
	await plaza_left
	SoundManager.set_music(null)
	var hum: AudioStreamPlayer = null
	if closing_hum:
		hum = _musical(SoundManager.play_sfx(closing_hum, closing_hum_db))
	await _pause(closing_steps_time)
	# The night goes with the light, as slowly; then it stops.
	_ambience_held = true
	_move_ambience(ClaraOpeningSong.SILENT_DB, closing_dark_time)
	await FadeTransition.fade_out(closing_dark_time)
	SoundManager.set_ambience(null)
	_strolling = false
	if is_instance_valid(hum):
		var last := create_tween()
		last.tween_property(hum, "volume_db", -50.0, closing_hum_out_time)
		await last.finished
		if is_instance_valid(hum):
			hum.stop()
	await _pause(closing_silence_time)
	FadeTransition.transition_to_scene(DEMO_END_SCENE)

## Every physics frame while the player has her on the way out.
func _watch_the_way_out() -> void:
	var at := player.global_position
	var from_metro := at.distance_to(_point("MetroMouth"))
	if from_metro < metro_radius:
		_turn_back(METRO_CLOSED_LINE)
		return
	if from_metro > metro_radius + 16.0:
		_last_safe = at
	if _now() >= _hint_at:
		_hint_at = _now() + wander_hint_time
		ThoughtBox.say([NEAR_LINE])
		_show_the_way(_way_out_view())

func _exit_lamp() -> StreetLamp:
	return street_lamps.get_node_or_null(exit_lamp_name) as StreetLamp

func _light_the_way_out() -> void:
	var lamp := _exit_lamp()
	if lamp:
		lamp.color = exit_lamp_color
		lamp.pool_energy = exit_lamp_energy

## What the camera shows of the way out: the warm lamp, framed from inside
## the plaza (exit_look_shift) so it never looks past the map's edge.
func _way_out_view() -> Vector2:
	var lamp := _exit_lamp()
	var at := lamp.global_position if lamp else way_out.global_position
	return at + exit_look_shift

## The way out (WayOut, an ExitArea with walk_off_screen on the sidewalk
## right under the warm lamp) only listens on the way home. She only has to
## get to the lamp: from there she walks on, out of view, by herself.
func _open_the_way_out() -> void:
	# Not one-shot: switching it on also reports the bodies already inside
	# (the lamp's post), and only Alice counts.
	if not way_out.body_entered.is_connected(_on_way_out_entered):
		way_out.body_entered.connect(_on_way_out_entered)
	way_out.set_deferred("monitoring", true)

func _on_way_out_entered(body: Node2D) -> void:
	if body != player or _stage != Stage.LEAVING:
		return
	_stage = Stage.ENDING
	# She walks out past the map's edge: it must not walk her back.
	var edge := map_boundaries.get_node_or_null("BoundaryLeft") as Area2D
	if edge:
		edge.set_deferred("monitoring", false)
	plaza_left.emit()

## The plaza without the song: she hides in them, and comes out again.
func _headphones_on_and_off() -> void:
	player.face_direction(Vector2.DOWN)
	await _pause(headphones_before_time)
	GameManager.set_headphones_on_head(true)
	await _pause(headphones_on_time)
	GameManager.set_headphones_on_head(false)
	await _pause(headphones_after_time)

# =========================
# Dialogic
# =========================
func _on_dialogic_signal(argument: Variant) -> void:
	if not argument is String:
		return
	match argument:
		"crowd_turns":
			_crowd_turns()
			_look_back_at_alice()
		"plaza_back":
			_the_plaza_comes_back()
		"another_turns":
			_face(audience.get_node("ListenerMan"), player.global_position)
		"alice_flees":
			_panic_camera_back()
			_alice_flees()
		"alice_looks_down":
			player.face_direction(Vector2.DOWN)
		"night_returns":
			_restore_night(night_back_time)
			player.play_animation("sit_down", "idle_front")
		"clara_photo":
			_take_photo()
		"clara_gives_photo":
			GameManager.add_item("foto_clara")
			clara.sprite.play("photo_give_sit")
		"clara_gives_number":
			GameManager.add_item("numero_clara")
			clara.sprite.play("photo_give_sit")
		"clara_stands":
			_clara_stands()
		"clara_stops":
			_clara_stops()
		"clara_turns":
			_face(clara, player.global_position)
		"clara_named":
			Dialogic.VAR.set_variable(CLARA_NAME_VARIABLE, tr(CLARA_NAME))
		"clara_keeps_singing":
			_keeps_singing = true
		"clara_voice_fails":
			_keeps_singing = false
		"clara_points":
			_face(clara, _way_out_view())
		"clara_leaves":
			_clara_leaves()
		_:
			if argument.begins_with("anxiety_puzzle:"):
				_play_anxiety_puzzle(argument.get_slice(":", 1))
			elif argument.begins_with("clara_pose:"):
				clara.sprite.play(argument.get_slice(":", 1))
			elif argument.begins_with("clara_think:"):
				_pending_thoughts.assign(BRANCH_THOUGHTS.get(argument.get_slice(":", 1), []))

## Plays one stretch of the scene and waits for it to end. Waits first for any
## timeline still on screen. Right after `await ThoughtBox.say()` it can start
## at once: say() returns only once the cloud's layout is gone (DOCS §3).
func _talk(stretch: String) -> void:
	while Dialogic.current_timeline != null:
		await Dialogic.timeline_ended
	Dialogic.start(TIMELINES % stretch)
	await Dialogic.timeline_ended

func _think(lines: Array[String]) -> void:
	await ThoughtBox.say(lines)

func _thoughts_gone() -> void:
	while ThoughtBox.is_showing():
		await get_tree().process_frame

func _think_pending() -> void:
	if _pending_thoughts.is_empty():
		return
	var lines := _pending_thoughts.duplicate()
	_pending_thoughts.clear()
	await ThoughtBox.say(lines)

# =========================
# Cutscene movement
# =========================
## Same as the day plaza: Alice walks the CutsceneNav route, leg by leg.
func _walk_player(target: Vector2) -> void:
	await _walk_route(cutscene_nav.route(player.global_position, target), ALICE_CUTSCENE_SPEED)

## Along `route` (its first point is where she stands), px per second.
func _walk_route(route: PackedVector2Array, speed: float) -> void:
	var last := Vector2.ZERO
	for point in route.slice(1):
		var leg := point - player.global_position
		if leg.length() < 0.5:
			continue
		last = leg
		var suffix := player.get_direction_suffix(leg)
		player.play_animation("walk_" + suffix, "idle_" + suffix)
		var tween := create_tween()
		tween.tween_property(player, "global_position", point, leg.length() / speed)
		await tween.finished
	if last != Vector2.ZERO:
		player.face_direction(last)

## Walks `route` at the speed `speed_of(px left)` gives each frame, until it
## ends or _strolling goes off.
func _stroll(route: PackedVector2Array, speed_of: Callable) -> void:
	_strolling = true
	_stroll_left = _route_length(route)
	var next := 1
	var leg := Vector2.DOWN
	while _strolling and next < route.size():
		var to_point := route[next] - player.global_position
		if to_point.length() < 0.5:
			next += 1
			continue
		leg = to_point
		var speed: float = speed_of.call(_stroll_left)
		if speed < 4.0:
			player.face_direction(leg)
		else:
			var suffix := player.get_direction_suffix(leg)
			player.play_animation("walk_" + suffix, "idle_" + suffix)
			var step := minf(speed * get_process_delta_time(), leg.length())
			player.global_position += leg.normalized() * step
			_stroll_left -= step
		await get_tree().process_frame
	_strolling = false
	player.face_direction(leg)

## From where she stands through every point, round the obstacles.
func _route_through(points: PackedVector2Array) -> PackedVector2Array:
	var route := PackedVector2Array([player.global_position])
	for point in points:
		route.append_array(cutscene_nav.route(route[-1], point).slice(1))
	return route

func _route_length(route: PackedVector2Array) -> float:
	var length := 0.0
	for i in range(1, route.size()):
		length += route[i].distance_to(route[i - 1])
	return length

## Turns a sheet NPC towards target. The sheet's characters face right.
func _face(npc: Node2D, target: Vector2) -> void:
	if npc is WalkingNPC:
		npc.face_direction(target - npc.global_position)
	elif absf(target.x - npc.global_position.x) > 1.0:
		npc.sprite.flip_h = target.x < npc.global_position.x

# =========================
# The bench
# =========================
## Clara, in front of the bench with her back to it: one step back onto the
## seat.
func _clara_sits_down() -> void:
	clara.face_direction(Vector2.DOWN)
	_seat_on_bench(clara, true)
	await get_tree().create_timer(BENCH_PAUSE_TIME).timeout
	clara.sprite.play_backwards("walk_front")
	await _step_clara(_point("ClaraBenchSeat"), -clara_seat_raise)
	_clara_carries("")
	clara.sprite.play("sit_hold_look")
	_put_down_gig_bag()

## Open on the ground by her feet, for coins; sorted with the characters.
func _put_down_gig_bag() -> void:
	if gig_bag_frames == null or is_instance_valid(_gig_bag):
		return
	_gig_bag = AnimatedSprite2D.new()
	_gig_bag.sprite_frames = gig_bag_frames
	clara.get_parent().add_child(_gig_bag)
	_gig_bag.global_position = _point("CoinSpot")
	_gig_bag.play("open")

func _pick_up_gig_bag() -> void:
	if is_instance_valid(_gig_bag):
		_gig_bag.queue_free()
	if is_instance_valid(_coin):
		_coin.queue_free()

## Moves her to `target` while her sprite goes `lift` px down (the seat is
## drawn higher than the ground).
func _step_clara(target: Vector2, lift: float) -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(clara, "global_position", target, BENCH_STEP_TIME)
	tween.tween_property(clara.sprite, "position:y", clara.sprite.position.y + lift, BENCH_STEP_TIME)
	await tween.finished

## Alice gets up and takes a step to the front of the bench, level with
## where Clara stood.
func _alice_stands() -> void:
	player.play_animation_backwards("sit_down", "idle_front")
	await get_tree().create_timer(0.5).timeout
	player.play_animation("walk_front", "idle_front")
	var tween := create_tween()
	tween.tween_property(player, "global_position",
		Vector2(player.global_position.x, _point("ClaraBenchFront").y), BENCH_STEP_TIME)
	await tween.finished
	player.face_direction(Vector2.DOWN)
	_seat_on_bench(player, false)
	await get_tree().create_timer(BENCH_PAUSE_TIME).timeout

## The bench's seat and legs (MiddleLayer/AddonsSuperior) sort at y=520, a
## line below where a sitter's feet are (CutscenePoints/AliceBench is at the
## seat, y=512), so the bench would cover whoever sits on it. Alice's sprite
## can't be moved from outside the Player, so while they sit both go one
## z level up (nothing else on screen there should cover them) and sort by
## y between themselves. Change it only in front of the bench (or behind a
## black screen): there they are drawn over it either way, so it never shows.
func _seat_on_bench(character: Node2D, seated: bool) -> void:
	character.z_index = 1 if seated else 0

## hide() alone does not disable a node (CLAUDE.md).
func _set_npc_active(npc: Node, is_active: bool) -> void:
	npc.visible = is_active
	npc.process_mode = Node.PROCESS_MODE_INHERIT if is_active else Node.PROCESS_MODE_DISABLED
	for shape in npc.find_children("*", "CollisionShape2D"):
		shape.set_deferred("disabled", not is_active)
