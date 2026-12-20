class_name RhythmGame
extends CanvasLayer

# =========================
# Rhythm minigame ("El verso", Clara's scene)
# =========================
## Alice sings while arrows slide along four lanes (one per direction)
## toward their receptors; pressing that direction (arrow keys / d-pad) as
## an arrow reaches its receptor is a hit. Every note answers at once: a hit
## opens Alice's clear voice until the next note, a miss drops it into the
## muffled "hum" take (a quick crossfade, no averaging), each with its sfx,
## its flash on the receptor and its effect on the lyric line. A miss also
## closes the anxiety vignette a little, with a heartbeat. The streak of hits
## is the space Alice takes up (space_changed): the scene grows a warm light
## around her with it. The guitar never changes, the song is never cut and
## there is no "you failed" screen. The lyrics show line by line as synced
## subtitles (translated through tr(); the singing stays in Spanish).
##
## Everything comes from Sonido's chart JSON (see DOCS.md, "Minijuego de
## ritmo"): the audio clips with their role (voice / hum / guitar, all
## starting on the same sample), the notes, the lyric lines and the
## sections (the a cappella bridge: slower arrows).
##
## Timing follows the audio clock (playback position + time since the last
## mix - output latency), never _process delta, so notes stay in sync.
##
## The piece only emits signals; the owning scene starts it (start()),
## locks Alice, fades the scene music and decides what to do with the
## result (finished).

signal finished(accuracy: float, confidence_gain: int)
signal note_judged(hit: bool)
## A lyric line starts (true) or ends with none after it (false): the scene
## moves the singer's lips with it.
signal line_sung(is_singing: bool)
## 0..1: how much space Alice takes up (her streak of hits). The scene drives
## Alice's light with it (see singer_light.gd).
signal space_changed(level: float)
## A chart section starts ("chorus", "verse_2", "bridge", "last_chorus"...):
## the scene can react on screen. `a_cappella`: the guitar is silent in it
## (Clara lifts her hand from the strings) until the next section.
signal section_started(section_name: String, a_cappella: bool)

## The song has stopped before hold_section and waits: for as long as it
## takes, until continue_song() or stop_here().
signal held

## Lane order, top to bottom.
const LANES: Array[String] = ["left", "up", "down", "right"]
const SILENT_DB := -80.0

enum NoteState { PENDING, HIT, MISSED }

# =========================
# Exports
# =========================
@export_file("*.json") var chart_path: String = ""
## Start as soon as the node is ready.
@export var autostart: bool = false
## Accessibility: any direction (or ui_accept) hits any note.
@export var one_key_mode: bool = false
## Accessibility: no input at all; the song and lyrics play with Alice's
## voice steady and the result is the middle tier.
@export var auto_play: bool = false
## Seconds before / after the exact moment that still count as a hit
## (good / ok). A "good" hit gets the bigger flash.
@export var good_window: float = 0.08
@export var hit_window: float = 0.15
## And the arrow has to be touching its mark: this far from it at most (px,
## the width of an arrow). The faster it comes, the shorter its window.
@export var touch_distance: float = 39.0
## A press on a lane whose next note is still this close (but outside
## hit_window) uses that note up as a miss: pressing too early.
@export var early_window: float = 0.27
## A second press on a lane this soon after a hit on it is ignored (a
## nervous double tap), instead of counting as a stray press.
@export var double_tap_grace: float = 0.15
@export var guitar_db: float = 0.0
## Crossfade between the clear voice and the hum after each note.
@export var voice_fade_time: float = 0.09
## Levels after a hit / after a miss. After a miss Alice shrinks, she does
## not vanish: her clear voice drops to voice_miss_db under the hum.
@export var voice_hit_db: float = 0.0
@export var voice_miss_db: float = -11.0
@export var hum_hit_db: float = -80.0
@export var hum_miss_db: float = 0.0
## Hits in a row for the most space (the biggest light), as a share of the
## chart's notes, so the light keeps growing in a long song; never fewer than
## streak_min_for_full_space. A miss halves the streak.
@export var streak_share_for_full_space: float = 0.35
@export var streak_min_for_full_space: int = 6

