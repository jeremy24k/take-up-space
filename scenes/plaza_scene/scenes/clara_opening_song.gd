class_name ClaraOpeningSong
extends AudioStreamPlayer

# =========================
# Clara's opening song ("La tercera nota")
# =========================
## Clara's song while Alice arrives, played straight through: it never jumps
## or restarts. Voice, guitar and a second guitar take with some wrong notes
## run together in one AudioStreamSynchronized, so they cannot drift. From
## start_getting_it_wrong() on, Clara plays the note wrong every time that
## part comes round (she learnt it like that), until get_it_right(): the next
## time it is right. The voice is never touched. The tracks loop, so the song
## never ends however long the player takes to read.
##
## Both guitars are the same recording outside the wrong notes, so swapping
## them at a bar line makes no sound. Everything comes from Sonido's
## opening.json (DOCS §17): the three tracks and the list of bars.

## The wrong note has just sounded (audible time). Every time it does.
signal wrong_note_sounded
## After get_it_right(): the same note has just sounded, right. Every time.
signal right_note_sounded

const SILENT_DB := -80.0
## Swap of guitars, in amplitude (both are identical there).
const SWAP_TIME := 0.04
## The swap happens this much before the bar line.
const SWAP_LEAD := 0.03
## get_it_right() can still save a bar whose note is at least this far away.
const RESCUE_LEAD := 0.25

enum { VOICE, GUITAR, GUITAR_WRONG }

## {start, end, wrong_at} per suitable bar, sorted, in seconds. Both
## guitars are the same but for the note at wrong_at.
var _bars: Array[Dictionary] = []
var _tracks: AudioStreamSynchronized
var _getting_it_wrong: bool = false
## get_it_right() was called: suitable bars emit right_note_sounded.
var _told_right: bool = false
## The right note has been heard at least once since get_it_right().
var right_note_heard: bool = false
## The bar being played (-1: none), whether the wrong guitar is on in it and
## whether its note has been announced.
var _bar: int = -1
var _wrong_on: bool = false
var _note_told: bool = false
var _wrong_level: float = 0.0
var _fade: Tween

# =========================
# Setup
# =========================
## Loads the tracks and starts the song. Returns false if the data is bad.
func start(data_path: String) -> bool:
	var json := load(data_path) as JSON if ResourceLoader.exists(data_path) else null
	if json == null or not json.data is Dictionary:
		push_error("ClaraOpeningSong: could not load %s" % data_path)
		return false
	var data: Dictionary = json.data
	_tracks = AudioStreamSynchronized.new()
	_tracks.stream_count = 3
	var roles := {VOICE: "voice", GUITAR: "guitar", GUITAR_WRONG: "guitar_wrong"}
	for track in roles:
		var path := String(data.get(roles[track], ""))
		if not path.is_empty():
			_tracks.set_sync_stream(track, load(path) as AudioStream)
	_bars.clear()
	for bar in data.get("bars", []):
		_bars.append({"start": float(bar.start), "end": float(bar.end),
			"wrong_at": float(bar.wrong_at)})
	_bars.sort_custom(func(a, b): return a.start < b.start)
	_apply_guitars()
	stream = _tracks
	bus = &"Music"
	play()
	return true

# =========================
# Public API
# =========================
## From now on every suitable bar has the wrong note.
func start_getting_it_wrong() -> void:
	_getting_it_wrong = true
	_told_right = false
	right_note_heard = false

## The next time the note comes round it is right, and so is every later one.
## A bar that has begun wrong is turned right too if its note is not close:
## the guitars are the same up to it.
func get_it_right() -> void:
	_getting_it_wrong = false
	_told_right = true
	if _wrong_on and get_playback_position() < _bars[_bar].wrong_at - RESCUE_LEAD:
		_wrong_on = false

## Seconds until the note of a suitable bar (right or wrong) sounds, the first
## one at least `after` seconds from now. 0 if there is none to wait for.
func seconds_to_note(after: float = 0.0) -> float:
	if not has_bars():
		return 0.0
	var length := _tracks.get_sync_stream(GUITAR).get_length()
	var pos := _heard_position()
	var best := INF
	for bar in _bars:
		var wait := fposmod(bar.wrong_at - pos, length)
		if wait < after:
			wait += length
		best = minf(best, wait)
	return best

## False if the song is not sounding or has no suitable bars: then neither
## note signal will ever come, so do not wait for them.
func has_bars() -> bool:
	return playing and not _bars.is_empty()

## Fades to `db` over `time`; at SILENT_DB or below it also stops.
func fade_to(db: float, time: float) -> void:
	if _fade and _fade.is_valid():
		_fade.kill()
	if not playing:
		return
	_fade = create_tween()
	_fade.tween_property(self, "volume_db", db, time)
	if db <= SILENT_DB:
		_fade.tween_callback(stop)

# =========================
# The wrong bars
# =========================
func _process(delta: float) -> void:
	if not playing:
		return
	_follow_bars(get_playback_position())
	var target := 1.0 if _wrong_on else 0.0
	if _wrong_level != target:
		_wrong_level = move_toward(_wrong_level, target, delta / SWAP_TIME)
		_apply_guitars()

func _follow_bars(pos: float) -> void:
	var now := _bar_at(pos)
	if now != _bar:
		_bar = now
		_note_told = false
		# Decided at the bar line (both guitars are the same there); only
		# get_it_right() can change it before the note. If a long frame ate the line
		# and the note is already here, it stays right.
		_wrong_on = (now >= 0 and _getting_it_wrong
			and pos < _bars[now].wrong_at - SWAP_TIME)
	if _bar < 0 or _note_told:
		return
	if _heard_position() < _bars[_bar].wrong_at:
		return
	_note_told = true
	if _wrong_on:
		wrong_note_sounded.emit()
	elif _told_right:
		right_note_heard = true
		right_note_sounded.emit()

## The playback position as the player hears it right now.
func _heard_position() -> float:
	return (get_playback_position() + AudioServer.get_time_since_last_mix()
		- AudioServer.get_output_latency())

## The suitable bar at `pos`, -1 between them. Bars begin and end SWAP_LEAD
## early, so the swap is done by the bar line.
func _bar_at(pos: float) -> int:
	for i in _bars.size():
		if pos >= _bars[i].start - SWAP_LEAD and pos < _bars[i].end - SWAP_LEAD:
			return i
	return -1

func _apply_guitars() -> void:
	_tracks.set_sync_stream_volume(GUITAR, _to_db(1.0 - _wrong_level))
	_tracks.set_sync_stream_volume(GUITAR_WRONG, _to_db(_wrong_level))

## AudioStreamSynchronized takes -60..12 dB; below it the track is silent.
func _to_db(amplitude: float) -> float:
	return maxf(-60.0, linear_to_db(maxf(amplitude, 0.0001)))
