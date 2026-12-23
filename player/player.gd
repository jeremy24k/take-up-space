class_name Player
extends CharacterBody2D

# =========================
# Player state definition
# =========================
enum State {
	IDLE,
	WALKING
}

const SPEED: float = 100.0
## How far ahead of Alice the interaction detector (a 14x14 box in
## player.tscn) sits. Playtest 2026-12-22: with 8x8 at 16 px she had to stand
## at an exact spot; now it reaches from about 7 to 21 px ahead, 7 px to each
## side. Neighbours never both answer: the closest one wins.
const INTERACTION_DISTANCE: float = 14.0
## Max pixels Alice is slid sideways to get past the edge of an obstacle (a
## lamp post, the corner of a crosswalk) instead of stopping dead on it.
const CORNER_CORRECTION: int = 8
const CORNER_SLIDE_SPEED: float = 60.0
## One of these plays, a little higher or lower each time, whenever a foot
## lands in a walk animation (step_frames).
const FOOTSTEPS: Array[AudioStream] = [
	preload("res://audio/sfx/footstep_1.ogg"),
	preload("res://audio/sfx/footstep_2.ogg"),
	preload("res://audio/sfx/footstep_3.ogg"),
	preload("res://audio/sfx/footstep_4.ogg"),
]
const FOOTSTEP_PITCH_RANGE := Vector2(0.92, 1.08)
## No two steps closer than this (s): a quick turn could still land on a step
## frame right after the last step.
const FOOTSTEP_MIN_GAP: float = 0.25

@onready var player_animation: AnimatedSprite2D = $AnimatedSprite2D
@onready var interaction_detector: Area2D = $InteractionDetector
## Alice is drawn in layers (player/alice.aseprite, imported split by layer):
## the body is player_animation, and each piece she can wear is a child
## sprite that copies the body's animation, frame and flip every frame.
@onready var backpack_layer: AnimatedSprite2D = $AnimatedSprite2D/Backpack
@onready var shoes_layer: AnimatedSprite2D = $AnimatedSprite2D/Shoes
@onready var headphones_neck_layer: AnimatedSprite2D = $AnimatedSprite2D/HeadphonesNeck
@onready var headphones_head_layer: AnimatedSprite2D = $AnimatedSprite2D/HeadphonesHead
@onready var outfit_layers: Array[AnimatedSprite2D] = [backpack_layer, shoes_layer, headphones_neck_layer, headphones_head_layer]

# =========================
# Footsteps
# =========================
## Frames of walk_front/back/side where a foot touches the ground.
@export var step_frames: Array[int] = [0, 3]
@export_range(-40.0, 12.0, 0.5, "suffix:dB") var footstep_volume_db: float = -12.0
## Steps stay silent once the fade's black covers more than this (0-1).
const FOOTSTEP_MAX_FADE: float = 0.5

## When something tall hides her (a building, a tree, the glass tower), her
## silhouette shows on the hidden part (CharacterXray, global/character_xray.gd).
@export var xray_silhouette: bool = true

var _footstep_player: AudioStreamPlayer
var _last_footstep: int = -1
var _last_footstep_time: float = -INF
## Set while a turn swaps the walk: the swap passes through frame 0 for an
## instant, and that must not count as a step.
var _switching_walk: bool = false

var current_state: State = State.IDLE
var last_direction: Vector2 = Vector2.DOWN # Face down by default while idle.
var can_move: bool = true
## Her silhouette (CharacterXray), once made, and whether it should be on.
var _xray: CharacterXray
var _xray_wanted: bool = true
## The interactable Space would use now (see _update_target()).
var _target: Area2D
var is_control_locked: bool = false  # True while a scripted sequence owns the player.
## Walking speed multiplier, e.g. slower while Lía holds her sleeve.
var speed_scale: float = 1.0