@export_group("Feedback")
## Sonido's sfx: an airy shimmer on the B-flat chord for a hit (several
## streams alternate, if given) and a muted low string for a miss. Below
## the voice.
@export var hit_sfx: Array[AudioStream] = [preload("res://audio/sfx/rhythm_hit_alt_a.ogg")]
@export var hit_sfx_db: float = -6.0
@export var miss_sfx: AudioStream = preload("res://audio/sfx/rhythm_miss.ogg")
@export var miss_sfx_db: float = -4.0
## How far each miss closes the anxiety vignette, its limit, and how long it
## takes to open again from the limit.
@export var miss_pressure: float = 0.3
@export var max_pressure: float = 0.55
@export var pressure_recover_time: float = 2.0
## Heartbeat under the vignette (null for none).
@export var heartbeat: AudioStream = preload("res://audio/sfx/heartbeat_loop.ogg")
@export var heartbeat_db: Vector2 = Vector2(-40.0, -16.0)
@export_group("")
## Seconds an arrow takes to cross its lane when the chart doesn't say
## (the chart's "travel", and each section's, win).
@export var travel_time: float = 2.4
@export var a_cappella_travel_time: float = 3.4
## The speed never jumps between sections: over the last seconds of each one
## it glides to the next one's.
@export var travel_blend_time: float = 3.0
## Name of a section the song stops before ("" for none; held). The guitar
## dies away over the last hold_fade_time seconds.
@export var hold_section: String = ""
## A chart with no notes puts its lyrics at the bottom of the screen. Off
## when the scene shows other arrows there meanwhile (WaitingArrows): the
## lyrics then stay over the lanes, as with notes.
@export var low_lyrics_without_notes: bool = true
## Stretches of the song (x = start, y = end, in the chart's time) where the
## singer sings with no words on screen (a vocalise): line_sung says
## "singing" there too, so the scene moves her mouth, but no lyric shows.
@export var wordless_spans: Array[Vector2] = []

## Who sings, as in the opening's subtitles (SongSubtitles): the name over
## the line and both in the singer's colour. {"name", "color"}; `voice` for
## the whole song, `voices` per section name (a line takes the section it
## starts in). Empty: no name, the label's own colour.
var voice: Dictionary = {}
var voices: Dictionary = {}
@export var hold_fade_time: float = 1.2
## Accuracy needed for +1 and +2 confidence (below the first: +0).
@export var tier_thresholds: Vector2 = Vector2(0.5, 0.8)
## Arte's SpriteFrames (32x32 canvas, every piece centred, drawn at
## ART_SCALE): note_<dir>, receptor_<dir>, receptor_<dir>_pressed, hit_big
## (warm flash + lavender ring, over the receptor) and miss_<dir> (the arrow
## greys, cracks and crumbles, where it was missed). If hit_big / miss_<dir>
## are missing it falls back to hit / miss plus drawn placeholders.
@export var art: SpriteFrames = preload("res://global/ui/rhythm/rhythm_notes.aseprite")

# =========================
# Layout
# =========================
## Lyrics with no lanes under them (a song only to be listened to) sit at
## the bottom of the screen; with lanes, over them.
const LYRIC_LOW_OFFSETS := Vector2(-130.0, -70.0)
const NAME_FONT_SIZE := 32
## The singer's name, just over the line (offset from the line's top).
const NAME_RISE := Vector2(-30.0, 6.0)
const RECEPTOR_X := 300.0
const SPAWN_X := 1180.0
const LANE_TOP_Y := 568.0
const LANE_PITCH := 52.0
const ART_SCALE := 3.0
const PRESSED_TIME := 0.12
const RING_TIME := 0.4
const BREAK_TIME := 0.55
const BEAT_RATE := 1.4
const BEAT_DEPTH := 0.07
## The lanes fade in over HUD_FADE_TIME, finishing HUD_FADE_LEAD - TIME
## before the first arrow appears.
const HUD_FADE_LEAD := 1.2
const HUD_FADE_TIME := 0.6
## The song stops this much before the section, so nothing of it is heard.
const HOLD_LEAD := 0.12

# =========================
# Nodes
# =========================
@onready var root: Control = $Root
@onready var track: Control = $Root/Track
@onready var lyric_label: Label = $Root/Lyric
@onready var vignette: ColorRect = $Root/Vignette

