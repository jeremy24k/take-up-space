@tool
extends Node2D

# =========================
# Grey-box piece (blockouts)
# =========================
## A coloured rectangle standing on its origin (the middle of its bottom
## edge), so it y-sorts like the building or prop it stands for. Move it and
## resize it in the editor; its collision follows. Only for prototypes: the
## real scene replaces it with art.

enum Solid {
	## Only drawn: Alice walks over or behind it.
	NONE,
	## Only a strip at its foot blocks her (benches, trunks, posts).
	BASE,
	## The whole rectangle blocks her (building fronts, walls, the street).
	FULL,
}

const FONT := preload("res://fonts/m3x6.ttf")
const FONT_SIZE := 16

@export var size: Vector2 = Vector2(64, 96):
	set(value):
		size = value
		_refresh()
@export var color: Color = Color(0.55, 0.55, 0.6):
	set(value):
		color = value
		_refresh()
@export var solid: Solid = Solid.FULL:
	set(value):
		solid = value
		_refresh()
## Depth of the blocking strip with Solid.BASE.
@export var base_depth: float = 6.0:
	set(value):
		base_depth = value
		_refresh()
## Name written on it, so the walk-through reads (e.g. "Café de Rosa").
@export var label_text: String = "":
	set(value):
		label_text = value
		_refresh()
## Vertical bars every this many px (fences, railings); 0 = none.
@export var bar_spacing: float = 0.0:
	set(value):
		bar_spacing = value
		_refresh()

func _ready() -> void:
	_refresh()

func _refresh() -> void:
	if not is_node_ready():
		return
	queue_redraw()
	var shape_node := get_node_or_null("Body/Shape") as CollisionShape2D
	if shape_node == null:
		return
	var rect := shape_node.shape as RectangleShape2D
	if rect == null:
		return
	match solid:
		Solid.NONE:
			shape_node.disabled = true
		Solid.BASE:
			shape_node.disabled = false
			rect.size = Vector2(size.x, minf(base_depth, size.y))
			shape_node.position = Vector2(0, -rect.size.y * 0.5)
		Solid.FULL:
			shape_node.disabled = false
			rect.size = size
			shape_node.position = Vector2(0, -size.y * 0.5)

func _draw() -> void:
	var box := Rect2(-size.x * 0.5, -size.y, size.x, size.y)
	draw_rect(box, color)
	var edge := color.darkened(0.35)
	if bar_spacing > 0.0:
		var x := box.position.x + bar_spacing
		while x < box.end.x - 0.5:
			draw_line(Vector2(x, box.position.y), Vector2(x, box.end.y), edge, 1.0)
			x += bar_spacing
	draw_rect(box, edge, false, 1.0)
	if label_text != "":
		var width := maxf(size.x, 120.0)
		draw_string(FONT, Vector2(-width * 0.5, box.position.y + 10), label_text,
			HORIZONTAL_ALIGNMENT_CENTER, width, FONT_SIZE, Color(1, 1, 1, 0.85))
