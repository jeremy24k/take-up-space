extends Node
# =========================
# Command-line entry
# =========================
## Run as the main scene:
##   Godot --path . res://tests/clara_autoplay.tscn -- --runs=es:sing:truth,en:voice:silence [--shots] [--verbose]
## Moves a ClaraAutoplayer to the root (it outlives the scene changes),
## starts it, and quits at the end: exit code 0 if every run reached DEMO
## END, 1 if one got stuck. The report goes to stdout ("[autoplayer]").

const Autoplayer := preload("res://tests/clara_autoplayer.gd")

func _ready() -> void:
	var player: Node = Autoplayer.new()
	player.name = "ClaraAutoplayer"
	player.quit_when_done = true
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--runs="):
			player.runs = Autoplayer.parse_runs(arg.trim_prefix("--runs="))
		elif arg == "--shots":
			player.take_shots = true
		elif arg == "--verbose":
			player.verbose = true
	get_tree().root.add_child.call_deferred(player)
	player.ready.connect(player.start, CONNECT_ONE_SHOT)
