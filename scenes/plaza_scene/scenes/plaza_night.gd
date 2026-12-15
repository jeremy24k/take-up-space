extends Node2D

# =========================
# Plaza at night (Clara's scene)
# =========================
## The plaza after Alice misses the last train: night, almost empty, and
## Clara singing "Grito en voz baja" (Alice's song) across the plaza.
## Script: narrative/twee/escena_clara_v3.twee. Dialogue lives in the
## timelines dialogic/timeline/plaza_night/clara_* (one per stretch between two thoughts); the
## thoughts (💭 in the twee) are ThoughtBox lines in this script, played
## between those stretches.
##
## Flow:
##   1. Llegada: Alice comes up from the metro (SpawnPoints/FromMetro) and
##      walks freely towards the voice. When Clara comes into view the
##      cutscene starts: she joins the back of the small crowd
##      (CutscenePoints/CrowdEdge).
##   2. La tercera nota: Clara plays a wrong note (synced with the opening
##      recording), Alice corrects it out loud, everyone turns, Clara plays
##      the bar right. Alice blushes and runs off to the farthest bench
##      (CutscenePoints/AliceBench).
##   3. La banca / Clara se acerca: the song ends, the crowd leaves, Clara
##      sits at the other end of the bench (CutscenePoints/ClaraBenchSeat).
##   4. La cancion: Clara asks for the chorus; Alice's answer leads to...
##   5. El verso: the rhythm minigame in the dark, the neighbours, the photo.
##   6. La pregunta: the anxiety puzzle (the confession).
##   7. Despedida: Rosa's cafe, Clara's number, and only then her name.
##   8. Hacia la cafeteria: Alice walks off towards Rosa's; demo_end.
## Every place comes from a Marker2D of the scene, never from fixed
## coordinates.

const CLARA_TIMELINE_PREFIX := "clara_"
## Alice's walking speed while the scene moves her.
const ALICE_CUTSCENE_SPEED: float = 60.0
const CLARA_WALK_SPEED: float = 38.0
## A little before Clara is at the edge of the screen, the cutscene starts.
const CLARA_SEEN_MARGIN := Vector2(40, 30)
## After the last thought, Alice walks this long towards Rosa's before the
## fade to the end of the demo.
const WALK_TO_CAFE_TIME: float = 3.0
const DEMO_END_SCENE := "res://scenes/demo_end/demo_end.tscn"
## Over black before "Continuará...", same format as the platform's
## nightfall interlude (Guion).
const CLOSING_LINES: PackedStringArray = [
	"Alice cruza la plaza hacia la luz de la esquina.",
	"Todavía no sabe cómo va a volver a casa. Wilson sigue esperando.",
	"Pero esta noche, alguien la escuchó.",
]
## Clara's name in the dialogue box: clara.dch shows {ClaraName}. Until she
## introduces herself (Despedida) it is "Chica de la guitarra".
const CLARA_NAME_VARIABLE := "ClaraName"
const CLARA_UNKNOWN_NAME := "Chica de la guitarra"
const CLARA_NAME := "Clara"
## "Rompecabezas de la Ansiedad" played from the timelines with
## [signal arg="anxiety_puzzle:<id>"]. The result goes to {anxiety_result}.
const ANXIETY_PUZZLES := {
	"clara_why_here": preload("res://scenes/plaza_scene/puzzles/clara_why_here.tres"),
}
## Crossfade between two pieces of the opening song (Sonido: 30-50 ms).
const OPENING_CROSSFADE := 0.04

# =========================
# Thoughts (💭 in the twee)
# =========================
const ARRIVAL_THOUGHTS: Array[String] = [
	"Esa canción...", "No. No puede ser.", "Es la mía. Nadie se sabe esa canción, Alice. Nadie."]
const SAID_IT_THOUGHTS: Array[String] = ["¿Lo dije en voz alta?", "Alice. Lo dijiste en voz alta."]
const SHAME_THOUGHTS: Array[String] = [
	"Qué vergüenza, Alice. Qué vergüenza.", "Que se abra el suelo. Ahora. Por favor."]
const HEADPHONES_THOUGHTS: Array[String] = ["...¿Para qué, Alice? Si no suena nada."]
const SING_FEAR_THOUGHTS: Array[String] = ["No. No, no, no.", "...Pero ya no queda nadie. Solo ella."]
## Thoughts at the end of a menu branch: the timeline asks for them with
## [signal arg="clara_think:<key>"] and they play once it has ended.
const BRANCH_THOUGHTS := {
	"favorite": ["¿De dónde salió eso?"],
	"tricked": ["...Me engañó.", "Dos veces en una noche, Alice.", "Bueno. Ya empecé."],
}

# =========================
# Map edges
# =========================
## Every second time Alice walks into a map edge (any of them) she thinks
## this instead of that edge's own line, so the edges don't repeat the same
## thought. Only valid before she sits with Clara: after that the edges will
## need other lines (she knows where Rosa's cafe is).
const EDGE_SECOND_LINE := "Afuera solo hay frío. Allá, por lo menos, alguien canta."

