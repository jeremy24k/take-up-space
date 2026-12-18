class_name WaitingArrows
extends CanvasLayer

# =========================
# Arrows that wait (Clara's scene)
# =========================
## A small gap left for Alice to fill: a few arrows come in on RhythmGame's
## lanes, stop on their marks and wait there, for as long as the player
## needs. Nothing is scored and nothing can be missed: a wrong key does
## nothing at all. When the last one is pressed, `filled`.

signal filled

const LANES: Array[String] = ["left", "up", "down", "right"]
## Same places as RhythmGame, so they read as the same arrows.
const RECEPTOR_X := 300.0
const SPAWN_X := 1180.0
const LANE_TOP_Y := 568.0
const LANE_PITCH := 52.0
const ART_SCALE := 3.0
const FADE_TIME := 0.8
const PRESSED_TIME := 0.12

## One arrow per entry, each on its own lane.
@export var arrows: Array[String] = ["left", "down", "right"]
@export var travel_time: float = 3.4
## Seconds between one arrow and the next coming in.
@export var gap: float = 0.9
## When each arrow reaches its mark, in seconds from the start: to bring them
## in over somebody's singing. Empty: one after another, every `gap`.
@export var arrive_at: Array[float] = []
## An arrow can be pressed from this long before it reaches its mark.
@export var early_window: float = 0.3
## A waiting arrow breathes: how often and how much.
@export var breath_time: float = 1.6
@export var breath_amount: float = 0.25
@export var hit_sfx: AudioStream = preload("res://audio/sfx/rhythm_hit_alt_a.ogg")
@export var hit_sfx_db: float = -10.0
@export var art: SpriteFrames = preload("res://global/ui/rhythm/rhythm_notes.aseprite")

var _time: float = 0.0
## {dir, t, hit_at} per arrow: t is when it reaches its mark.
var _notes: Array[Dictionary] = []
var _left: int = 0
var _presses := PressReader.new()
var _pressed_at: Dictionary = {}
var _root: Control

# =========================
# Setup
# =========================
func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_root.modulate.a = 0.0
	_root.draw.connect(_draw_lanes)
	add_child(_root)
	for i in arrows.size():
		var t := arrive_at[i] if i < arrive_at.size() else FADE_TIME + travel_time + i * gap
		_notes.append({"dir": arrows[i], "t": t, "hit_at": -1.0})
	_left = _notes.size()
	create_tween().tween_property(_root, "modulate:a", 1.0, FADE_TIME)

func _process(delta: float) -> void:
	_time += delta
	_root.queue_redraw()

# =========================
# Input
# =========================
func _unhandled_input(event: InputEvent) -> void:
	var dir := _presses.read(event)
	if dir == "" or event.is_echo() or _left == 0:
		return
	get_viewport().set_input_as_handled()
	_pressed_at[dir] = _time
	for note in _notes:
		if note.dir == dir and note.hit_at < 0.0 and _time >= note.t - early_window:
			_hit(note)
			return

func _hit(note: Dictionary) -> void:
	note.hit_at = _time
	SoundManager.play_sfx(hit_sfx, hit_sfx_db)
	_left -= 1
	if _left > 0:
		return
	filled.emit()
	var tween := create_tween()
	tween.tween_property(_root, "modulate:a", 0.0, FADE_TIME)
	tween.tween_callback(queue_free)

# =========================
# Drawing (Arte's SpriteFrames)
# =========================
func _draw_lanes() -> void:
	for dir in LANES:
		var mark := _mark(dir)
		_root.draw_line(mark, Vector2(SPAWN_X, mark.y), Color(0.82, 0.72, 1.0, 0.12), 2.0)
		var pressed := _time - float(_pressed_at.get(dir, -INF)) < PRESSED_TIME
		_draw_frame("receptor_%s%s" % [dir, "_pressed" if pressed else ""], 0, mark)
	for note in _notes:
		var mark := _mark(note.dir)
		if note.hit_at >= 0.0:
			_draw_frame("hit_big", _frame_at("hit_big", _time - note.hit_at), mark)
			continue
		var ahead: float = note.t - _time
		if ahead > travel_time:
			continue
		var alpha := clampf((travel_time - ahead) / 0.4, 0.0, 1.0)
		if ahead < 0.0:
			alpha = 1.0 - breath_amount * (0.5 - 0.5 * cos(-ahead * TAU / breath_time))
		mark.x += maxf(ahead, 0.0) / travel_time * (SPAWN_X - RECEPTOR_X)
		_draw_frame("note_" + note.dir, 0, mark, alpha)

func _mark(dir: String) -> Vector2:
	return Vector2(RECEPTOR_X, LANE_TOP_Y + LANES.find(dir) * LANE_PITCH)

func _draw_frame(anim: String, frame: int, center: Vector2, alpha := 1.0) -> void:
	if frame < 0 or not art.has_animation(anim):
		return
	var tex := art.get_frame_texture(anim, frame)
	var size := tex.get_size() * ART_SCALE
	_root.draw_texture_rect(tex, Rect2((center - size / 2.0).round(), size), false, Color(1, 1, 1, alpha))

## Frame of a one-shot animation after `age` seconds; -1 once it is over.
func _frame_at(anim: String, age: float) -> int:
	var t := 0.0
	for i in art.get_frame_count(anim):
		t += art.get_frame_duration(anim, i) / maxf(art.get_animation_speed(anim), 0.001)
		if age < t:
			return i
	return -1
