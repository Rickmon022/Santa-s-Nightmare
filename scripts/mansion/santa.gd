extends CharacterBody2D
## Santa: patrol the loops, chase on sight, search the last seen spot, give up.

enum State { PATROL, CHASE, SEARCH, CHECK }

const PATROL_SPEED := 40.0
const CHASE_SPEED := 100.0
const SIGHT_RANGE := 190.0
const SEARCH_TIME := 8.0
const CATCH_RANGE := 14.0
const CHECK_CHANCE := 0.25
const SIGHT_MASK := 1 | 8    # walls and furniture, hanging sheets
const COLUMNS := 11
const FRAMES := 10    # last column of the sheet is a text label
const LEG_TIMEOUT := 30.0

var floor_scene: Node2D
var state := State.PATROL
var last_seen := Vector2.ZERO
var search_left := 0.0
var check_spot: Marker2D
var patrol_index := 0
var _agent: NavigationAgent2D
var _sprite: Sprite2D
var _start := Vector2.ZERO
var _animation := 0.0
var _leg_time := 0.0
var _leg := 0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_start = position
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/mansion_ff/santa.png")
	_sprite.hframes = COLUMNS
	_sprite.vframes = 4
	_sprite.offset = Vector2(0, -12)
	add_child(_sprite)
	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 5.0
	collision.shape = shape
	add_child(collision)
	_agent = NavigationAgent2D.new()
	_agent.path_desired_distance = 5.0
	_agent.target_desired_distance = 8.0
	add_child(_agent)
	add_collision_exception_with(floor_scene.player)


func reset() -> void:
	position = _start
	state = State.PATROL
	patrol_index = 0


## Line of sight: one ray from Santa to the player.
func can_see_player() -> bool:
	var player: CharacterBody2D = floor_scene.player
	if floor_scene.hidden_in != null or floor_scene.is_player_safe():
		return false
	if position.distance_to(player.position) > SIGHT_RANGE:
		return false
	var query := PhysicsRayQueryParameters2D.create(
		global_position, player.global_position, SIGHT_MASK)
	query.exclude = [player.get_rid(), get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


## Hiding in front of him does not work: he walks straight to that spot.
func player_hid(spot: Marker2D) -> void:
	if state == State.CHASE and can_see_player():
		state = State.CHECK
		check_spot = spot


func _start_check(chance: float) -> bool:
	if randf() > chance:
		return false
	var nearest: Marker2D = null
	var nearest_distance := 170.0
	for spot: Marker2D in floor_scene.get_node("HideSpots").get_children():
		var distance := position.distance_to(spot.position)
		if distance < nearest_distance:
			nearest = spot
			nearest_distance = distance
	if nearest == null:
		return false
	state = State.CHECK
	check_spot = nearest
	return true


func _target(delta: float) -> Vector2:
	var points := floor_scene.get_node("Patrol").get_children()
	if can_see_player():
		state = State.CHASE
		last_seen = floor_scene.player.position
		search_left = SEARCH_TIME
		return last_seen
	if state == State.CHASE:
		state = State.SEARCH
	if state == State.SEARCH:
		search_left -= delta
		if search_left <= 0.0:
			state = State.PATROL
		elif position.distance_to(last_seen) < 12.0 and not _start_check(1.0):
			state = State.PATROL
	if state == State.CHECK:
		if position.distance_to(check_spot.position) < 14.0:
			if floor_scene.hidden_in == check_spot:
				floor_scene.caught()
			state = State.PATROL
		return check_spot.position
	if state == State.SEARCH:
		return last_seen
	if position.distance_to(points[patrol_index].position) < 14.0:
		patrol_index = (patrol_index + 1) % points.size()
		_start_check(CHECK_CHANCE)
	return points[patrol_index].position


func _physics_process(delta: float) -> void:
	if NavigationServer2D.map_get_iteration_id(_agent.get_navigation_map()) == 0:
		return
	_agent.target_position = _target(delta)
	var next := _agent.get_next_path_position()
	var speed := CHASE_SPEED if state == State.CHASE else PATROL_SPEED
	velocity = position.direction_to(next) * speed
	move_and_slide()
	_recover(delta)
	_animate(delta)
	if can_see_player() and position.distance_to(floor_scene.player.position) < CATCH_RANGE:
		floor_scene.caught()


## Unreachable or snagged patrol point: skip it after LEG_TIMEOUT seconds.
func _recover(delta: float) -> void:
	if _leg != patrol_index or state != State.PATROL:
		_leg = patrol_index
		_leg_time = 0.0
		return
	_leg_time += delta
	if _leg_time > LEG_TIMEOUT:
		patrol_index = (patrol_index + 1) % floor_scene.get_node("Patrol").get_child_count()


func _animate(delta: float) -> void:
	_animation += delta * velocity.length() / 6.0
	var row := _sprite.frame_coords.y
	if absf(velocity.x) > absf(velocity.y):
		row = 2 if velocity.x > 0 else 3
	elif velocity.length() > 1.0:
		row = 0 if velocity.y > 0 else 1
	_sprite.frame_coords = Vector2i(int(_animation) % FRAMES, row)
