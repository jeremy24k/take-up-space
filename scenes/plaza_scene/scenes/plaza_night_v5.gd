extends Node2D

# =========================
# Plaza at night (Clara's scene)
# =========================
## The plaza after Alice misses the last train: night, almost empty, and
## Clara singing "Grito en voz baja" (Alice's song) across the plaza.
## Script: narrative/escena_clara_v5_lectura.md. Dialogue lives in
## dialogic/timeline/plaza_night_v5/*, one timeline per stretch between two
## silences or thoughts; the thoughts (ThoughtBox) are in this script.
##
## Clara leaves a gap in the song twice: the first time Alice fills it without
## meaning to, is looked at and runs; the second time she notices, opens her
## eyes and chooses.
##
## Flow:
##   1. La cancion: Alice comes up from the metro and, when Clara comes into
##      view, joins the back of the crowd (CutscenePoints/CrowdEdge).
##   2. El hueco: she follows the song with the arrows, Clara stops, and what
##      is left is her hum. They look at her and she runs off.
##   3. La banca: the plaza empties; Clara asks if she can sit down.
##   4. Un momento compartido: Clara plays and Alice ends up singing.
##   5. El segundo hueco: the verse stops before the bridge. The choice.
##   6. La fotografia, El Refugio: the photo and the anxiety puzzle.
##   7. La despedida: "¡Espera!", and only then Clara's name.
##   8. Cierre: the whistle dies away, Alice walks off; demo_end.
## Every place comes from a Marker2D of the scene, never from fixed
## coordinates.

