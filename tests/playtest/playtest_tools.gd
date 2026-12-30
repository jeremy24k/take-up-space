extends Node
## Test-only helper for blind playtests driven through the godot-runtime MCP.
## Never an autoload: a run_script snippet adds it under /root while a test
## runs, so nothing of it reaches project.godot or the shipped game.
## - Records everything the Master bus outputs while the speakers stay silent:
##   AudioEffectRecord on Master still captures with Master muted (checked
##   2026-12-21), so the bus is simply muted.
## - listen(): saves the audio since the last save to a WAV and keeps going.
## - Saves on its own whenever the scene changes, so no audio is lost.
## - Rhythm assist: puts every RhythmGame (Clara's songs) in auto_play.
## - Turn-based time (on by default): the game stands still while the tester
##   looks and thinks, and runs only while an input is held, plus a short
##   tail, or during wait().
## - Touch: what Alice's last movement input felt like (moved, blocked, slid),
##   on properties a simulate_input `watch` can read.
## - zoom_shot(): a magnified PNG of the screen around Alice.

# =========================
# Configuration
# =========================
const NODE_NAME := "PlaytestTools"
const OUT_DIR := "C:/Users/Usuario/Documents/playtest/audio"
const SHOT_DIR := "C:/Users/Usuario/Documents/playtest/shots"
## Longer stretches are split, so the analyzer (Whisper) stays fast.
const MAX_CLIP_SEC := 540.0
## AudioServer refuses a speed of 0; this is ~0.4 s of drift per hour frozen.
const FROZEN_AUDIO_SPEED := 0.0001
## Things that settle on their own keep the game running at most this long.
const MAX_SETTLE_SEC := 6.0
## Right after a scene change, the new scene gets this long to fade in.
const SCENE_SETTLE_SEC := 1.0
## Below this share of the expected step, a physics frame counts as blocked.
const BLOCKED_RATIO := 0.25
## A step that turns more than ~18° away from the input counts as a slide.
const SLIDE_DOT := 0.95
## Frames (at 60 per s) before a bump or slide is reported.
const FEEL_MIN_FRAMES := 3
const MOVE_ACTIONS := ["ui_left", "ui_right", "ui_up", "ui_down"]

# =========================
# State
# =========================
var _record: AudioEffectRecord
var _record_index: int = -1
var _saved_mute: bool = false
var _counter: int = 0
var _shot_counter: int = 0
var _scene_name: String = ""
## Active game time (s the game actually ran) when the current clip started.
var _clip_start: float = 0.0
## Real time (s since launch) when the current clip started.
var _clip_start_real: float = 0.0
## Audio of the current clip recorded before the last freeze.
var _banked := PackedByteArray()
## Recorder joins (see _append_clip): frames dropped at each end of a piece
## (one mix block) and frames crossfaded at each join (~2 ms at 48 kHz).
const JOIN_TRIM_FRAMES := 64
const JOIN_FADE_FRAMES := 96
var _banked_format: AudioStreamWAV
## When the recorder last started; reading it before its first mix fails.
var _record_started_us: int = 0
var rhythm_assist: bool = false

## Turn-based time. Read-only for snippets: use set_turn_based().
var turn_based: bool = true
## Tail after the last input, in s (tunable from a snippet).
var input_tail: float = 0.25
## True while the game clock runs.
var time_running: bool = true
## Seconds the game has actually run since the tools started.
var active_time: float = 0.0
var _run_until_us: int = 0
var _settle_started_us: int = -1
var _scene_changed_us: int = 0
var _chapter_pending: String = ""

