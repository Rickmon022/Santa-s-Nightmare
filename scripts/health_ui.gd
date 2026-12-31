extends CanvasLayer

const HEART_SHEET := preload("res://assets/ui/Hearts.png")

var full_heart: AtlasTexture
var half_heart: AtlasTexture
var empty_heart: AtlasTexture

@onready var hearts := [
	$HBoxContainer/Heart1,
	$HBoxContainer/Heart2,
	$HBoxContainer/Heart3
]


func _ready() -> void:
	full_heart = AtlasTexture.new()
	full_heart.atlas = HEART_SHEET
	full_heart.region = Rect2(0, 0, 32, 32)

	half_heart = AtlasTexture.new()
	half_heart.atlas = HEART_SHEET
	half_heart.region = Rect2(32, 0, 32, 32)

	empty_heart = AtlasTexture.new()
	empty_heart.atlas = HEART_SHEET
	empty_heart.region = Rect2(64, 0, 32, 32)

	HealthManager.health_changed.connect(_update_hearts)
	_update_hearts(HealthManager.health)


func _update_hearts(current_health: int) -> void:
	for i in range(hearts.size()):
		var remaining = current_health - i * 2

		if remaining >= 2:
			hearts[i].texture = full_heart
		elif remaining == 1:
			hearts[i].texture = half_heart
		else:
			hearts[i].texture = empty_heart
