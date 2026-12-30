@tool
extends Node2D

# =========================
# Grey-box stairs (blockouts)
# =========================
## A short flight going down to the LEFT, walked with the player's own
## controls (no automatic animation, unlike global/stairs): while Alice is on
## it, walking left also takes her down and walking right takes her up, at
## the flight's slope. Walking up/down moves her across it as usual.
##
## The origin is the top of the flight on its right side (where the upper
## sidewalk meets it). The flight is a band `width` tall that drops `drop` px
## over `run` px. Its railing (top edge) and the wall under its bottom edge
## block her; the shapes follow the exports.

@export var run: float = 102.0:
	set(value):
		run = value
		_refresh()
@export var drop: float = 54.0:
	set(value):
		drop = value
		_refresh()
@export var width: float = 44.0:
	set(value):
		width = value
		_refresh()
@export var steps: int = 4:
	set(value):
		steps = maxi(value, 1)
		_refresh()
@export var color: Color = Color(0.62, 0.62, 0.66):
	set(value):
		color = value
		_refresh()
## Off when real stairs art (tiles) is drawn under it: only the walking and
## the collisions stay. Its outline still shows in the editor.
@export var show_grey_art: bool = true:
	set(value):
		show_grey_art = value
		_refresh()

## Thickness of the railing's blocking strip.
const RAILING := 4.0
## Height of the drawn balusters.
const BALUSTER_HEIGHT := 12.0
## How far past each end (px) she is still taken along the slope, so her
## feet don't catch on the corners when she steps on or off.
const END_MARGIN := 2.0

@onready var _railing: CollisionPolygon2D = $Walls/Railing
@onready var _below: CollisionPolygon2D = $Walls/Below

var _player: Player

func _ready() -> void:
	# Before the player moves: she is put at the right height first, and her
	# own step then goes along the flight instead of into its edges.
	process_physics_priority = -1
	_refresh()
	if not Engine.is_editor_hint():
		_player = get_tree().get_first_node_in_group("player") as Player

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _player == null or not _player.can_move:
		return
	var local := to_local(_player.global_position)
	if local.x > END_MARGIN or local.x < -run - END_MARGIN:
		return
	var top := _top_at(local.x)
	if local.y < top - 2.0 or local.y > top + width + 2.0:
		return
	var input_x := Input.get_axis("ui_left", "ui_right")
	if input_x == 0.0:
		return
	var dx := input_x * Player.SPEED * _player.speed_scale * delta
	_player.move_and_collide(Vector2(0, -dx * drop / run))

## Y of the flight's top edge at local x (0 at the top, -run at the bottom).
func _top_at(x: float) -> float:
	return clampf(-x / run, 0.0, 1.0) * drop

func _refresh() -> void:
	if not is_node_ready():
		return
	queue_redraw()
	_railing.polygon = PackedVector2Array([
		Vector2(0, -RAILING), Vector2(-run, drop - RAILING),
		Vector2(-run, drop), Vector2(0, 0),
	])
	_below.polygon = PackedVector2Array([
		Vector2(0, width), Vector2(-run, drop + width),
		Vector2(0, drop + width),
	])

func _draw() -> void:
	if not show_grey_art:
		if Engine.is_editor_hint():
			draw_polyline(PackedVector2Array([Vector2(0, 0), Vector2(-run, drop),
				Vector2(-run, drop + width), Vector2(0, width), Vector2(0, 0)]), Color(1, 0.8, 0.2, 0.8), 1.0)
		return
	var shade := color.darkened(0.12)
	for i in steps:
		var x0 := -run * float(i) / steps
		var x1 := -run * float(i + 1) / steps
		var strip := PackedVector2Array([
			Vector2(x0, _top_at(x0)), Vector2(x1, _top_at(x1)),
			Vector2(x1, _top_at(x1) + width), Vector2(x0, _top_at(x0) + width),
		])
		draw_colored_polygon(strip, color if i % 2 == 0 else shade)
		draw_line(Vector2(x1, _top_at(x1)), Vector2(x1, _top_at(x1) + width), color.darkened(0.4), 1.0)
	# The railing: a rail over the top edge on balusters.
	var rail := Color(0.2, 0.2, 0.24)
	draw_line(Vector2(0, -BALUSTER_HEIGHT), Vector2(-run, drop - BALUSTER_HEIGHT), rail, 1.0)
	for i in steps + 1:
		var x := -run * float(i) / steps
		draw_line(Vector2(x, _top_at(x)), Vector2(x, _top_at(x) - BALUSTER_HEIGHT), rail, 1.0)