# =========================
# State
# =========================
var _clips: Array[Dictionary] = []
var _notes: Array[Dictionary] = []
var _lyrics: Array[Dictionary] = []
## {start, travel, travel_end, name, a_cappella} per section, absolute times.
var _sections: Array[Dictionary] = []
var _effects: Array[Dictionary] = []
var _pressed_at: Dictionary = {}
var _end_time: float = 0.0
var _default_travel: float = 2.4
var _time: float = 0.0
var _latency: float = 0.0
var _running: bool = false
var _voice_target: float = 1.0
var _voice_level: float = 1.0
var _streak: int = 0
var _pressure: float = 0.0
var _beat_phase: float = 0.0
var _heartbeat_player: AudioStreamPlayer
var _lyric_tween: Tween
var _name_label: Label
var _lyric_color: Color
var _hit_sfx_index: int = 0
var _lyric_index: int = -1
var _wordless: bool = false
var _section_index: int = 0
var _hits: int = 0
var _misses: int = 0
## Presses with no note of that lane near (spam, wrong lane with nothing
## to use up). Each one counts against the accuracy like a missed note.
var _strays: int = 0
var _presses := PressReader.new()
var _lane_hit_at: Dictionary = {}
## Lane -> time of its last note missed for lack of a press.
var _lane_late_at: Dictionary = {}
## Song time of the stop (INF: none), and whether it has been passed: until
## then the arrows after it do not come in.
var _hold_at: float = INF
var _hold_passed: bool = false
var _holding: bool = false

func _ready() -> void:
	track.draw.connect(_draw_track)
	if heartbeat:
		_heartbeat_player = AudioStreamPlayer.new()
		_heartbeat_player.stream = heartbeat
		_heartbeat_player.bus = &"SFX"
		_heartbeat_player.volume_db = SILENT_DB
		add_child(_heartbeat_player)
	lyric_label.text = ""
	_lyric_color = lyric_label.get_theme_color("font_color")
	_name_label = Label.new()
	_name_label.name = "SingerName"
	_name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_label.add_theme_font_override("font", lyric_label.get_theme_font("font"))
	_name_label.add_theme_font_size_override("font_size", NAME_FONT_SIZE)
	_name_label.add_theme_color_override("font_outline_color",
		lyric_label.get_theme_color("font_outline_color"))
	_name_label.add_theme_constant_override("outline_size", 6)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_name_label.modulate.a = 0.0
	root.add_child(_name_label)
	_place_lyric(lyric_label.offset_top, lyric_label.offset_bottom)
	root.modulate.a = 0.0
	set_process(false)
	if autostart:
		start()

# =========================
# Public API
# =========================
## Loads the chart and starts the song. Returns false if the chart is bad.
func start() -> bool:
	if not _load_chart(chart_path):
		push_error("RhythmGame: could not load chart %s" % chart_path)
		return false
	_latency = AudioServer.get_output_latency()
	# She starts singing clearly; the first miss is what drops her.
	_voice_target = 1.0
	_voice_level = 1.0
	_streak = 0
	_pressure = 0.0
	lyric_label.self_modulate = Color.WHITE
	space_changed.emit(0.0)
	if _heartbeat_player:
		_heartbeat_player.play()
	_hits = 0
	_misses = 0
	_strays = 0
	_lane_hit_at.clear()
	_lane_late_at.clear()
	_lyric_index = -1
	_wordless = false
	_section_index = 0
	_effects.clear()
	_pressed_at.clear()
	_hold_passed = false
	_holding = false
	# The first note needs its whole travel time on screen: if the chart's
	# lead-in (the guitar intro) is shorter, the clock starts that much
	# earlier, in silence; if it is longer, the song starts at once.
	var first_spawn := _first_note_spawn()
	# Only to be listened to: it sounds at once.
	_time = minf(0.0, first_spawn - 0.5) if not _notes.is_empty() else 0.0
	_running = true
	set_process(true)
	# Lanes and arrows only show up just before the first arrow comes in:
	# over the guitar intro there is nothing to press yet.
	var hud := create_tween()
	hud.tween_interval(maxf(first_spawn - HUD_FADE_LEAD - _time, 0.0))
	hud.tween_property(root, "modulate:a", 1.0, HUD_FADE_TIME)
	return true

## After held: the song goes on from where it stopped. The next arrow still
## gets its whole way across, so first there is a moment of silence.
func continue_song() -> void:
	if not _holding:
		return
	_holding = false
	_hold_passed = true
	for n in _notes:
		if n.t >= _hold_at:
			_time = minf(_hold_at, n.t - n.travel - HUD_FADE_TIME)
			break
	for c in _clips:
		c.started = false
	_voice_target = 1.0
	_voice_level = 1.0
	_running = true
	_fade_hud(1.0, HUD_FADE_TIME)

## After held: the song ends here. What was sung is the whole result.
func stop_here() -> void:
	if _holding:
		_holding = false
		_finish()

func _hold() -> void:
	_running = false
	_holding = true
	for c in _clips:
		(c.player as AudioStreamPlayer).stop()
	_pressure = 0.0
	_update_anxiety(0.0)
	_lyric_index = -1
	_wordless = false
	line_sung.emit(false)
	lyric_label.text = ""
	_name_label.text = ""
	_fade_hud(0.0, 0.8)
	held.emit()

