extends Node2D

# =========================
# Camera shake configuration
# =========================
@export var shake_intensity: float = 0.5
@export var shake_speed: float = 15.0

# =========================
# Falling asleep configuration
# =========================
@export_group("Falling Asleep")
## Animation played while Alice starts to nod off (falls back to the sitting one).
@export var sleepy_animation: String = "sit_sleepy"
## Animation played once Alice is asleep (falls back to the sitting one).
@export var asleep_animation: String = "sit_asleep"
## Time between sitting down and the first sleepy frame.
@export var sleepy_delay: float = 2.0
## Full cycles of the sleepy (nodding) animation before her head drops. Whole
## cycles, not seconds: a fixed time cut the nod off halfway.
@export var sleepy_loops: int = 2
## How long the screen, the lights and the sound take to fade out.
@export var darkening_duration: float = 3.5
## Color the scene fades to while Alice falls asleep.
@export var sleep_color: Color = Color(0.02, 0.03, 0.06, 1.0)
## Volume the train ambience fades down to before stopping.
@export var ambience_silence_db: float = -40.0

# =========================
# Headphones song configuration
# =========================
@export_group("Headphones Song")
## What Alice thinks while her song plays, one cloud per line. It is the song
## Clara plays later in the plaza: the player should know it by then.
@export var song_thoughts: Array[String] = ["Otra vez esta.", "...Siempre esta."]
## How long the song plays alone before the first thought.
@export var song_lead_time: float = 1.5
## Pause between one thought and the next.
@export var song_thought_gap: float = 0.6
## Base reading time of each thought (plus a little per character).
@export var song_thought_hold: float = 1.5
## Volume the song fades down to, with the picture, before stopping.
@export var song_silence_db: float = -60.0

# =========================
# Awakening configuration
# =========================
@export_group("Awakening")
## Animation played backwards, once, when Alice opens her eyes, signaled by
## the worker's dialogue (a [signal arg="alice_wakes_up"] event mid-timeline).
@export var awakening_animation: String = "sit_down"
## Pose she holds afterwards: awake, still sitting.
@export var awake_animation: String = "sit_down"
## Cold tone of the stopped, powered down train car.
@export var awakening_color: Color = Color(0.28, 0.33, 0.46, 1.0)
## How long the car takes to come back into view as she opens her eyes.
@export var awakening_fade_duration: float = 2.0
## Energy the exit light reaches once it is guiding Alice to the platform.
@export var exit_light_energy: float = 0.9
## Timeline the worker plays once he reaches Alice.
@export var worker_timeline: String = "unknown_station_worker"
## How fast the worker walks over to Alice's seat.
@export var worker_walk_speed: float = 40.0

# Emitted once the screen is fully dark and Alice is asleep.
signal player_fell_asleep
# Emitted once Alice is awake and back in control.
signal player_woke_up

## Alice lives in the y-sorted NPCS container, so she sorts against the
## worker and the passengers instead of always drawing over them.
@onready var camera: Camera2D = $Train/NPCS/Player/Camera2D
@onready var player: Player = $Train/NPCS/Player
@onready var thought_trigger: ThoughtTrigger = $ThoughtTriggers/InitialThoughtTrigger
@onready var seat_thought_trigger: ThoughtTrigger = $ThoughtTriggers/SeatThoughtTrigger
@onready var interactive_container: Node2D = $InteractiveContainer
@onready var lights_container: LightsContainer = $LightsContainer
@onready var dark_filter: CanvasModulate = $LightsContainer/DarkFilter
@onready var exit_light: PointLight2D = $LightsContainer/ExitLight
@onready var train_ambience: AudioStreamPlayer = $TrainAmbience
## Its stream, bus and volume are set on the node. Without a stream the whole
## song moment is skipped.
@onready var headphones_song: AudioStreamPlayer = $HeadphonesSong
@onready var npcs: Node2D = $Train/NPCS
@onready var worker_npc: WalkingNPC = $Train/NPCS/WorkerNPC
@onready var worker_collision: CollisionShape2D = $Train/NPCS/WorkerNPC/CollisionShape2D
@onready var exit_door: SceneTransitionArea = $ExitDoorArea