# =========================
# Audio
# =========================
@export_group("Opening song")
## Clara singing "Grito en voz baja" (Sonido): the end of chorus 1 and the
## guitar interlude, with the third note of the bar at wrong_bar_start
## played a semitone sharp. Plays from the start of the scene; until Alice
## is in the crowd it jumps back whole bars before reaching that bar, so the
## wrong note always lands right after "mueve los labios".
@export var opening_wrong_note: AudioStream = preload("res://audio/music/clara_opening_a_wrong_note.ogg")
## The same bar played right, then the song goes on (starts the verse 2).
@export var opening_corrected: AudioStream = preload("res://audio/music/clara_opening_b_corrected.ogg")
## Seconds into opening_wrong_note where the bar with the wrong note starts,
## and where the wrong note itself has sounded.
@export var wrong_bar_start: float = 27.005
@export var wrong_note_heard: float = 27.8
## While Alice is not in the crowd yet, Clara keeps singing this seamless
## loop (Sonido, loop on in its import): it starts with the voice resting,
## right before "un poquito, solo un poco...", and its end is the same point
## of the song as loop_join_at in opening_wrong_note (20 ms before the wrong
## bar). So A hands over to the loop there, and the loop hands back to A at
## the end of a lap: the song goes on without a seam.
@export var opening_loop: AudioStream = preload("res://audio/music/clara_opening_loop.ogg")
@export var loop_join_at: float = 26.985
## Once Alice is in the crowd the song skips ahead (at a bar line, both
## ends on a guitar attack) to the guitar-only bar right before the wrong
## one, so she is not left standing through a whole lap. Its start, in
## opening_wrong_note's time (23.995 s); the loop is the same song shifted by
## loop_join_at - its length.
@export var release_bar_start: float = 23.995
## Where that skip may start (opening_wrong_note's time): only bar lines
## that fall in a gap between Clara's sung phrases (Sonido measured the
## stems; any other bar line cuts a word). The first one ahead of the
## playback is used; past the last one there is no skip (<= ~9 s left).
@export var release_skip_points: PackedFloat32Array = PackedFloat32Array([8.945, 17.975])
## The "mueve los labios" line shows this long before the wrong note, and
## stays on screen until the note sounds. Longer than the longest wait, so
## it shows as soon as she is in the crowd.
@export var lips_lead_time: float = 10.0
## Fallback when opening_loop is empty: jump back whole bars of Clara's
## version (~3.01 s; both ends on a guitar attack), repeating the
## guitar-only bar 23.995-27.005 s.
@export var opening_bar_length: float = 3.01
@export var opening_hold_bars: int = 1
## The voice gets louder as Alice gets closer to Clara.
@export var opening_far_db: float = -18.0
@export var opening_near_db: float = 0.0
@export var opening_far_distance: float = 900.0
@export var opening_near_distance: float = 200.0
## Played once the song ends ("unos aplausos flojitos. La gente se va."):
## Sonido's applause_sparse.ogg, three or four people, far away.
@export var applause_sfx: AudioStream = preload("res://audio/sfx/applause_sparse.ogg")
@export var applause_db: float = 0.0

@export_group("On the bench")
## Clara playing the opening, very softly, while she talks.
@export var soft_guitar: AudioStream = preload("res://audio/music/clara_guitar_loop.ogg")
@export var soft_guitar_db: float = -10.0
## Clara singing "despacio" instead of "espacio" on purpose.
@export var despacio_clip: AudioStream = preload("res://audio/music/clara_despacio.ogg")
@export var despacio_db: float = -2.0
## Clara's sitting frames are drawn for a lower seat: her art goes up this
## much while she is on the bench (her origin stays at the seat, for sorting).
@export var clara_seat_raise: float = 7.0

@export_group("The verse")
@export var rhythm_scene: PackedScene = preload("res://scenes/plaza_scene/rhythm/rhythm_game.tscn")
@export var singer_light_scene: PackedScene = preload("res://scenes/plaza_scene/rhythm/singer_light.tscn")
@export_file("*.json") var verse_chart: String = "res://audio/music/clara_rhythm/el_verso.json"
## The ice-cream man's two slow claps when Alice opens her eyes (Sonido).
@export var neighbour_claps: AudioStream = preload("res://audio/sfx/claps_two_slow.ogg")
@export var neighbour_claps_db: float = -4.0
@export var polaroid_sfx: AudioStream = preload("res://audio/sfx/polaroid_photo.ogg")
@export var polaroid_db: float = -2.0
## Black while Alice keeps her eyes closed after singing: the neighbours
## take their places then, so nobody is seen coming over.
@export var eyes_closed_time: float = 1.2
## While she sings the plaza goes dark: only Alice and her light, as if she
## were alone. The night tint goes to this and the street lamps go out.
@export var verse_dark_color: Color = Color(0.04, 0.04, 0.07, 1.0)
@export var verse_dark_time: float = 2.0
## How long the light takes to come back while she opens her eyes.
@export var verse_light_back_time: float = 2.0
## The bench guitar fades out this long before the verse starts on its own
## guitar lead-in.
@export var soft_guitar_out_time: float = 1.0
## Smallest radius of her light while singing: in the dark she must show
## even with no streak.
@export var verse_light_min_radius: float = 30.0

