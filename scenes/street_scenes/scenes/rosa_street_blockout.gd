extends Node2D

# =========================
# Rosa's street: grey-box prototype
# =========================
## A playable blockout of the street between the night plaza and Rosa's
## café, to feel its length before any art. Not connected to the game: run
## the scene on its own. Every piece is a node to move in the editor
## (BlockoutBox, BlockoutStairs, the SeatSpot, the lights); this script only
## wires them: arrival, the bench, the café door.
##
## The café door: the first Space she hesitates, the second she goes in,
## which here just reloads the scene to try the walk again.

# Provisional lines (not in the CSVs yet).
const ARRIVAL_LINE := "El Refugio. De parte de Clara."
const BENCH_LINE := "No salí tan mal."
const DOOR_LINE := "Es aquí."

## How long her sit-down / stand-up step takes.
const SEAT_STEP_TIME := 0.3
## How far in front of the seat's centre she stands up to.
const SEAT_FRONT := 16.0
## Hesitating at the door: she steps back this much.
const DOOR_STEP_BACK := 6.0

@onready var player: Player = $World/Player
@onready var arrival: Marker2D = $SpawnPoints/StreetStart
@onready var seat: SeatSpot = $World/BenchSeat
@onready var cafe_door: InteractableArea = $World/Cafe/DoorArea
@onready var limit_top_left: Marker2D = $CameraLimits/TopLeft
@onready var limit_bottom_right: Marker2D = $CameraLimits/BottomRight

var _seated: bool = false
var _seat_busy: bool = false
var _door_tries: int = 0
var _entering: bool = false

func _ready() -> void:
	_apply_camera_limits()
	seat.offer(true)
	seat.chosen.connect(_on_seat_chosen)
	cafe_door.interacted.connect(_on_cafe_door)
	_arrive()

func _apply_camera_limits() -> void:
	var camera := player.get_node("Camera2D") as Camera2D
	camera.limit_left = int(limit_top_left.global_position.x)
	camera.limit_top = int(limit_top_left.global_position.y)
	camera.limit_right = int(limit_bottom_right.global_position.x)
	camera.limit_bottom = int(limit_bottom_right.global_position.y)

func _arrive() -> void:
	await SpawnPoint.arrive(player, arrival)
	ThoughtBox.say([ARRIVAL_LINE])

# =========================
# Bench
# =========================
func _on_seat_chosen(_seat: SeatSpot) -> void:
	if _seat_busy or _seated:
		return
	_seat_busy = true
	seat.offer(false)
	player.lock_control()
	player.z_index = 1
	var step := create_tween()
	step.tween_property(player, "global_position", seat.sit_point(), SEAT_STEP_TIME)
	await step.finished
	# Facing right first: the seated poses are drawn turned that way.
	player.face_direction(Vector2.RIGHT)
	player.play_animation("sit_down", "idle_front")
	_seated = true
	_seat_busy = false
	ThoughtBox.say([BENCH_LINE])

## Seated, any direction or Space gets her up.
func _unhandled_input(event: InputEvent) -> void:
	if not _seated or _seat_busy:
		return
	for action in [&"ui_accept", &"ui_left", &"ui_right", &"ui_up", &"ui_down"]:
		if event.is_action_pressed(action):
			get_viewport().set_input_as_handled()
			_stand_up()
			return

func _stand_up() -> void:
	_seat_busy = true
	player.face_direction(Vector2.DOWN)
	var step := create_tween()
	step.tween_property(player, "global_position",
		Vector2(seat.sit_point().x, seat.global_position.y + SEAT_FRONT), SEAT_STEP_TIME)
	await step.finished
	player.z_index = 0
	player.unlock_control()
	_seated = false
	_seat_busy = false
	seat.offer(true)

# =========================
# Café door
# =========================
func _on_cafe_door() -> void:
	if _entering:
		return
	_door_tries += 1
	if _door_tries == 1:
		_hesitate()
		return
	_entering = true
	player.lock_control()
	if ThoughtBox.is_showing():
		await ThoughtBox.end_timeline_safely(true)
	FadeTransition.transition_to_scene(scene_file_path)

## She stops at the door, steps back a little and thinks.
func _hesitate() -> void:
	player.lock_control()
	player.face_direction(Vector2.UP)
	var step := create_tween()
	step.tween_property(player, "global_position", player.global_position + Vector2(0, DOOR_STEP_BACK), 0.35)
	await step.finished
	player.unlock_control()
	ThoughtBox.say([DOOR_LINE])
