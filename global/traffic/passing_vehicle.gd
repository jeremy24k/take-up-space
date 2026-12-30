class_name PassingVehicle
extends Node2D

# =========================
# Passing vehicle
# =========================
## One car driving by, spawned and moved by PassingTraffic. Its origin is the
## bottom centre of the art (where the wheels touch the road), so it y-sorts
## like every character. The art is an AsepriteWizard SpriteFrames with one
## animation per direction, "west" and "east" (the pack draws each side apart,
## so they are not mirrors). The lights follow whichever end is the front:
## soft headlights on the road ahead and a discreet red glow behind. The road
## lights only touch canvas items on light mask 2 (the ground tiles), never
## the sidewalk props or Alice.
## Sound: an optional engine/tyre loop on the Engine AudioStreamPlayer2D (bus
## SFX), so it gets louder as it nears the listener (the screen centre) and
## pans across. The distance fade is computed here (Sonido's curve), not by
## Godot. PassingTraffic sets the loop, volume and distance per pass;
## with no loop the car is silent. On top of the distance, `edge_fade` (set by
## PassingTraffic near the lane ends) and the black of FadeTransition scale the
## volume, so the loop never starts or stops audibly, even at a scene change.
## The pitch drops a little as the car goes past the listener.

## Height of the lamps above the wheels' bottom edge, in pixels.
const LAMP_HEIGHT := 12.0
## How far ahead of the bumper the headlight pool sits.
const HEADLIGHT_REACH := 26.0
## How far behind the bumper the tail glow sits.
const TAIL_REACH := 6.0
## AudioStreamPlayer2D splits a centred mono sound linearly between the two
## channels, so each one plays 6 dB under the file (measured in 4.7). This
## brings a centred car back to `volume_db` per channel.
const CENTRE_PAN_DB := 6.02

# =========================
# Nodes
# =========================
@onready var sprite: AnimatedSprite2D = $Sprite
@onready var head_light: PointLight2D = $HeadLight
@onready var tail_light: PointLight2D = $TailLight
@onready var head_halo: Sprite2D = $HeadHalo
@onready var tail_halo: Sprite2D = $TailHalo
@onready var engine: AudioStreamPlayer2D = $Engine

## Width of the current art, so PassingTraffic can keep cars apart.
var length: float = 0.0
## 0..1, set by PassingTraffic: fades the loop in and out near the lane ends.
var edge_fade: float = 0.0

var _base_volume_db: float = 0.0
var _half_distance: float = 230.0
var _max_distance: float = 900.0
var _fade_width: float = 500.0
var _base_pitch: float = 1.0
var _pitch_drop: float = 0.0
var _direction: float = 1.0

func _ready() -> void:
	set_process(false)

# =========================
# Setup
# =========================
## Shows `frames` driving right (east) or left (west) and puts the lights at
## its front and back.
func setup(frames: SpriteFrames, facing_right: bool) -> void:
	var anim := &"east" if facing_right else &"west"
	if not frames.has_animation(anim):
		anim = frames.get_animation_names()[0]
	sprite.sprite_frames = frames
	sprite.play(anim)
	var size := frames.get_frame_texture(anim, 0).get_size()
	length = size.x
	sprite.centered = false
	sprite.offset = Vector2(-round(size.x / 2.0), -size.y)
	var front := 1.0 if facing_right else -1.0
	var bumper := size.x / 2.0
	head_halo.position = Vector2(front * (bumper - 1.0), -LAMP_HEIGHT)
	tail_halo.position = Vector2(-front * (bumper - 1.0), -LAMP_HEIGHT)
	head_light.position = Vector2(front * (bumper + HEADLIGHT_REACH), -2.0)
	tail_light.position = Vector2(-front * (bumper + TAIL_REACH), -2.0)
	_direction = front

## Starts the engine loop. `volume_db` is the loop's level with the car at
## the listener. The distance fade is 1 / (1 + (d / half_distance)²), which is
## −6 dB at half_distance, times a fade to silence over the last fade_width
## pixels before max_distance (d = distance to the screen centre). `panning`
## is how far to one side a car can sound (0..1). `pitch` is this pass's own
## pitch; `pitch_drop` is how much lower (as a fraction) it sounds once past
## the listener than while coming. A null stream leaves the car silent.
func setup_sound(stream: AudioStream, volume_db: float, half_distance: float,
		max_distance: float, fade_width: float, panning: float,
		pitch: float, pitch_drop: float) -> void:
	if stream == null:
		return
	_base_volume_db = volume_db
	_half_distance = maxf(half_distance, 1.0)
	_max_distance = max_distance
	_fade_width = maxf(fade_width, 1.0)
	_base_pitch = pitch
	_pitch_drop = pitch_drop
	engine.stream = stream
	# The fade is ours: Godot's own distance curve is switched off (attenuation
	# 0 keeps the level flat up to max_distance).
	engine.attenuation = 0.0
	engine.max_distance = max_distance + 100.0
	engine.panning_strength = panning
	_update_sound()
	# Start somewhere in the loop so two cars with the same loop differ.
	engine.play(randf() * maxf(stream.get_length() - 0.1, 0.0))
	set_process(true)

# =========================
# Sound
# =========================
func _process(_delta: float) -> void:
	_update_sound()

func _update_sound() -> void:
	var gain := edge_fade * (1.0 - FadeTransition.coverage())
	var camera := get_viewport().get_camera_2d()
	var listener := camera.get_screen_center_position() if camera else global_position
	var d := global_position.distance_to(listener)
	gain *= 1.0 / (1.0 + pow(d / _half_distance, 2.0))
	gain *= clampf((_max_distance - d) / _fade_width, 0.0, 1.0)
	engine.volume_db = _base_volume_db + CENTRE_PAN_DB + linear_to_db(maxf(gain, 0.0001))
	if camera == null or _pitch_drop <= 0.0:
		engine.pitch_scale = _base_pitch
		return
	# > 0 while coming towards the listener, < 0 once past it.
	var ahead := (listener.x - global_position.x) * _direction
	engine.pitch_scale = _base_pitch * (1.0 + _pitch_drop * 0.5 * tanh(ahead / 60.0))
