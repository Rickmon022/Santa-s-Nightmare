extends Node

signal inventory_changed
signal selection_changed

const MAX_SLOTS := 3

var items: Array = [null, null, null]
var selected_slot: int = 0


func add_item(item: Dictionary) -> bool:
	for i in range(MAX_SLOTS):
		if items[i] == null:
			items[i] = item
			inventory_changed.emit()
			return true

	return false


func select_slot(index: int) -> void:
	if index >= 0 and index < MAX_SLOTS:
		selected_slot = index
		selection_changed.emit()


func get_selected_item():
	return items[selected_slot]


func remove_item(index: int):
	if index < 0 or index >= MAX_SLOTS:
		return null

	var item = items[index]
	items[index] = null
	inventory_changed.emit()

	return item


func reset_inventory() -> void:
	items = [null, null, null]
	selected_slot = 0

	inventory_changed.emit()
	selection_changed.emit()
