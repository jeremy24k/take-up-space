class_name ClaraOpeningSong
extends AudioStreamPlayer

# =========================
# Clara's opening song ("La tercera nota")
# =========================
## Clara's song while Alice arrives, played straight through: it never jumps
## or restarts. Voice, guitar and a second guitar take with some wrong notes
## run together in one AudioStreamSynchronized, so they cannot drift. The note
## is wrong where fail_once_at() says and, from start_getting_it_wrong() on,
## every time that part comes round, until get_it_right(): the next time it is
## right. The voice is never touched. The tracks loop, so the song never ends
## however long the player takes to read.
##
## Both guitars are the same recording outside the wrong notes, so swapping
## them at a bar line makes no sound. Everything comes from Sonido's
## opening.json (DOCS §17): the three tracks and the list of bars.

## After get_it_right(): the same note has just sounded, right. Every time.
signal right_note_sounded

## A gap: Clara has stopped singing and playing, and only Alice's hum goes on.
signal gap_started
## The hum is over, and the song with it.
signal gap_ended

const SILENT_DB := -80.0
## A line counts as heard (lines_between()) with at least this much of it left
## at the start, and begun this long before the end.
const LINE_HEARD_MIN := 1.0
const LINE_BEGUN_MIN := 0.3
## How fast her voice and guitar go when she stops, unless the gap says
## otherwise ("voice_fade", "guitar_fade").
const GAP_FADE_TIME := 0.5
## Starting in the middle ("start_at" in the data) the song fades in.
const START_FADE_TIME := 2.0
## Alice's hum, alone once Clara has stopped.
const HUM_ALONE_DB := -3.0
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
## The play-along (FollowAlong): {notes: [{t, dir}] x3, can_fail, best}.
var _groups: Array[Dictionary] = []
## Her lines, {t, end} in the song's own time (lines_between()).
var _lines: Array[Dictionary] = []
## song_clock() times of single notes to get wrong (fail_once_at()).
var _fail_at: Array[float] = []
## Times the song has started again, and the last position, to notice it.
var _loops: int = 0
## The gaps she may leave (opening.json): {at, end, hum, hum_at, notes, line},
## and the one she will (leave_gap()), in song_clock() time. `line` is what
## Alice sings in it, {t, end, text}, for the subtitles ({} if not given).
var _gaps: Array[Dictionary] = []
var _gap: Dictionary = {}
var _in_gap: bool = false
var _hum: AudioStreamPlayer
var _tail: AudioStreamPlayer
## Her voice and her guitar, 1 to 0 in the gap.
var _voice_level: float = 1.0
var _guitar_level: float = 1.0
var _last_position: float = 0.0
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
	_groups.clear()
	for group in data.get("groups", []):
		var notes: Array[Dictionary] = []
		for note in group.notes:
			notes.append({"t": float(note.t), "dir": String(note.dir)})
		_groups.append({"notes": notes, "can_fail": bool(group.get("can_fail", false)),
			"best": bool(group.get("best", false))})
	_groups.sort_custom(func(a, b): return a.notes[0].t < b.notes[0].t)
	_gaps.clear()
	for gap in data.get("gaps", []):
		var notes: Array[Dictionary] = []
		for note in gap.notes:
			notes.append({"t": float(note.t), "dir": String(note.dir)})
		_gaps.append({"at": float(gap.at), "end": float(gap.end), "hum": String(gap.get("hum", "")),
			"hum_at": float(gap.get("hum_at", gap.at)), "fail_at": float(gap.get("fail_at", -1.0)),
			"voice_fade": float(gap.get("voice_fade", GAP_FADE_TIME)),
			"guitar_at": float(gap.get("guitar_at", gap.at)),
			"guitar_fade": float(gap.get("guitar_fade", GAP_FADE_TIME)),
			"tail": String(gap.get("tail", "")), "tail_at": float(gap.get("tail_at", gap.at)),
			"hum_delay": float(gap.get("hum_delay", 0.0)), "notes": notes,
			"line": gap.get("line", {})})
	_gaps.sort_custom(func(a, b): return a.at < b.at)
	_lines.clear()
	for line in data.get("lyrics", []):
		_lines.append({"t": float(line.t), "end": float(line.end)})
	var start_at := float(data.get("start_at", 0.0))
	_set_clara_level(0.0 if start_at > 0.0 else 1.0, 0.0 if start_at > 0.0 else 1.0)
	stream = _tracks
	bus = &"Music"
	play(start_at)
	_last_position = start_at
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

