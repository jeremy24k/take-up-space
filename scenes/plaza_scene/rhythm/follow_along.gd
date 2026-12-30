class_name FollowAlong
extends CanvasLayer

# =========================
# Following Clara's song
# =========================
## Alice knows the song and follows it with her lips: small, dim lanes with
## slow arrows in groups of three, on top of ClaraOpeningSong. The gentle
## side of RhythmGame (and the tutorial of the verse): nothing is scored,
## nothing can be failed and nothing waits for the player.
##
## The third arrow of every group is "down". In two of the groups Clara
## plays that note wrong: the arrow lands as it should (and shows the hit, if
## the player pressed it), and then cracks and turns up, sour (note_turn):
## she played something else.
##
## The scene drives it: follow() plays a few clean groups and the two
## mistakes (broke, twice), and the second one is the end: stop_listening()
## and leave(). Groups come from opening.json ("groups", Sonido).

## The third arrow has just turned up: 1 and 2.
signal broke(count: int)

const LANES: Array[String] = ["left", "up", "down", "right"]

# =========================
# Exports
# =========================
## Off: nothing shows and no key counts, but the song still gets its wrong
## notes and its gap, and broke comes all the same (the scene's clock).
@export var lanes_shown: bool = true
## Clean groups before the first mistake, at least.
@export var clean_groups: int = 2
## Seconds from the lanes showing up to the first mistake, at best.
@export var first_mistake_max: float = 18.0
## Seconds between the two mistakes, at best. A clearer note (best) is not
## worth waiting longer than this.
@export var second_mistake_max: float = 10.0
## Seconds an arrow takes to cross.
@export var travel_time: float = 3.2
@export var hit_window: float = 0.15
## At least this long between the two mistakes: Alice thinks in between.
@export var min_between_mistakes: float = 5.0
## Seconds from the only mistake to the gap, at best (follow_to_gap()).
@export var mistake_to_gap: float = 10.0
## Without a mistake (follow_to_gap(false)): Clara stops as close as possible
## to gap_wait seconds from now, two or three of her lines, and never sooner
## than gap_wait_min nor before gap_lines_min of her lines have been heard
## (the guitar alone, between turns, does not count). The song goes on as it
## was: only the gap is chosen.
@export var gap_wait: float = 11.0
@export var gap_wait_min: float = 7.0
@export var gap_lines_min: int = 2
## The wrong arrow stays as it was this long, so the hit is seen first: the
## first frame of note_turn.
@export var break_delay: float = 0.22
@export var break_time: float = 0.45
@export var opacity: float = 0.8
@export var hit_sfx: AudioStream = preload("res://audio/sfx/rhythm_hit_alt_a.ogg")
@export var hit_sfx_db: float = -16.0
@export var art: SpriteFrames = preload("res://global/ui/rhythm/rhythm_notes.aseprite")
## Shown over the lanes during the first group.
@export var hint_text: String = "Flechas: seguir la canción"

# =========================
# Layout
# =========================
const RECEPTOR_X := 430.0
const SPAWN_X := 850.0
const LANE_TOP_Y := 612.0
const LANE_PITCH := 36.0
const ART_SCALE := 2.0
## An arrow may come in part of the way along, but not closer than this.
const MIN_NOTICE := 1.2
## How far the wrong arrow has climbed to the "up" lane (1: there) in each
## frame of note_turn; it stays there in the rest.
const TURN_CLIMB: Array[float] = [0.0, 0.0, 0.17, 0.5, 1.0]
const FADE_TIME := 0.6
const GONE_TIME := 1.1

enum State { PENDING, HIT, PASSED }

var _song: ClaraOpeningSong
## {t, dir, state, fails, broken}, t in song_clock() time.
var _notes: Array[Dictionary] = []
var _flashes: Array[Dictionary] = []
var _presses := PressReader.new()
var _pressed_at: Dictionary = {}
var _break_count: int = 0
## Arrow keys count only while the lanes are in.
var _listening: bool = false
var _hint_until: float = -INF
## song_clock() time when follow() brings the lanes in.
var _show_at: float = INF
var _root: Control
var _track: Control
var _hint: Label
var _fade: Tween

