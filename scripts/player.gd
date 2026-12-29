extends CharacterBody2D

var speed := 90.0
var last_dir: Vector2 = Vector2.DOWN

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D

func _physics_process(_delta: float) -> void:
    process_movements()
    move_and_slide()

func process_movements() -> void:
    var direction := Input.get_vector("left", "right", "up", "down")
    velocity = direction * speed

    if direction != Vector2.ZERO:
        last_dir = direction

    process_animation(last_dir)

func process_animation(direction: Vector2) -> void:
    if velocity != Vector2.ZERO:
        play_animation("run", direction)
    else:
        play_animation("idle", direction)

func play_animation(prefix: String, dir: Vector2) -> void:
    if dir.x != 0:
        animated_sprite_2d.flip_h = dir.x < 0
        animated_sprite_2d.play(prefix + "_right")
    elif dir.y < 0:
        animated_sprite_2d.play(prefix + "_up")
    elif dir.y > 0:
        animated_sprite_2d.play(prefix + "_down")