## Seconds until the note of the next suitable bar sounds.
func seconds_to_note() -> float:
	var best := INF
	for bar in _bars:
		best = minf(best, fposmod(bar.wrong_at - _heard_position(), _length()))
	return best

## Seconds of song heard since it started; it keeps counting when the song
## starts again, so it never goes back.
func song_clock() -> float:
	var pos := get_playback_position()
	if pos < _last_position - _length() / 2.0:
		_loops += 1
	_last_position = pos
	return _heard_position() + _loops * _length()

## The next `count` groups of three whose first note is at least `after`
## seconds away, with their times in song_clock() time.
func upcoming_groups(after: float, count: int) -> Array[Dictionary]:
	var now := song_clock()
	var found: Array[Dictionary] = []
	var turn := floori(now / _length())
	while found.size() < count and not _groups.is_empty():
		for group in _groups:
			var shift := turn * _length()
			if group.notes[0].t + shift < now + after or found.size() >= count:
				continue
			var notes: Array[Dictionary] = []
			for note in group.notes:
				notes.append({"t": note.t + shift, "dir": note.dir})
			found.append({"notes": notes, "can_fail": group.can_fail, "best": group.best})
		turn += 1
	return found

## The gaps that start within the next turn of the song, at least `after`
## seconds away, soonest first, in song_clock() time.
func upcoming_gaps(after: float) -> Array[Dictionary]:
	var from := song_clock() + after
	var found: Array[Dictionary] = []
	for gap in _gaps:
		var shift := ceilf((from - gap.at) / _length()) * _length()
		var notes: Array[Dictionary] = []
		for note in gap.notes:
			notes.append({"t": note.t + shift, "dir": note.dir})
		var line: Dictionary = gap.line.duplicate()
		if not line.is_empty():
			line.t = float(line.t) + shift
			line.end = float(line.end) + shift
		found.append({"at": gap.at + shift, "end": gap.end + shift, "hum": gap.hum,
			"hum_at": gap.hum_at + shift,
			"fail_at": gap.fail_at + shift if gap.fail_at >= 0.0 else -1.0,
			"voice_fade": gap.voice_fade, "guitar_at": gap.guitar_at + shift,
			"guitar_fade": gap.guitar_fade, "tail": gap.tail, "tail_at": gap.tail_at + shift,
			"hum_delay": gap.hum_delay, "notes": notes, "line": line})
	found.sort_custom(func(a, b): return a.at < b.at)
	return found

## How many of her lines are heard between two song_clock() times. One that
## was almost over, or has hardly begun, does not count.
func lines_between(from: float, to: float) -> int:
	var count := 0
	for turn in range(floori(from / _length()), floori(to / _length()) + 1):
		var shift := turn * _length()
		for line in _lines:
			if line.end + shift >= from + LINE_HEARD_MIN and line.t + shift < to - LINE_BEGUN_MIN:
				count += 1
	return count

## Clara will stop in this gap (one of upcoming_gaps()). The song does not
## come back after it.
func leave_gap(gap: Dictionary) -> void:
	_gap = gap
	for old: AudioStreamPlayer in [_hum, _tail]:
		if old:
			old.queue_free()
	_hum = _gap_player(gap.hum)
	_tail = _gap_player(gap.tail)

## The gap Clara will stop in (as leave_gap() got it), {} before and after.
func current_gap() -> Dictionary:
	return _gap

## Seconds of one turn of the song.
func song_length() -> float:
	return _length()