## Touch: Alice's position on screen (viewport px, 1280x768) and in the world.
var alice_pos: Vector2 = Vector2.ZERO
var alice_world_pos: Vector2 = Vector2.ZERO
## How far she walked during the last movement input, in screen px (world
## distance times the camera zoom; the camera follows her, so her place on
## screen barely changes).
var moved: Vector2 = Vector2.ZERO
var moved_px: float = 0.0
## The input pushed her somewhere and she stopped (blocked) or was turned
## aside (slid) for a moment, as a player would feel it.
var bumped: bool = false
var slid: bool = false
## False when she did not respond to the movement input at all
## (a dialogue or a scene had control).
var controllable: bool = true
## One short line with all of the above, for a single watch.
var feel: String = "no movement yet"
var _stroke_active: bool = false
var _stroke_start: Vector2 = Vector2.ZERO
var _stroke_dir_word: String = ""
var _free_frames: int = 0
var _blocked_frames: int = 0
var _slid_frames: int = 0
var _locked_frames: int = 0
var _last_world_pos: Vector2 = Vector2.ZERO
var _had_player: bool = false

# =========================
# Entry point for snippets
# =========================
## Returns the helper, creating it (recording, muted, turn-based) on the
## first call.
static func ensure(tree: SceneTree) -> Node:
	var existing := tree.root.get_node_or_null(NODE_NAME)
	if existing:
		return existing
	var tools: Node = load("res://tests/playtest/playtest_tools.gd").new()
	tools.name = NODE_NAME
	tree.root.add_child(tools)
	return tools

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Read Alice after her own physics step.
	process_physics_priority = 100
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(SHOT_DIR)
	_counter = _count_files(OUT_DIR, ".wav")
	_shot_counter = _count_files(SHOT_DIR, ".png")
	_scene_name = _current_scene_name()
	_start_recording()
	get_tree().node_added.connect(_on_node_added)
	_all_nodes(get_tree().root)  # tags the RhythmGames already in the scene
	_apply_clock(_should_run())

func _exit_tree() -> void:
	Engine.time_scale = 1.0
	AudioServer.playback_speed_scale = 1.0
	_stop_recording()

# =========================
# Recording
# =========================
func _start_recording() -> void:
	var master := AudioServer.get_bus_index("Master")
	_record = AudioEffectRecord.new()
	_record.format = AudioStreamWAV.FORMAT_16_BITS
	AudioServer.add_bus_effect(master, _record)
	_record_index = AudioServer.get_bus_effect_count(master) - 1
	_saved_mute = AudioServer.is_bus_mute(master)
	AudioServer.set_bus_mute(master, true)
	_resume_recording()
	_clip_start = active_time
	_clip_start_real = _real_time()

func _stop_recording() -> void:
	if _record == null:
		return
	_record.set_recording_active(false)
	var master := AudioServer.get_bus_index("Master")
	if _record_index >= 0 and _record_index < AudioServer.get_bus_effect_count(master) \
			and AudioServer.get_bus_effect(master, _record_index) == _record:
		AudioServer.remove_bus_effect(master, _record_index)
	AudioServer.set_bus_mute(master, _saved_mute)
	_record = null

func _resume_recording() -> void:
	_record.set_recording_active(true)
	_record_started_us = Time.get_ticks_usec()

## Moves what the recorder holds into the bank. Starting the recorder again
## empties it, so this runs before every freeze and every save.
func _bank_recording() -> void:
	if _record == null or not _record.is_recording_active():
		return
	# AudioEffectRecord errors out when nothing was mixed yet (a few ms).
	if Time.get_ticks_usec() - _record_started_us < 100000:
		_record.set_recording_active(false)
		return
	var clip: AudioStreamWAV = _record.get_recording()
	_record.set_recording_active(false)
	if clip == null or clip.data.is_empty():
		return
	if _banked_format == null:
		_banked_format = clip
	_append_clip(clip)

