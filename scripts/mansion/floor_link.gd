extends Node
## Autoload: swaps floors when either one emits stairs_used. Keeps both alive.

const FLOORS := {
	"MansionGroundFloor": "res://scenes/mansion/mansion_first_floor.tscn",
	"MansionFirstFloor": "res://scenes/mansion/mansion_ground_floor.tscn",
}
var _cache := {}


func _ready() -> void:
	get_tree().node_added.connect(_watch)
	for node in get_tree().root.find_children("Mansion*Floor", "Node2D", true, false):
		_watch(node)


func _watch(node: Node) -> void:
	if node.has_signal("stairs_used") and FLOORS.has(String(node.name)):
		var swap := _swap.bind(node)
		if not node.is_connected("stairs_used", swap):
			node.connect("stairs_used", swap, CONNECT_DEFERRED)


func _swap(from: Node) -> void:
	var parent := from.get_parent()
	var path: String = FLOORS[String(from.name)]
	_cache[from.scene_file_path] = from
	parent.remove_child(from)
	var to: Node = _cache[path] if _cache.has(path) else load(path).instantiate()
	parent.add_child(to)
	if parent == get_tree().root:
		get_tree().current_scene = to