@export_group("The goodbye")
## Clara whistling the start of the chorus (Sonido): it moves away along
## the clip, so it plays as is when she leaves. For "(silba bajito)" it is
## quieter and fades out before it sounds far away.
@export var whistle_sfx: AudioStream = preload("res://audio/sfx/clara_whistle.ogg")
@export var whistle_db: float = 0.0
@export var whistle_soft_db: float = -9.0
@export var whistle_soft_length: float = 2.5
@export_group("")

enum Stage { WAITING, MEETING, VERSE, QUESTION, GOODBYE, ENDING }

# =========================
# The neighbours (El Verso)
# =========================
## While Alice sings with her eyes closed the people still in the plaza come
## over; when she opens them they are already there, in a half circle behind
## and beside the bench (CutscenePoints/ListenSpots/<same name>). Those
## behind the hedge face down (their faces show), those at the sides look at
## Alice in profile.
const OPEN_EYES_THOUGHTS: Array[String] = ["Me están mirando.", "Me están mirando todos."]
## Hacia la cafeteria, the last cloud of the scene.
const CAFE_THOUGHTS: Array[String] = ["Me escucharon.", "Y no pasó nada malo."]
## Keeps the neighbours that stand behind the bench facing the camera.
const BEHIND_BENCH_MARGIN := 8.0

var _stage: Stage = Stage.WAITING
var _edge_touches: int = 0
var _pending_thoughts: Array[String] = []
var _opening: AudioStreamPlayer
## The player that just handed over, fading out (see _switch_opening).
var _opening_out: AudioStreamPlayer
var _opening_out_tween: Tween
## While false the opening song keeps jumping back before the wrong bar.
var _opening_released: bool = false
var _opening_last_pos: float = 0.0
## A pending skip ahead: when the playback reaches _skip_from it seeks to
## _skip_to (both in the current stream's time; _skip_from < 0: none).
var _skip_from: float = -1.0
var _skip_to: float = 0.0
## Night tint and lamp energies, to bring them back after the verse.
var _night_color: Color
var _lamp_energy: Dictionary = {}

# =========================
# Nodes
# =========================
@onready var player: Player = $MiddleLayer/Player
@onready var map_boundaries: Node2D = $MapBoundaries
@onready var cutscene_nav: CutsceneNav = $CutsceneNav
@onready var points: Node2D = $CutscenePoints
@onready var clara: WalkingNPC = $MiddleLayer/NPCS/Clara
@onready var audience: Node2D = $MiddleLayer/NPCS/Audience
@onready var listener_blonde: WalkingNPC = $MiddleLayer/NPCS/Audience/ListenerBlonde
@onready var neighbours: Node2D = $MiddleLayer/NPCS/Neighbours
@onready var toby: WalkingNPC = $MiddleLayer/NPCS/Neighbours/Toby
@onready var listen_spots: Node2D = $CutscenePoints/ListenSpots
@onready var night_filter: CanvasModulate = $LightsContainer/NightFilter
@onready var street_lamps: Node2D = $LightsContainer/StreetLamps

# =========================
# Setup
# =========================
func _ready() -> void:
	Dialogic.signal_event.connect(_on_dialogic_signal)
	Dialogic.VAR.set_variable(CLARA_NAME_VARIABLE, tr(CLARA_UNKNOWN_NAME))
	# She lost her phone: the headphones stay around her neck all night.
	GameManager.set_headphones_on_head(false)
	_place_at_spawn_point()
	_setup_map_edges()
	_set_the_stage()
	_hide_neighbours()
	_start_opening_song()

## Alice arrives at the Marker2D under SpawnPoints that the previous scene
## asked for (GameManager.take_spawn_point()); by default FromMetro, where
## she walks up out of the metro entrance (SpawnPoint.walk_in).
func _place_at_spawn_point() -> void:
	var point_name := GameManager.take_spawn_point()
	if point_name.is_empty():
		point_name = "FromMetro"
	var point := get_node_or_null("SpawnPoints/" + point_name) as Marker2D
	if point:
		SpawnPoint.arrive(player, point, Vector2.UP)

## Clara plays standing, facing the plaza; the crowd looks at her.
func _set_the_stage() -> void:
	clara.sprite.play("play_stand")
	listener_blonde.face_direction(Vector2.UP)
	for listener in audience.get_children():
		if not listener is WalkingNPC:
			_face(listener, clara.global_position)

