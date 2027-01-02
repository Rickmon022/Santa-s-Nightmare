extends CanvasLayer

@onready var retry_button: Button = \
	$ColorRect/CenterContainer/VBoxContainer/Retry

@onready var quit_button: Button = \
	$ColorRect/CenterContainer/VBoxContainer/Quit


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()

	HealthManager.game_over.connect(_on_game_over)
	retry_button.pressed.connect(_retry)
	quit_button.pressed.connect(_quit)


func _on_game_over() -> void:
	show()
	MusicManager.stop()
	get_tree().paused = true
	retry_button.grab_focus()


func _retry() -> void:
	hide()

	FloorLink.clear_cache()
	HealthManager.reset_health()

	get_tree().paused = false
	get_tree().change_scene_to_file(
		ProjectSettings.get_setting("application/run/main_scene")
	)

	MusicManager.play_ambience()
	ItemManager.reset_effects()

func _quit() -> void:
	get_tree().quit()
