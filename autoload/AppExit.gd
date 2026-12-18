extends Node

# =========================
# Forced exit (macOS and Windows crash workaround)
# =========================
## Godot 4.7 crashes while closing after a scene with a TileMapDual has been
## loaded: on macOS (signal 11 inside NSApplication terminate) and, after the
## plaza, on Windows (exit code 0xC0000005). The crash is in the addon/engine
## teardown, not in the game, so on those systems every way out of the game
## skips that teardown and ends the process directly. Other platforms quit
## normally.
## Nothing runs after that, so anything saved to user:// must be written when
## it changes, never on exit (Localization saves the language as it is picked).
## This is not a @tool script: it never runs inside the editor.
## See DOCS.md, "Cosas pendientes".
const FORCED_EXIT_SYSTEMS: PackedStringArray = ["macOS", "Windows"]

# =========================
# Setup
# =========================
func _ready() -> void:
	# Cmd+Q, Alt+F4 and the window's close button arrive as a close request;
	# handle it here instead of letting Godot run its normal (crashing)
	# shutdown.
	get_tree().auto_accept_quit = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()

# =========================
# Public API
# =========================
## Closes the game. Use this instead of get_tree().quit().
func quit_game() -> void:
	if OS.get_name() in FORCED_EXIT_SYSTEMS and OS.kill(OS.get_process_id()) == OK:
		return
	get_tree().quit()
