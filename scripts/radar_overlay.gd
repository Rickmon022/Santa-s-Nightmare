extends Control

const MARKER_COLOR := Color("#FF4040")
const MARGIN := 25.0


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not ItemManager.is_radar_active():
		return

	var screen_size := get_viewport_rect().size
	var screen_center := screen_size / 2.0

	for santa in get_tree().get_nodes_in_group("santas"):
		if not is_instance_valid(santa):
			continue

		var pos: Vector2 = santa.get_global_transform_with_canvas().origin

		var screen_rect := Rect2(
			Vector2(MARGIN, MARGIN),
			screen_size - Vector2(MARGIN * 2, MARGIN * 2)
		)

		if screen_rect.has_point(pos):
			# Santa is inside the viewport
			draw_circle(pos, 6.0, MARKER_COLOR)
			draw_arc(pos, 11.0, 0, TAU, 32, MARKER_COLOR, 2.0)

		else:
			# Santa is outside the viewport
			var direction := (pos - screen_center).normalized()

			var edge_pos := Vector2(
				clampf(pos.x, MARGIN, screen_size.x - MARGIN),
				clampf(pos.y, MARGIN, screen_size.y - MARGIN)
			)

			var side := direction.orthogonal()

			var points := PackedVector2Array([
				edge_pos + direction * 9.0,
				edge_pos - direction * 7.0 + side * 6.0,
				edge_pos - direction * 7.0 - side * 6.0
			])

			draw_colored_polygon(points, MARKER_COLOR)