# =========================
# Setup and dialogue hooks
# =========================
func _ready() -> void:
	Dialogic.timeline_started.connect(_on_dialogic_started)
	Dialogic.timeline_ended.connect(_on_dialogic_ended)
	GameManager.outfit_changed.connect(_refresh_outfit)
	# The body advances its own frames after this script's _process, so the
	# layers follow its signals, not the frame loop: otherwise they lag one
	# frame behind on every pose change and flicker.
	player_animation.frame_changed.connect(_sync_outfit)
	player_animation.animation_changed.connect(_sync_outfit)
	player_animation.frame_changed.connect(_on_frame_changed)
	_footstep_player = AudioStreamPlayer.new()
	_footstep_player.bus = &"SFX"
	_footstep_player.volume_db = footstep_volume_db
	# A new step never cuts the tail of the previous one.
	_footstep_player.max_polyphony = 2
	add_child(_footstep_player)
	if xray_silhouette:
		# Deferred: the scene has to be in the tree to find its characters.
		_make_xray.call_deferred()
	_refresh_outfit()

## Flip has no signal; it is set in _physics_process, before this runs.
func _process(_delta: float) -> void:
	_sync_outfit()
	_update_target()

# =========================
# Main frame logic
# 1) Read movement input
# 2) Update state
# 3) Update animation
# =========================
func _physics_process(delta: float) -> void:
	var direction: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	
	# Block movement while dialogue is active.
	if !can_move:
		velocity = Vector2.ZERO
		return
	
	# Keep the last non-zero direction for facing and interaction.
	if direction != Vector2.ZERO:
		last_direction = direction.normalized()
		update_interaction_detector_position()

	# Apply movement.
	_apply_corner_correction(direction, delta)
	velocity = direction * SPEED * speed_scale
	move_and_slide()

	# Update locomotion state.
	match current_state:
		State.IDLE:
			if direction != Vector2.ZERO:
				change_state(State.WALKING)
		
		State.WALKING:
			if direction == Vector2.ZERO:
				change_state(State.IDLE)

	# Refresh animation from current state + facing.
	process_animation_state()
	
# =========================
# Corner correction
# =========================
## Walking straight into an obstacle's edge: if there is room a few pixels to
## one side, slide that way so Alice slips past (crosswalk corners, thin posts)
## instead of having to line up pixel-perfect.
func _apply_corner_correction(direction: Vector2, delta: float) -> void:
	var is_straight := is_zero_approx(direction.x) != is_zero_approx(direction.y)
	if not is_straight:
		return
	var motion := direction * SPEED * delta
	if not test_move(global_transform, motion):
		return
	var side := Vector2(absf(direction.y), absf(direction.x)).sign()
	for offset in range(1, CORNER_CORRECTION + 1):
		for side_sign in [-1.0, 1.0]:
			var shift: Vector2 = side * offset * side_sign
			if test_move(global_transform, shift):
				continue
			if test_move(global_transform.translated(shift), motion):
				continue
			move_and_collide(side * side_sign * minf(offset, CORNER_SLIDE_SPEED * delta))
			return

# =========================
# Dialogue movement lock
# =========================
func _on_dialogic_started() -> void:
	# Thoughts (the cloud at the top, ThoughtBox) never stop her.
	if ThoughtBox.is_showing():
		return
	can_move = false
	# A cutscene lock already owns the pose (e.g. sitting asleep); don't
	# snap her to a generic idle just because a dialogue started.
	if not is_control_locked:
		set_static_idle()

func _on_dialogic_ended() -> void:
	# A cutscene lock outlives any dialogue played inside it.
	if not is_control_locked:
		can_move = true

func set_static_idle() -> void:
	current_state = State.IDLE
	var direction_suffix: String = get_direction_suffix(last_direction)
	player_animation.animation = "idle_" + direction_suffix
	player_animation.stop()

## Changes the facing direction and immediately applies the matching idle
## pose, so it survives the next _physics_process() instead of being
## overwritten by it a frame later.
func face_direction(direction: Vector2) -> void:
	last_direction = direction
	set_static_idle()

# =========================
# Cutscene control lock
# =========================
## Blocks movement and interaction while a scripted sequence is running.
func lock_control() -> void:
	is_control_locked = true
	can_move = false
	set_static_idle()

## Gives control back to the player once the sequence is over.
func unlock_control() -> void:
	is_control_locked = false
	can_move = true

