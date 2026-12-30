class_name PassingTraffic
extends Node2D

# =========================
# Passing traffic
# =========================
## Now and then a vehicle drives along one of the lanes. Each lane is a Path2D
## child drawn in the editor and driven from its first point to its last, so
## the lane's direction is how it was drawn. Put both ends of every lane off
## screen (beyond the camera limits, with room for the longest car and its
## headlights) so cars never pop in or out in view.
## Passes come one at a time, every min_gap..max_gap seconds, each with its
## own speed, never the same vehicle twice in a row, and a car never catches
## up with the one ahead in its lane. Vehicles are y-sorted children of this
## node, so give it y_sort_enabled and put it where the characters sort.
## No collisions: lanes are for roads Alice can't step onto.
## Each car can carry an engine/tyre loop (see the Sound group): it is heard
## from the screen centre, fades in and out near the lane ends, gets its own
## pitch per pass and drops a little in pitch once past. Pausing the tree
## pauses cars and loops; freeing the scene frees them.

## Emitted when a vehicle starts driving along a lane.
signal vehicle_started(vehicle: PassingVehicle, lane: Path2D)

# =========================
# Exports
# =========================
## The vehicles that can pass (AsepriteWizard SpriteFrames with "west" and
## "east" animations).
@export var vehicles: Array[SpriteFrames] = []
@export var vehicle_scene: PackedScene = preload("res://global/traffic/passing_vehicle.tscn")
## Seconds between one pass and the next, picked at random in this range.
@export var min_gap: float = 8.0
@export var max_gap: float = 20.0
## Seconds before the first pass, picked at random in 0..first_gap_max.
@export var first_gap_max: float = 6.0
## Average speed in pixels per second.
@export var speed: float = 150.0
## How much each pass's speed may differ from `speed` (0.2 = ±20 %).
@export_range(0.0, 0.5) var speed_variation: float = 0.2
## Room kept between two cars in a lane, bumper to bumper.
@export var lane_gap: float = 40.0

@export_group("Sound")
## Engine/tyre loop per vehicle, same order as `vehicles` (sounds[i] goes with
## vehicles[i]). An empty slot, or a list shorter than `vehicles`, uses
## `default_sound`; with neither, that vehicle passes in silence. The loops
## need Loop on in their import settings.
@export var sounds: Array[AudioStream] = []
@export var default_sound: AudioStream
## Volume of each vehicle's loop right at the listener (the screen centre),
## before the distance fade, same order as `vehicles`. A missing slot uses
## `default_sound_volume_db`.
@export var sound_volumes_db: Array[float] = []
@export_range(-40.0, 6.0) var default_sound_volume_db: float = -12.0
## Added to every car's volume: one knob to make all traffic louder or softer.
@export_range(-20.0, 12.0) var sound_volume_db: float = 0.0
## Distance fade (Sonido's curve, d = pixels from the screen centre):
## 1 / (1 + (d / sound_half_distance)²), so −6 dB at sound_half_distance and
## −12 at about 1.7 times it, then down to silence over the last
## sound_fade_width pixels before sound_max_distance. The lane ends fade the
## loop anyway (`sound_fade_distance`).
@export var sound_half_distance: float = 230.0
@export var sound_max_distance: float = 900.0
@export var sound_fade_width: float = 500.0
## How far to one side a car can sound (0 = always centred, 1 = fully).
@export_range(0.0, 1.0) var sound_panning: float = 0.6
## How much each pass's pitch may differ (0.06 = ±6 %), so they don't sound
## the same.
@export_range(0.0, 0.3) var pitch_variation: float = 0.05
## How much lower the loop sounds once the car is past the listener than
## while it comes (0 = no drop).
@export_range(0.0, 0.3) var pass_pitch_drop: float = 0.06
## Pixels at each end of a lane over which the loop fades in and out.
@export var sound_fade_distance: float = 100.0
@export_group("")

@export var running: bool = true:
	set(value):
		running = value
		if is_node_ready():
			_schedule(randf_range(min_gap, max_gap))

# =========================
# State
# =========================
## Per lane: the last car sent and its speed.
var _last_in_lane: Dictionary = {}
var _last_vehicle: int = -1
var _timer: SceneTreeTimer

