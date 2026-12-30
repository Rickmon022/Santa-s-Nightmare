extends Control
## Lockpick mini game: rotate the pin around the circle and set 3 tumblers.

signal opened
signal broke

#--- Settings

const PIN_COUNT := 3
const MAX_MISTAKES := 3
const TOLERANCE := 14.0      # degrees either side of the sweet spot
const TURN_SPEED := 120.0    # degrees per second
const RADIUS := 110.0

var mistakes := 0
var pins_set := 0
var angle := 0.0
var sweet_spot := 0.0
var _time := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_new_sweet_spot()


func _new_sweet_spot() -> void:
	sweet_spot = randf_range(0.0, 360.0)


## closeness = 1 - |angle difference| / 180
func _closeness() -> float:
	var difference := absf(wrapf(angle - sweet_spot, -180.0, 180.0))
	return 1.0 - difference / 180.0


func _process(delta: float) -> void:
	_time += delta
	var turn := Input.get_axis("left", "right")
	angle = wrapf(angle + turn * TURN_SPEED * delta, 0.0, 360.0)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.physical_keycode == KEY_SPACE:
		get_viewport().set_input_as_handled()
		_try_pin()


func _try_pin() -> void:
	if absf(wrapf(angle - sweet_spot, -180.0, 180.0)) <= TOLERANCE:
		pins_set += 1
		if pins_set == PIN_COUNT:
			opened.emit()
		_new_sweet_spot()
	else:
		mistakes += 1
		if mistakes == MAX_MISTAKES:
			broke.emit()


func _draw() -> void:
	var centre := size / 2.0
	var closeness := _closeness()

	# backdrop and lock face
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.6))
	draw_circle(centre, RADIUS + 14.0, Color(0.25, 0.16, 0.08))
	draw_circle(centre, RADIUS, Color(0.1, 0.07, 0.05))
	draw_arc(centre, RADIUS, 0.0, TAU, 64, Color(0.75, 0.55, 0.25), 4.0)

	# pin shakes harder the closer it is
	var shake := sin(_time * 45.0) * maxf(closeness - 0.6, 0.0) * 0.14
	var direction := Vector2.UP.rotated(deg_to_rad(angle) + shake)
	var colour := Color(0.5, 0.65, 1.0).lerp(Color(1.0, 0.35, 0.15), pow(closeness, 3.0))
	draw_line(centre, centre + direction * (RADIUS - 8.0), colour, 7.0)
	draw_circle(centre, 12.0, Color(0.75, 0.55, 0.25))

	var heat := "COLD"
	if closeness > 0.9:
		heat = "HOT"
	elif closeness > 0.7:
		heat = "WARM"

	var lines := [
		"A / D: turn the pin     SPACE: set     ESC: leave",
		"%s     Tumblers %d/%d     Mistakes %d/%d"
			% [heat, pins_set, PIN_COUNT, mistakes, MAX_MISTAKES],
	]
	var font := ThemeDB.fallback_font
	for index in lines.size():
		var position_y := centre.y + RADIUS + 44.0 + index * 26.0
		draw_string(font, Vector2(0, position_y), lines[index],
			HORIZONTAL_ALIGNMENT_CENTER, size.x, 18)
