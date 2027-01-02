extends CanvasLayer

@onready var slots := [
	$HBoxContainer/Slot1,
	$HBoxContainer/Slot2,
	$HBoxContainer/Slot3
]


func _ready() -> void:
	InventoryManager.inventory_changed.connect(update_ui)
	InventoryManager.selection_changed.connect(update_ui)

	update_ui()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_1:
				InventoryManager.select_slot(0)
			KEY_2:
				InventoryManager.select_slot(1)
			KEY_3:
				InventoryManager.select_slot(2)


func update_ui() -> void:
	for i in range(slots.size()):
		var item = InventoryManager.items[i]
		var item_icon = slots[i].get_node("ItemIcon")

		if item == null:
			item_icon.texture = null
		else:
			item_icon.texture = item.get("icon")

		var style = StyleBoxFlat.new()

		style.bg_color = Color("#171717cc")
		style.set_border_width_all(2)

		if i == InventoryManager.selected_slot:
			style.border_color = Color("#e8c76b")
		else:
			style.border_color = Color("#666666")

		slots[i].add_theme_stylebox_override("panel", style)
		
		var uses_label = slots[i].get_node("Uses")

		if item != null and item["name"] == "Radar":
			uses_label.text = str(item.get("uses", 3))
			uses_label.show()
		else:
			uses_label.hide()


func _process(_delta: float) -> void:
	var effects: Array[String] = []

	if ItemManager.is_invisible():
		effects.append(
			"Invisible: %.1fs" % ItemManager.invisibility_left
		)

	if ItemManager.is_radar_active():
		effects.append(
			"Radar: %.1fs" % ItemManager.radar_left
		)

	$EffectLabel.text = "\n".join(effects)
	$EffectLabel.visible = not effects.is_empty()
		
