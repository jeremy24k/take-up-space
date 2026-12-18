class_name SongSubtitles
extends CanvasLayer

# =========================
# Subtitles of Clara's opening song
# =========================
## The lyrics of the song Clara sings while Alice follows it, line by line,
## like the verse's (rhythm_game.tscn's Lyric: same place, font and look;
## tr(), the singing stays in Spanish). The lines come from the song's data
## (opening.json, lyrics[] {t, end, text}, in the song's own time).
##
## When Clara stops for the gap (ClaraOpeningSong.current_gap()) her line is
## cut at once, and the line that goes on sounding is Alice's: lavender, the
## colour of her thoughts, so the player sees that the voice is not Clara's
## any more. Frees itself when the gap ends.

const FONT := preload("res://fonts/m3x6.ttf")
const CLARA_COLOR := Color(1, 0.95, 0.85)
const ALICE_COLOR := Color(0.8, 0.72, 1.0)
const OUTLINE_COLOR := Color(0.08, 0.06, 0.14)
const FADE_IN_TIME := 0.35
const FADE_OUT_TIME := 0.2

var _song: ClaraOpeningSong
var _lyrics: Array[Dictionary] = []
var _label: Label
var _line: Dictionary = {}
var _alice_line: bool = false
var _tween: Tween
var _done: bool = false

# =========================
# Setup
# =========================
## `data_path`: the same json the song plays (its lyrics).
func setup(song: ClaraOpeningSong, data_path: String) -> void:
	_song = song
	var json := load(data_path) as JSON if ResourceLoader.exists(data_path) else null
	if json == null or not json.data is Dictionary:
		return
	for line in json.data.get("lyrics", []):
		_lyrics.append({"t": float(line.get("t", 0.0)), "end": float(line.get("end", 0.0)),
			"text": String(line.get("text", ""))})
	_song.gap_ended.connect(finish, CONNECT_ONE_SHOT)

func _ready() -> void:
	layer = 5
	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_label.offset_top = -300.0
	_label.offset_bottom = -240.0
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_label.add_theme_font_override("font", FONT)
	_label.add_theme_font_size_override("font_size", 48)
	_label.add_theme_color_override("font_outline_color", OUTLINE_COLOR)
	_label.add_theme_constant_override("outline_size", 8)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.modulate.a = 0.0
	add_child(_label)

## Fades out and frees itself.
func finish() -> void:
	if _done:
		return
	_done = true
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_label, "modulate:a", 0.0, FADE_OUT_TIME)
	_tween.tween_callback(queue_free)

# =========================
# Following the song
# =========================
func _process(_delta: float) -> void:
	if _done or _song == null or not _song.playing or _lyrics.is_empty():
		return
	var now := _song.song_clock()
	var gap := _song.current_gap()
	if not gap.is_empty() and now >= gap.at:
		_show(_alice_line_at(now, gap), true)
	else:
		_show(_line_at(fposmod(now, _song.song_length())), false)

## Clara's line at `time` of the song (its own time), {} between lines.
func _line_at(time: float) -> Dictionary:
	for line in _lyrics:
		if time >= line.t and time < line.end:
			return line
	return {}

## In the gap: the line Alice sings, in song_clock() time like `gap`. In some
## gaps Clara stops halfway through a line: then the rest of it is Alice's.
func _alice_line_at(now: float, gap: Dictionary) -> Dictionary:
	var shift: float = gap.at - fposmod(gap.at, _song.song_length())
	for line in _lyrics:
		if now >= line.t + shift and now < line.end + shift:
			return line
	return {}

func _show(line: Dictionary, is_alice: bool) -> void:
	if line == _line and is_alice == _alice_line:
		return
	# Clara stopping: her line goes at once.
	var cut := is_alice and not _alice_line
	_line = line
	_alice_line = is_alice
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_label, "modulate:a", 0.0, 0.05 if cut else FADE_OUT_TIME)
	if line.is_empty():
		return
	var text := "♪ %s ♪" % tr(line.text)
	var color := ALICE_COLOR if is_alice else CLARA_COLOR
	_tween.tween_callback(func() -> void:
		_label.text = text
		_label.add_theme_color_override("font_color", color))
	_tween.tween_property(_label, "modulate:a", 1.0, FADE_IN_TIME)