func _gap_player(path: String) -> AudioStreamPlayer:
	var clip := AudioStreamPlayer.new()
	clip.stream = load(path) as AudioStream if ResourceLoader.exists(path) else null
	clip.bus = bus
	add_child(clip)
	return clip

func has_groups() -> bool:
	return has_bars() and not _groups.is_empty()

## Only this note is wrong (song_clock() time of a bar's wrong_at).
func fail_once_at(time: float) -> void:
	_fail_at.append(time)

func _length() -> float:
	return _tracks.get_sync_stream(GUITAR).get_length()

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
	_follow_gap(song_clock(), delta)
	if not playing:
		return
	_follow_bars(get_playback_position())
	var target := 1.0 if _wrong_on else 0.0
	if _wrong_level != target:
		_wrong_level = move_toward(_wrong_level, target, delta / SWAP_TIME)
		_apply_guitars()

## The tracks keep running, silent, in the gap: they are the clock.
func _follow_gap(now: float, delta: float) -> void:
	if not _in_gap and _voice_level < 1.0:
		var level := move_toward(_voice_level, 1.0, delta / START_FADE_TIME)
		_set_clara_level(level, level)
	if _gap.is_empty():
		return
	_play_once(_hum, _gap.hum_at, HUM_ALONE_DB, now)
	# Her guitar dying away, as loud as the song. Of any length: it has its own
	# player, so it goes on under Alice and after the gap ends.
	_play_once(_tail, _gap.tail_at, volume_db, now)
	if now < _gap.at:
		return
	if not _in_gap:
		_in_gap = true
		gap_started.emit()
	if _voice_level > 0.0 or _guitar_level > 0.0:
		_set_clara_level(move_toward(_voice_level, 0.0, delta / maxf(_gap.voice_fade, 0.01)),
			move_toward(_guitar_level, 0.0, delta / maxf(_gap.guitar_fade, 0.01))
				if now >= _gap.guitar_at else _guitar_level)
	if now >= _gap.end:
		_gap = {}
		stop()
		gap_ended.emit()

## A clip of the gap, from its time on. Catches up if a frame came late.
func _play_once(clip: AudioStreamPlayer, at: float, db: float, now: float) -> void:
	if clip.stream == null or clip.has_meta(&"played") or now < at:
		return
	clip.set_meta(&"played", true)
	clip.volume_db = db
	clip.play(clampf(now - at, 0.0, clip.stream.get_length()))

func _set_clara_level(voice: float, guitar: float) -> void:
	_voice_level = voice
	_guitar_level = guitar
	_tracks.set_sync_stream_volume(VOICE, _to_db(voice))
	_apply_guitars()

func _follow_bars(pos: float) -> void:
	var now := _bar_at(pos)
	if now != _bar:
		_bar = now
		_note_told = false
		# Decided at the bar line (both guitars are the same there); only
		# get_it_right() can change it before the note. If a long frame ate the line
		# and the note is already here, it stays right.
		_wrong_on = (now >= 0 and (_getting_it_wrong or _fails_once(now))
			and pos < _bars[now].wrong_at - SWAP_TIME)
	if _bar < 0 or _note_told:
		return
	if _heard_position() < _bars[_bar].wrong_at:
		return
	_note_told = true
	if _told_right and not _wrong_on:
		right_note_heard = true
		right_note_sounded.emit()

func _fails_once(bar: int) -> bool:
	var at: float = _bars[bar].wrong_at + _loops * _length()
	return _fail_at.any(func(time: float) -> bool: return absf(time - at) < 0.1)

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
	_tracks.set_sync_stream_volume(GUITAR, _to_db((1.0 - _wrong_level) * _guitar_level))
	_tracks.set_sync_stream_volume(GUITAR_WRONG, _to_db(_wrong_level * _guitar_level))

## AudioStreamSynchronized takes -60..12 dB; below it the track is silent.
func _to_db(amplitude: float) -> float:
	return maxf(-60.0, linear_to_db(maxf(amplitude, 0.0001)))