var noise_y: float = 0.0
var is_falling_asleep: bool = false

# =========================
# Setup
# =========================
func _ready() -> void:
	_setup_boarding_mode()

func _setup_boarding_mode() -> void:
	# The worker and the open door only exist once the train has stopped.
	_set_worker_active(false)
	_set_area_active(exit_door, false)

	# Place the player at the door used to enter the train.
	var door_spawn := get_node_or_null("SpawnContainers/DoorSpawn_%d" % GameManager.target_door_id) as Marker2D
	if door_spawn:
		player.global_position = door_spawn.global_position
		thought_trigger.show_thought(player)

	# Start the train loop only if an ambience track has been assigned.
	if train_ambience.stream:
		train_ambience.play()

	# Any seat in the car can start the falling asleep sequence.
	for seat in interactive_container.get_children():
		if seat.has_signal("player_sat_down"):
			seat.player_sat_down.connect(_on_player_sat_down)

# =========================
# Camera movement
# =========================
func _process(delta: float) -> void:
	# Apply a small movement while the train is moving.
	noise_y += delta * shake_speed
	var offset_x: float = sin(noise_y * 0.8) * shake_intensity
	var offset_y: float = cos(noise_y) * shake_intensity
	camera.offset = Vector2(offset_x, offset_y)

# =========================
# Falling asleep sequence
# =========================
func _on_player_sat_down(seated_player: Player) -> void:
	# Prevent the sequence from starting more than once.
	if is_falling_asleep:
		return
	is_falling_asleep = true
	_fall_asleep(seated_player)

func _fall_asleep(seated_player: Player) -> void:
	# 1. What she thinks once she is settled in the seat. Then the headphones
	# go from her neck to her head: she shuts the world out and dozes off.
	await seat_thought_trigger.show_thought(seated_player)
	GameManager.set_headphones_on_head(true)
	await _listen_to_song()

	# 2. Alice starts to nod off.
	await get_tree().create_timer(sleepy_delay).timeout
	seated_player.play_animation(sleepy_animation)

	# 3. Her head drops, at the end of a nod.
	await seated_player.wait_animation_loops(sleepy_loops)
	seated_player.play_animation(asleep_animation)

	# 4. Image, shake and sound fade out together.
	var tween := create_tween().set_parallel(true)
	tween.tween_property(dark_filter, "color", sleep_color, darkening_duration)
	tween.tween_property(self, "shake_intensity", 0.0, darkening_duration)
	if train_ambience.stream:
		tween.tween_property(train_ambience, "volume_db", ambience_silence_db, darkening_duration)
	if headphones_song.playing:
		tween.tween_property(headphones_song, "volume_db", song_silence_db, darkening_duration)
	lights_container.fade_out_lights(darkening_duration)

	await tween.finished

	# The sudden silence is what sells the cut.
	if train_ambience.playing:
		train_ambience.stop()
	headphones_song.stop()

	player_fell_asleep.emit()

	# 5. The car changes around her while the screen is dark.
	_setup_awakening_mode()
	await _wake_up(seated_player)

# =========================
# Headphones song
# =========================
## Her song comes in through the headphones and she recognises it. No fade-in:
## the tune starts almost at once. It keeps playing when this returns, and
## fades out with the picture. The thoughts set how long she stays awake: the
## fade must not start before the chorus's best known line ends (6.1 s).
func _listen_to_song() -> void:
	if headphones_song.stream == null:
		return
	headphones_song.play()

	await get_tree().create_timer(song_lead_time).timeout
	for i in song_thoughts.size():
		if i > 0:
			await get_tree().create_timer(song_thought_gap).timeout
		await ThoughtBox.say([song_thoughts[i]] as Array[String], false, song_thought_hold)

