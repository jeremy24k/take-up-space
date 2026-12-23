class_name InteractableArea
extends Area2D

# =========================
# Interaction configuration
# =========================
@export var timeline_name: String = ""        # Timeline to execute if exists
@export var prompt_text: String = ""           # Optional label text, set per instance
@export var one_time_interaction: bool = false  # If true, trigger only on the first interaction
@onready var label: Label = $Label              # Unified label name

var _interaction_enabled: bool = true
## Set by the Player: this is the area Space would use now (the closest one
## its detector touches, with Alice in control). Only then the prompt shows.
var _targeted: bool = false
## A Dialogic timeline (conversation or thought) is on: no prompt over it.
var _dialogue_on: bool = false

# Emitted every time the player interacts with this area.
signal interacted

# =========================
# Setup
# =========================
func _ready() -> void:
	if label:
		label.hide()

	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)
	# No prompt stays on screen over a dialogue, not even another area's.
	Dialogic.timeline_started.connect(_on_dialogue_started)
	Dialogic.timeline_ended.connect(_on_dialogue_ended)

# =========================
# Prompt visibility
# =========================
## Entering and leaving no longer show the prompt: the Player picks one
## target and calls set_targeted() (two neighbours both showed theirs).
## Kept as hooks for subclasses.
func _on_area_entered(_area: Area2D) -> void:
	pass

func _on_area_exited(_area: Area2D) -> void:
	pass

## Called by the Player when this becomes, or stops being, the area Space
## would use.
func set_targeted(on: bool) -> void:
	_targeted = on
	_refresh_prompt()

func _refresh_prompt() -> void:
	if not label:
		return
	var show_it := _targeted and _interaction_enabled and monitoring and not _dialogue_on
	if show_it:
		update_label_text()  # Calls child version if it exists
	label.visible = show_it

func _on_dialogue_started() -> void:
	_dialogue_on = true
	if label:
		label.hide()

## Brings the prompt back if this is still the area Alice would use.
func _on_dialogue_ended() -> void:
	_dialogue_on = false
	_refresh_prompt()

# =========================
# Virtual methods (to override in child classes)
# =========================
func update_label_text() -> void:
	# Instances can set their prompt without needing a dedicated script.
	if label and prompt_text != "":
		label.text = prompt_text

func _collect_item() -> void:
	pass

# =========================
# Interaction action
# =========================
func interact() -> void:
	if not _interaction_enabled:
		return

	interacted.emit()

	if label:
		label.hide()

	if one_time_interaction:
		_interaction_enabled = false
		set_deferred("monitoring", false)

	# If there's a Dialogic timeline, start it.
	if timeline_name != "":
		Dialogic.start(timeline_name)
	else:
		# If no dialogue is associated, collect immediately.
		_collect_item()