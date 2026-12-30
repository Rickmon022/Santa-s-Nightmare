extends CanvasLayer

signal completed(success: bool)

const POSSIBLE_KEYS := [KEY_W, KEY_A, KEY_S, KEY_D]
const KEY_COUNT := 6
const TIME_LIMIT := 5.0

var sequence: Array[int] = []
var current_index := 0
var time_left := 0.0
var active := false

@onready var keys_label: Label = $Panel/VBoxContainer/Keys
@onready var timer_bar: ProgressBar = $Panel/VBoxContainer/TimerBar


func _ready() -> void:
	hide()


func start() -> void:
	sequence.clear()
	current_index = 0
	time_left = TIME_LIMIT
	active = true

	for i in range(KEY_COUNT):
		sequence.append(POSSIBLE_KEYS.pick_random())

	timer_bar.max_value = TIME_LIMIT
	timer_bar.value = TIME_LIMIT

	show()
	_update_display()


func _input(event: InputEvent) -> void:
	if not active:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()

		if event.physical_keycode == sequence[current_index]:
			current_index += 1

			if current_index == sequence.size():
				_finish(true)
				return

			_update_display()


func _process(delta: float) -> void:
	if not active:
		return

	time_left -= delta
	timer_bar.value = time_left

	if time_left <= 0.0:
		_finish(false)


func _update_display() -> void:
	var display := ""

	for i in range(sequence.size()):
		if i < current_index:
			display += "[✓] "
		else:
			display += "[" + OS.get_keycode_string(sequence[i]) + "] "

	keys_label.text = display


func _finish(success: bool) -> void:
	active = false
	hide()
	completed.emit(success)