func _fade_hud(alpha: float, time: float) -> void:
	create_tween().tween_property(root, "modulate:a", alpha, time)

## Clock time when the first arrow appears at the right edge.
func _first_note_spawn() -> float:
	if _notes.is_empty():
		return 0.0
	return _notes[0].t - _notes[0].travel

## 0..1, or -1 when nothing was judged (auto play).
func get_accuracy() -> float:
	var judged := _hits + _misses + _strays
	return -1.0 if auto_play or judged == 0 else float(_hits) / judged

# =========================
# Chart
# =========================
## Chart format (agreed with Sonido): clips[] {role, stream, at},
## sections[] {t, name, travel, travel_end, a_cappella}, notes[] {t, dir} and
## lyrics[] {t, end, text}; every time in seconds from the start of the
## verse. Roles: "voice" (the clear take), "hum" (the same take muffled,
## also accepted as "voice_fail") and "guitar".
func _load_chart(path: String) -> bool:
	# Loaded as a JSON resource (not FileAccess) so it also works in exports.
	var json := load(path) as JSON if ResourceLoader.exists(path) else null
	if json == null or not json.data is Dictionary:
		return false
	var data: Dictionary = json.data
	for c in _clips:
		(c.player as AudioStreamPlayer).queue_free()
	_clips.clear()
	_notes.clear()
	_lyrics.clear()
	_sections.clear()
	_default_travel = float(data.get("travel", travel_time))
	for s in data.get("sections", []):
		var travel := float(s.get("travel",
			a_cappella_travel_time if s.get("a_cappella", false) else _default_travel))
		_sections.append({"start": float(s.get("t", 0.0)), "travel": travel,
			"travel_end": float(s.get("travel_end", travel)),
			"name": String(s.get("name", "")), "a_cappella": bool(s.get("a_cappella", false))})
	# _travel_at() needs to know where the last section ends.
	_end_time = float(data.get("end", 0.0))
	for clip in data.get("clips", []):
		_add_clip(String(clip.get("role", "voice")), String(clip.get("stream", "")),
			float(clip.get("at", 0.0)))
	for line in data.get("lyrics", []):
		_lyrics.append({"t": float(line.get("t", 0.0)), "end": float(line.get("end", 0.0)),
			"text": String(line.get("text", ""))})
	for n in data.get("notes", []):
		var dir := String(n.get("dir", ""))
		if dir in LANES:
			var t := float(n.get("t", 0.0))
			_notes.append({"t": t, "dir": dir, "state": NoteState.PENDING,
				"judged_at": 0.0, "travel": _travel_at(t)})
	_notes.sort_custom(func(a, b): return a.t < b.t)
	for c in _clips:
		_end_time = maxf(_end_time, c.at + (c.player as AudioStreamPlayer).stream.get_length())
	_hold_at = INF
	for section in _sections:
		if not hold_section.is_empty() and section.name == hold_section:
			_hold_at = section.start - HOLD_LEAD
	# A song only to be listened to has no lanes, and its lyrics go down.
	track.visible = not _notes.is_empty()
	if _notes.is_empty() and low_lyrics_without_notes:
		_place_lyric(LYRIC_LOW_OFFSETS.x, LYRIC_LOW_OFFSETS.y)
	_update_volumes()
	return not _clips.is_empty()

func _add_clip(role: String, stream_path: String, at: float) -> void:
	var stream := load(stream_path) as AudioStream
	if stream == null:
		push_warning("RhythmGame: missing audio %s" % stream_path)
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = &"Music"
	add_child(player)
	if role == "voice_fail":
		role = "hum"
	_clips.append({"player": player, "role": role, "at": at, "started": false})

## Seconds an arrow judged at `t` takes to cross: from its section's
## "travel" to its "travel_end" in a straight line, then a glide to the next
## section's. Each arrow keeps its own speed all the way.
func _travel_at(t: float) -> float:
	var index := -1
	for i in _sections.size():
		if t >= _sections[i].start:
			index = i
	if index < 0:
		return _default_travel if _sections.is_empty() else float(_sections[0].travel)
	var section := _sections[index]
	if index == _sections.size() - 1:
		return lerpf(section.travel, section.travel_end,
			clampf(inverse_lerp(section.start, maxf(_end_time, section.start + 0.1), t), 0.0, 1.0))
	var next := _sections[index + 1]
	var glide_at := maxf(next.start - travel_blend_time, (section.start + next.start) / 2.0)
	if t < glide_at:
		return lerpf(section.travel, section.travel_end, inverse_lerp(section.start, glide_at, t))
	return lerpf(section.travel_end, next.travel, inverse_lerp(glide_at, next.start, t))

