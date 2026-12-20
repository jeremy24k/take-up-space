extends Node
# =========================
# Clara's scene, played by itself
# =========================
## Plays plaza_night_v5 from start to DEMO END, as a player would: walks to
## Clara, reads every box, picks the menus, answers the anxiety puzzles,
## follows the arrows of the verse and the waiting arrows, flees to the bench
## and walks out. Mutes the game and ignores gamepads (drift).
##
## Each run is {lang, branch, answer}:
##   lang   "es" / "en"
##   branch "sing" (Seguir cantando) / "voice" (No me sale la voz...)
##   answer "truth" / "basic" / "deny" / "silence": what it builds in every
##          anxiety puzzle (a puzzle without that answer gets "truth").
##   bench  optional: "default" (the scene's AliceBench, the default) or
##          "other" (the far bench furthest east); she sits with Space in
##          front of it. With "+refused" it first tries Space on the bench
##          nearest the crowd, where she must not sit.
##   first  optional, 0 / 1: the option of the scene's first menu (0).
## Reports a line per run: DEMO END with confidence and verse accuracy, or
## STUCK with where it stopped (stage, timeline, text on screen, position).
## See DOCS.md, «Jugador automático de la escena de Clara».

signal finished(report: Array[String])

const SCENE := "res://scenes/plaza_scene/scenes/plaza_night_v5.tscn"
const END_SCENE := "demo_end"

## Run options, see above.
var runs: Array[Dictionary] = [{"lang": "es", "branch": "sing", "answer": "truth"}]
## A stage that lasts longer than this is a STUCK.
var stage_limit: float = 420.0
## Screenshots of each puzzle, menu and the end, to user://autoplay_shots/.
var take_shots: bool = false
## Every box, thought and stage, not only the summary.
var verbose: bool = false

## Quits the game when all runs are over (exit code 1 if any got stuck).
var quit_when_done: bool = false

## The whole log; the summary is `report`.
var log_lines: Array[String] = []
var report: Array[String] = []

var _run: int = -1
var _t: float = 0.0
var _stage_t: float = 0.0
var _cooldown: float = 0.0
var _menus: int = 0
var _menu_t: float = 0.0
var _last_box: String = ""
var _state: Dictionary = {}
var _done: bool = false

# =========================
# Public API
# =========================
## "es:sing:truth,en:voice:silence:other+refused" (lang:branch:answer[:bench[:first]])
## to runs.
static func parse_runs(text: String) -> Array[Dictionary]:
	var parsed: Array[Dictionary] = []
	for item in text.split(",", false):
		var parts := item.strip_edges().split(":")
		var run := {"lang": parts[0], "branch": "sing", "answer": "truth"}
		if parts.size() > 1: run.branch = parts[1]
		if parts.size() > 2: run.answer = parts[2]
		if parts.size() > 3: run.bench = parts[3]
		if parts.size() > 4: run.first = int(parts[4])
		parsed.append(run)
	return parsed

func start() -> void:
	AudioServer.set_bus_mute(0, true)
	_erase_gamepads()
	_next_run()

# =========================
# Runs
# =========================
func _next_run() -> void:
	_run += 1
	if _run >= runs.size():
		_done = true
		_note("ALL DONE", true)
		for line in report:
			print("[autoplayer] REPORT ", line)
		finished.emit(report)
		if quit_when_done:
			AudioServer.set_bus_mute(0, false)
			get_tree().quit(1 if report.any(func(l: String) -> bool: return "STUCK" in l) else 0)
		return
	var opts: Dictionary = runs[_run]
	_note("===== run %d: %s" % [_run, str(opts)], true)
	TranslationServer.set_locale(opts.get("lang", "es"))
	_t = 0.0
	_stage_t = 0.0
	_menus = 0
	_last_box = ""
	_state = {}
	GameManager.clara_confidence = 0
	get_tree().change_scene_to_file(SCENE)

func _end_run(line: String) -> void:
	var opts: Dictionary = runs[_run]
	report.append("%s %s %s: %s" % [opts.get("lang"), opts.get("branch"), opts.get("answer"), line])
	_note(line, true)
	_release_all()
	_state.ended = true
	get_tree().create_timer(3.0).timeout.connect(_next_run)

func _stuck(why: String) -> void:
	var sc = get_tree().current_scene
	var tl = Dialogic.current_timeline
	_end_run("STUCK (%s) stage %s, timeline %s, text [%s], Alice at %s, control %s" % [
		why, str(sc.get("_stage")) if sc else "-",
		tl.resource_path.get_file() if tl else "none", _box_text(),
		str(sc.player.global_position.round()) if sc and sc.get("player") else "-",
		"locked" if sc and sc.get("player") and sc.player.is_control_locked else "free"])

