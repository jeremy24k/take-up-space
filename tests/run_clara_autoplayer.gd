extends RefCounted
# =========================
# Entry for the godot-runtime MCP (run_script)
# =========================
## With the game running (any scene), paste this file into run_script with a
## long timeout (about 600000 ms per run): it plays the runs below and
## returns the report. Change RUNS to choose (see clara_autoplayer.gd).

const RUNS := "es:sing:truth,en:voice:silence"

func execute(tree: SceneTree) -> Variant:
	var script := load("res://tests/clara_autoplayer.gd")
	var player: Node = script.new()
	player.name = "ClaraAutoplayer"
	player.runs = script.parse_runs(RUNS)
	tree.root.add_child(player)
	player.start()
	var report: Array = await player.finished
	var text := "\n".join(report)
	player.queue_free()
	return text