# =========================
# Clock and audio
# =========================
func _process(delta: float) -> void:
	if not _running:
		return
	_advance_clock(delta)
	if not _hold_passed and _time >= _hold_at:
		_hold()
		return
	while _section_index < _sections.size() and _time >= _sections[_section_index].start:
		var section := _sections[_section_index]
		section_started.emit(section.name, section.a_cappella)
		_section_index += 1
	_start_due_clips()
	_judge_late_notes()
	_voice_level = move_toward(_voice_level, _voice_target, delta / maxf(voice_fade_time, 0.001))
	_update_volumes()
	_update_anxiety(delta)
	_update_lyric()
	track.queue_redraw()
	if _time >= _end_time:
		_finish()

## The song time comes from whichever clip is playing (its playback position,
## corrected by the time since the last mix and the output latency). Only in
## the lead-in (or a gap between clips) does it run on delta.
func _advance_clock(delta: float) -> void:
	var from_audio := -INF
	var since_mix := AudioServer.get_time_since_last_mix()
	for c in _clips:
		var p := c.player as AudioStreamPlayer
		if p.playing:
			from_audio = maxf(from_audio, c.at + p.get_playback_position() + since_mix - _latency)
	var t := from_audio if from_audio > -INF else _time + delta
	_time = maxf(_time, t)

func _start_due_clips() -> void:
	for c in _clips:
		if _hold_passed and _time < _hold_at:
			return
		if not c.started and _time >= c.at:
			c.started = true
			(c.player as AudioStreamPlayer).play(maxf(0.0, _time - c.at))

## level 1 (after a hit) to 0 (after a miss) blends each track between its
## hit and miss levels, in amplitude. The guitar stays put.
func _update_volumes() -> void:
	var level := 1.0 if auto_play else clampf(_voice_level, 0.0, 1.0)
	for c in _clips:
		var p := c.player as AudioStreamPlayer
		match c.role:
			"voice":
				p.volume_db = _blend_db(voice_miss_db, voice_hit_db, level)
			"hum":
				p.volume_db = _blend_db(hum_miss_db, hum_hit_db, level)
			"guitar":
				p.volume_db = guitar_db + _hold_guitar_db()

## Around the stop: the guitar dies away before it, and afterwards it stays
## silent while the section is a cappella.
func _hold_guitar_db() -> float:
	if _hold_at == INF:
		return 0.0
	if not _hold_passed:
		return linear_to_db(clampf((_hold_at - _time) / maxf(hold_fade_time, 0.01), 0.0001, 1.0))
	var section := _sections[maxi(_section_index - 1, 0)]
	return SILENT_DB if section.a_cappella or _time < _hold_at + HOLD_LEAD else 0.0

func _blend_db(from_db: float, to_db: float, k: float) -> float:
	var amp := lerpf(db_to_linear(from_db), db_to_linear(to_db), k)
	return maxf(SILENT_DB, linear_to_db(maxf(amp, 0.0001)))

# =========================
# Input and judging
# =========================
func _unhandled_input(event: InputEvent) -> void:
	var pressed_dir := _presses.read(event)
	if not _running or event.is_echo():
		return
	if pressed_dir == "" and one_key_mode and event.is_action_pressed("ui_accept"):
		pressed_dir = "any"
	if pressed_dir == "":
		return
	get_viewport().set_input_as_handled()
	if auto_play:
		return
	_handle_press(pressed_dir)

## At most one judgement per press:
## 1. the lane's next note within hit_window: a hit;
## 2. the lane's next note within early_window: that note is used up as a
##    miss (too early);
## 3. another lane's note within hit_window: that note is a miss (wrong
##    direction);
## 4. nothing near: a stray press, a miss that uses up no note (unless it
##    is a double tap right after a hit on that lane).
func _handle_press(pressed_dir: String) -> void:
	var any := one_key_mode or pressed_dir == "any"
	var lane_note := _next_pending_note("" if any else pressed_dir, early_window)
	var note := lane_note
	if note.is_empty():
		note = _next_pending_note("", hit_window)
	var lane: String = pressed_dir if note.is_empty() or not any else note.dir
	if lane != "any":
		_pressed_at[lane] = _time
	if not note.is_empty():
		var on_time: bool = absf(note.t - _time) <= _window_of(note)
		_judge(note, on_time and (any or note.dir == pressed_dir))
		return
	if lane == "any" or _time - float(_lane_hit_at.get(lane, -INF)) < double_tap_grace:
		return
	# Just too late: that note is already a miss, this press is not another.
	if _time - float(_lane_late_at.get(lane, -INF)) < early_window:
		_lane_late_at.erase(lane)
		return
	_strays += 1
	_on_miss(lane, Vector2(RECEPTOR_X - 44.0, _lane_y(lane)))

