extends CharacterBody2D

const SPEED = 90.0
const SPRINT_SPEED = 130.0

var last_dir: Vector2 = Vector2.DOWN
var is_sprinting: bool = false

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D


func _physics_process(_delta: float) -> void:
	process_movements()
	move_and_slide()
	_update_invisibility()


func process_movements() -> void:
	var direction := Input.get_vector("left", "right", "up", "down")

	is_sprinting = Input.is_action_pressed("sprint")

	var current_speed = SPRINT_SPEED if is_sprinting else SPEED

	velocity = direction * current_speed

	if direction != Vector2.ZERO:
		last_dir = direction

	process_animation(last_dir)


func process_animation(direction: Vector2) -> void:
	if velocity == Vector2.ZERO:
		play_animation("idle", direction)
	elif is_sprinting:
		play_animation("sprint", direction)
	else:
		play_animation("run", direction)


func play_animation(prefix: String, dir: Vector2) -> void:
	if dir.x != 0:
		animated_sprite_2d.flip_h = dir.x < 0
		animated_sprite_2d.play(prefix + "_right")
	elif dir.y < 0:
		animated_sprite_2d.flip_h = false
		animated_sprite_2d.play(prefix + "_up")
	elif dir.y > 0:
		animated_sprite_2d.flip_h = false
		animated_sprite_2d.play(prefix + "_down")


func _update_invisibility() -> void:
	var target_alpha := 0.35 if ItemManager.is_invisible() else 1.0

	$AnimatedSprite2D.modulate.a = target_alpha
