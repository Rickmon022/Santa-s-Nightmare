extends "res://scripts/mansion/mansion_first_floor.gd"
## Top floor: three Santas patrol; the stair hall is the only safe place.

const TOP_SANTA_SPAWNS := [
	Vector2(10, 32) * 16,
	Vector2(53, 27) * 16,
	Vector2(30, 14) * 16
]
const STAIR_HALL := Rect2(19 * 16, 46 * 16, 24 * 16, 11 * 16)


func _ready() -> void:
	super()
	_spread_patrols()


func _santa_spawns() -> Array:
	return TOP_SANTA_SPAWNS


func is_player_safe() -> bool:
	return STAIR_HALL.has_point(player.position)


## Start each Santa on a different part of the route so they do not bunch up.
func _spread_patrols() -> void:
	var point_count := $Patrol.get_child_count()
	for index in santas.size():
		santas[index].patrol_index = index * point_count / santas.size()


func caught() -> void:
	super()
	_spread_patrols()