## Seconds either side of the note that count as a hit.
func _window_of(note: Dictionary) -> float:
	return minf(hit_window, touch_distance * note.travel / (SPAWN_X - RECEPTOR_X))

## The pending note of `lane` ("" for any lane) closest to now, within
## `window` seconds either side.
func _next_pending_note(lane: String, window: float) -> Dictionary:
	var best := {}
	var best_gap := window
	for n in _notes:
		if n.state != NoteState.PENDING or (lane != "" and n.dir != lane):
			continue
		var gap: float = absf(n.t - _time)
		if gap <= best_gap:
			best = n
			best_gap = gap
		elif n.t > _time + window:
			break
	return best

func _judge_late_notes() -> void:
	for n in _notes:
		if n.state == NoteState.PENDING and _time > n.t + _window_of(n):
			_lane_late_at[n.dir] = n.t
			_judge(n, auto_play)

func _judge(note: Dictionary, hit: bool) -> void:
	note.state = NoteState.HIT if hit else NoteState.MISSED
	note.judged_at = _time
	var lane_point := Vector2(RECEPTOR_X, _lane_y(note.dir))
	if hit:
		_hits += 1
		_lane_hit_at[note.dir] = _time
		_streak += 1
		_voice_target = 1.0
		var good: bool = absf(note.t - _time) <= good_window
		_effects.append({"kind": "hit", "pos": lane_point, "at": _time, "big": good})
		if not hit_sfx.is_empty():
			_play_sfx(hit_sfx[_hit_sfx_index % hit_sfx.size()], hit_sfx_db)
			_hit_sfx_index += 1
		_flash_lyric()
		space_changed.emit(get_space_level())
	else:
		_misses += 1
		var ahead: float = note.t - _time
		var x: float = RECEPTOR_X + ahead / note.travel * (SPAWN_X - RECEPTOR_X)
		_on_miss(note.dir, Vector2(maxf(x, RECEPTOR_X - 44.0), lane_point.y))
	note_judged.emit(hit)

## Shared by missed notes and stray presses: the voice shrinks, the
## vignette closes, the streak halves, the arrow breaks at `pos`.
func _on_miss(dir: String, pos: Vector2) -> void:
	@warning_ignore("integer_division")
	_streak = _streak / 2
	_voice_target = 0.0
	_pressure = minf(max_pressure, _pressure + miss_pressure)
	_effects.append({"kind": "break", "pos": pos, "at": _time, "dir": dir})
	_play_sfx(miss_sfx, miss_sfx_db)
	_dim_lyric()
	space_changed.emit(get_space_level())

## Mean time of the hits against their notes, in ms (+ late, - early). Far
## from 0 for a steady player, it is a lag of the sound or the screen.
func get_mean_offset_ms() -> float:
	var total := 0.0
	var hits := 0
	for n in _notes:
		if n.state == NoteState.HIT:
			total += n.judged_at - n.t
			hits += 1
	return 1000.0 * total / maxi(hits, 1)

## 0..1 from the streak of hits.
func get_space_level() -> float:
	var full := maxf(streak_min_for_full_space, _notes.size() * streak_share_for_full_space)
	return clampf(_streak / maxf(full, 1.0), 0.0, 1.0)

func _play_sfx(stream: AudioStream, db: float) -> void:
	if stream:
		SoundManager.play_sfx(stream, db)

# =========================
# Anxiety (misses)
# =========================
## Each miss closes the vignette a little (the anxiety puzzle's shader) and
## it opens again by itself; while closed, it beats like a heart and the
## heartbeat can be heard.
func _update_anxiety(delta: float) -> void:
	_pressure = move_toward(_pressure, 0.0, delta * max_pressure / maxf(pressure_recover_time, 0.01))
	var amount := _pressure / maxf(max_pressure, 0.01)
	_beat_phase = fmod(_beat_phase + delta * BEAT_RATE, 1.0)
	var mat := vignette.material as ShaderMaterial
	mat.set_shader_parameter("pressure", _pressure)
	mat.set_shader_parameter("beat", _heartbeat_pulse(_beat_phase) * BEAT_DEPTH * amount)
	vignette.visible = _pressure > 0.001
	if _heartbeat_player:
		_heartbeat_player.volume_db = SILENT_DB if amount <= 0.0 else lerpf(heartbeat_db.x, heartbeat_db.y, amount)