const TIMELINES := "res://dialogic/timeline/plaza_night_v5/%s.dtl"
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
const CLARA_ONE_SHOTS: Array[String] = ["photo_give_sit", "photo_hesitate_sit"]
const DEMO_END_SCENE := "res://scenes/demo_end/demo_end.tscn"
## Clara's name in the dialogue box: clara.dch shows {ClaraName}. Until she
## introduces herself (Despedida) it is "Chica de la guitarra".
const CLARA_NAME_VARIABLE := "ClaraName"
const CLARA_UNKNOWN_NAME := "Chica de la guitarra"
const CLARA_NAME := "Clara"
## "Rompecabezas de la Ansiedad" played from the timelines with
## [signal arg="anxiety_puzzle:<id>"]. The result goes to {anxiety_result}.
const ANXIETY_PUZZLES := {
	"clara_lost": preload("res://scenes/plaza_scene/puzzles/clara_lost.tres"),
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
## The flight goes dark this long before her last thought is over.
const FLEE_DARK_LEAD := 1.3
const FLEE_FADE_TIME := 0.8
## The section of the chart Clara stops before, to leave Alice the gap.
const GAP_SECTION := "bridge"
const GAP_THOUGHTS: Array[String] = ["...No suena la guitarra."]
const WAITING_THOUGHTS: Array[String] = ["Me está esperando."]
const STAY_THOUGHTS: Array[String] = ["Puedo irme.", "...No quiero."]
## Confidence for the choice, on top of what the verse itself gives. Not
## finding her voice is not a failure.
const SING_CONFIDENCE := 2
const NO_VOICE_CONFIDENCE := 1
## The play-along: after the first wrong note.
const FIRST_BREAK_THOUGHTS: Array[String] = ["¿Fui yo? ...No. Fue ella."]
## The first gap: the voice that is left is hers.
const FIRST_GAP_THOUGHTS: Array[String] = ["...Esa soy yo."]
const FLEE_THOUGHTS: Array[String] = ["Todos me miran.", "...Mejor me voy."]
const SHAME_THOUGHTS: Array[String] = ["Qué vergüenza..."]
const NOWHERE_THOUGHTS: Array[String] = ["¿Cómo voy a volver a casa ahora?", "No tengo a dónde ir."]
const NEIGHBOURS_THOUGHTS: Array[String] = ["¿Desde cuándo están ahí?"]
const STILL_HERE_THOUGHTS: Array[String] = ["...Y yo sigo aquí."]
const PHOTO_THOUGHTS: Array[String] = ["...Esa soy yo."]
const WHO_THOUGHTS: Array[String] = ["De parte de... ¿quién?"]
## Thoughts at the end of a menu branch: the timeline asks for them with
## [signal arg="clara_think:<key>"] and they play once it has ended.
const BRANCH_THOUGHTS := {
	"favorite": ["Es mi favorita."],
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
## Clara singing "Grito en voz baja" (Sonido): tracks and bars of the song
## she plays while Alice arrives. See ClaraOpeningSong: it plays straight
## through and only the guitar changes, in some bars.
@export_file("*.json") var opening_data: String = "res://audio/music/clara_v5/opening.json"
## After the hum, before Alice knows it was hers.
@export var first_gap_beat: float = 1.2
## The voice gets louder as Alice gets closer to Clara.
@export var opening_far_db: float = -18.0
@export var opening_near_db: float = 0.0
@export var opening_far_distance: float = 900.0
@export var opening_near_distance: float = 200.0
## The way she hurries off from the crowd: round the fountain (straight there
## is too short to hurry) to the farthest bench.
@export var flee_path: PackedVector2Array = [
	Vector2(722, 630), Vector2(650, 770), Vector2(500, 690), Vector2(345, 535)]
## She walks this slowly while the player reads Clara calling her back, and
## never goes so far that less than `flee_reserve` px of the way are left for
## the two thoughts.
@export var flee_slow_speed: float = 32.0
@export var flee_reserve: float = 430.0

@export_group("On the bench")
## Clara playing the opening, very softly, while she talks.
@export var soft_guitar: AudioStream = preload("res://audio/music/clara_guitar_loop.ogg")
@export var soft_guitar_db: float = -10.0
## Alice's first hum on the bench, over Clara's guitar. It fits the chords
## only from this second of soft_guitar's loop, so it waits for it, after at
## least bench_hum_wait.
@export var bench_hum: AudioStream = preload("res://audio/music/clara_v5/bench_hum.ogg")
@export var bench_hum_db: float = -10.0
## A little before 1.1, where it fits: the position comes in steps.
@export var bench_hum_at: float = 1.04
@export var bench_hum_wait: float = 1.5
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
@export var clara_seat_raise: float = 7.0

@export_group("The verse")
@export var rhythm_scene: PackedScene = preload("res://scenes/plaza_scene/rhythm/rhythm_game.tscn")
@export var singer_light_scene: PackedScene = preload("res://scenes/plaza_scene/rhythm/singer_light.tscn")
@export_file("*.json") var verse_chart: String = "res://audio/music/clara_v5/el_verso_v5.json"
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
## Smallest radius of her light while singing: in the dark she must show
## even with no streak.
@export var verse_light_min_radius: float = 30.0

## Alice opens her eyes and sees Clara waiting: a soft light of her own
## (radius, energy, seconds to grow), brighter when the guitar comes back.
@export var clara_light_radius: float = 58.0
@export var clara_light_energy: float = 0.7
@export var clara_light_time: float = 2.0
@export_range(0.0, 1.0) var clara_waiting_level: float = 0.6

@export_group("Neighbours")
## The two people who heard them from far away. Nothing before or after
## mentions them: off, the scene goes straight to the photo.
@export var neighbours_listen: bool = true
## Where the camera goes to show them, from its place over the bench.
@export var neighbours_camera_shift: Vector2 = Vector2(95, 45)
@export var neighbours_leave_time: float = 3.0

## Clara about to give the photo back, stopping, and the beat after it.
@export var hesitate_time: float = 2.0

@export_group("The goodbye")
## Clara whistling as she leaves (Sonido): it moves away and dies out by
## itself, and outlasts her on screen.
@export var whistle_away_sfx: AudioStream = preload("res://audio/music/clara_v5/clara_whistle_away.ogg")
@export var whistle_db: float = 0.0
## "(silba bajito)": quieter, and faded out before it sounds far away.
@export var whistle_sfx: AudioStream = preload("res://audio/sfx/clara_whistle.ogg")
@export var whistle_soft_db: float = -9.0
@export var whistle_soft_length: float = 2.5
## Clara walks away at this speed while Alice watches her, and how long until
## Alice realises she does not know who sent her.
@export var clara_leaving_speed: float = 20.0
@export var watch_her_go_time: float = 1.5
## Her last steps, slow, so the whistle is heard going away.
@export var clara_whistling_speed: float = 20.0
## The camera moves this much towards her when Alice stands up.
@export var goodbye_camera_shift: Vector2 = Vector2(60, 0)

@export_group("The closing")
## Before she walks off, Alice puts her headphones on for a moment and takes
## them down again. Off: she just stays closing_stay_time.
@export var headphones_gesture: bool = true
## The beat before it, how long they stay on, and the beat after it (the
## change itself is instant).
@export var headphones_before_time: float = 1.5
@export var headphones_on_time: float = 2.0
@export var headphones_after_time: float = 1.0
@export var closing_stay_time: float = 2.0
@export var closing_steps_time: float = 3.0
@export var closing_walk_speed: float = 42.0
@export var closing_dark_time: float = 3.5
## Off for now (the user's choice): a hum of hers while she walks, the last
## thing to fade. To bring it back, set the clip here.
@export var closing_hum: AudioStream
@export var closing_hum_db: float = -9.0
@export var closing_hum_out_time: float = 2.5
## Silence over black before demo_end and its song.
@export var closing_silence_time: float = 2.0
@export_group("")

enum Stage { WAITING, MEETING, VERSE, QUESTION, GOODBYE, ENDING }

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
var _clara_leaving: Tween
var _pending_thoughts: Array[String] = []
var _opening: ClaraOpeningSong
## Night tint and lamp energies, to bring them back after the verse.
var _night_color: Color
var _lamp_energy: Dictionary = {}
## Clara's own light in the last chorus (null until then).
var _clara_light: SingerLight
var _alice_light: SingerLight
## The choice of the second gap.
var _keeps_singing: bool = false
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
@onready var clara: WalkingNPC = $MiddleLayer/NPCS/Clara
@onready var audience: Node2D = $MiddleLayer/NPCS/Audience
@onready var listener_blonde: WalkingNPC = $MiddleLayer/NPCS/Audience/ListenerBlonde
@onready var neighbours: Node2D = $MiddleLayer/NPCS/Neighbours
@onready var toby: WalkingNPC = $MiddleLayer/NPCS/Neighbours/Toby
@onready var far_spots: Node2D = $CutscenePoints/FarSpots
@onready var night_filter: CanvasModulate = $LightsContainer/NightFilter
@onready var street_lamps: Node2D = $LightsContainer/StreetLamps

# =========================
# Setup
# =========================
func _ready() -> void:
	Dialogic.signal_event.connect(_on_dialogic_signal)
	Dialogic.VAR.set_variable(CLARA_NAME_VARIABLE, tr(CLARA_UNKNOWN_NAME))
	# Opened on its own (F6) she has picked up nothing: dress her as she left
	# home. In the game she cannot get here without these.
	if GameManager.collected_items.is_empty():
		for item_id in GameManager.missing_prep_items:
			GameManager.add_item(item_id)
	# She lost her phone: the headphones stay around her neck until the closing.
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
## Its own player (not SoundManager's music) because the scene needs to know
## where it is, for the wrong note, and to fade it with Alice's distance.
func _start_opening_song() -> void:
	_opening = ClaraOpeningSong.new()
	add_child(_opening)
	_update_opening_volume()
	_opening.start(opening_data)

func _process(_delta: float) -> void:
	if _stage == Stage.WAITING:
		_update_opening_volume()

func _update_opening_volume() -> void:
	var distance := player.global_position.distance_to(clara.global_position)
	var k := inverse_lerp(opening_far_distance, opening_near_distance, distance)
	_opening.volume_db = lerpf(opening_far_db, opening_near_db, clampf(k, 0.0, 1.0))

## Alice follows the song and the player with the arrows. Clara gets one note
## wrong; some phrases later she stops, singing and playing, and the arrows
## go on: what is left is Alice's hum. Nothing warns the player. If they do
## nothing, everything goes on just the same.
func _follow_the_song() -> void:
	var follow := FollowAlong.new()
	add_child(follow)
	follow.setup(_opening)
	_look_at_clara(3.0)
	if not follow.follow_to_gap():
		follow.queue_free()
		_opening.fade_to(ClaraOpeningSong.SILENT_DB, 1.0)
		_clara_hand_still("play_stand")
		return
	await follow.broke
	await get_tree().create_timer(follow.break_time).timeout
	_think(FIRST_BREAK_THOUGHTS)
	await _opening.gap_started
	_clara_hand_still("play_stand")
	await _opening.gap_ended
	follow.leave()
	get_tree().create_timer(1.0).timeout.connect(follow.queue_free)
	_look_back_at_alice()
	await get_tree().create_timer(first_gap_beat).timeout
	await _think(FIRST_GAP_THOUGHTS)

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
	if _stage == Stage.WAITING and not player.is_control_locked and _clara_on_screen():
		_meet_clara()

func _clara_on_screen() -> bool:
	var on_screen := get_viewport().get_canvas_transform() * clara.global_position
	var rect := get_viewport().get_visible_rect().grow_individual(
		-CLARA_SEEN_MARGIN.x, -CLARA_SEEN_MARGIN.y, -CLARA_SEEN_MARGIN.x, -CLARA_SEEN_MARGIN.y)
	return rect.has_point(on_screen)

## The whole scene, in order.
func _meet_clara() -> void:
	_stage = Stage.MEETING
	player.lock_control()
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
	await _flee_to_bench()
	await _alone_on_the_bench()
	await _clara_comes_over()
	await _a_shared_moment()
	await _the_verse()
	await _after_the_song()
	if neighbours_listen:
		await _the_neighbours()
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
	_stroll(_route_through(flee_path), _flee_speed)

func _flee_speed(left: float) -> float:
	if _flee_hurry_speed <= 0.0:
		return flee_slow_speed * clampf((left - flee_reserve) / 40.0, 0.0, 1.0)
	return _flee_hurry_speed

## Seconds from the first of these thoughts until the screen starts to go dark.
func _flee_dark_at() -> float:
	var time := -FLEE_DARK_LEAD
	for line in FLEE_THOUGHTS:
		time += THOUGHT_BASE_TIME + tr(line).length() * THOUGHT_CHAR_TIME
	return time

## She thinks it while she walks, and the screen goes dark with her still
## walking, near the end of the last thought. A short black, and she is
## already sitting on the farthest bench.
func _flee_to_bench() -> void:
	_think(FLEE_THOUGHTS)
	_flee_hurry_speed = _stroll_left / (_flee_dark_at() + FLEE_FADE_TIME + 0.4)
	await get_tree().create_timer(_flee_dark_at()).timeout
	await FadeTransition.fade_out(FLEE_FADE_TIME)
	await _thoughts_gone()
	_strolling = false
	await get_tree().process_frame
	_opening.stop()
	_set_npc_active(clara, false)
	for listener in audience.get_children():
		if listener != listener_blonde:
			_set_npc_active(listener, false)
	player.global_position = _point("AliceBench")
	# Facing right first: the seated poses are drawn turned to Clara.
	player.face_direction(Vector2.RIGHT)
	player.play_animation("sit_down", "idle_front")
	_seat_on_bench(player, true)
	await get_tree().create_timer(0.6).timeout
	await _look_at_bench(0.05)
	await FadeTransition.fade_in(0.8)

# =========================
# 3. La banca
# =========================
func _look_at_bench(time: float) -> void:
	var middle := (_point("AliceBench") + _point("ClaraBenchSeat")) * 0.5
	await player.pan_camera_to(middle + Vector2(0, bench_camera_drop), time)

func _pause(time: float) -> void:
	await get_tree().create_timer(time).timeout

func _alone_on_the_bench() -> void:
	await _talk("bench")
	await _think(SHAME_THOUGHTS)
	_last_listener_leaves()
	await _pause(plaza_empties_time)
	await _think(NOWHERE_THOUGHTS)
	await _pause(nowhere_time)

## "La plaza se vacía": the last one of the crowd crosses the far side.
func _last_listener_leaves() -> void:
	listener_blonde.global_position = _point("CrowdLeavesFrom")
	await _walk_npc(listener_blonde, _point("CrowdLeavesTo"))
	_set_npc_active(listener_blonde, false)

## She stops in front of the bench and asks; she only sits once Alice says so.
func _clara_comes_over() -> void:
	_set_npc_active(clara, true)
	_clara_carries("hand_")
	clara.global_position = _point("ClaraEntry")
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
	var hum := await _hum_on_the_bench()
	await _talk("hum")
	_alice_eyes_closed(false)
	while is_instance_valid(hum):
		await get_tree().process_frame

## With her mouth closed, when Clara's loop comes round to the right chord.
func _hum_on_the_bench() -> AudioStreamPlayer:
	if bench_hum == null:
		await _pause(bars_time)
		return null
	await _pause(bench_hum_wait)
	var guitar := _bench_guitar()
	if guitar:
		var last := guitar.get_playback_position()
		while guitar.playing:
			await get_tree().process_frame
			var now := guitar.get_playback_position()
			# now < last: the loop has started again.
			if now >= bench_hum_at and (last < bench_hum_at or now < last):
				break
			last = now
	return SoundManager.play_sfx(bench_hum, bench_hum_db)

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
	_alice_light = singer_light_scene.instantiate()
	_alice_light.min_radius = verse_light_min_radius
	add_child(_alice_light)
	_alice_light.global_position = player.global_position
	var rhythm: RhythmGame = rhythm_scene.instantiate()
	rhythm.chart_path = verse_chart
	rhythm.hold_section = GAP_SECTION
	add_child(rhythm)
	rhythm.space_changed.connect(_alice_light.set_level)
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
	_light_clara(clara_waiting_level)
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
	_alice_light.set_level(1.0)
	await _listen(alice_and_chorus)
	ready_clips.clear()
	player.play_animation("sit_look", "sit_down")
	await _talk("lips_along")

func _clara_takes_over() -> void:
	clara.sprite.play("play_sit")
	_light_clara(1.0)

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

## The night as it was, little by little, while the two lights go out in it.
func _restore_night(time: float) -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(night_filter, "color", _night_color, maxf(time, 0.01))
	tween.tween_property(street_lamps, "modulate:a", 1.0, maxf(time, 0.01))
	for light in _lamp_energy:
		if is_instance_valid(light):
			tween.tween_property(light, "energy", _lamp_energy[light], maxf(time, 0.01))
	var lights: Array[SingerLight] = []
	for light: SingerLight in [_alice_light, _clara_light]:
		if light:
			lights.append(light)
			tween.tween_property(light, "energy", 0.0, time)
	_alice_light = null
	_clara_light = null
	await tween.finished
	for light in lights:
		light.queue_free()

## When the guitar comes back for the last chorus, Clara plays again and the
## light reaches her.
func _on_verse_section(_section_name: String, a_cappella: bool) -> void:
	if not a_cappella and clara.sprite.animation != &"play_sit":
		clara.sprite.play("play_sit")
		_light_clara(1.0)

func _light_clara(level: float) -> void:
	if _clara_light:
		_clara_light.set_level(level)
		return
	_clara_light = singer_light_scene.instantiate()
	_clara_light.min_radius = clara_light_radius * 0.5
	_clara_light.max_radius = clara_light_radius
	_clara_light.min_energy = 0.0
	_clara_light.max_energy = clara_light_energy
	_clara_light.grow_time = clara_light_time
	add_child(_clara_light)
	_clara_light.global_position = clara.global_position
	_clara_light.set_level(level)

# =========================
# 6. Después de la canción / La fotografía
# =========================
## Still in the dark. The night only starts to come back once Clara has said
## she liked it ([signal arg="night_returns"]).
func _after_the_song() -> void:
	await _pause(after_song_time)
	if neighbours_listen:
		_place_neighbours()
	await _talk("after_song")

## In the dark, far away: nobody is seen coming over.
func _place_neighbours() -> void:
	for neighbour in _listeners():
		_set_npc_active(neighbour, true)
		neighbour.global_position = (far_spots.get_node(NodePath(neighbour.name)) as Marker2D).global_position
		_face(neighbour, player.global_position)

func _listeners() -> Array[Node2D]:
	var found: Array[Node2D] = []
	for neighbour in neighbours.get_children():
		if far_spots.has_node(NodePath(neighbour.name)):
			found.append(neighbour)
	return found

## Two people heard them, from far away, and go on with their night.
func _the_neighbours() -> void:
	await _pause(night_back_time * 0.5)
	var bench := (_point("AliceBench") + _point("ClaraBenchSeat")) * 0.5
	await player.pan_camera_to(bench + Vector2(0, bench_camera_drop) + neighbours_camera_shift, 1.5)
	await _talk("neighbours")
	await _think(NEIGHBOURS_THOUGHTS)
	_neighbours_leave()
	await _pause(neighbours_leave_time)
	await _look_at_bench(1.5)
	await _think(STILL_HERE_THOUGHTS)

## The runner goes on running with Toby; the guy fades back into the night
## (his sheet has no walk).
func _neighbours_leave() -> void:
	var away := (far_spots.get_node("RunnerLeavesTo") as Marker2D).global_position
	for neighbour in _listeners():
		_neighbour_leaves(neighbour, away)

func _neighbour_leaves(neighbour: Node2D, away: Vector2) -> void:
	if neighbour is WalkingNPC:
		await _walk_npc(neighbour, away + Vector2(18, 4) if neighbour == toby else away, 70.0)
	else:
		neighbour.sprite.flip_h = not neighbour.sprite.flip_h
		var tween := create_tween()
		tween.tween_property(neighbour, "modulate:a", 0.0, neighbours_leave_time)
		await tween.finished
	_set_npc_active(neighbour, false)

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
	await _talk("home")
	await _talk("refugio")
	await _clara_hesitates()
	await _talk("number")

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
	player.pan_camera_to(middle + Vector2(0, bench_camera_drop) + goodbye_camera_shift, 1.5)
	await _alice_stands()
	player.face_direction(clara.global_position - player.global_position)
	await _talk("name")

## "Se cuelga la guitarra al hombro": up from the bench, a step to the front
## of it, a beat, and she turns to Alice. The dialogue goes on meanwhile.
func _clara_stands() -> void:
	_clara_standing_up = true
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

func _clara_walks_away() -> void:
	var way := _point("ClaraEntry") - clara.global_position
	clara.play_move(way)
	_clara_leaving = create_tween()
	_clara_leaving.tween_property(clara, "global_position", _point("ClaraEntry"), way.length() / clara_leaving_speed)

## "¡Espera!": she stops where she is, still looking ahead.
func _clara_stops() -> void:
	if _clara_leaving:
		_clara_leaving.kill()
	clara.face_direction(Vector2.RIGHT)

## Off along the paving, whistling. The whistle goes on when she is out of
## sight (_the_closing() waits for it).
func _clara_leaves() -> void:
	if whistle_away_sfx:
		_whistle_away = SoundManager.play_sfx(whistle_away_sfx, whistle_db)
	_walk_npc(clara, _point("ClaraGone"), clara_whistling_speed)
	while _on_screen(clara):
		await get_tree().process_frame
	_set_npc_active(clara, false)

func _on_screen(npc: Node2D) -> bool:
	var at := get_viewport().get_canvas_transform() * npc.global_position
	return get_viewport().get_visible_rect().grow(30.0).has_point(at)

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
## No thought, no text and no voice: the whistle dies away, she puts the photo
## away, tries her headphones on and takes them off, and walks off.
func _the_closing() -> void:
	_stage = Stage.ENDING
	while clara.visible or is_instance_valid(_whistle_away):
		await get_tree().process_frame
	await _talk("to_cafe")
	if headphones_gesture:
		await _headphones_on_and_off()
	else:
		await _pause(closing_stay_time)
	SoundManager.set_music(null)
	SoundManager.set_ambience(null)
	player.reset_camera(2.0)
	_stroll(cutscene_nav.route(player.global_position, _point("ToRosaCafe")),
		func(_left: float) -> float: return closing_walk_speed)
	var hum: AudioStreamPlayer = null
	if closing_hum:
		hum = SoundManager.play_sfx(closing_hum, closing_hum_db)
	await _pause(closing_steps_time)
	await FadeTransition.fade_out(closing_dark_time)
	_strolling = false
	if is_instance_valid(hum):
		var last := create_tween()
		last.tween_property(hum, "volume_db", -50.0, closing_hum_out_time)
		await last.finished
		if is_instance_valid(hum):
			hum.stop()
	await _pause(closing_silence_time)
	FadeTransition.transition_to_scene(DEMO_END_SCENE)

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
		"alice_flees":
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
		"clara_whistles":
			_whistle_softly()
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