# =========================
# Public API
# =========================
func setup(song: ClaraOpeningSong) -> void:
	_song = song

## A few clean groups, a mistake, at least a moment, and the mistake again.
## The lanes show up with the first arrow.
func follow() -> void:
	_break_count = 0
	var groups := _song.upcoming_groups(MIN_NOTICE, clean_groups + 10)
	_show_at = maxf(_song.song_clock(), groups[0].notes[0].t - travel_time - FADE_TIME)
	var mistakes := _pick_mistakes(groups)
	for i in mistakes.y + 1:
		_add_group(groups[i], i == mistakes.x or i == mistakes.y)
	_hint_until = _third(groups[0]) + 0.5

## One mistake and then the gap: a few clean groups, the wrong note (broke,
## once), some more of the song, and Clara stops. The arrows go on without
## her, with Alice's hum. False if the song has no gap to leave.
##
## Without `with_mistake` Clara plays it all clean and leaves the gap on
## purpose (no broke), in whichever gap makes Alice wait about gap_wait
## (_gap_after_the_wait()).
func follow_to_gap(with_mistake := true) -> bool:
	_break_count = 0
	var now := _song.song_clock()
	var groups := _song.upcoming_groups(MIN_NOTICE, 60)
	_show_at = maxf(now, groups[0].notes[0].t - travel_time - FADE_TIME)
	var gaps := _song.upcoming_gaps(MIN_NOTICE)
	if not with_mistake:
		gaps = _gap_after_the_wait(now)
	for gap in gaps:
		var mistake := _pick_mistake_before(gap, groups) if with_mistake else -1
		if with_mistake and mistake < 0:
			continue
		for i in groups.size():
			# A group the gap would cut in two stays out.
			if _third(groups[i]) < gap.at - 0.3:
				_add_group(groups[i], i == mistake)
		for note in gap.notes:
			_notes.append({"t": note.t, "dir": note.dir, "state": State.PENDING,
				"fails": false, "broken": false})
		_song.leave_gap(gap)
		_hint_until = _third(groups[0]) + 0.5
		return true
	return false

## Alice is talking: from now on the keys are not for the song.
func stop_listening() -> void:
	_listening = false

## The lanes fade out, with the arrows on screen. No more come in.
func leave() -> void:
	stop_listening()
	_show_at = INF
	_show(false)

# =========================
# Choosing the groups
# =========================
## The two groups Clara gets wrong (she can only miss some: can_fail). The
## sooner the better, with a small preference for the ones where the note is
## heard best, and none of the two waits over its limit if the song allows.
func _pick_mistakes(groups: Array[Dictionary]) -> Vector2i:
	var pick := Vector2i(groups.size() - 2, groups.size() - 1)
	var lowest := INF
	for i in range(clean_groups, groups.size()):
		for j in range(i + 1, groups.size()):
			var between := _third(groups[j]) - _third(groups[i])
			if not groups[i].can_fail or not groups[j].can_fail or between < min_between_mistakes:
				continue
			var first_after := _third(groups[i]) - _show_at
			var cost := (first_after + between) * 0.5
			cost += maxf(first_after - first_mistake_max, 0.0) * 2.0
			cost += maxf(between - second_mistake_max, 0.0) * 2.0
			cost -= (1.5 if groups[i].best else 0.0) + (1.5 if groups[j].best else 0.0)
			if cost < lowest:
				lowest = cost
				pick = Vector2i(i, j)
	return pick