## Lub-dub: a strong thump and a softer one right after, then rest.
func _heartbeat_pulse(phase: float) -> float:
	var lub := exp(-pow(phase / 0.07, 2.0))
	var dub := 0.6 * exp(-pow((phase - 0.2) / 0.07, 2.0))
	return maxf(lub, dub)

# =========================
# Lyrics
# =========================
func _update_lyric() -> void:
	var index := -1
	for i in _lyrics.size():
		if _time >= _lyrics[i].t and _time < _lyrics[i].end:
			index = i
	var wordless := index < 0 and _in_wordless_span()
	if index == _lyric_index and wordless == _wordless:
		return
	_wordless = wordless
	line_sung.emit(index >= 0 or wordless)
	if index == _lyric_index:
		return
	_lyric_index = index
	var tween := create_tween().set_parallel()
	tween.tween_property(lyric_label, "modulate:a", 0.0, 0.2)
	tween.tween_property(_name_label, "modulate:a", 0.0, 0.2)
	if index >= 0:
		var text := "♪ %s ♪" % tr(_lyrics[index].text)
		var singer := _voice_at(_lyrics[index].t)
		tween.chain().tween_callback(func() -> void:
			lyric_label.text = text
			lyric_label.add_theme_color_override("font_color", singer.get("color", _lyric_color))
			_name_label.text = singer.get("name", "")
			_name_label.add_theme_color_override("font_color", singer.get("color", _lyric_color)))
		tween.chain().tween_property(lyric_label, "modulate:a", 1.0, 0.35)
		tween.tween_property(_name_label, "modulate:a", 1.0, 0.35)

func _in_wordless_span() -> bool:
	for span in wordless_spans:
		if _time >= span.x and _time < span.y:
			return true
	return false

## Who sings at `time`: the voice of the section it falls in, else `voice`.
func _voice_at(time: float) -> Dictionary:
	var found := voice
	for section in _sections:
		if section.start <= time + 0.001 and voices.has(section.name):
			found = voices[section.name]
		elif section.start <= time + 0.001:
			found = voice
	return found

## The line between `top` and `bottom` (from the bottom of the screen) and
## the singer's name just over it.
func _place_lyric(top: float, bottom: float) -> void:
	lyric_label.offset_top = top
	lyric_label.offset_bottom = bottom
	_name_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_name_label.offset_left = 0.0
	_name_label.offset_right = 0.0
	_name_label.offset_top = top + NAME_RISE.x
	_name_label.offset_bottom = top + NAME_RISE.y

## A hit makes the current line glow for a moment; a miss leaves it faded
## (said more quietly) until the next hit.
func _flash_lyric() -> void:
	if _lyric_tween:
		_lyric_tween.kill()
	lyric_label.self_modulate = Color(1.6, 1.4, 1.05, 1.0)
	_lyric_tween = create_tween()
	_lyric_tween.tween_property(lyric_label, "self_modulate", Color.WHITE, 0.4)

func _dim_lyric() -> void:
	if _lyric_tween:
		_lyric_tween.kill()
	_lyric_tween = create_tween()
	_lyric_tween.tween_property(lyric_label, "self_modulate", Color(0.75, 0.75, 0.85, 0.4), 0.12)

# =========================
# Drawing (Arte's SpriteFrames)
# =========================
func _lane_y(dir: String) -> float:
	return LANE_TOP_Y + LANES.find(dir) * LANE_PITCH

func _draw_track() -> void:
	for dir in LANES:
		var y := _lane_y(dir)
		track.draw_line(Vector2(RECEPTOR_X, y), Vector2(SPAWN_X, y), Color(0.82, 0.72, 1.0, 0.12), 2.0)
		var pressed: bool = _pressed_at.has(dir) and _time - float(_pressed_at[dir]) < PRESSED_TIME
		_draw_frame("receptor_%s%s" % [dir, "_pressed" if pressed else ""], 0, Vector2(RECEPTOR_X, y))
	for n in _notes:
		if n.state == NoteState.PENDING and (_hold_passed or n.t < _hold_at):
			_draw_note(n)
	_draw_effects()

func _draw_note(n: Dictionary) -> void:
	var ahead: float = n.t - _time
	if ahead > n.travel:
		return
	var x: float = RECEPTOR_X + ahead / n.travel * (SPAWN_X - RECEPTOR_X)
	# Fade in at the far end of the lane.
	var alpha := clampf((n.travel - ahead) / 0.4, 0.0, 1.0)
	_draw_frame("note_" + n.dir, 0, Vector2(x, _lane_y(n.dir)), alpha)

