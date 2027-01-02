extends Node

const INVISIBILITY_DURATION := 10.0
const RADAR_DURATION := 8.0
const PEBBLE_RANGE := 200.0
const PEBBLE_NOISE_RADIUS := 150.0
const PEBBLE_SPEED := 350.0
const PEBBLE_DISTRACTION_TIME := 5.0

var radar_left: float = 0.0
var invisibility_left: float = 0.0


func _process(delta: float) -> void:
	invisibility_left = maxf(invisibility_left - delta, 0.0)
	radar_left = maxf(radar_left - delta, 0.0)


func is_invisible() -> bool:
	return invisibility_left > 0.0

func is_radar_active() -> bool:
	return radar_left > 0.0


func use_selected_item() -> bool:
	var item = InventoryManager.get_selected_item()

	if item == null:
		return false

	match item["name"]:
		"Invisibility":
			if is_invisible():
				return false

			invisibility_left = INVISIBILITY_DURATION

		"Radar":
			if is_radar_active():
				return false

			radar_left = RADAR_DURATION

		"Medkit":
			if HealthManager.health >= HealthManager.MAX_HEALTH:
				return false

			HealthManager.heal(2)

		_:
			return false

	item["uses"] = item.get("uses", 1) - 1

	if item["uses"] <= 0:
		InventoryManager.remove_item(
			InventoryManager.selected_slot
		)
	else:
		InventoryManager.inventory_changed.emit()

	return true


func reset_effects() -> void:
	invisibility_left = 0.0
	radar_left = 0.0

func throw_pebble(player: CharacterBody2D) -> bool:
	var item = InventoryManager.get_selected_item()

	if item == null or item["name"] != "Pebble":
		return false

	var start := player.global_position
	var offset := player.get_global_mouse_position() - start
	var target := start + offset.limit_length(PEBBLE_RANGE)

	# Prevent throwing through walls
	var query := PhysicsRayQueryParameters2D.create(start, target)
	query.collision_mask = 1 | 8
	query.exclude = [player.get_rid()]

	var hit := player.get_world_2d().direct_space_state.intersect_ray(query)

	if not hit.is_empty():
		target = hit["position"]

	# Create the thrown pebble
	var pebble := Sprite2D.new()
	pebble.texture = item["icon"]
	pebble.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pebble.z_index = 5

	player.get_parent().add_child(pebble)
	pebble.global_position = start

	InventoryManager.remove_item(
		InventoryManager.selected_slot
	)

	# Animate the throw
	var duration := start.distance_to(target) / PEBBLE_SPEED
	var tween := pebble.create_tween()

	tween.tween_property(
		pebble,
		"global_position",
		target,
		duration
	)

	tween.tween_callback(
		_on_pebble_landed.bind(pebble, target)
	)

	return true
	
func _on_pebble_landed(pebble: Sprite2D, pos: Vector2) -> void:
	for santa in get_tree().get_nodes_in_group("santas"):
		if santa.global_position.distance_to(pos) <= PEBBLE_NOISE_RADIUS:
			santa.hear_noise(pos, PEBBLE_DISTRACTION_TIME)

	pebble.queue_free()