# =========================
# Footstep sound
# =========================
## A step on each landing frame of a walk, never the same sample twice in a
## row. Only while she really walks: cutscene animations are not "walk_".
func _on_frame_changed() -> void:
	if _switching_walk:
		return
	if not player_animation.animation.begins_with("walk_") or not player_animation.is_playing():
		return
	# Never under a fade or an interlude: she may still be "walking" behind
	# the black (an exit's step), and the steps looped over the end texts.
	if FadeTransition.is_covering(FOOTSTEP_MAX_FADE):
		return
	if not player_animation.frame in step_frames:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_footstep_time < FOOTSTEP_MIN_GAP:
		return
	_last_footstep_time = now
	var index := randi() % FOOTSTEPS.size()
	if index == _last_footstep:
		index = (index + 1) % FOOTSTEPS.size()
	_last_footstep = index
	_footstep_player.stream = FOOTSTEPS[index]
	_footstep_player.pitch_scale = randf_range(FOOTSTEP_PITCH_RANGE.x, FOOTSTEP_PITCH_RANGE.y)
	_footstep_player.play()

# =========================
# Outfit layers
# =========================
## Shows the pieces Alice has picked up. The headphones are either around her
## neck or on her head (GameManager.headphones_on_head), never both.
func _refresh_outfit() -> void:
	backpack_layer.visible = GameManager.is_item_collected("alice_backpack")
	shoes_layer.visible = GameManager.is_item_collected("alice_shoes")
	var has_headphones := GameManager.is_item_collected("alice_headphones")
	headphones_neck_layer.visible = has_headphones and not GameManager.headphones_on_head
	headphones_head_layer.visible = has_headphones and GameManager.headphones_on_head
	_sync_outfit()

## Every layer shows the same animation, frame and flip as the body, so code
## only ever drives player_animation (play_animation, face_direction...).
func _sync_outfit() -> void:
	for layer in outfit_layers:
		if not layer.visible:
			continue
		if layer.animation != player_animation.animation:
			layer.animation = player_animation.animation
		layer.frame = player_animation.frame
		layer.flip_h = player_animation.flip_h

# =========================
# X-ray silhouette
# =========================
func _make_xray() -> void:
	_xray = CharacterXray.new()
	add_child(_xray)
	_xray.setup(self, player_animation, outfit_layers)
	_xray.active = _xray_wanted

## Switches the silhouette off while a scripted move puts Alice behind the
## art on purpose: walking down a stairwell, into a train, out through a
## doorway. Otherwise it showed her floating over the dark opening, or left
## behind on the platform while the train drove off (playtest 2026-12-22).
func set_xray_active(on: bool) -> void:
	_xray_wanted = on
	if _xray:
		_xray.active = on

# =========================
# Cutscene camera
# =========================
## Glides Alice's camera until `target` (a world point) is at the centre of
## the screen, e.g. to show the glass tower or the train coming in. The
## camera limits still apply. Await it; pair it with reset_camera().
func pan_camera_to(target: Vector2, duration: float) -> void:
	var camera := get_node_or_null("Camera2D") as Camera2D
	if camera == null:
		return
	var offset := camera.offset + target - camera.get_screen_center_position()
	var tween := create_tween()
	tween.tween_property(camera, "offset", offset, duration) \
		.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	await tween.finished

## Brings the camera back onto Alice after pan_camera_to(). Await it.
func reset_camera(duration: float) -> void:
	var camera := get_node_or_null("Camera2D") as Camera2D
	if camera == null:
		return
	var tween := create_tween()
	tween.tween_property(camera, "offset", Vector2.ZERO, duration) \
		.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	await tween.finished

# =========================
# Walking off and on screen
# =========================
## How far past the screen edge she ends up (whole sprite out of view).
const OFF_SCREEN_MARGIN := {"up": 4.0, "down": 34.0, "side": 14.0}

## Exits that read as leaving the place (ExitArea.walk_off_screen): with
## control locked and no physics (she walks through the map edge), Alice
## walks in `direction` until she is out of view, while the camera stays
## where it was. Await it. She stays locked.
func walk_off_screen(direction: Vector2) -> void:
	lock_control()
	# She leaves through the edge of the art (a stairwell, a doorway).
	set_xray_active(false)
	var camera := get_node_or_null("Camera2D") as Camera2D
	var target := global_position + direction * 200.0
	if camera:
		target = _past_screen_edge(_visible_rect(camera), global_position, direction)
		_freeze_camera(camera)
	await _walk_straight_to(target, direction)
	# Out of view she stops: no walk cycle (and no steps) left running under
	# the fade or the scene's own ending.
	face_direction(direction)