# =========================
# Awakening sequence
# =========================
## Rebuilds the car around Alice: same scene, same seat, stopped train.
func _setup_awakening_mode() -> void:
	# The train is stopped: no shake, no lights.
	shake_intensity = 0.0
	lights_container.turn_off_lights()

	# The car is empty now, and the seats must not start a second nap.
	_empty_the_car()
	interactive_container.hide()
	for seat in interactive_container.get_children():
		if seat is Area2D:
			_set_area_active(seat, false)

	# The worker steps in and the door opens once the train has stopped.
	_set_worker_active(true)
	_set_area_active(exit_door, true)

func _wake_up(sleeping_player: Player) -> void:
	# She is already locked from sitting down, and re-locking here would reset
	# her pose to a generic idle, erasing the sit_asleep animation she is in.

	# 1. The car comes back into view while she is still out, and the open
	# door lights up so she has somewhere to head towards once she can move.
	var tween := create_tween().set_parallel(true)
	tween.tween_property(dark_filter, "color", awakening_color, awakening_fade_duration)
	tween.tween_property(exit_light, "energy", exit_light_energy, awakening_fade_duration)

	# 2. The worker walks over while she is still out. She stays on
	# asleep_animation the whole time, since nothing here touches it.
	var approach_point: Vector2 = worker_npc.resolve_approach_point(sleeping_player.global_position)
	await worker_npc.walk_to(approach_point, worker_walk_speed)
	worker_npc.face_direction(worker_npc.global_position.direction_to(sleeping_player.global_position))

	# 3. Dialogic drives the whole conversation, including the exact moment
	# her eyes open - a [signal arg="alice_wakes_up"] event mid-timeline.
	Dialogic.start(worker_timeline)
	await _wait_for_signal("alice_wakes_up")
	# Not awaited: the conversation goes on while she comes to.
	_come_to(sleeping_player)

	await Dialogic.timeline_ended

	# 4. She faces the open door before Alice gets control back.
	sleeping_player.face_direction(Vector2.DOWN)
	sleeping_player.unlock_control()
	player_woke_up.emit()

## The nod played backwards, a single time (it is a looping animation), then
## she stays sitting, awake.
func _come_to(waking_player: Player) -> void:
	waking_player.play_animation_backwards(awakening_animation)
	await waking_player.wait_animation_loops(1)
	# Unless the scene already moved her on (e.g. she stood up).
	if waking_player.player_animation.animation == awakening_animation:
		waking_player.play_animation(awake_animation)

## Waits for a specific Dialogic [signal] event, ignoring any other signal
## that might fire in the meantime (Dialogic.signal_event is global).
func _wait_for_signal(expected_argument: String) -> void:
	var argument: Variant = await Dialogic.signal_event
	while argument != expected_argument:
		argument = await Dialogic.signal_event

# =========================
# Passenger helpers
# =========================
## The worker and Alice share the NPCS container with the passengers, so the
## car is emptied one by one: hiding the container would take them with it.
func _empty_the_car() -> void:
	for passenger in npcs.get_children():
		if passenger == worker_npc or passenger == player:
			continue

		passenger.hide()
		passenger.process_mode = Node.PROCESS_MODE_DISABLED

		# Their bodies would keep blocking Alice in an otherwise empty car.
		var passenger_collision := passenger.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if passenger_collision:
			passenger_collision.set_deferred("disabled", true)

# =========================
# Area helper
# =========================
## Hiding an area, or turning its monitoring off, does not stop Alice from
## using it: her InteractionDetector still finds it while it is monitorable.
## That let her press Space at the hidden exit while boarding and skip the
## whole nap (and sit down again after waking up). All three go together.
func _set_area_active(area: Area2D, is_active: bool) -> void:
	area.visible = is_active
	area.set_deferred("monitoring", is_active)
	area.set_deferred("monitorable", is_active)

# =========================
# Worker visibility helper
# =========================
## Hiding the NPC is not enough: his body would still block Alice, so the
## collision goes with him.
func _set_worker_active(is_active: bool) -> void:
	worker_npc.visible = is_active
	worker_npc.process_mode = Node.PROCESS_MODE_INHERIT if is_active else Node.PROCESS_MODE_DISABLED
	worker_collision.set_deferred("disabled", not is_active)