## Glues a piece between two freezes onto the bank without clicks. Each piece
## starts and ends with a stale mix block (one block, ~64 samples, held flat
## across the freeze): Sonido's analyzer found most of round 2's clicks on
## those runs, and the rest on the joins (2026-12-22). So both ends lose one
## block and the join gets a short crossfade. The WAV comes out a few ms
## shorter per freeze; the sidecar times are not adjusted for that.
func _append_clip(clip: AudioStreamWAV) -> void:
	var frame_bytes := (2 if clip.stereo else 1) * 2  # 16-bit samples
	var data := clip.data
	var trim := JOIN_TRIM_FRAMES * frame_bytes
	if data.size() > trim * 4:
		data = data.slice(trim, data.size() - trim)
	var fade := mini(JOIN_FADE_FRAMES * frame_bytes, mini(_banked.size(), data.size()) / 2)
	fade -= fade % frame_bytes
	if fade <= 0:
		_banked.append_array(data)
		return
	# Overlap the bank's tail with the piece's head, fading one into the other.
	var tail_start := _banked.size() - fade
	var steps := fade / 2
	for i in steps:
		var t := float(i / (frame_bytes / 2)) / float(fade / frame_bytes)
		var a := _banked.decode_s16(tail_start + i * 2)
		var b := data.decode_s16(i * 2)
		_banked.encode_s16(tail_start + i * 2, clampi(roundi(lerpf(a, b, t)), -32768, 32767))
	_banked.append_array(data.slice(fade))

## Saves what was heard since the last save and keeps recording.
## Returns the WAV path, or "" when nothing was recorded.
func listen() -> String:
	return _save(_scene_name)

func _save(scene_name: String) -> String:
	if _record == null:
		return ""
	_bank_recording()
	var data := _banked
	var format := _banked_format
	_banked = PackedByteArray()
	_banked_format = null
	if time_running:
		_resume_recording()
	var started := _clip_start
	var started_real := _clip_start_real
	_clip_start = active_time
	_clip_start_real = _real_time()
	if data.is_empty() or format == null:
		return ""
	var clip := AudioStreamWAV.new()
	clip.format = format.format
	clip.mix_rate = format.mix_rate
	clip.stereo = format.stereo
	clip.data = data
	_counter += 1
	var path := "%s/%03d_%s.wav" % [OUT_DIR, _counter, scene_name]
	clip.save_to_wav(path)
	# Sidecar for the analyzer. Game time counts only the time the game ran,
	# so it matches the WAV's length; real time includes the frozen pauses.
	var info := FileAccess.open(path.get_basename() + ".txt", FileAccess.WRITE)
	if info:
		info.store_string(("scene=%s\nstart_game_time_s=%.2f\nend_game_time_s=%.2f\nmix_rate=%d\n"
				+ "start_real_time_s=%.2f\nend_real_time_s=%.2f\n")
				% [scene_name, started, _clip_start, int(AudioServer.get_mix_rate()),
				started_real, _clip_start_real])
		info.close()
	return path

func _real_time() -> float:
	return Time.get_ticks_msec() / 1000.0

func _count_files(dir_path: String, extension: String) -> int:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return 0
	var count := 0
	for f in dir.get_files():
		if f.ends_with(extension):
			count += 1
	return count

# =========================
# Turn-based time
# =========================
## Turns turn-based time on or off. Off = the game runs in real time.
func set_turn_based(on: bool) -> String:
	turn_based = on
	_apply_clock(_should_run())
	return "turn-based time %s" % ("on" if on else "off")

## Lets the game run on its own for `seconds` of game time, as if the
## player just waited. Returns at once; the game runs in the background.
func wait(seconds: float) -> String:
	_run_until_us = maxi(_run_until_us, Time.get_ticks_usec() + int(seconds * 1000000.0))
	_apply_clock(true)
	return "waiting %.1f s" % seconds

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event.is_echo() or not event.is_pressed():
		return
	_on_input_pressed()
	_apply_clock(true)
	if _is_move_event(event) and not _any_move_held_except(event):
		_start_stroke(event)

func _on_input_pressed() -> void:
	_run_until_us = maxi(_run_until_us, Time.get_ticks_usec() + int(input_tail * 1000000.0))

func _should_run() -> bool:
	if not turn_based:
		return true
	var now := Time.get_ticks_usec()
	if _any_input_held():
		_run_until_us = maxi(_run_until_us, now + int(input_tail * 1000000.0))
		return true
	if now < _run_until_us:
		return true
	if _rhythm_running():
		return true
	if _settling():
		if _settle_started_us < 0:
			_settle_started_us = now
		if now - _settle_started_us < int(MAX_SETTLE_SEC * 1000000.0):
			return true
	else:
		_settle_started_us = -1
	return false