## The gap whose wait is closest to gap_wait, among those with enough lines
## before them, on its own in an array (empty if the song has none). Gaps that name a wrong note of their own ("fail_at")
## are not staged for this, so they only count if there is no other.
func _gap_after_the_wait(now: float) -> Array[Dictionary]:
	var gaps := _song.upcoming_gaps(gap_wait_min)
	var clean := gaps.filter(func(gap: Dictionary) -> bool: return gap.fail_at < 0.0)
	if not clean.is_empty():
		gaps.assign(clean)
	var sung := gaps.filter(func(gap: Dictionary) -> bool:
		return _song.lines_between(now, gap.at) >= gap_lines_min)
	if not sung.is_empty():
		gaps.assign(sung)
	var picked: Array[Dictionary] = []
	var lowest := INF
	for gap in gaps:
		var off := absf(gap.at - now - gap_wait)
		if off < lowest:
			lowest = off
			picked.assign([gap])
	return picked

## The wrong note comes "some phrases" before the gap: never so close that
## Alice has no time to think about it. A gap can name its own ("fail_at",
## the time of that wrong note). -1 if no group will do.
func _pick_mistake_before(gap: Dictionary, groups: Array[Dictionary]) -> int:
	var pick := -1
	var lowest := INF
	for i in range(clean_groups, groups.size()):
		var between: float = gap.at - _third(groups[i])
		if gap.fail_at >= 0.0:
			if groups[i].can_fail and absf(_third(groups[i]) - gap.fail_at) < 0.1:
				return i
			continue
		if not groups[i].can_fail or between < min_between_mistakes:
			continue
		var cost := absf(between - mistake_to_gap) - (1.5 if groups[i].best else 0.0)
		if cost < lowest:
			lowest = cost
			pick = i
	return pick

func _third(group: Dictionary) -> float:
	return group.notes[-1].t

func _add_group(group: Dictionary, fails: bool) -> void:
	for i in group.notes.size():
		var last: bool = i == group.notes.size() - 1
		_notes.append({"t": group.notes[i].t, "dir": group.notes[i].dir, "state": State.PENDING,
			"fails": fails and last, "broken": false})
	if fails:
		_song.fail_once_at(_third(group))

# =========================
# Nodes
# =========================
func _ready() -> void:
	layer = 5
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.modulate.a = 0.0
	add_child(_root)
	_track = Control.new()
	_track.set_anchors_preset(Control.PRESET_FULL_RECT)
	_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_track.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_track.draw.connect(_draw_track)
	_root.add_child(_track)
	_hint = Label.new()
	_hint.text = hint_text
	_hint.add_theme_font_override("font", preload("res://fonts/m3x6.ttf"))
	_hint.add_theme_font_size_override("font_size", 32)
	_hint.add_theme_color_override("font_color", Color(1, 0.95, 0.85))
	_hint.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.14))
	_hint.add_theme_constant_override("outline_size", 6)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.position = Vector2(RECEPTOR_X - 100.0, LANE_TOP_Y - 62.0)
	_hint.size = Vector2(SPAWN_X - RECEPTOR_X + 200.0, 36.0)
	_hint.modulate.a = 0.0
	_root.add_child(_hint)

func _show(shown: bool) -> void:
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_root, "modulate:a", opacity if shown else 0.0, FADE_TIME)

# =========================
# The song's clock
# =========================
func _process(delta: float) -> void:
	if _song == null or not _song.playing:
		return
	var now := _song.song_clock()
	if now >= _show_at:
		_show_at = INF
		if lanes_shown:
			_listening = true
			_show(true)
	_hint.modulate.a = move_toward(_hint.modulate.a, 1.0 if now < _hint_until else 0.0, delta / FADE_TIME)
	for note in _notes:
		if note.state == State.PENDING and now > note.t + hit_window:
			note.state = State.PASSED
		if note.fails and not note.broken and now >= note.t + break_delay:
			note.broken = true
			_break_count += 1
			broke.emit(_break_count)
	_notes = _notes.filter(func(note: Dictionary) -> bool: return now < note.t + GONE_TIME + break_time)
	_track.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	var dir := _presses.read(event)
	if dir != "" and _listening and not event.is_echo():
		get_viewport().set_input_as_handled()
		_press(dir)

