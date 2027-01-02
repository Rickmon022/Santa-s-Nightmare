extends Node2D
## First floor controller: player, sprint, hiding, secrets, stairs, Santa.

signal stairs_used

const PLAYER_SCENE := "res://scenes/player.tscn"
const SANTA_SCENE := preload("res://scenes/santa.tscn")

const SANTA_SPAWNS := [
	Vector2(56, 22) * 16,
	Vector2(30, 40) * 16,
	Vector2(65, 50) * 16
]

const WALK_SPEED := 90.0
const SPRINT_SPEED := 130.0
const STAMINA_MAX := 4.0      # seconds of sprint
const STAMINA_REGEN := 0.6    # seconds regained per second
const SAFE_RECT := Rect2(45 * 16, 67 * 16, 24 * 16, 15 * 16)

var player: CharacterBody2D
var santas: Array[CharacterBody2D] = []
var hidden_in: Marker2D
var stamina := STAMINA_MAX
var _time := 0.0
var _message_left := 0.0
var _near: Array[Area2D] = []

const QTE_SCENE := preload("res://scenes/qte.tscn")

var qte_active := false
var grabbing_santa: CharacterBody2D
var qte: CanvasLayer
const QUEST := preload("res://scripts/game/quest.gd")
const TOP_FLOOR := "res://scenes/mansion/mansion_top_floor.tscn"
var quest: Node

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.02, 0.015, 0.02))
	if ResourceLoader.exists(PLAYER_SCENE):
		player = load(PLAYER_SCENE).instantiate()
		if player.get_script() == null and ResourceLoader.exists("res://scripts/player.gd"):
			player.set_script(load("res://scripts/player.gd"))
	else:
		player = _fallback_player()
	player.position = $Spawn.position
	$World.add_child(player)
	if player.find_children("*", "Camera2D", true, false).is_empty():
		var camera := Camera2D.new()
		camera.zoom = Vector2(3, 3)
		player.add_child(camera)
		camera.make_current()
	if name == &"MansionFirstFloor":
		_add_stairs_up()
	for area: Area2D in $Interactions.get_children():
		area.body_entered.connect(func(body): if body == player: _near.append(area))
		area.body_exited.connect(func(body): if body == player: _near.erase(area))
	for spawn_pos in _santa_spawns():
		var santa = SANTA_SCENE.instantiate()
		santa.floor_scene = self
		santa.position = spawn_pos
		$World.add_child(santa)
		santas.append(santa)
	qte = QTE_SCENE.instantiate()
	add_child(qte)
	qte.completed.connect(_on_qte_completed)
	quest = QUEST.new()
	quest.floor_scene = self
	add_child(quest)


func _santa_spawns() -> Array:
	return SANTA_SPAWNS


## Second staircase on the landing, leading to the top floor.
func _add_stairs_up() -> void:
	var offset := Vector2(11 * 16, 0)
	for node_name in ["stairs_l", "stairs_r"]:
		var copy: Node2D = $World.get_node(node_name).duplicate()
		copy.position += offset
		$World.add_child(copy)
	var area: Area2D = $Interactions/Stairs.duplicate()
	area.name = "StairsUp"
	area.position += offset
	area.set_meta("text", "You head to the top floor.")
	$Interactions.add_child(area)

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

func _fallback_player() -> CharacterBody2D:
	var body := CharacterBody2D.new()
	body.set_script(load("res://scripts/mansion/fallback_player.gd"))
	var sprite := Sprite2D.new()
	sprite.name = "Sprite2D"
	sprite.texture = load("res://assets/mansion_gf/walk.png")
	sprite.hframes = 5
	sprite.vframes = 4
	sprite.offset = Vector2(0, -12)
	body.add_child(sprite)
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(12, 8)
	collision.shape = shape
	collision.position = Vector2(0, -2)
	body.add_child(collision)
	return body


func is_player_safe() -> bool:
	return SAFE_RECT.has_point(player.position)


func say(text: String) -> void:
	$UI/Prompt.text = text
	_message_left = 3.0


## Player caught: back to the landing, Santa back to his start.
func caught() -> void:
	_leave_hiding()
	player.position = $Spawn.position
	stamina = STAMINA_MAX

	for santa in santas:
		santa.reset()
	MusicManager.play_ambience()
	say("He found you.")


func _leave_hiding() -> void:
	if hidden_in == null:
		return
	hidden_in = null
	player.visible = true
	player.process_mode = Node.PROCESS_MODE_INHERIT


func _interact() -> void:
	if hidden_in != null:
		_leave_hiding()
		return
	if quest.interact():
		return
	for spot: Marker2D in $HideSpots.get_children():
		if player.position.distance_to(spot.position) < 22.0:
			for santa in santas:
				santa.player_hid(spot)
			hidden_in = spot
			player.visible = false
			player.process_mode = Node.PROCESS_MODE_DISABLED
			return
	for secret: StaticBody2D in $World/Secrets.get_children():
		var shape: CollisionShape2D = secret.get_node("Shape")
		var centre := secret.position + shape.position
		if not shape.disabled and player.position.distance_to(centre) < 32.0:
			shape.set_deferred("disabled", true)
			secret.visible = false
			say(secret.get_meta("text"))
			return
	if not _near.is_empty():
		say(_near[0].get_meta("text"))
		if _near[0].name == &"Stairs":
			remove_meta("stairs_to")
			stairs_used.emit()
		elif _near[0].name == &"StairsUp":
			set_meta("stairs_to", TOP_FLOOR)
			stairs_used.emit()
	else:
		quest.search_empty()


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

	# Pick up items or interact
	if event.physical_keycode == KEY_E:
		if try_pickup_item():
			return

		_interact()


## Drives the player's speed property; works with any player that exposes "speed".
func _physics_process(delta: float) -> void:
	var sprinting := Input.is_physical_key_pressed(KEY_SHIFT) and stamina > 0.0 \
		and player.velocity.length() > 1.0
	stamina = clampf(stamina + (-delta if sprinting else delta * STAMINA_REGEN), 0.0, STAMINA_MAX)
	if "speed" in player:
		player.speed = SPRINT_SPEED if sprinting else WALK_SPEED


func _process(delta: float) -> void:
	_time += delta
	_message_left -= delta
	if _message_left <= 0.0:
		var hint := "[E]" if not _near.is_empty() or hidden_in != null else ""
		$UI/Prompt.text = hint
	for light: PointLight2D in $Lights.get_children():
		if light.is_in_group("flicker"):
			light.energy = float(light.get_meta("base")) \
				+ sin(_time * 11.0 + light.position.x) * 0.1 + sin(_time * 23.0) * 0.07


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