## The neighbours are only seen once Alice opens her eyes after singing.
func _hide_neighbours() -> void:
	for neighbour in neighbours.get_children():
		_set_npc_active(neighbour, false)

func _point(point_name: String) -> Vector2:
	return (points.get_node(point_name) as Marker2D).global_position

# =========================
# Map edges
# =========================
## Each BoundaryArea keeps its own line (set in the scene); on every second
## touch it says EDGE_SECOND_LINE instead. "interacted" fires before the
## edge reads thought_lines, so swapping them here is in time.
func _setup_map_edges() -> void:
	for edge in map_boundaries.get_children():
		if edge is BoundaryArea:
			var own_lines: Array[String] = edge.thought_lines.duplicate()
			edge.interacted.connect(_on_edge_touched.bind(edge, own_lines))

func _on_edge_touched(edge: BoundaryArea, own_lines: Array[String]) -> void:
	_edge_touches += 1
	if _edge_touches % 2 == 0:
		edge.thought_lines.assign([EDGE_SECOND_LINE])
	else:
		edge.thought_lines.assign(own_lines)

# =========================
# Opening song
# =========================
## Its own player (not SoundManager's music) because the scene needs its
## playback position: to hold it before the wrong bar and to fade it with
## Alice's distance.
func _start_opening_song() -> void:
	_opening = _new_opening_player()
	_opening_out = _new_opening_player()
	_opening.stream = opening_wrong_note
	_update_opening_volume()
	_opening.play()

func _process(_delta: float) -> void:
	if _opening == null or not _opening.playing:
		return
	var pos := _opening.get_playback_position()
	if _skip_from >= 0.0 and pos >= _skip_from:
		var skip_target := _skip_to + pos - _skip_from
		_skip_from = -1.0
		_switch_opening(_opening.stream, skip_target)
		pos = _opening.get_playback_position()
	if _opening.stream == opening_wrong_note and _opening_released and pos >= _fix_at() - 0.01:
		# The wrong bar is over: Clara plays it again, right, with no gap.
		_switch_opening(opening_corrected, maxf(pos - _fix_at(), 0.0))
		return
	if _opening.stream == opening_wrong_note and not _opening_released:
		if opening_loop and pos >= loop_join_at:
			# Same point of the song: whatever this frame overshot is kept.
			_switch_opening(opening_loop, pos - loop_join_at)
		elif not opening_loop and pos >= wrong_bar_start - 0.08:
			var bars := opening_hold_bars
			if bars <= 0:
				bars = floori((wrong_bar_start - 0.5) / opening_bar_length)
			_switch_opening(_opening.stream, pos - bars * opening_bar_length)
	elif _opening.stream == opening_loop and _opening_released and pos < _opening_last_pos:
		# A lap just ended: back to A, on to the wrong bar.
		_switch_opening(opening_wrong_note, loop_join_at + pos)
	_opening_last_pos = _opening.get_playback_position()
	if _stage == Stage.WAITING:
		_update_opening_volume()

## Where Clara starts the bar again (opening_corrected): the end of the
## wrong bar, or the end of the recording if that comes first.
func _fix_at() -> float:
	return minf(wrong_bar_start + opening_bar_length, opening_wrong_note.get_length())

## A ends (finished) a hair before the bar's end: same splice.
func _on_opening_finished(player_that_ended: AudioStreamPlayer) -> void:
	if player_that_ended != _opening:
		return
	if _opening.stream == opening_wrong_note and _opening_released:
		_switch_opening(opening_corrected, 0.0)

func _new_opening_player() -> AudioStreamPlayer:
	var opening_player := AudioStreamPlayer.new()
	opening_player.bus = &"Music"
	add_child(opening_player)
	opening_player.finished.connect(_on_opening_finished.bind(opening_player))
	return opening_player

## Every change (A -> loop, loop -> A, a bar skip, A -> B) starts the new
## stream on the other player and crossfades over OPENING_CROSSFADE:
## restarting the same player (stream = ...; play(from)) leaves an audible
## gap or click (Sonido). Both ends are the same point of the song, so the
## short overlap does not double anything.
func _switch_opening(stream: AudioStream, from: float) -> void:
	if _opening_out_tween and _opening_out_tween.is_valid():
		_opening_out_tween.kill()
	_opening_out.stop()
	var old := _opening
	_opening = _opening_out
	_opening_out = old
	_opening.stream = stream
	_opening.volume_db = old.volume_db
	_opening.play(from)
	_opening_last_pos = from
	_opening_out_tween = create_tween()
	_opening_out_tween.tween_property(old, "volume_db", -60.0, OPENING_CROSSFADE)
	_opening_out_tween.tween_callback(old.stop)

func _update_opening_volume() -> void:
	var distance := player.global_position.distance_to(clara.global_position)
	var k := inverse_lerp(opening_far_distance, opening_near_distance, distance)
	_opening.volume_db = lerpf(opening_far_db, opening_near_db, clampf(k, 0.0, 1.0))

