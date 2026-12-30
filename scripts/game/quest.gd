extends Node
## Per-floor objectives: hidden key items, locked doors and the escape door.

const LOCKPICK := preload("res://scripts/game/lockpick.gd")
const ITEM_TOTAL := 8
const DOOR_LAYER := 16        # blocks the player, Santa walks through
const SIGHT_LAYER := 8        # blocks Santa's sight ray
const SEARCH_RANGE := 18.0
const DOOR_RANGE := 26.0
const RETRY_DELAY := 5.0      # seconds after a pick breaks

#--- Data (tiles: x, y, w, h)

# item name and the room it hides in
const ITEMS := {
	"MansionGroundFloor": [
		["Frozen Gate Key", Rect2(3, 33, 16, 14)],
		["Sacred Candle", Rect2(49, 34, 12, 13)],
		["Blood-Red Crystal", Rect2(1, 1, 45, 30)],
	],
	"MansionFirstFloor": [
		["Old Escape Map", Rect2(28, 26, 24, 14)],
		["Clockwork Gear", Rect2(28, 44, 24, 14)],
		["Christmas Star", Rect2(82, 2, 26, 16)],
	],
	"MansionTopFloor": [
		["Golden Winding Key", Rect2(45, 19, 17, 16)],
		["Silver Bell", Rect2(22, 19, 22, 16)],
	],
}

# lock name and every doorway it seals
const LOCKS := {
	"MansionGroundFloor": {
		"Study": [Rect2(19, 39, 1, 4)],
		"Pantry": [Rect2(47, 39, 1, 4)],
	},
	"MansionFirstFloor": {
		"Library": [Rect2(38, 25, 4, 1), Rect2(52, 31, 1, 4), Rect2(38, 41, 4, 1)],
	},
	"MansionTopFloor": {
		"Trophy Room": [Rect2(46, 35, 3, 1), Rect2(44, 28, 1, 4), Rect2(52, 18, 4, 1)],
	},
}

const ESCAPE_DOOR := Vector2(32.5, 46.0)    # ground floor front door

const CONTAINERS := [
	"bookshelf", "dresser", "cabinet", "drawers", "desk", "monitor_desk", "barrel", "crate",
	"planks", "shelf", "shelf_box", "workbench", "workbench_iron", "side_table", "table",
	"table_long", "counter", "stove", "fridge", "sack", "bed_a", "bed_b", "bed_side",
	"canopy_bed", "armor", "chaise", "sofa", "sofa_red", "sofa_brown",
]

var floor_scene: Node2D
var hidden_items := {}      # container node -> item name
var doors := {}             # lock name -> door bodies
var lock_progress := {}     # lock name -> mistakes so far
var lockpick: Control
var open_lock := ""
var retry_left := 0.0
var _hud: CanvasLayer
var _counter: Label


func _game() -> Node:
	return get_node("/root/FloorLink")


func _ready() -> void:
	_hud = CanvasLayer.new()
	add_child(_hud)
	_counter = Label.new()
	_counter.position = Vector2(16, 12)
	_hud.add_child(_counter)
	var player := floor_scene.get("player") as CharacterBody2D
	player.collision_mask |= DOOR_LAYER
	_hide_items()
	_build_doors()


## Container name without the number Godot adds to duplicates.
func _base_name(node: Node) -> String:
	return String(node.name).rstrip("0123456789")


## Pick one random piece of furniture inside each item's room.
func _hide_items() -> void:
	for entry: Array in ITEMS.get(String(floor_scene.name), []):
		var room: Rect2 = entry[1]
		var choices := []
		for node: Node2D in floor_scene.get_node("World").get_children():
			if _base_name(node) in CONTAINERS and room.has_point(node.position / 16.0) \
					and not hidden_items.has(node):
				choices.append(node)
		if choices.is_empty():
			push_error("No hiding place for " + str(entry[0]))
			continue
		hidden_items[choices.pick_random()] = entry[0]


func _build_doors() -> void:
	var locks: Dictionary = LOCKS.get(String(floor_scene.name), {})
	for lock_name: String in locks:
		doors[lock_name] = []
		for tiles: Rect2 in locks[lock_name]:
			var body := StaticBody2D.new()
			body.collision_layer = DOOR_LAYER | SIGHT_LAYER
			body.collision_mask = 0
			body.position = tiles.get_center() * 16.0
			var collision := CollisionShape2D.new()
			var shape := RectangleShape2D.new()
			shape.size = tiles.size * 16.0
			collision.shape = shape
			body.add_child(collision)
			_draw_door(body, shape.size)
			floor_scene.get_node("World").add_child(body)
			doors[lock_name].append(body)


