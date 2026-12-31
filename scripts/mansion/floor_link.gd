extends Node
## Autoload: swaps floors when either one emits stairs_used. Keeps both alive.

const FLOORS := {
	"MansionGroundFloor": "res://scenes/mansion/mansion_first_floor.tscn",
	"MansionFirstFloor": "res://scenes/mansion/mansion_ground_floor.tscn",
	"MansionTopFloor": "res://scenes/mansion/mansion_first_floor.tscn",
}
var _cache := {}
var found := {}      # key items collected, shared by all floors


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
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
	var path: String = from.get_meta("stairs_to", FLOORS[String(from.name)])
	_cache[from.scene_file_path] = from
	parent.remove_child(from)
	var to: Node = _cache[path] if _cache.has(path) else load(path).instantiate()
	parent.add_child(to)
	if parent == get_tree().root:
		get_tree().current_scene = to


## All 8 items placed: freeze the game on the win screen.
func show_victory() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.name = "Victory"
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.85)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(shade)
	var label := Label.new()
	label.text = "YOU ESCAPED SANTA'S NIGHTMARE\n\nPress R to play again"
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	layer.add_child(label)
	add_child(layer)
	get_tree().paused = true


func _unhandled_input(event: InputEvent) -> void:
	if has_node("Victory") and event is InputEventKey and event.pressed \
			and event.physical_keycode == KEY_R:
		_restart()


## Drop every cached floor and reload the main scene.
func _restart() -> void:
	get_node("Victory").free()
	for floor_node: Node in _cache.values():
		if not floor_node.is_inside_tree():
			floor_node.queue_free()
	_cache.clear()
	found.clear()
	get_tree().paused = false
	get_tree().reload_current_scene()

func clear_cache() -> void:
	for floor in _cache.values():
		if is_instance_valid(floor):
			if not floor.is_inside_tree():
				floor.queue_free()

	_cache.clear()