## Things that finish on their own and would look broken if frozen halfway:
## text still being typed, a fade, a scene that just loaded, a chapter start.
func _settling() -> bool:
	if _chapter_pending != "":
		if _scene_name == _chapter_pending and not FadeTransition.is_covering(0.02):
			_chapter_pending = ""
		else:
			return true
	if Time.get_ticks_usec() - _scene_changed_us < int(SCENE_SETTLE_SEC * 1000000.0):
		return true
	# Typing text, portrait/textbox animations and short [wait]s between
	# lines: the tester can't act on any of them.
	if Dialogic.current_state in [DialogicGameHandler.States.REVEALING_TEXT,
			DialogicGameHandler.States.ANIMATING, DialogicGameHandler.States.WAITING]:
		return true
	# Dialogic ignores Space for a moment after a line is shown; frozen in
	# that moment, the next press would be lost.
	if Dialogic.Inputs.is_input_blocked():
		return true
	# Same for choices: they ignore input for a moment after showing up.
	if Dialogic.current_state == DialogicGameHandler.States.AWAITING_CHOICE \
			and not Dialogic.Choices._choice_blocker.is_stopped():
		return true
	# An anxiety puzzle that isn't taking keys is opening, closing or showing
	# a stumble: none of it is the tester's turn.
	for node in get_tree().get_nodes_in_group(&"_playtest_puzzle"):
		if is_instance_valid(node) and node.is_inside_tree() and not node.get("_accepting"):
			return true
	return FadeTransition.is_covering(0.02) and not FadeTransition.is_covering(0.98)

func _apply_clock(run: bool) -> void:
	if run == time_running and Engine.time_scale == (1.0 if run else 0.0):
		return
	time_running = run
	Engine.time_scale = 1.0 if run else 0.0
	AudioServer.playback_speed_scale = 1.0 if run else FROZEN_AUDIO_SPEED
	if _record == null:
		return
	if run:
		_resume_recording()
	else:
		_bank_recording()

func _any_input_held() -> bool:
	if Input.is_anything_pressed():
		return true
	for action in InputMap.get_actions():
		if Input.is_action_pressed(action):
			return true
	return false

func _rhythm_running() -> bool:
	for node in get_tree().get_nodes_in_group(&"_playtest_rhythm"):
		if is_instance_valid(node) and node.get("_running"):
			return true
	return false

# =========================
# Touch (what the player feels)
# =========================
func _is_move_event(event: InputEvent) -> bool:
	for action in MOVE_ACTIONS:
		if event.is_action_pressed(action):
			return true
	return false

func _any_move_held_except(event: InputEvent) -> bool:
	for action in MOVE_ACTIONS:
		if Input.is_action_pressed(action) and not event.is_action(action):
			return true
	return false

func _start_stroke(event: InputEvent) -> void:
	_stroke_active = true
	_stroke_dir_word = ""
	for action in MOVE_ACTIONS:
		if event.is_action(action):
			_stroke_dir_word = action.trim_prefix("ui_")
	var player := _player()
	if player:
		_stroke_start = player.global_position
		_last_world_pos = player.global_position
	_free_frames = 0
	_blocked_frames = 0
	_slid_frames = 0
	_locked_frames = 0
	moved = Vector2.ZERO
	moved_px = 0.0
	bumped = false
	slid = false
	controllable = true

