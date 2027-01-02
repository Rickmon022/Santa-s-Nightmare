extends Node2D
signal stairs_used

const PLAYER_SCENE := "res://scenes/player.tscn"
var player: CharacterBody2D
var _prompt := ""
var _time := 0.0
var _message_left := 0.0

const SANTA_SCENE := preload("res://scenes/santa.tscn")

const SANTA_SPAWNS := [
	Vector2(27, 15) * 16,
	Vector2(50, 27) * 16
]

var santas: Array[CharacterBody2D] = []
var hidden_in: Marker2D = null

const QTE_SCENE := preload("res://scenes/qte.tscn")

var qte_active := false
var grabbing_santa: CharacterBody2D
var qte: CanvasLayer
const QUEST := preload("res://scripts/game/quest.gd")
var quest: Node

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.02, 0.015, 0.02))
	var spawn: Vector2 = $Spawn.position
	if ResourceLoader.exists(PLAYER_SCENE):
		player = load(PLAYER_SCENE).instantiate()
		if player.get_script() == null and ResourceLoader.exists("res://scripts/player.gd"):
			player.set_script(load("res://scripts/player.gd"))
	else:
		player = _fallback_player()
	player.position = spawn
	$World.add_child(player)
	if player.find_children("*", "Camera2D", true, false).is_empty():
		var cam := Camera2D.new()
		cam.zoom = Vector2(3, 3)
		cam.position_smoothing_enabled = true
		cam.position_smoothing_speed = 6.0
		player.add_child(cam)
		cam.make_current()
	for a: Area2D in $Interactions.get_children():
		a.body_entered.connect(_on_enter.bind(a))
		a.body_exited.connect(_on_exit)
	for i in range(SANTA_SPAWNS.size()):
		var santa = SANTA_SCENE.instantiate()
		santa.name = "Santa" + str(i + 1)
		santa.floor_scene = self
		santa.position = SANTA_SPAWNS[i]

		$World.add_child(santa)
		santas.append(santa)
	qte = QTE_SCENE.instantiate()
	add_child(qte)
	qte.completed.connect(_on_qte_completed)
	quest = QUEST.new()
	quest.floor_scene = self
	add_child(quest)

func say(text: String) -> void:
	$UI/Prompt.text = text
	_message_left = 3.0
	
func start_qte(santa: CharacterBody2D) -> void:
	if qte_active or HealthManager.health <= 0 or ItemManager.is_invisible():
		return
	if qte_active or HealthManager.health <= 0:
		return

	qte_active = true
	grabbing_santa = santa

	player.velocity = Vector2.ZERO
	player.process_mode = Node.PROCESS_MODE_DISABLED

	qte.start()
	MusicManager.play_qte()


func _on_qte_completed(success: bool) -> void:
	qte_active = false

	if success:
		HealthManager.take_damage(1)
	else:
		HealthManager.take_damage(2)

	# Stop if the player has died.
	if HealthManager.health <= 0:
		grabbing_santa = null
		return

	player.process_mode = Node.PROCESS_MODE_INHERIT

	if success:
		if is_instance_valid(grabbing_santa):
			grabbing_santa.stun(5.0)
	else:
		caught()
	MusicManager.play_ambience()
	grabbing_santa = null
	
func is_player_safe() -> bool:
	return false
	
func caught() -> void:
	player.position = $Spawn.position
	player.velocity = Vector2.ZERO

	for santa in santas:
		santa.reset()
	
	MusicManager.play_ambience()

	$UI/Prompt.text = "He found you."
	_message_left = 3.0

func _fallback_player() -> CharacterBody2D:
	var p := CharacterBody2D.new()
	p.set_script(load("res://scripts/mansion/fallback_player.gd"))
	var s := Sprite2D.new()
	s.name = "Sprite2D"
	s.texture = load("res://assets/mansion_gf/walk.png")
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.hframes = 5
	s.vframes = 4
	s.offset = Vector2(0, -12)
	p.add_child(s)
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(12, 8)
	c.shape = r
	c.position = Vector2(0, -2)
	p.add_child(c)
	return p

func _on_enter(body: Node2D, area: Area2D) -> void:
	if body == player:
		_prompt = area.get_meta("text")
		$UI/Prompt.text = "[E]"
		$UI/Prompt.set_meta("area", area.name)

func _on_exit(body: Node2D) -> void:
	if body == player:
		$UI/Prompt.text = ""
		_prompt = ""

func _unhandled_input(event: InputEvent) -> void:
	if qte_active:
		return

	if not (event is InputEventKey and event.pressed and not event.echo):
		return

	# Use selected item
	if event.physical_keycode == KEY_F:
		var item = InventoryManager.get_selected_item()

		if item != null and item["name"] == "Pebble":
			ItemManager.throw_pebble(player)
		else:
			ItemManager.use_selected_item()

		get_viewport().set_input_as_handled()
		return

	if event.physical_keycode != KEY_E:
		return

	if try_pickup_item():
		return

	if quest.interact():
		return

	if _prompt == "":
		quest.search_empty()
		return

	$UI/Prompt.text = _prompt

	if $UI/Prompt.get_meta("area") == &"Stairs":
		stairs_used.emit()

func _process(delta: float) -> void:
	_time += delta

	if _message_left > 0.0:
		_message_left -= delta

		if _message_left <= 0.0:
			$UI/Prompt.text = "[E]" if _prompt != "" else ""

	for l: PointLight2D in get_tree().get_nodes_in_group("flicker"):
		l.energy = float(l.get_meta("base")) \
			+ sin(_time * 11.0 + l.position.x) * 0.06 \
			+ sin(_time * 23.0) * 0.04

func try_pickup_item() -> bool:
	var nearest_item: Area2D = null
	var nearest_distance := 30.0

	for item in get_tree().get_nodes_in_group("pickup_items"):
		if item.collected:
			continue

		var distance = player.global_position.distance_to(
			item.global_position
		)

		if distance < nearest_distance:
			nearest_distance = distance
			nearest_item = item

	if nearest_item == null:
		return false

	if nearest_item.pickup():
		$UI/Prompt.text = "Item collected!"
	else:
		$UI/Prompt.text = "Inventory full!"

	return true
