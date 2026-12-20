class_name PressReader
extends RefCounted

# =========================
# Presses for the rhythm pieces
# =========================
## Turns input events into lane presses ("left", "up", "down", "right"). A
## stick sends an event for every small movement while it is tilted: here one
## tilt is one press, and it has to come back before it can be another.

const ACTIONS := {"ui_left": "left", "ui_up": "up", "ui_down": "down", "ui_right": "right"}
## A tilted stick counts as let go below this (under the action's deadzone,
## so it does not flicker around it).
const STICK_RELEASE := 0.35

## Action -> side (-1 / 1) its stick is tilted to.
var _tilted: Dictionary = {}

## The lane this event presses, "" if none. Give it every event, also when
## presses do not count, so it knows where the stick is.
func read(event: InputEvent) -> String:
	var stick := event as InputEventJoypadMotion
	var dir := ""
	for action in ACTIONS:
		if not event.is_action(action):
			continue
		var pressed := event.is_action_pressed(action)
		if stick:
			var side: float = _tilted.get(action, 0.0)
			if pressed:
				_tilted[action] = signf(stick.axis_value)
			elif stick.axis_value * side < STICK_RELEASE:
				_tilted.erase(action)
			pressed = pressed and side == 0.0
		if pressed:
			dir = ACTIONS[action]
	return dir