## Lets the song reach the wrong bar, skipping ahead to the bar right
## before it (see release_bar_start).
func _release_opening() -> void:
	_opening_released = true
	var pos := _opening.get_playback_position()
	# In the stream's own time: A as is, the loop shifted.
	var shift := 0.0
	if _opening.stream == opening_loop:
		shift = opening_loop.get_length() - loop_join_at
	elif _opening.stream != opening_wrong_note:
		return
	var target := release_bar_start + shift
	for point in release_skip_points:
		var from := point + shift
		if from > pos and from < target:
			_skip_from = from
			_skip_to = target
			return

## Seconds until the wrong note sounds (an estimate, for the lips line).
func _time_to_wrong_note() -> float:
	var pos := _opening.get_playback_position()
	if _skip_from >= 0.0:
		pos += _skip_to - _skip_from
	if _opening.stream == opening_loop:
		return opening_loop.get_length() - pos + wrong_note_heard - loop_join_at
	if _opening.stream == opening_wrong_note:
		return wrong_note_heard - pos
	return 0.0

func _wrong_note_heard() -> bool:
	return not _opening.playing or _opening.stream == opening_corrected or (
			_opening.stream == opening_wrong_note
			and _opening.get_playback_position() >= wrong_note_heard)

## "Mueve los labios con la letra": the line comes a few seconds before the
## wrong note and stays until it sounds, so the wait never looks stuck.
func _mouth_the_words() -> void:
	_release_opening()
	while not _wrong_note_heard() and _time_to_wrong_note() > lips_lead_time:
		await get_tree().process_frame
	while Dialogic.current_timeline != null:
		await Dialogic.timeline_ended
	Dialogic.start(CLARA_TIMELINE_PREFIX + "lips")
	while not _wrong_note_heard():
		await get_tree().process_frame
	# Cut it right on the note (no closing animation): the next line is the
	# wrong note itself.
	var current: Variant = Dialogic.current_timeline
	if current != null and not ThoughtBox.is_thought(current):
		await Dialogic.end_timeline(true)

func _fade_out_opening(time: float) -> void:
	if not _opening.playing:
		return
	var tween := create_tween()
	tween.tween_property(_opening, "volume_db", -60.0, time)
	await tween.finished
	_opening.stop()

# =========================
# 1. Llegada a la plaza
# =========================
func _physics_process(_delta: float) -> void:
	if _stage == Stage.WAITING and not player.is_control_locked and _clara_on_screen():
		_meet_clara()

func _clara_on_screen() -> bool:
	var on_screen := get_viewport().get_canvas_transform() * clara.global_position
	var rect := get_viewport().get_visible_rect().grow_individual(
		-CLARA_SEEN_MARGIN.x, -CLARA_SEEN_MARGIN.y, -CLARA_SEEN_MARGIN.x, -CLARA_SEEN_MARGIN.y)
	return rect.has_point(on_screen)

## Twine: Llegada a la Plaza, La Tercera Nota, La Banca, Clara se Acerca,
## La Cancion. One sequence; menus inside the timeline decide the branches.
func _meet_clara() -> void:
	_stage = Stage.MEETING
	player.lock_control()
	_opening.volume_db = opening_near_db
	await player.pan_camera_to(clara.global_position + Vector2(0, 30), 1.2)
	await _talk("arrival")
	await _think(ARRIVAL_THOUGHTS)
	await player.reset_camera(0.8)
	await _walk_player(_point("CrowdEdge"))
	player.face_direction(Vector2.UP)
	await _mouth_the_words()
	await _talk("third_note")
	await _think(SAID_IT_THOUGHTS)
	await _talk("note_fixed")
	await _think(SHAME_THOUGHTS)
	await _talk("flee")
	await _flee_to_bench()
	await _talk("bench")
	await _think(HEADPHONES_THOUGHTS)
	await _talk("bench_after")
	await _clara_comes_over()
	await _talk("sits")
	await _think_pending()
	await _talk("song")
	await _think(SING_FEAR_THOUGHTS)
	await _talk("sing_choice")
	await _think_pending()
	await _the_verse()

# =========================
# 2. La tercera nota
# =========================
## "Todos se giran": the listeners turn to Alice.
func _crowd_turns() -> void:
	listener_blonde.face_direction(player.global_position - listener_blonde.global_position)
	for listener in audience.get_children():
		if not listener is WalkingNPC:
			_face(listener, player.global_position)

## Clara plays the bar again, right this time, and the song goes on. The
## music already did it on its own when the wrong bar ended (_process);
## this only covers a song that stopped some other way.
func _clara_fixes_note() -> void:
	_opening.volume_db = opening_near_db
	if _opening.stream != opening_corrected:
		_switch_opening(opening_corrected, 0.0)