# =========================
# Every frame
# =========================
func _process(delta: float) -> void:
	if _done or _run < 0 or _state.has("ended"):
		return
	_t += delta
	_stage_t += delta
	_cooldown -= delta
	var sc = get_tree().current_scene
	if sc == null:
		return
	if END_SCENE in sc.scene_file_path:
		_end_run("DEMO END in %.0f s, confidence %d, verse accuracy %.2f, bench %s%s, items %s" % [
			_t, GameManager.clara_confidence, GameManager.clara_verse_accuracy,
			_state.get("bench", "?"), " (refused one first)" if _state.get("refused", false) else "",
			str(GameManager.collected_items)])
		_shot("end")
		return
	if sc.scene_file_path != SCENE or not sc.get("player"):
		return
	var stage: int = sc._stage
	if stage != _state.get("stage", -1):
		_state.stage = stage
		_stage_t = 0.0
		_note("STAGE %d at %s" % [stage, str(sc.player.global_position.round())])
		if stage == 3:
			_state.bench = str(sc._point("AliceBench").round())
			_state.refused = not sc._benches_refused.is_empty()
	if _stage_t > stage_limit:
		_stuck("stage %d over %.0f s" % [stage, stage_limit])
		return
	_read_box()
	_walk(sc, stage)
	if _pick_menu(delta):
		return
	if _answer_puzzle():
		return
	_follow_arrows(sc)
	_advance_dialogue()

# =========================
# What the player does
# =========================
## Walks where the scene waits for her: to Clara, to the bench, to the exit.
func _walk(sc: Node, stage: int) -> void:
	var free: bool = not sc.player.is_control_locked
	if stage == 0 and free and _t > 1.0:
		_drive(sc, sc.clara.global_position + Vector2(5, 95))
	elif stage == 2 and free:
		if _stage_t < 3.0:
			_drive(sc, sc.clara.global_position)
		else:
			var target := _bench_target(sc)
			_drive(sc, target)
			_sit_when_there(sc, target)
	elif stage == 7 and free:
		# From the east benches the nav's shortest way cuts a hedge corner that
		# stops her (745, 712): down the middle walk first.
		if not _state.has("exit_mid") and sc.player.global_position.x > MIDDLE_WALK.x + 60.0:
			_drive(sc, MIDDLE_WALK)
			if sc.player.global_position.distance_to(MIDDLE_WALK) < 8.0:
				_state.exit_mid = true
		else:
			_state.exit_mid = true
			_drive(sc, sc.way_out.global_position)
	else:
		_set_dir(Vector2.ZERO)

## Where it takes her after the flight: in front of the bench the run asks
## for ("default": AliceBench's; "other": the far bench furthest east), where
## it presses Space. With "+refused" it first goes to the bench nearest the
## crowd and presses Space there; if the turn-back keeps it from getting
## there in `refuse_try_time`, it calls the scene's choice directly (noted).
const REFUSE_TRY_TIME := 40.0
const SOUTH_OF_FOUNTAIN := Vector2(640, 640)
const MIDDLE_WALK := Vector2(640, 660)

func _bench_target(sc: Node) -> Vector2:
	var bench: String = runs[_run].get("bench", "default")
	var home: SeatSpot = sc._default_seat()
	# Refused at the seat by the crowd, it stands on the zone's edge: back
	# below the fountain once more before heading anywhere else.
	if "+refused" in bench and not sc._benches_refused.is_empty() and not _state.has("resouth"):
		_state.resouth = true
		_state.erase("south")
	# After the try at the crowd it stands on the edge of the zone, and the
	# shortest way anywhere skirts it (it would be turned back): back below
	# the fountain first, as a player would.
	if not _state.has("south"):
		if sc.player.global_position.distance_to(SOUTH_OF_FOUNTAIN) > 8.0:
			return SOUTH_OF_FOUNTAIN
		_state.south = true
	if "+refused" in bench and sc._benches_refused.is_empty():
		# The seat not hers that is furthest west (walks there round the
		# crowd's zone, as a player would).
		var near: SeatSpot = null
		for seat: SeatSpot in sc._seats():
			if not seat.sittable and (near == null or seat.position.x < near.position.x):
				near = seat
		if near:
			if _stage_t > 3.0 + REFUSE_TRY_TIME:
				_note("  (near seat out of reach: its Space called directly)")
				sc._on_bench_chosen(near)
			return sc._front_of(near)
	# A seat by its node name (e.g. "SeatEast", "SeatEast+refused").
	var named := bench.split("+")[0]
	if sc.seats.has_node(named):
		return sc._front_of(sc.seats.get_node(named))
	if bench.begins_with("other"):
		var east: SeatSpot = home
		for seat: SeatSpot in sc._seats():
			if seat.sittable and seat != home and (east == home or seat.position.x > east.position.x):
				east = seat
		return sc._front_of(east)
	return sc._front_of(home)

## In front of the bench it was taken to: Space (again every second).
func _sit_when_there(sc: Node, target: Vector2) -> void:
	if sc.player.global_position.distance_to(target) < 5.0 and _t - _state.get("sat_press", -9.0) > 1.0:
		_state.sat_press = _t
		_press("ui_accept")

