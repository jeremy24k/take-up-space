@tool
class_name SeatSpot
extends Node2D

# =========================
# A seat Alice may choose
# =========================
## One per bench she can try to sit on, placed at the centre of the bench's
## art (so the "[Espacio] Sentarse" prompt, centred on the Area's origin,
## sits centred over the bench). Holds where she sits (SitPoint), which way
## the seat faces, and the area in front of it (Area, an InteractableArea). The scene that owns it decides what happens: it turns
## the seats on (offer()) and listens to `chosen`.
##
## `sittable` off: the seat still answers Space (the scene says why not,
## e.g. "Aquí me ven"), but she never sits there.

signal chosen(seat: SeatSpot)

## The bench art (5×3 cells of 8 px).
const BENCH_WIDTH := 40.0
const BENCH_HEIGHT := 24.0

## Only front-facing seats have seated poses (Alice and Clara): the scene
## offers no others.
@export var facing: Vector2 = Vector2.DOWN
@export var sittable: bool = true:
	set(value):
		sittable = value
		queue_redraw()
## How far the area reaches down from the seat, onto the paving in front.
@export var reach: float = 34.0:
	set(value):
		reach = value
		_fit_area()

@onready var _area: InteractableArea = $Area

func _ready() -> void:
	_fit_area()
	if Engine.is_editor_hint():
		return
	offer(false)
	_area.interacted.connect(func() -> void: chosen.emit(self))

## Where Alice sits (global).
func sit_point() -> Vector2:
	return ($SitPoint as Marker2D).global_position

## The area answers Space only while offered.
func offer(on: bool) -> void:
	_area.visible = on
	_area.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	_area.set_deferred("monitoring", on)
	_area.set_deferred("monitorable", on)
	($Area/CollisionShape2D as CollisionShape2D).set_deferred("disabled", not on)

## The area's shape follows `reach`. The shape is local to the scene, so
## each seat has its own.
func _fit_area() -> void:
	var shape_node := get_node_or_null("Area/CollisionShape2D") as CollisionShape2D
	if shape_node == null or not shape_node.shape is RectangleShape2D:
		return
	var rect := shape_node.shape as RectangleShape2D
	rect.size = Vector2(BENCH_WIDTH + 4.0, reach + BENCH_HEIGHT * 0.5)
	# From the middle of the bench down onto the paving.
	shape_node.position = Vector2(0.0, rect.size.y * 0.5)

## In the editor: a red mark on seats she may not sit on.
func _draw() -> void:
	if Engine.is_editor_hint() and not sittable:
		var half := Vector2(BENCH_WIDTH, BENCH_HEIGHT) * 0.5 - Vector2(4, 4)
		draw_line(-half, half, Color.RED, 2.0)
		draw_line(Vector2(half.x, -half.y), Vector2(-half.x, half.y), Color.RED, 2.0)
