extends Node2D

# =========================
# Rosa's street
# =========================
## The night street between the plaza and Rosa's café. Not connected to the
## game yet: run the scene on its own. It is built like street_zone_1: every
## building, railing and prop is painted with tiles (InferiorLayer,
## MiddleLayer, SuperiorLayer), with its sorting and collisions on the tiles;
## this script only wires the nodes: arrival, the lookout camera and the café
## door. The benches are only scenery, like every other bench in the game.
##
## The city behind is a CityBackdrop scene (`Backdrop`): swapping the city is
## swapping that instance; its `camera_top` says how high the camera may go.
##
## The café door: the first Space she hesitates, the second she goes in,
## which for now just reloads the scene to try the walk again.

# Provisional lines (not in the CSVs yet).
const ARRIVAL_LINE := "La cafetería de Rosa."
const DOOR_LINE := "Es aquí."

## Hesitating at the door: she steps back this much.
const DOOR_STEP_BACK := 6.0

## On the lookout the camera rises up to this much above Alice, to show the
## city: none at `LookoutZone/LiftStart`, all of it at `LookoutZone/LiftFull`
## (the back railing), in between as she walks.
@export var lookout_lift: float = 83.0
## How fast the camera follows that rise, in px per second.
@export var lookout_lift_speed: float = 140.0
## Off the lookout the camera sits this much below Alice, so more of the road
## shows. At the café door the sign must still be in view: 12 keeps it.
@export var street_drop: float = 12.0

@onready var player: Player = $MiddleLayer/Player
@onready var arrival: Marker2D = $SpawnPoints/StreetStart
@onready var cafe_door: InteractableArea = $InteractableDetectors/CafeDoor
@onready var lookout_zone: Area2D = $LookoutZone
@onready var lift_start: Marker2D = $LookoutZone/LiftStart
@onready var lift_full: Marker2D = $LookoutZone/LiftFull
@onready var backdrop: CityBackdrop = $Backdrop
@onready var limit_top_left: Marker2D = $CameraLimits/TopLeft
@onready var limit_bottom_right: Marker2D = $CameraLimits/BottomRight

var _door_tries: int = 0
var _entering: bool = false
var _on_lookout: bool = false

func _ready() -> void:
	_apply_camera_limits()
	cafe_door.interacted.connect(_on_cafe_door)
	lookout_zone.body_entered.connect(_on_lookout_body.bind(true))
	lookout_zone.body_exited.connect(_on_lookout_body.bind(false))
	_arrive()

func _apply_camera_limits() -> void:
	var camera := player.get_node("Camera2D") as Camera2D
	camera.limit_left = int(limit_top_left.global_position.x)
	# The backdrop decides how much sky and horizon there is to show.
	camera.limit_top = int(minf(limit_top_left.global_position.y, backdrop.camera_top))
	camera.limit_right = int(limit_bottom_right.global_position.x)
	camera.limit_bottom = int(limit_bottom_right.global_position.y)

func _arrive() -> void:
	await SpawnPoint.arrive(player, arrival)
	ThoughtBox.say([ARRIVAL_LINE])

# =========================
# Lookout camera
# =========================
func _on_lookout_body(body: Node2D, inside: bool) -> void:
	if body == player:
		_on_lookout = inside

## The closer she is to the back railing, the higher the camera, so the city
## and its horizon come into view without a jump. The limits still clamp it.
func _process(delta: float) -> void:
	var target := street_drop
	if _on_lookout:
		var t := inverse_lerp(lift_start.global_position.y, lift_full.global_position.y, player.global_position.y)
		target = lerpf(street_drop, -lookout_lift, clampf(t, 0.0, 1.0))
	var camera := player.get_node("Camera2D") as Camera2D
	camera.offset.y = move_toward(camera.offset.y, target, lookout_lift_speed * delta)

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