func _physics_process(delta: float) -> void:
	var player := _player()
	if player == null:
		_had_player = false
		return
	alice_world_pos = player.global_position
	alice_pos = player.get_global_transform_with_canvas().origin
	if not _had_player:
		_had_player = true
		_last_world_pos = alice_world_pos
		return
	var step := alice_world_pos - _last_world_pos
	_last_world_pos = alice_world_pos
	if not _stroke_active or delta <= 0.0:
		return
	var dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if dir != Vector2.ZERO:
		if not player.can_move:
			_locked_frames += 1
		else:
			var expected: float = Player.SPEED * player.speed_scale * delta
			var along := step.dot(dir.normalized())
			if along < expected * BLOCKED_RATIO:
				_blocked_frames += 1
			elif step.normalized().dot(dir.normalized()) < SLIDE_DOT:
				_slid_frames += 1
			else:
				_free_frames += 1
	moved = (alice_world_pos - _stroke_start) * _screen_scale()
	moved_px = moved.length()
	bumped = _blocked_frames >= FEEL_MIN_FRAMES
	slid = _slid_frames >= FEEL_MIN_FRAMES
	controllable = _locked_frames == 0 or _free_frames + _blocked_frames + _slid_frames > 0
	feel = _describe()

func _describe() -> String:
	if not controllable:
		return "pressed %s: Alice did not respond (not in control)" % _stroke_dir_word
	var parts: Array[String] = []
	if moved_px < 1.0:
		parts.append("pressed %s: did not move" % _stroke_dir_word)
	else:
		parts.append("pressed %s: moved %d px %s" % [_stroke_dir_word, roundi(moved_px), _dir_word(moved)])
	if bumped:
		parts.append("bumped into something")
	if slid:
		parts.append("slid along something")
	return ", ".join(parts)

func _dir_word(v: Vector2) -> String:
	var words: Array[String] = []
	if absf(v.y) > absf(v.x) * 0.4:
		words.append("up" if v.y < 0.0 else "down")
	if absf(v.x) > absf(v.y) * 0.4:
		words.append("left" if v.x < 0.0 else "right")
	return "-".join(words)

## World px to screen px: the camera zoom times the canvas scale.
func _screen_scale() -> Vector2:
	var xform := get_viewport().get_canvas_transform()
	return xform.get_scale()

func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player

# =========================
# Zoomed screenshot
# =========================
## Saves the screen around Alice, magnified `zoom` times with sharp pixels,
## and returns the PNG path ("" if she is not on screen). Only what is
## already visible: nothing off screen, nothing hidden.
func zoom_shot(zoom: int = 3, half_size: Vector2 = Vector2(160, 96)) -> String:
	var player := _player()
	if player == null:
		return ""
	var image := get_viewport().get_texture().get_image()
	var view_size := get_viewport().get_visible_rect().size
	var ratio := Vector2(image.get_size()) / view_size
	var center := player.get_global_transform_with_canvas().origin * ratio
	var half := half_size * ratio
	var rect := Rect2i(Vector2i(center - half), Vector2i(half * 2.0))
	rect = rect.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	if rect.size.x <= 0 or rect.size.y <= 0:
		return ""
	var crop := image.get_region(rect)
	var out_size := Vector2i(Vector2(rect.size) / ratio * zoom)
	crop.resize(out_size.x, out_size.y, Image.INTERPOLATE_NEAREST)
	_shot_counter += 1
	var path := "%s/%03d_%s_zoom.png" % [SHOT_DIR, _shot_counter, _scene_name]
	crop.save_png(path)
	return path

# =========================
# Scene changes
# =========================
func _process(delta: float) -> void:
	if time_running:
		# delta is scaled by time_scale, which is 1 while running.
		active_time += delta
	var now := _current_scene_name()
	if now != _scene_name and now != "":
		_save(_scene_name)
		_scene_name = now
		_scene_changed_us = Time.get_ticks_usec()
		_had_player = false
	elif _record and active_time - _clip_start > MAX_CLIP_SEC:
		_save(_scene_name)
	_apply_clock(_should_run())

func _current_scene_name() -> String:
	var scene := get_tree().current_scene
	if scene == null or scene.scene_file_path == "":
		return ""
	return scene.scene_file_path.get_file().get_basename()

