extends CanvasLayer
class_name CityBackdrop

# =========================
# City backdrop
# =========================
## A painted city behind a street, one Parallax2D per plane (sky, stars, rows
## of buildings), each with its band as a Sprite2D child. It lives on its own
## canvas layer behind the world (layer -1, following the camera) so the
## street's night CanvasModulate does not tint colours that are already
## painted for the night.
##
## Every plane matches the drawing when the camera centre is at
## `aligned_center`; from there each plane moves at its own `scroll_scale`
## (1 = with the street, 0 = fixed on screen). Planes with no band yet are
## empty slots kept for art that is still coming.
##
## Swapping the city is swapping this scene: the street only reads
## `camera_top` to know how high its camera may go to show the horizon.

## The highest world y the street camera may show with this backdrop.
@export var camera_top: float = 0.0
## Camera centre (world) at which every plane sits where it was drawn.
@export var aligned_center: Vector2 = Vector2.ZERO

func _ready() -> void:
	_align()

# =========================
# Alignment
# =========================
## A Parallax2D is shifted by (camera centre - screen centre) * (1 - scale);
## this offset cancels that shift exactly at `aligned_center`.
func _align() -> void:
	var screen_center := get_viewport().get_visible_rect().size / 2.0
	for plane in get_children():
		if plane is Parallax2D:
			var scale_left: Vector2 = Vector2.ONE - plane.scroll_scale
			plane.scroll_offset = (screen_center - aligned_center) * scale_left