## "Da media vuelta y se va": a few steps away from the crowd, then the
## screen goes dark and she is already sitting on the farthest bench.
func _flee_to_bench() -> void:
	await _walk_player(_point("FleeTurn"))
	await FadeTransition.fade_out(0.8)
	player.global_position = _point("AliceBench")
	player.play_animation("sit_down", "idle_front")
	_seat_on_bench(player, true)
	await get_tree().create_timer(0.6).timeout
	await FadeTransition.fade_in(0.8)

# =========================
# 3. Clara se acerca
# =========================
## Off screen: the song is over, the people go home and Clara walks over
## with her guitar case and sits at the other end of the bench.
func _song_ends() -> void:
	_fade_out_opening(2.0)
	if applause_sfx:
		SoundManager.play_sfx(applause_sfx, applause_db)
	for listener in audience.get_children():
		_set_npc_active(listener, false)

func _clara_comes_over() -> void:
	await get_tree().create_timer(1.5).timeout
	clara.global_position = _point("ClaraEntry")
	# Along the paving (no lawns, no hedges) to the front of the bench, then
	# the last step onto the seat (it is inside the bench's collision).
	var route: Array[Vector2] = []
	route.assign(cutscene_nav.route(clara.global_position, _point("ClaraBenchFront"), true).slice(1))
	route.append(_point("ClaraBenchSeat"))
	await clara.walk_path(route, CLARA_WALK_SPEED)
	clara.sprite.play("sit")
	_seat_on_bench(clara, true)
	await get_tree().create_timer(0.5).timeout

# =========================
# 4. La cancion
# =========================
func _clara_takes_guitar() -> void:
	clara.sprite.play("play_sit")
	SoundManager.set_music(soft_guitar, soft_guitar_db)

## She sings the line wrong on purpose over her own guitar.
func _clara_sings_despacio() -> void:
	SoundManager.set_music(soft_guitar, soft_guitar_db - 14.0)
	if despacio_clip:
		SoundManager.play_sfx(despacio_clip, despacio_db)

func _clara_stops_singing() -> void:
	SoundManager.set_music(soft_guitar, soft_guitar_db)

# =========================
# 5. El verso
# =========================
## Twine: El Verso. Clara accompanies, Alice sings with her eyes closed (the
## rhythm minigame), her light grows with her streak; at the bridge Clara
## lifts her hand from the strings and Alice goes on alone.
func _the_verse() -> void:
	_stage = Stage.VERSE
	await _talk("verse_intro")
	# Clara lets the bench guitar die away and starts the song's own intro.
	SoundManager.set_music(null)
	_darken_for_verse()
	await get_tree().create_timer(soft_guitar_out_time).timeout
	var light: SingerLight = singer_light_scene.instantiate()
	light.min_radius = verse_light_min_radius
	add_child(light)
	light.global_position = player.global_position
	var rhythm: RhythmGame = rhythm_scene.instantiate()
	rhythm.chart_path = verse_chart
	add_child(rhythm)
	rhythm.space_changed.connect(light.set_level)
	rhythm.section_started.connect(_on_verse_section)
	clara.sprite.play("play_sit")
	if not rhythm.start():
		rhythm.queue_free()
		_open_eyes(light)
		return
	var result: Array = await rhythm.finished
	GameManager.clara_verse_accuracy = result[0]
	GameManager.clara_confidence += result[1]
	clara.sprite.play("sit")
	rhythm.queue_free()
	_open_eyes(light)

## Only Alice and her light: the night tint goes almost black and the
## street lamps (their lights, cones and halos) go out.
func _darken_for_verse() -> void:
	_night_color = night_filter.color
	var tween := create_tween().set_parallel()
	tween.tween_property(night_filter, "color", verse_dark_color, verse_dark_time)
	tween.tween_property(street_lamps, "modulate:a", 0.0, verse_dark_time)
	for light in street_lamps.find_children("*", "PointLight2D", true, false):
		_lamp_energy[light] = light.energy
		tween.tween_property(light, "energy", 0.0, verse_dark_time)

## The night as it was, over `time` (0: at once).
func _restore_night(time: float) -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(night_filter, "color", _night_color, maxf(time, 0.01))
	tween.tween_property(street_lamps, "modulate:a", 1.0, maxf(time, 0.01))
	for light in _lamp_energy:
		if is_instance_valid(light):
			tween.tween_property(light, "energy", _lamp_energy[light], maxf(time, 0.01))
	await tween.finished

func _on_verse_section(section_name: String) -> void:
	if section_name == "bridge":
		# "(La guitarra se calla. Alice no se da cuenta. Sigue.)"
		clara.sprite.play("sit")

