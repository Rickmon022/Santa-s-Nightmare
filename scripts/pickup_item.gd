extends Area2D

@export_enum("Invisibility", "Radar", "Key", "Medkit", "Pebble")
var item_type: String = "Invisibility"

@export var item_icon: Texture2D
@export var key_id: String = ""

var collected := false


func _ready() -> void:
	$Sprite2D.texture = item_icon
	add_to_group("pickup_items")


func pickup() -> bool:
	if collected:
		return false

	var item := {
	"name": item_type,
	"icon": item_icon,
	"key_id": key_id,
	"uses": 3 if item_type == "Radar" else 1
	}

	if InventoryManager.add_item(item):
		collected = true
		queue_free()
		return true

	return false
