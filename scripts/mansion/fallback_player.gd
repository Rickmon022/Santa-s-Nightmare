extends CharacterBody2D
## Used when res://scenes/player.tscn is missing.
@export var speed := 90.0
var _row := 0
var _t := 0.0
@onready var _sprite: Sprite2D = $Sprite2D

func _physics_process(delta: float) -> void:
	var right := Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)
	var left := Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)
	var down := Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)
	var up := Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)
	var d := Vector2(float(right) - float(left), float(down) - float(up)).normalized()
	velocity = d * speed
	move_and_slide()
	if d != Vector2.ZERO:
		if absf(d.x) > 0.1:
			_row = 2 if d.x > 0 else 3
		else:
			_row = 0 if d.y > 0 else 1
		_t += delta * 8.0
	else:
		_t = 1.0
	_sprite.frame_coords = Vector2i(int(_t) % 4, _row)
