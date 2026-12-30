extends Node2D

# =========================
# Rosa's café
# =========================
## Gray walkable version of the café (structure only: no dialogue, no Rosa
## scene yet). Everything is in the scene: tiles for floor, walls and
## furniture (furniture tiles carry their collisions and y-sort origins), the
## seats as Marker2D under Seats, Rosa's stand-in under MiddleLayer/NPCS and
## the exit under InteractableDetectors. This script only places Alice where
## the previous scene asked (SpawnPoints), by default at the entrance.

const DEFAULT_SPAWN := "FromStreet"

# =========================
# Nodes
# =========================
@onready var player: Player = $MiddleLayer/Player

func _ready() -> void:
	_place_at_spawn_point()

# =========================
# Arrival
# =========================
func _place_at_spawn_point() -> void:
	var point_name := GameManager.take_spawn_point()
	if point_name.is_empty():
		point_name = DEFAULT_SPAWN
	var point := get_node_or_null("SpawnPoints/" + point_name) as Marker2D
	if point:
		SpawnPoint.arrive(player, point, Vector2.UP)