func _ready() -> void:
	y_sort_enabled = true
	_schedule(randf_range(0.0, first_gap_max))

# =========================
# Scheduling
# =========================
func _schedule(delay: float) -> void:
	if not running:
		return
	var timer := get_tree().create_timer(delay, false)
	_timer = timer
	await timer.timeout
	# A newer schedule (running toggled) replaces this one.
	if timer != _timer or not running or not is_inside_tree():
		return
	if _try_pass():
		_schedule(randf_range(min_gap, max_gap))
	else:
		_schedule(1.5)

## Picks a lane and a vehicle and sends it. Returns false when no lane can
## take a car right now without it catching up with the one ahead.
func _try_pass() -> bool:
	var lanes := _lanes()
	if lanes.is_empty() or vehicles.is_empty():
		return false
	lanes.shuffle()
	var index := _pick_vehicle()
	var wanted := speed * randf_range(1.0 - speed_variation, 1.0 + speed_variation)
	for lane in lanes:
		var allowed := _max_speed(lane, wanted)
		# Too slow to fit behind the car ahead: try the other lane.
		if allowed < speed * (1.0 - speed_variation) * 0.85:
			continue
		_drive(lane, index, minf(wanted, allowed))
		return true
	return false

func _lanes() -> Array[Path2D]:
	var lanes: Array[Path2D] = []
	for child in get_children():
		if child is Path2D and (child as Path2D).curve and (child as Path2D).curve.point_count >= 2:
			lanes.append(child)
	return lanes

func _pick_vehicle() -> int:
	if vehicles.size() == 1:
		return 0
	var index := randi() % vehicles.size()
	while index == _last_vehicle:
		index = randi() % vehicles.size()
	return index

func _sound_for(index: int) -> AudioStream:
	if index < sounds.size() and sounds[index] != null:
		return sounds[index]
	return default_sound

## Highest speed a new car may take in `lane` without reaching the car ahead
## before that one leaves the lane (both move at constant speed, so checking
## the start and the moment the one ahead leaves is enough).
func _max_speed(lane: Path2D, wanted: float) -> float:
	if not _last_in_lane.has(lane):
		return wanted
	var last: Dictionary = _last_in_lane[lane]
	if not is_instance_valid(last.car):
		return wanted
	var car := last.car as PassingVehicle
	var length := lane.curve.get_baked_length()
	var room := car.length + lane_gap
	var travelled := lane.curve.get_closest_offset(lane.to_local(car.global_position))
	if travelled < room:
		return 0.0
	var time_left: float = (length - travelled) / float(last.speed)
	if time_left <= 0.0:
		return wanted
	return minf(wanted, (length - room) / time_left)

# =========================
# Driving
# =========================
func _drive(lane: Path2D, index: int, pass_speed: float) -> void:
	_last_vehicle = index
	var points := lane.curve.get_baked_points()
	var from := lane.to_global(points[0])
	var to := lane.to_global(points[points.size() - 1])
	var car := vehicle_scene.instantiate() as PassingVehicle
	add_child(car)
	car.global_position = from
	car.setup(vehicles[index], to.x > from.x)
	var lane_length := lane.curve.get_baked_length()
	var volume_db := (sound_volumes_db[index] if index < sound_volumes_db.size()
		else default_sound_volume_db) + sound_volume_db
	car.setup_sound(_sound_for(index), volume_db, sound_half_distance, sound_max_distance,
		sound_fade_width, sound_panning,
		1.0 + randf_range(-pitch_variation, pitch_variation), pass_pitch_drop)
	var duration := lane_length / pass_speed
	_last_in_lane[lane] = {"car": car, "speed": pass_speed}
	vehicle_started.emit(car, lane)
	var tween := car.create_tween()
	tween.tween_method(func(t: float) -> void:
		var along := t * lane_length
		car.global_position = lane.to_global(lane.curve.sample_baked(along))
		car.edge_fade = smoothstep(0.0, sound_fade_distance, minf(along, lane_length - along)),
		0.0, 1.0, duration)
	tween.tween_callback(car.queue_free)
