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
## Each line has the singer's name over it, both in the singer's colour
## (the scene passes them: setup()'s voices).
##
## When Clara stops for the gap (ClaraOpeningSong.current_gap()) her line is
## cut at once, and the line that goes on sounding is Alice's, with her name
## and colour, so the player sees that the voice is not Clara's any more.
## Frees itself when the gap ends.
##
## A gap can be told with captions first (`captions`, set before adding it):
## short grey lines with no name, from the moment Clara stops, until
## `captions_end`; only then Alice's line: the gap's own "line", with the
## times she really sings it. Without one it is worked out from the lyrics,
## "hum_delay" later.

const FONT := preload("res://fonts/m3x6.ttf")
const NAME_FONT_SIZE := 32
## Until the scene says otherwise.
const DEFAULT_VOICE := {"name": "", "color": Color(1, 0.95, 0.85)}
const OUTLINE_COLOR := Color(0.08, 0.06, 0.14)
## Sung lines: short, so each one is up with the voice and the quick ones
## (one second long) can be read.
const FADE_IN_TIME := 0.15
const FADE_OUT_TIME := 0.1
## Captions: neutral, no one's colour.
const CAPTION_COLOR := Color("#BDBDBD")
const CAPTION_FADE_TIME := 0.15

enum Kind { CLARA, ALICE, CAPTION }

## Nothing under the lyrics (no follow-along lanes): they go to the bottom
## of the screen. Set before adding it to the tree.
var low: bool = true
## In the gap, from the moment Clara stops: [{"at": seconds after the gap's
## start, "text": game_text key}], in order. Shown until captions_end.
var captions: Array[Dictionary] = []
var captions_end: float = 0.0

var _song: ClaraOpeningSong
var _lyrics: Array[Dictionary] = []
## Holds the line and the name, so they fade together.
var _box: Control
var _label: Label
var _name_label: Label
var _clara_voice: Dictionary = DEFAULT_VOICE
var _alice_voice: Dictionary = DEFAULT_VOICE
var _line: Dictionary = {}
var _kind: Kind = Kind.CLARA
var _tween: Tween
var _done: bool = false

# =========================
# Setup
# =========================
## `data_path`: the same json the song plays (its lyrics). Each voice is
## {"name": String (already translated), "color": Color}.
func setup(song: ClaraOpeningSong, data_path: String, clara_voice: Dictionary,
		alice_voice: Dictionary) -> void:
	_song = song
	_clara_voice = clara_voice
	_alice_voice = alice_voice
	var json := load(data_path) as JSON if ResourceLoader.exists(data_path) else null
	if json == null or not json.data is Dictionary:
		return
	for line in json.data.get("lyrics", []):
		_lyrics.append({"t": float(line.get("t", 0.0)), "end": float(line.get("end", 0.0)),
			"text": String(line.get("text", ""))})
	_song.gap_ended.connect(finish, CONNECT_ONE_SHOT)

func _ready() -> void:
	layer = 5
	_box = Control.new()
	_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.modulate.a = 0.0
	add_child(_box)
	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	var top := -130.0 if low else -300.0
	_label.offset_top = top
	_label.offset_bottom = top + 60.0
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_label.add_theme_font_override("font", FONT)
	_label.add_theme_font_size_override("font_size", 48)
	_label.add_theme_color_override("font_outline_color", OUTLINE_COLOR)
	_label.add_theme_constant_override("outline_size", 8)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_box.add_child(_label)
	# The singer's name, just over the line.
	_name_label = Label.new()
	_name_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_name_label.offset_top = top - 30.0
	_name_label.offset_bottom = top + 6.0
	_name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_name_label.add_theme_font_override("font", FONT)
	_name_label.add_theme_font_size_override("font_size", NAME_FONT_SIZE)
	_name_label.add_theme_color_override("font_outline_color", OUTLINE_COLOR)
	_name_label.add_theme_constant_override("outline_size", 6)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_box.add_child(_name_label)

## Fades out and frees itself.
func finish() -> void:
	if _done:
		return
	_done = true
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_box, "modulate:a", 0.0, FADE_OUT_TIME)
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
		var into: float = now - gap.at
		if not captions.is_empty() and into < captions_end:
			_show(_caption_at(into), Kind.CAPTION)
		else:
			_show(_alice_line_at(now, gap), Kind.ALICE)
	else:
		_show(_line_at(fposmod(now, _song.song_length())), Kind.CLARA)

## The caption showing `into` seconds after Clara stops.
func _caption_at(into: float) -> Dictionary:
	var found: Dictionary = {}
	for caption in captions:
		if into >= float(caption.at):
			found = caption
	return found

## Clara's line at `time` of the song (its own time), {} between lines.
func _line_at(time: float) -> Dictionary:
	for line in _lyrics:
		if time >= line.t and time < line.end:
			return line
	return {}

## In the gap: the line Alice sings, in song_clock() time like `gap`. In some
## gaps Clara stops halfway through a line: then the rest of it is Alice's.
func _alice_line_at(now: float, gap: Dictionary) -> Dictionary:
	var own: Dictionary = gap.get("line", {})
	if not own.is_empty():
		return own if now >= own.t and now < own.end else {}
	now -= float(gap.get("hum_delay", 0.0))
	var shift: float = gap.at - fposmod(gap.at, _song.song_length())
	for line in _lyrics:
		if now >= line.t + shift and now < line.end + shift:
			return line
	return {}

func _show(line: Dictionary, kind: Kind) -> void:
	if line == _line and kind == _kind:
		return
	# Clara stopping: her line goes at once.
	var cut := kind != Kind.CLARA and _kind == Kind.CLARA
	var quick := cut or kind == Kind.CAPTION or _kind == Kind.CAPTION
	_line = line
	_kind = kind
	if _tween:
		_tween.kill()
	_tween = create_tween()
	# A sung line with nothing on screen before it does not wait for a fade out.
	if quick or _box.modulate.a > 0.0:
		_tween.tween_property(_box, "modulate:a", 0.0, 0.05 if cut else (CAPTION_FADE_TIME if quick else FADE_OUT_TIME))
	elif line.is_empty():
		_tween.kill()
	if line.is_empty():
		return
	var text: String
	var voice: Dictionary
	if kind == Kind.CAPTION:
		text = tr(line.text)
		voice = {"name": "", "color": CAPTION_COLOR}
	else:
		text = "♪ %s ♪" % tr(line.text)
		voice = _alice_voice if kind == Kind.ALICE else _clara_voice
	_tween.tween_callback(func() -> void:
		_label.text = text
		_label.add_theme_color_override("font_color", voice.color)
		_name_label.text = voice.name
		_name_label.add_theme_color_override("font_color", voice.color))
	_tween.tween_property(_box, "modulate:a", 1.0, CAPTION_FADE_TIME if quick else FADE_IN_TIME)
