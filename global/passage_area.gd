class_name PassageArea
extends Area2D

# =========================
# Passage configuration
# =========================
## A short way between two rooms of the same scene that has no art (a door
## that leads through a wall): when Alice walks in, the screen dips to black
## and she comes out at exit_point, so she never walks through a black strip.
## Put one at each end; each exit_point must be outside the other end's area.
## It reads as going through a doorway, not a jump: Alice keeps walking into
## the gap while the screen darkens, and walks out to exit_point while it
## clears (playtest 2026-12-22: the 0.2 s cut with a 70-106 px jump felt like
## a teleport).
@export var exit_point: Marker2D
## The way Alice faces and walks when she comes out.
@export var exit_facing: Vector2 = Vector2.UP
## Each half of the dip to black (darken while walking in, clear while
## walking out).
@export var fade_time: float = 0.35
## How far she walks into the gap, and how far she walks out to exit_point
## (she reappears this far before it). 0 = a plain cut.
@export var walk_distance: float = 28.0

var _is_passing: bool = false

# Emitted once Alice is on the other side and has control again.
signal passed

# =========================
# Setup
# =========================
func _ready() -> void:
	body_entered.connect(_on_body_entered)

# =========================
# Passage sequence
# =========================
func _on_body_entered(body: Node2D) -> void:
	var player := body as Player
	# Not while she is locked: walking out of the other end she crosses this
	# area on her way to exit_point.
	if not player or _is_passing or exit_point == null or not player.can_move:
		return
	_is_passing = true
	player.lock_control()
	# In: on through the gap, the way she was heading, as it darkens.
	# She leaves the far end walking the way exit_facing points, so that is
	# also the way into this gap. Short enough to end before the screen is
	# black (her walk speed can be scaled down), or it would still be moving
	# her after she is placed on the other side.
	var heading := exit_facing.normalized()
	var step := minf(walk_distance, Player.SPEED * player.speed_scale * fade_time * 0.9)
	player.walk_straight_to(player.global_position + heading * step, heading)
	await FadeTransition.fade_out(fade_time)
	# Out: from a few steps back, walking to exit_point as it clears.
	var target := exit_point.global_position
	player.global_position = target - exit_facing.normalized() * walk_distance
	var camera := player.get_node_or_null("Camera2D") as Camera2D
	if camera:
		camera.reset_smoothing()
	FadeTransition.fade_in(fade_time)
	await player.walk_straight_to(target, exit_facing.normalized())
	player.face_direction(exit_facing)
	player.unlock_control()
	_is_passing = false
	passed.emit()