## A press near its arrow lights it up; any other does nothing at all.
func _press(dir: String) -> void:
	var now := _song.song_clock()
	_pressed_at[dir] = now
	for note in _notes:
		if note.state == State.PENDING and note.dir == dir and absf(note.t - now) <= hit_window:
			note.state = State.HIT
			_flashes.append({"dir": dir, "at": now})
			if hit_sfx:
				SoundManager.play_sfx(hit_sfx, hit_sfx_db)
			return

# =========================
# Drawing (Arte's SpriteFrames)
# =========================
func _lane_y(dir: String) -> float:
	return LANE_TOP_Y + LANES.find(dir) * LANE_PITCH

func _draw_track() -> void:
	var now := _song.song_clock()
	# A soft band behind the lanes, so they read over any ground.
	_track.draw_rect(Rect2(RECEPTOR_X - 40.0, LANE_TOP_Y - 26.0,
		SPAWN_X - RECEPTOR_X + 60.0, LANE_PITCH * 3.0 + 52.0), Color(0.05, 0.04, 0.1, 0.45))
	for dir in LANES:
		var y := _lane_y(dir)
		_track.draw_line(Vector2(RECEPTOR_X, y), Vector2(SPAWN_X, y), Color(0.82, 0.72, 1.0, 0.14), 2.0)
		var pressed: bool = now - float(_pressed_at.get(dir, -INF)) < 0.12
		_draw_art("receptor_%s%s" % [dir, "_pressed" if pressed else ""], Vector2(RECEPTOR_X, y))
	for note in _notes:
		_draw_note(note, now)
	for flash in _flashes.duplicate():
		var frame := _frame_at("hit_big", now - flash.at)
		if frame < 0:
			_flashes.erase(flash)
		else:
			_draw_art("hit_big", Vector2(RECEPTOR_X, _lane_y(flash.dir)), Color.WHITE, frame)

func _draw_note(note: Dictionary, now: float) -> void:
	var ahead: float = note.t - now
	if ahead > travel_time:
		return
	var y := _lane_y(note.dir)
	if note.fails and ahead <= 0.0:
		_draw_broken(-ahead)
		return
	if note.state == State.HIT:
		return
	var x := RECEPTOR_X + ahead / travel_time * (SPAWN_X - RECEPTOR_X)
	var alpha := clampf((travel_time - ahead) / 0.5, 0.0, 1.0)
	# Past its receptor, one nobody pressed just fades away.
	alpha *= clampf(1.0 + ahead / 0.5, 0.0, 1.0)
	_draw_art("note_" + note.dir, Vector2(x, y), Color(1, 1, 1, alpha))

## On its receptor: whole, then it cracks and turns to point up while it
## climbs to the "up" lane, and breaks apart there. All of it is in the art
## but the climb.
func _draw_broken(age: float) -> void:
	var frame := _frame_at("note_turn", age)
	if frame < 0:
		return
	var climb := TURN_CLIMB[mini(frame, TURN_CLIMB.size() - 1)]
	var y := lerpf(_lane_y("down"), _lane_y("up"), climb)
	_draw_art("note_turn", Vector2(RECEPTOR_X, y), Color.WHITE, frame)

func _draw_art(anim: String, at: Vector2, tint := Color.WHITE, frame := 0) -> void:
	if art == null or not art.has_animation(anim):
		return
	var tex := art.get_frame_texture(anim, frame)
	if tex:
		var size := tex.get_size() * ART_SCALE
		_track.draw_texture_rect(tex, Rect2((at - size / 2.0).round(), size), false, tint)

## Frame of a one-shot animation after `age` seconds; -1 once it is over.
func _frame_at(anim: String, age: float) -> int:
	if art == null or not art.has_animation(anim):
		return -1
	var t := 0.0
	for i in art.get_frame_count(anim):
		t += art.get_frame_duration(anim, i) / maxf(art.get_animation_speed(anim), 0.001)
		if age < t:
			return i
	return -1