## Hit: Arte's hit_big over the receptor (fallback: hit drawn bigger plus
## an expanding ring). Miss: Arte's miss_<dir> where the arrow was missed
## (fallback: the miss cloud plus the grey arrow breaking in four).
func _draw_effects() -> void:
	for fx in _effects.duplicate():
		var age: float = _time - fx.at
		var alive := _draw_hit(fx, age) if fx.kind == "hit" else _draw_break(fx, age)
		if not alive:
			_effects.erase(fx)

func _draw_hit(fx: Dictionary, age: float) -> bool:
	if _has_anim("hit_big"):
		var frame := _frame_at("hit_big", age)
		if frame < 0:
			return false
		_draw_frame("hit_big", frame, fx.pos)
		return true
	var k := age / RING_TIME
	var big: bool = fx.big
	if k < 1.0:
		var radius := lerpf(26.0, 70.0 if big else 54.0, 1.0 - pow(1.0 - k, 2.0))
		track.draw_arc(fx.pos, radius, 0.0, TAU, 48, Color(1.0, 0.9, 0.65, 0.85 * (1.0 - k)), 4.0 * (1.0 - k) + 1.0)
	var frame := _frame_at("hit", age)
	if frame >= 0:
		_draw_frame("hit", frame, fx.pos, 1.0, ART_SCALE * (1.8 if big else 1.4))
	return k < 1.0 or frame >= 0

func _draw_break(fx: Dictionary, age: float) -> bool:
	var anim: String = "miss_" + fx.dir
	if _has_anim(anim):
		var frame := _frame_at(anim, age)
		if frame < 0:
			return false
		_draw_frame(anim, frame, fx.pos)
		return true
	var cloud := _frame_at("miss", age)
	if cloud >= 0:
		_draw_frame("miss", cloud, Vector2(RECEPTOR_X, fx.pos.y))
	var k := age / BREAK_TIME
	var tex := art.get_frame_texture("note_" + fx.dir, 0) if art else null
	if k >= 1.0 or tex == null:
		return cloud >= 0
	var grey := Color(0.62, 0.6, 0.7, 1.0 - k)
	var half := tex.get_size() / 2.0
	var size := half * ART_SCALE
	for qx in 2:
		for qy in 2:
			var away := Vector2(qx - 0.5, qy - 0.5)
			var offset := away * (2.0 + 26.0 * k) + Vector2(0, 18.0 * k * k)
			var top_left: Vector2 = fx.pos - size + Vector2(qx, qy) * size + offset
			track.draw_texture_rect_region(tex, Rect2(top_left.round(), size),
				Rect2(Vector2(qx, qy) * half, half), grey)
	return true

func _has_anim(anim: String) -> bool:
	return art != null and art.has_animation(anim)

## Frame of a one-shot animation after `age` seconds, using the frame
## durations set in Aseprite; -1 once it has finished.
func _frame_at(anim: String, age: float) -> int:
	if not _has_anim(anim):
		return -1
	var speed := maxf(art.get_animation_speed(anim), 0.001)
	var t := 0.0
	for i in art.get_frame_count(anim):
		t += art.get_frame_duration(anim, i) / speed
		if age < t:
			return i
	return -1

## Arte's pieces are centred on a 16x16 canvas, so the canvas centre goes on
## the point (that keeps the 1 px sink of receptor_<dir>_pressed and the
## fall of "miss" as drawn).
func _draw_frame(anim: String, frame: int, center: Vector2, alpha: float = 1.0, scale_factor: float = ART_SCALE) -> void:
	if art == null or not art.has_animation(anim):
		return
	var tex := art.get_frame_texture(anim, frame)
	if tex == null:
		return
	var size := tex.get_size() * scale_factor
	track.draw_texture_rect(tex, Rect2((center - size / 2.0).round(), size), false, Color(1, 1, 1, alpha))

# =========================
# End
# =========================
## Tier: +0 / +1 / +2 by accuracy; auto play gives the middle tier.
func _confidence_gain(accuracy: float) -> int:
	if accuracy < 0.0:
		return 1
	if accuracy >= tier_thresholds.y:
		return 2
	if accuracy >= tier_thresholds.x:
		return 1
	return 0

func _finish() -> void:
	_running = false
	set_process(false)
	vignette.visible = false
	if _heartbeat_player:
		_heartbeat_player.stop()
	var tween := create_tween()
	tween.tween_property(root, "modulate:a", 0.0, 0.8)
	var accuracy := get_accuracy()
	finished.emit(accuracy, _confidence_gain(accuracy))