## Plank door with a brass lock.
func _draw_door(body: Node2D, size: Vector2) -> void:
	var parts := [
		[Rect2(-size / 2.0, size), Color(0.22, 0.1, 0.04)],
		[Rect2(-size / 2.0 + Vector2(2, 2), size - Vector2(4, 4)), Color(0.5, 0.27, 0.11)],
		[Rect2(Vector2(-3, -4), Vector2(6, 8)), Color(0.9, 0.72, 0.3)],
	]
	for part: Array in parts:
		var rect: Rect2 = part[0]
		var polygon := Polygon2D.new()
		polygon.color = part[1]
		polygon.polygon = PackedVector2Array([
			rect.position,
			rect.position + Vector2(rect.size.x, 0),
			rect.end,
			rect.position + Vector2(0, rect.size.y),
		])
		body.add_child(polygon)


## distance from point to rectangle = |point - clamp(point, rectangle)|
func _distance_to_rect(point: Vector2, rect: Rect2) -> float:
	return point.distance_to(point.clamp(rect.position, rect.end))


func _near_lock() -> String:
	var at: Vector2 = floor_scene.player.position
	for lock_name: String in doors:
		for body: StaticBody2D in doors[lock_name]:
			var size: Vector2 = body.get_child(0).shape.size
			if _distance_to_rect(at, Rect2(body.position - size / 2.0, size)) < DOOR_RANGE:
				return lock_name
	return ""


func _near_container() -> Node2D:
	var at: Vector2 = floor_scene.player.position
	var best: Node2D = null
	var best_distance := SEARCH_RANGE
	for node: Node2D in floor_scene.get_node("World").get_children():
		if not _base_name(node) in CONTAINERS:
			continue
		var footprint := Rect2(node.position - Vector2(12, 14), Vector2(24, 14))
		var distance := _distance_to_rect(at, footprint)
		# furniture with an item wins over its empty neighbours
		if hidden_items.has(node):
			distance -= 6.0
		if distance < best_distance:
			best = node
			best_distance = distance
	return best


## Handles E for doors, the exit and hidden items. Returns true when used.
func interact() -> bool:
	if lockpick != null:
		return true
	var lock_name := _near_lock()
	if lock_name != "":
		_start_lockpick(lock_name)
		return true
	if String(floor_scene.name) == "MansionGroundFloor" \
			and floor_scene.player.position.distance_to(ESCAPE_DOOR * 16.0) < 30.0:
		_try_escape()
		return true
	var container := _near_container()
	if container != null and hidden_items.has(container):
		var item: String = hidden_items[container]
		hidden_items.erase(container)
		_game().found[item] = true
		floor_scene.say("You found the %s!" % item)
		return true
	return false


func search_empty() -> void:
	if _near_container() != null:
		floor_scene.say("You search it. Nothing here.")


func _start_lockpick(lock_name: String) -> void:
	if retry_left > 0.0:
		floor_scene.say("Getting a new pick ready...")
		return
	open_lock = lock_name
	lockpick = LOCKPICK.new()
	lockpick.mistakes = lock_progress.get(lock_name, 0)
	lockpick.opened.connect(_on_lock_opened)
	lockpick.broke.connect(_on_pick_broke)
	_hud.add_child(lockpick)
	floor_scene.player.velocity = Vector2.ZERO
	floor_scene.player.process_mode = Node.PROCESS_MODE_DISABLED


## Mistakes stay on the lock, so leaving and returning does not reset them.
func _close_lockpick() -> void:
	lock_progress[open_lock] = lockpick.mistakes
	lockpick.queue_free()
	lockpick = null
	if not floor_scene.qte_active:
		floor_scene.player.process_mode = Node.PROCESS_MODE_INHERIT


func _on_lock_opened() -> void:
	_close_lockpick()
	for body: StaticBody2D in doors[open_lock]:
		body.queue_free()
	doors.erase(open_lock)
	floor_scene.say("%s unlocked." % open_lock)


## Broken pick: the noise brings every Santa on the floor to you.
func _on_pick_broke() -> void:
	_close_lockpick()
	lock_progress.erase(open_lock)
	retry_left = RETRY_DELAY
	for santa in floor_scene.santas:
		santa.last_seen = floor_scene.player.global_position
		santa.search_left = santa.SEARCH_TIME
		santa.state = santa.State.SEARCH
	floor_scene.say("The lockpick broke! He heard that.")


func _unhandled_input(event: InputEvent) -> void:
	if lockpick != null and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close_lockpick()


func _try_escape() -> void:
	var count: int = _game().found.size()
	if count < ITEM_TOTAL:
		floor_scene.say("The door has 8 sockets. You have %d/8 items." % count)
		return
	_game().show_victory()


func _process(delta: float) -> void:
	retry_left = maxf(retry_left - delta, 0.0)
	_counter.text = "Key items: %d / %d" % [_game().found.size(), ITEM_TOTAL]
	# Santa grabbed you mid-pick: drop the lock for the escape keys
	if lockpick != null and floor_scene.qte_active:
		_close_lockpick()