## Arrivals that read as coming into the place (SpawnPoint.walk_in): the
## camera is already at `target`, Alice starts out of view and walks in
## `direction` until she reaches it; then the camera follows her again and
## control comes back. Await it.
func walk_in_from_off_screen(target: Vector2, direction: Vector2) -> void:
	lock_control()
	global_position = target
	var camera := get_node_or_null("Camera2D") as Camera2D
	if camera:
		camera.reset_smoothing()
		# The camera works out its (clamped) centre on the next frame.
		await get_tree().process_frame
		var view := _visible_rect(camera)
		_freeze_camera(camera)
		global_position = _past_screen_edge(view, target, -direction)
	# Arriving from another scene the screen is still black: walk in once it
	# clears, or the whole entrance happens unseen.
	while FadeTransition.is_covering():
		await get_tree().process_frame
	set_xray_active(false)
	await _walk_straight_to(target, direction)
	set_xray_active(true)
	if camera:
		_release_camera(camera)
	face_direction(direction)
	unlock_control()

## Walks Alice in a straight line to `target` (no physics, as in cutscenes),
## with the walk cycle of `direction`. Await it. Lock her first.
func walk_straight_to(target: Vector2, direction: Vector2) -> void:
	await _walk_straight_to(target, direction)

func _walk_straight_to(target: Vector2, direction: Vector2) -> void:
	var suffix := get_direction_suffix(direction)
	play_animation("walk_" + suffix, "idle_" + suffix)
	var tween := create_tween()
	tween.tween_property(self, "global_position", target, global_position.distance_to(target) / (SPEED * speed_scale))
	await tween.finished

func _visible_rect(camera: Camera2D) -> Rect2:
	var size := get_viewport_rect().size / camera.zoom
	return Rect2(camera.get_screen_center_position() - size / 2.0, size)

## The point just out of view from `from`, going in `direction` (one axis).
func _past_screen_edge(view: Rect2, from: Vector2, direction: Vector2) -> Vector2:
	if absf(direction.x) > absf(direction.y):
		var x := view.end.x + OFF_SCREEN_MARGIN.side if direction.x > 0.0 else view.position.x - OFF_SCREEN_MARGIN.side
		return Vector2(x, from.y)
	var y := view.end.y + OFF_SCREEN_MARGIN.down if direction.y > 0.0 else view.position.y - OFF_SCREEN_MARGIN.up
	return Vector2(from.x, y)

## The camera stops following her and stays where it is on screen.
func _freeze_camera(camera: Camera2D) -> void:
	var frozen_at := camera.global_position
	camera.top_level = true
	camera.global_position = frozen_at

func _release_camera(camera: Camera2D) -> void:
	camera.top_level = false
	camera.position = Vector2.ZERO
	camera.reset_smoothing()

# =========================
# State helpers
# =========================
func change_state(new_state: State) -> void:
	current_state = new_state
	
# =========================
# Interaction detector positioning
# =========================
func update_interaction_detector_position() -> void:
	var suffix: String = get_direction_suffix(last_direction)
	
	match suffix:
		"side":
			var sign_x: float = -1.0 if player_animation.flip_h else 1.0
			interaction_detector.position = Vector2(sign_x * INTERACTION_DISTANCE, 0)
		"back":
			interaction_detector.position = Vector2(0, -INTERACTION_DISTANCE)
		"front":
			interaction_detector.position = Vector2(0, INTERACTION_DISTANCE)

# =========================
# Animation control
# =========================
func process_animation_state() -> void:
	player_animation.play(player_animation.animation)

	match current_state:
		State.IDLE:
			var direccion_suffix: String = get_direction_suffix(last_direction)
			player_animation.animation = "idle_" + direccion_suffix

		State.WALKING:
			var direccion_suffix: String = get_direction_suffix(last_direction)
			_switch_walk_animation("walk_" + direccion_suffix)