# =========================
# 6. Abrir los ojos / La foto
# =========================
## Twine: Abrir los Ojos, Mirada Sostenida / Mirada Baja, La Foto.
## The silence is still dark, with her light dimming. Her eyes are still
## closed when the screen goes black: the neighbours take their places
## unseen, and the night comes back while she opens them.
func _open_eyes(light: SingerLight) -> void:
	var dim := create_tween()
	dim.tween_property(light, "energy", light.min_energy, 1.0)
	await _talk("verse_end")
	await FadeTransition.fade_out(0.6)
	light.queue_free()
	_gather_neighbours()
	await get_tree().create_timer(eyes_closed_time).timeout
	_restore_night(verse_light_back_time)
	await FadeTransition.fade_in(verse_light_back_time)
	await _talk("open_eyes")
	await _think(OPEN_EYES_THOUGHTS)
	await _talk("look")
	await _the_question()
	await _goodbye()
	await _to_rosa_cafe()

func _gather_neighbours() -> void:
	for neighbour in neighbours.get_children():
		var spot := listen_spots.get_node_or_null(NodePath(neighbour.name)) as Marker2D
		if spot == null:
			_set_npc_active(neighbour, false)
			continue
		_set_npc_active(neighbour, true)
		neighbour.global_position = spot.global_position
		if spot.global_position.y < player.global_position.y - BEHIND_BENCH_MARGIN:
			_face_down(neighbour)
		else:
			_face(neighbour, player.global_position)

## Base sheet NPCs already face the camera; a WalkingNPC needs to be told.
func _face_down(npc: Node2D) -> void:
	if npc is WalkingNPC:
		npc.face_direction(Vector2.DOWN)

func _neighbours_cheer() -> void:
	if neighbour_claps:
		SoundManager.play_sfx(neighbour_claps, neighbour_claps_db)

## Mirada Baja: Toby comes over and rests his snout on her knee.
func _toby_comes() -> void:
	var knee := (listen_spots.get_node("TobyAtKnee") as Marker2D).global_position
	var route: Array[Vector2] = []
	route.assign(cutscene_nav.route(toby.global_position, knee).slice(1))
	await toby.walk_path(route, 40.0)
	_face(toby, player.global_position)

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

## "La gente vuelve poco a poco a lo suyo": one by one they fade back into
## the night.
func _neighbours_leave() -> void:
	var delay := 0.0
	for neighbour in neighbours.get_children():
		if not neighbour.visible:
			continue
		var tween := create_tween()
		tween.tween_interval(delay)
		tween.tween_property(neighbour, "modulate:a", 0.0, 1.2)
		tween.tween_callback(_set_npc_active.bind(neighbour, false))
		delay += 0.7

# =========================
# 7. La pregunta
# =========================
## Twine: La Pregunta and the three confessions. The answer is the anxiety
## puzzle clara_why_here (the only one of the scene: it is a confession).
func _the_question() -> void:
	_stage = Stage.QUESTION
	await _talk("question")

func _play_anxiety_puzzle(puzzle_id: String) -> void:
	var data: AnxietyPuzzleData = ANXIETY_PUZZLES.get(puzzle_id)
	if data == null:
		push_warning("Unknown anxiety puzzle '%s'" % puzzle_id)
		return
	AnxietyPuzzle.play_from_dialogic(self, data)

# =========================
# 8. Despedida
# =========================
## Twine: Despedida. Clara writes on the back of the photo, gets up, walks
## off, turns half way to say her name and leaves whistling.
func _goodbye() -> void:
	_stage = Stage.GOODBYE
	await _talk("goodbye")

## "Se cuelga la guitarra al hombro": up from the bench, in front of it.
func _clara_stands() -> void:
	_seat_on_bench(clara, false)
	clara.global_position = _point("ClaraBenchFront")
	_face(clara, player.global_position)

## "Se gira a medio camino": the timeline waits (Dialogic.paused) while she
## walks to ClaraTurnsBack, then she turns to Alice for her name.
func _clara_walks_off() -> void:
	Dialogic.paused = true
	await _walk_clara(_point("ClaraTurnsBack"))
	_face(clara, player.global_position)
	Dialogic.paused = false

## "Se aleja silbando": off along the paving, then she is gone.
func _clara_leaves() -> void:
	if whistle_sfx:
		SoundManager.play_sfx(whistle_sfx, whistle_db)
	await _walk_clara(_point("ClaraEntry"))
	_set_npc_active(clara, false)

## "(silba bajito)": a couple of seconds of the whistle, faded out.
func _whistle_softly() -> void:
	if whistle_sfx == null:
		return
	var sound := SoundManager.play_sfx(whistle_sfx, whistle_soft_db)
	if sound == null:
		return
	await get_tree().create_timer(whistle_soft_length).timeout
	if is_instance_valid(sound):
		var fade := create_tween()
		fade.tween_property(sound, "volume_db", -60.0, 0.6)
		fade.tween_callback(sound.stop)

func _walk_clara(target: Vector2) -> void:
	var route: Array[Vector2] = []
	route.assign(cutscene_nav.route(clara.global_position, target, true).slice(1))
	if not route.is_empty():
		await clara.walk_path(route, CLARA_WALK_SPEED)

