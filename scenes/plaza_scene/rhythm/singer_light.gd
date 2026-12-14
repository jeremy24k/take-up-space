class_name SingerLight
extends PointLight2D

# =========================
# Singer light (rhythm minigame)
# =========================
## The space Alice takes up while she sings: a warm light around her that
## grows with her streak of hits and shrinks when she misses. With a good
## streak it reaches whoever is around (Clara, the neighbours). Place it as a
## child of Alice and connect RhythmGame.space_changed to set_level().

## Radius (px) where the light reaches zero, at level 0 and at level 1.
@export var min_radius: float = 18.0
@export var max_radius: float = 110.0
@export var min_energy: float = 0.55
@export var max_energy: float = 1.0
@export var grow_time: float = 0.35
@export var shrink_time: float = 0.2

## Visible radius of light_soft_wide.tres at scale 1.
const TEXTURE_RADIUS := 48.0

var _level: float = 0.0
var _tween: Tween

func _ready() -> void:
	_apply(0.0)

## 0..1 (RhythmGame.space_changed). Grows a little slower than it shrinks.
func set_level(level: float) -> void:
	var duration := grow_time if level >= _level else shrink_time
	if _tween:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_apply, _level, level, duration)

func _apply(level: float) -> void:
	_level = level
	scale = Vector2.ONE * lerpf(min_radius, max_radius, level) / TEXTURE_RADIUS
	energy = lerpf(min_energy, max_energy, level)
