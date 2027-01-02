extends CanvasLayer

var is_paused := false

@onready var resume_button: Button = \
	$ColorRect/CenterContainer/VBoxContainer/Resume

@onready var restart_button: Button = \
	$ColorRect/CenterContainer/VBoxContainer/Restart

@onready var quit_button: Button = \
	$ColorRect/CenterContainer/VBoxContainer/Quit


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()

	resume_button.pressed.connect(_resume)
	restart_button.pressed.connect(_restart)
	quit_button.pressed.connect(_quit)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			if HealthManager.health <= 0:
				return

			get_viewport().set_input_as_handled()

			if is_paused:
				_resume()
			elif not get_tree().paused:
				_pause()


func _pause() -> void:
	is_paused = true
	get_tree().paused = true
	MusicManager.stream_paused = true
	show()
	resume_button.grab_focus()


func _resume() -> void:
	is_paused = false
	hide()
	get_tree().paused = false
	MusicManager.stream_paused = false


func _restart() -> void:
	FloorLink.clear_cache()
	HealthManager.reset_health()
	ItemManager.reset_effects()
	_resume()

	get_tree().change_scene_to_file(
		ProjectSettings.get_setting("application/run/main_scene")
	)

	MusicManager.play_ambience()


func _quit() -> void:
	get_tree().quit()
