@tool
class_name StreetLamp
extends Node2D

# =========================
# Street lamp (night scenes)
# =========================
## One instance per painted street lamp, placed at the FOOT of its pole.
## It makes the light read as coming out of the lantern: a small warm glow
## on each lantern head (a tiny PointLight2D plus an additive halo), a soft
## cone from the head down to the ground, and the pool of light on the
## ground right under the lantern. A double lamp (kind DOUBLE) has two heads
## and two cones over one wider pool, so it never burns where pools overlap.
## pool_radius is where the pool's light reaches zero: give each lamp about
## half the distance to its nearest neighbour, so pools almost touch but
## never overlap. Head offsets match the painted lamps of street_addons.

enum Kind { RIGHT, LEFT, DOUBLE }

## Horizontal distance from the pole to each lantern.
const ARM_LENGTH := 17.5
## Height of the lantern's bottom above the pole's foot.
const LANTERN_HEIGHT := 68.0
## Visible radius of light_soft_wide.tres at scale 1 (its gradient ends at 0.75).
const TEXTURE_RADIUS := 48.0
const POOL_ASPECT := 0.75
const CONE_STRIPS := 12

# =========================
# Exports
# =========================
## Which painted lamp this is: arm to the right, to the left, or both.
@export var kind: Kind = Kind.RIGHT:
	set(value):
		kind = value
		_rebuild()
## Radius (px) where the pool of light on the ground reaches zero.
@export var pool_radius: float = 100.0:
	set(value):
		pool_radius = value
		_rebuild()
@export var color: Color = Color(1, 0.7, 0.4):
	set(value):
		color = value
		_rebuild()
@export var pool_energy: float = 0.75:
	set(value):
		pool_energy = value
		_rebuild()
## Opacity of the cone at the lantern (it fades to nothing at the ground).
@export_range(0.0, 1.0) var cone_alpha: float = 0.4:
	set(value):
		cone_alpha = value
		_rebuild()

# =========================
# Nodes
# =========================
@onready var pool: PointLight2D = $Pool
@onready var head_a: Node2D = $HeadA
@onready var head_b: Node2D = $HeadB
@onready var cone_a: Polygon2D = $ConeA
@onready var cone_b: Polygon2D = $ConeB

func _ready() -> void:
	_rebuild()

# =========================
# Layout
# =========================
func _rebuild() -> void:
	if not is_node_ready():
		return
	var arms: Array[float] = []
	match kind:
		Kind.RIGHT:
			arms = [ARM_LENGTH]
		Kind.LEFT:
			arms = [-ARM_LENGTH]
		Kind.DOUBLE:
			arms = [-ARM_LENGTH, ARM_LENGTH]
	var heads: Array[Node2D] = [head_a, head_b]
	var cones: Array[Polygon2D] = [cone_a, cone_b]
	for i in 2:
		var used := i < arms.size()
		heads[i].visible = used
		cones[i].visible = used
		if used:
			heads[i].position = Vector2(arms[i], -LANTERN_HEIGHT)
			_tint_head(heads[i])
			_shape_cone(cones[i], arms[i])
	# The pool sits on the ground under the lantern(s): centred below a single
	# head, or between both heads (and wider) on a double lamp.
	var center_x := 0.0 if kind == Kind.DOUBLE else arms[0]
	var radius_x := pool_radius + (ARM_LENGTH if kind == Kind.DOUBLE else 0.0)
	pool.position = Vector2(center_x, 0)
	pool.scale = Vector2(radius_x, pool_radius * POOL_ASPECT) / TEXTURE_RADIUS
	pool.color = color
	pool.energy = pool_energy

func _tint_head(head: Node2D) -> void:
	(head.get_node("Glow") as PointLight2D).color = color
	var halo := head.get_node("Halo") as Sprite2D
	halo.modulate = Color(color.r, color.g, color.b, halo.modulate.a)

## A trapezoid from the lantern down to the ground, as wide at the bottom as
## most of the pool, cut into vertical strips so the side fade of its texture
## doesn't bend into streaks. Its vertex colours fade it to nothing at the
## ground, so it has no hard edges.
func _shape_cone(cone: Polygon2D, arm: float) -> void:
	var top_half := 3.0
	var bottom_half := pool_radius * 0.55
	var w := float(cone.texture.get_width()) if cone.texture else 1.0
	var top := Color(color.r, color.g, color.b, cone_alpha)
	var bottom := Color(color.r, color.g, color.b, 0.0)
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	for i in CONE_STRIPS + 1:
		var t := float(i) / CONE_STRIPS
		points.append(Vector2(arm + lerpf(-top_half, top_half, t), -LANTERN_HEIGHT))
		points.append(Vector2(arm + lerpf(-bottom_half, bottom_half, t), 0))
		uvs.append(Vector2(t * w, 0))
		uvs.append(Vector2(t * w, 1))
		colors.append(top)
		colors.append(bottom)
	var strips: Array = []
	for i in CONE_STRIPS:
		strips.append(PackedInt32Array([i * 2, i * 2 + 2, i * 2 + 3, i * 2 + 1]))
	cone.polygon = points
	cone.uv = uvs
	cone.vertex_colors = colors
	cone.polygons = strips
