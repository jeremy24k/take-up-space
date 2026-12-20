extends Node2D

# =========================
# Rhythm minigame test scene
# =========================
## Runs RhythmGame alone so the chart, the timing and the art can be tried
## without Clara's scene: a placeholder Alice (with her SingerLight), Clara
## and two neighbours under the night filter. Shows the result at the end.
## Space restarts the song once it has finished.

@onready var rhythm: RhythmGame = $RhythmGame
@onready var result_label: Label = $UI/Result
@onready var singer_light: SingerLight = $World/Alice/SingerLight

var _done: bool = false

func _ready() -> void:
	rhythm.finished.connect(_on_finished)
	rhythm.space_changed.connect(singer_light.set_level)
	for sprite in $World.get_children():
		if sprite is AnimatedSprite2D:
			sprite.play()
	result_label.text = ""
	rhythm.start()

func _on_finished(accuracy: float, confidence_gain: int) -> void:
	_done = true
	var shown := "auto" if accuracy < 0.0 else "%d%%" % roundi(accuracy * 100.0)
	result_label.text = "Precisión: %s   Confianza: +%d   Desfase medio: %+d ms   (Espacio: repetir)" % [
		shown, confidence_gain, roundi(rhythm.get_mean_offset_ms())]

func _unhandled_input(event: InputEvent) -> void:
	if _done and event.is_action_pressed("ui_accept"):
		_done = false
		result_label.text = ""
		rhythm.start()
