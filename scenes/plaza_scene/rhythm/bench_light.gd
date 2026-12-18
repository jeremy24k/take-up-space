class_name BenchLight
extends PointLight2D

# =========================
# Bench light (Clara's scene, v5)
# =========================
## One warm light for the two of them on the bench, instead of one each: side
## by side they are too close, and two lights overlapped and competed. It
## starts on Alice (the verse, her eyes closed) and grows with her streak,
## leaning towards Clara as it grows. hold_both() centres it between them, an
## ellipse wider than tall; focus_alice() takes it back to her alone. It never
## jumps: every change is a slow tween.
##
## Call setup() once it is in the tree, and connect RhythmGame.space_changed
## to set_level().

## Visible radius of light_soft_wide.tres at scale 1.
const TEXTURE_RADIUS := 48.0

## On Alice alone: radius (px) at level 0 and at level 1.
@export var alone_min_radius: float = 30.0
@export var alone_max_radius: float = 52.0
## Holding both: how far it reaches past each of them, sideways, and how much
## wider than tall it is.
@export var shared_margin: float = 44.0
@export var shared_aspect: float = 1.45
## How far her streak alone takes it towards Clara (0: never, 1: all the way).
@export_range(0.0, 1.0) var level_reach: float = 0.35
@export var min_energy: float = 0.6
@export var max_energy: float = 1.0
@export var shared_energy: float = 0.95
## The light sits a little above their feet, on their bodies.
@export var lift: float = 6.0
@export var grow_time: float = 0.35
@export var shrink_time: float = 0.2
## Moving between Alice and the two of them.
@export var move_time: float = 1.8

var _alice: Vector2
var _clara: Vector2
var _level: float = 0.0
var _share: float = 0.0
var _level_tween: Tween
var _share_tween: Tween

## Where the two of them sit (their feet).
func setup(alice_at: Vector2, clara_at: Vector2) -> void:
	_alice = alice_at
	_clara = clara_at
	_apply()

## 0..1 (RhythmGame.space_changed). Grows a little slower than it shrinks.
func set_level(level: float) -> void:
	if _level_tween:
		_level_tween.kill()
	_level_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_level_tween.tween_method(_set_level_now, _level,
		level, grow_time if level >= _level else shrink_time)

## Centred between the two of them. `amount` < 1 stops part of the way.
func hold_both(amount: float = 1.0) -> void:
	_move_to(amount)

## Back on Alice alone, as bright as her streak (or `level`, if given).
func focus_alice(level: float = -1.0) -> void:
	_move_to(0.0)
	if level >= 0.0:
		set_level(level)

## Fades out and frees itself.
func fade_away(time: float) -> void:
	for tween in [_level_tween, _share_tween]:
		if tween:
			tween.kill()
	var tween := create_tween()
	tween.tween_property(self, "energy", 0.0, maxf(time, 0.01))
	tween.tween_callback(queue_free)

func _move_to(share: float) -> void:
	if _share_tween:
		_share_tween.kill()
	_share_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_share_tween.tween_method(_set_share_now, _share, clampf(share, 0.0, 1.0), move_time)

func _set_level_now(level: float) -> void:
	_level = level
	_apply()

func _set_share_now(share: float) -> void:
	_share = share
	_apply()

## Alone: a circle on Alice, by her streak. Shared: an ellipse between them.
## Anything in between blends the two.
func _apply() -> void:
	var reach := maxf(_share, _level * level_reach)
	var middle := (_alice + _clara) * 0.5
	global_position = _alice.lerp(middle, reach) + Vector2(0.0, -lift)
	var alone := lerpf(alone_min_radius, alone_max_radius, _level)
	var wide := maxf(absf(_clara.x - _alice.x) * 0.5 + shared_margin, alone)
	var tall := maxf(wide / shared_aspect, alone * 0.8)
	scale = Vector2(lerpf(alone, wide, reach), lerpf(alone, tall, reach)) / TEXTURE_RADIUS
	energy = lerpf(lerpf(min_energy, max_energy, _level), shared_energy, _share)