# =========================
# 9. Hacia la cafeteria
# =========================
## Twine: Hacia la Cafeteria. She keeps the photo, thinks the last cloud and
## walks off towards Rosa's; the demo ends there (Rosa's scene is next).
func _to_rosa_cafe() -> void:
	_stage = Stage.ENDING
	while clara.visible:
		await get_tree().process_frame
	await _talk("to_cafe")
	await _think(CAFE_THOUGHTS)
	player.play_animation_backwards("sit_down", "idle_front")
	await get_tree().create_timer(0.5).timeout
	_seat_on_bench(player, false)
	_walk_player(_point("ToRosaCafe"))
	await get_tree().create_timer(WALK_TO_CAFE_TIME).timeout
	FadeTransition.transition_with_interlude(DEMO_END_SCENE, CLOSING_LINES)

# =========================
# Dialogic
# =========================
func _on_dialogic_signal(argument: Variant) -> void:
	if not argument is String:
		return
	match argument:
		"crowd_turns":
			_crowd_turns()
		"clara_fixes_note":
			_clara_fixes_note()
		"alice_looks_down":
			player.face_direction(Vector2.DOWN)
		"clara_song_ends":
			_song_ends()
		"clara_takes_guitar":
			_clara_takes_guitar()
		"clara_sings_despacio":
			_clara_sings_despacio()
		"clara_stops_singing":
			_clara_stops_singing()
		"neighbours_cheer":
			_neighbours_cheer()
		"toby_comes":
			_toby_comes()
		"clara_photo":
			_take_photo()
		"neighbours_leave":
			_neighbours_leave()
		"clara_gives_photo":
			GameManager.add_item("foto_clara")
		"clara_whistles":
			_whistle_softly()
		"clara_gives_number":
			GameManager.add_item("numero_clara")
		"clara_stands":
			_clara_stands()
		"clara_walks_off":
			_clara_walks_off()
		"clara_named":
			Dialogic.VAR.set_variable(CLARA_NAME_VARIABLE, tr(CLARA_NAME))
		"clara_leaves":
			_clara_leaves()
		_:
			if argument.begins_with("anxiety_puzzle:"):
				_play_anxiety_puzzle(argument.get_slice(":", 1))
			elif argument.begins_with("clara_think:"):
				_pending_thoughts.assign(BRANCH_THOUGHTS.get(argument.get_slice(":", 1), []))

## Plays one stretch of the scene (timeline clara_<stretch>) and waits for it to end.
## Waits for any timeline still on screen, then plays the stretch. Right
## after `await ThoughtBox.say()` it can start at once: say() returns only
## once the cloud's layout is gone (DOCS §3).
func _talk(stretch: String) -> void:
	while Dialogic.current_timeline != null:
		await Dialogic.timeline_ended
	Dialogic.start(CLARA_TIMELINE_PREFIX + stretch)
	await Dialogic.timeline_ended

func _think(lines: Array[String]) -> void:
	await ThoughtBox.say(lines)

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
	var last := Vector2.ZERO
	for point in cutscene_nav.route(player.global_position, target).slice(1):
		var leg := point - player.global_position
		if leg.length() < 0.5:
			continue
		last = leg
		var suffix := player.get_direction_suffix(leg)
		player.play_animation("walk_" + suffix, "idle_" + suffix)
		var tween := create_tween()
		tween.tween_property(player, "global_position", point, leg.length() / ALICE_CUTSCENE_SPEED)
		await tween.finished
	if last != Vector2.ZERO:
		player.face_direction(last)

## Turns a sheet NPC towards target. The sheet's characters face right.
func _face(npc: Node2D, target: Vector2) -> void:
	if npc is WalkingNPC:
		npc.face_direction(target - npc.global_position)
	elif absf(target.x - npc.global_position.x) > 1.0:
		npc.sprite.flip_h = target.x < npc.global_position.x

## The bench's seat and legs (MiddleLayer/AddonsSuperior) sort at y=520, a
## line below where a sitter's feet are (CutscenePoints/AliceBench is at the
## seat, y=512), so the bench would cover whoever sits on it. Alice's sprite
## can't be moved from outside the Player, so while they sit both go one
## z level up (nothing else on screen there should cover them) and sort by
## y between themselves.
func _seat_on_bench(character: Node2D, seated: bool) -> void:
	if character.z_index == (1 if seated else 0):
		return
	character.z_index = 1 if seated else 0
	if character == clara:
		clara.sprite.position.y += -clara_seat_raise if seated else clara_seat_raise

## hide() alone does not disable a node (CLAUDE.md).
func _set_npc_active(npc: Node, is_active: bool) -> void:
	npc.visible = is_active
	npc.process_mode = Node.PROCESS_MODE_INHERIT if is_active else Node.PROCESS_MODE_DISABLED
	for shape in npc.find_children("*", "CollisionShape2D"):
		shape.set_deferred("disabled", not is_active)