func _drive(sc: Node, target: Vector2) -> void:
	var route: PackedVector2Array = sc.cutscene_nav.route(sc.player.global_position, target)
	var dir := Vector2.ZERO
	for i in range(1, route.size()):
		if route[i].distance_to(sc.player.global_position) > 4.0:
			dir = (route[i] - sc.player.global_position).normalized()
			break
	if sc.player.global_position.distance_to(target) < 5.0:
		dir = Vector2.ZERO
	_set_dir(dir)

func _pick_menu(delta: float) -> bool:
	var buttons := []
	for c in get_tree().root.find_children("*", "DialogicNode_ChoiceButton", true, false):
		if c.is_visible_in_tree():
			buttons.append(c)
	if buttons.is_empty():
		_menu_t = 0.0
		return false
	_menu_t += delta
	if _menu_t > 1.5:
		_menu_t = 0.0
		var pick: int = runs[_run].get("first", 0)
		if _menus > 0:
			pick = 0 if runs[_run].get("branch", "sing") == "sing" else 1
		_note("  MENU %s -> %d" % [str(buttons.map(func(b): return b.text)), pick])
		_shot("menu%d" % _menus)
		_menus += 1
		buttons[mini(pick, buttons.size() - 1)].grab_focus()
		_press("ui_accept")
	_cooldown = 0.7
	return true

func _answer_puzzle() -> bool:
	for p in get_tree().root.find_children("*", "", true, false):
		if p is AnxietyPuzzle:
			if p._accepting and p._cooldown <= 0.0:
				if not _state.has(p):
					_state[p] = true
					_note("  PUZZLE %s" % p._data.resource_path.get_file())
					_shot("puzzle")
				var answer: String = runs[_run].get("answer", "truth")
				if answer != "silence" and not p._data.phrases.has(answer):
					answer = "truth"
				var word: String = p.SILENCE_WORD if answer == "silence" \
					else p._data.phrases[answer][p._picked.size()]
				for w in p._words:
					if w.visible and w.text == word:
						p._on_word_pressed(w)
						break
			return true
	return false

## Every arrow, on time: the verse, the waiting arrows and, if shown, the
## arrows of the opening.
func _follow_arrows(sc: Node) -> void:
	for f in sc.find_children("*", "FollowAlong", true, false):
		if f.lanes_shown:
			for n in f._notes:
				if n.state == 0 and sc._opening.song_clock() >= n.t:
					_press("ui_" + n.dir)
	for r in sc.find_children("*", "RhythmGame", true, false):
		for n in r._notes:
			if n.state == 0 and r._running and not r._holding and r._time >= n.t:
				_press("ui_" + n.dir)
	for w in sc.find_children("*", "WaitingArrows", true, false):
		for n in w._notes:
			if n.hit_at < 0.0 and w._time >= n.t:
				_press("ui_" + n.dir)

## Space on boxes (not on thoughts), at a reading pace.
func _advance_dialogue() -> void:
	if Dialogic.current_timeline != _state.get("timeline"):
		_state.timeline = Dialogic.current_timeline
		_cooldown = maxf(_cooldown, 1.6)
	if _cooldown > 0.0:
		return
	var tl = Dialogic.current_timeline
	if tl != null and not ThoughtBox.is_thought(tl):
		_cooldown = 0.7
		_press("dialogic_default_action")

func _read_box() -> void:
	var text := _box_text()
	if text != _last_box:
		if text != "":
			_note("  [%s]" % text.left(70))
		_last_box = text
		_cooldown = 0.9

# =========================
# Input and helpers
# =========================
func _box_text() -> String:
	for n in get_tree().root.find_children("*", "DialogicNode_DialogText", true, false):
		if n.is_visible_in_tree():
			return String(n.text).replace("[center]", "")
	return ""

func _set_dir(dir: Vector2) -> void:
	for a in ["ui_left", "ui_right", "ui_up", "ui_down"]:
		Input.action_release(a)
	if dir.x > 0.05: Input.action_press("ui_right", dir.x)
	if dir.x < -0.05: Input.action_press("ui_left", -dir.x)
	if dir.y > 0.05: Input.action_press("ui_down", dir.y)
	if dir.y < -0.05: Input.action_press("ui_up", -dir.y)

func _release_all() -> void:
	_set_dir(Vector2.ZERO)

func _press(action: String) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)

func _erase_gamepads() -> void:
	for action in InputMap.get_actions():
		for event in InputMap.action_get_events(action):
			if event is InputEventJoypadButton or event is InputEventJoypadMotion:
				InputMap.action_erase_event(action, event)

func _note(line: String, always := false) -> void:
	var stamped := "%.1f %s" % [_t, line]
	log_lines.append(stamped)
	if verbose or always:
		print("[autoplayer] ", stamped)

func _shot(shot_name: String) -> void:
	if not take_shots or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://autoplay_shots")
	get_tree().root.get_texture().get_image().save_png(
		"user://autoplay_shots/run%d_%s.png" % [_run, shot_name])