## Turning while walking keeps the stride where it was: the new walk starts
## at the same frame and progress instead of frame 0, which is a step frame
## (a step sounded at once and cut the one playing). All walks share frame
## count and cycle length (0.8 s), so the frames line up.
func _switch_walk_animation(walk_name: String) -> void:
	var previous := player_animation.animation
	if previous == walk_name:
		return
	if not previous.begins_with("walk_") or not player_animation.sprite_frames.has_animation(walk_name):
		player_animation.animation = walk_name
		return
	var frame := player_animation.frame
	var progress := player_animation.frame_progress
	_switching_walk = true
	player_animation.animation = walk_name
	if frame < player_animation.sprite_frames.get_frame_count(walk_name):
		player_animation.set_frame_and_progress(frame, progress)
	_switching_walk = false


## Plays an animation only if it exists, so sequences keep working while
## the sprites for them are still missing.
func play_animation(animation_name: String, fallback_name: String = "") -> void:
	if player_animation.sprite_frames.has_animation(animation_name):
		player_animation.play(animation_name)
	elif fallback_name != "" and player_animation.sprite_frames.has_animation(fallback_name):
		player_animation.play(fallback_name)

## Same guard as play_animation(), but plays the animation in reverse.
func play_animation_backwards(animation_name: String, fallback_name: String = "") -> void:
	if player_animation.sprite_frames.has_animation(animation_name):
		player_animation.play_backwards(animation_name)
	elif fallback_name != "" and player_animation.sprite_frames.has_animation(fallback_name):
		player_animation.play_backwards(fallback_name)

## Waits for `count` full cycles of the animation that just started, so a
## cutscene moves on at the end of a loop instead of cutting it halfway,
## whatever the animation's speed. Call it right after play_animation(); await
## it. The cycle length comes from the frame durations: animation_looped could
## fire early, right after switching animations.
func wait_animation_loops(count: int) -> void:
	var frames := player_animation.sprite_frames
	var animation := player_animation.animation
	var fps := frames.get_animation_speed(animation) * absf(player_animation.speed_scale)
	if fps <= 0.0:
		return
	var cycle := 0.0
	for i in frames.get_frame_count(animation):
		cycle += frames.get_frame_duration(animation, i) / fps
	await get_tree().create_timer(cycle * count).timeout

# =========================
# Direction and facing helper
# =========================
func get_direction_suffix(direction: Vector2) -> String:
	# Side movement has priority and controls horizontal flip.
	if abs(direction.x) > abs(direction.y):
		player_animation.flip_h = direction.x < 0
		return "side"
	else:
		return "back" if direction.y < 0 else "front"
	

# =========================
# Interaction input flow
# =========================
func _unhandled_input(event: InputEvent) -> void:
	if not can_move:
		return

	# A conversation owns Space; a thought does not, so she can still use what
	# is in front of her while one is on screen.
	if Dialogic.current_timeline != null and not ThoughtBox.is_showing():
		return

	if event.is_action_pressed("ui_accept"):
		_try_to_interact()

func _try_to_interact() -> void:
	var target := _closest_area()
	if target:
		target.interact()

## When the detector touches more than one area (e.g. a shop window next to
## its door), the one closest to the detector wins.
func _closest_area() -> Area2D:
	var closest: Area2D = null
	var closest_distance := INF
	for area in interaction_detector.get_overlapping_areas():
		if not area.has_method("interact") or not area.monitoring:
			continue
		var distance := interaction_detector.global_position.distance_to(_area_center(area))
		if distance < closest_distance:
			closest = area
			closest_distance = distance
	return closest

## The area Space would use right now, told so it shows its prompt: only one
## prompt at a time, always the one Space acts on, and none while Alice is
## not in control (a conversation, a cutscene such as the train arriving).
## Before, every area the detector touched showed its own prompt on enter.
func _update_target() -> void:
	var target: Area2D = null
	var conversation := Dialogic.current_timeline != null and not ThoughtBox.is_showing()
	if can_move and not conversation:
		target = _closest_area()
	if target == _target:
		return
	if is_instance_valid(_target) and _target.has_method("set_targeted"):
		_target.set_targeted(false)
	_target = target
	if _target and _target.has_method("set_targeted"):
		_target.set_targeted(true)

## Center of the area's first CollisionShape2D (areas often offset their shape).
func _area_center(area: Area2D) -> Vector2:
	for child in area.get_children():
		if child is CollisionShape2D:
			return child.global_position
	return area.global_position
			
			
