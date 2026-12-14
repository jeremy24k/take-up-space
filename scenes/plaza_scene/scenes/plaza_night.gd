extends Node2D

# =========================
# Plaza at night (Clara's scene)
# =========================
## The plaza after Alice misses the last train: night, almost empty, and
## Clara singing with her guitar. For now only the structure: the user
## designs the map, and the script (narrative/twee/escena_clara_v2.twee) is
## still waiting for approval, so every step below is a stub.
##
## Planned flow (Twine passages):
##   1. Llegada a la banca: Alice comes up from the metro (SpawnPoints/
##      FromMetro, walk_in), hears Clara finish a song across the plaza
##      (CutscenePoints/ClaraSingSpot) and sits on the most secluded bench
##      (CutscenePoints/AliceBench) with her headphones on, humming.
##   2. Clara se acerca: Clara packs her guitar and sits at the other end of
##      the same bench (CutscenePoints/ClaraBenchSeat).
##   3. La cancion / 4. El verso: they sing; the few neighbours still around
##      come closer (HeadphonesGuy, RunnerWithToby + Toby,
##      IceCreamManPacking, Stroller1/2).
##   5. Abrir los ojos / 6. La foto / 7. La pregunta: the quiet talk.
##   8. Despedida: Clara gives her Rosa's address and her number.
##   9. Hacia la cafeteria: Alice walks to Rosa's cafe (CutscenePoints/
##      ToRosaCafe); next scene.
## Every place comes from a Marker2D of the scene, never from fixed
## coordinates: the map is going to be redesigned.

# =========================
# Map edges
# =========================
## Every second time Alice walks into a map edge (any of them) she thinks
## this instead of that edge's own line, so the edges don't repeat the same
## thought. Only valid before she sits with Clara: after that the edges will
## need other lines (she knows where Rosa's cafe is).
const EDGE_SECOND_LINE := "Afuera solo hay frío. Allá, por lo menos, alguien canta."

var _edge_touches: int = 0

# =========================
# Nodes
# =========================
@onready var player: Player = $MiddleLayer/Player
@onready var map_boundaries: Node2D = $MapBoundaries

# =========================
# Setup
# =========================
func _ready() -> void:
	_place_at_spawn_point()
	_setup_map_edges()

## Alice arrives at the Marker2D under SpawnPoints that the previous scene
## asked for (GameManager.take_spawn_point()); by default FromMetro, where
## she walks up out of the metro entrance (SpawnPoint.walk_in).
func _place_at_spawn_point() -> void:
	var point_name := GameManager.take_spawn_point()
	if point_name.is_empty():
		point_name = "FromMetro"
	var point := get_node_or_null("SpawnPoints/" + point_name) as Marker2D
	if point:
		SpawnPoint.arrive(player, point, Vector2.UP)

# =========================
# Map edges
# =========================
## Each BoundaryArea keeps its own line (set in the scene); on every second
## touch it says EDGE_SECOND_LINE instead. "interacted" fires before the
## edge reads thought_lines, so swapping them here is in time.
func _setup_map_edges() -> void:
	for edge in map_boundaries.get_children():
		if edge is BoundaryArea:
			var own_lines: Array[String] = edge.thought_lines.duplicate()
			edge.interacted.connect(_on_edge_touched.bind(edge, own_lines))

func _on_edge_touched(edge: BoundaryArea, own_lines: Array[String]) -> void:
	_edge_touches += 1
	if _edge_touches % 2 == 0:
		edge.thought_lines.assign([EDGE_SECOND_LINE])
	else:
		edge.thought_lines.assign(own_lines)

# =========================
# 1. Llegada a la banca (stub)
# =========================
func _arrive_at_bench() -> void:
	pass

# =========================
# 2. Clara se acerca (stub)
# =========================
func _clara_comes_over() -> void:
	pass

# =========================
# 3. La cancion (stub)
# =========================
func _the_song() -> void:
	pass

# =========================
# 4. El verso (stub)
# =========================
func _the_verse() -> void:
	pass

# =========================
# 5. Abrir los ojos (stub)
# =========================
func _open_her_eyes() -> void:
	pass

# =========================
# 6. La foto (stub)
# =========================
func _the_photo() -> void:
	pass

# =========================
# 7. La pregunta (stub)
# =========================
func _the_question() -> void:
	pass

# =========================
# 8. Despedida (stub)
# =========================
func _goodbye() -> void:
	pass

# =========================
# 9. Hacia la cafeteria (stub)
# =========================
func _to_rosa_cafe() -> void:
	pass