# =========================
# Chapter starts
# =========================
## The chapters in play order, with their scenes. Each start sets the state a
## player would carry in after a normal run of the chapters before it.
const CHAPTERS := {
	"apartment": "res://scenes/prologue_scene/scenes/apartment.tscn",
	"metro": "res://scenes/prologue_scene/scenes/metro_stations.tscn",
	"train": "res://scenes/prologue_scene/scenes/metro_train_interior.tscn",
	"unknown_station": "res://scenes/prologue_scene/scenes/unknown_station.tscn",
	"street": "res://scenes/street_scenes/scenes/street_zone_1.tscn",
	"leo": "res://scenes/leo_store_scene/scenes/leo_store.tscn",
	"plaza": "res://scenes/plaza_scene/scenes/plaza.tscn",
	"plaza_metro": "res://scenes/plaza_scene/scenes/plaza_metro.tscn",
	"clara": "res://scenes/plaza_scene/scenes/plaza_night.tscn",
	"demo_end": "res://scenes/demo_end/demo_end.tscn",
}

## Resets the game state, fills in what the earlier chapters leave behind and
## goes to the chapter's scene. `lang` ("es"/"en") changes the language for
## this run only, without touching the player's saved settings.
## With turn-based time, the game runs until the chapter's scene has faded in.
## Returns "" for an unknown chapter.
func start_chapter(chapter: String, lang: String = "") -> String:
	if not CHAPTERS.has(chapter):
		return ""
	if lang != "":
		Localization._apply(lang)
	if Dialogic.current_timeline != null:
		ThoughtBox.end_timeline_safely()
	GameManager.reset()
	var order: Array = CHAPTERS.keys()
	var reached := order.find(chapter)
	if reached > order.find("apartment"):
		GameManager.quest_step = 4
		GameManager.mirror_seen = true
		GameManager.mirror_practice_done = true
		GameManager.prep_items_unlocked = true
		GameManager.missing_prep_items.clear()
		for item in ["alice_wallet", "alice_headphones", "alice_shoes", "alice_backpack"]:
			GameManager.add_item(item)
	if reached > order.find("street"):
		GameManager.street_arrival_seen = true
		GameManager.glass_tower_seen = true
		GameManager.street_couple_cleared = true
		GameManager.street_car_gone = true
	if reached > order.find("leo"):
		GameManager.leo_greeted = true
		GameManager.leo_crush_thought_shown = true
		GameManager.leo_has_tuna = true
		GameManager.leo_talk_done = true
		GameManager.leo_gave_number = true
		GameManager.add_item("leo_number")
	if reached > order.find("plaza"):
		GameManager.plaza_stage = GameManager.PlazaStage.LIA_HOME
		GameManager.lia_pigeons_seen = true
		GameManager.add_item("dibujo_lia")
	if reached > order.find("plaza_metro"):
		GameManager.plaza_stage = GameManager.PlazaStage.MISSED_TRAIN
	var path: String = CHAPTERS[chapter]
	_chapter_pending = path.get_file().get_basename()
	_settle_started_us = -1
	_apply_clock(true)
	FadeTransition.transition_to_scene(path)
	return chapter

# =========================
# Rhythm assist
# =========================
## While a RhythmGame plays, time runs in real time even with turn-based time
## on: the song can't stop and wait. With the assist on, it plays itself.
func set_rhythm_assist(on: bool) -> int:
	rhythm_assist = on
	var count := 0
	for node in _all_nodes(get_tree().root):
		if node is RhythmGame:
			node.auto_play = on
			count += 1
	return count

func _on_node_added(node: Node) -> void:
	if node is AnxietyPuzzle:
		node.add_to_group(&"_playtest_puzzle")
	if node is RhythmGame:
		node.add_to_group(&"_playtest_rhythm")
		if rhythm_assist:
			node.auto_play = true

func _all_nodes(from: Node) -> Array[Node]:
	var out: Array[Node] = [from]
	for child in from.get_children():
		if child is RhythmGame:
			child.add_to_group(&"_playtest_rhythm")
		if child is AnxietyPuzzle:
			child.add_to_group(&"_playtest_puzzle")
		out.append_array(_all_nodes(child))
	return out
