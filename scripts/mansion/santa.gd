extends CharacterBody2D
## Santa: patrol the loops, chase on sight, search the last seen spot, give up.

enum State {
	PATROL,
	CHASE,
	SEARCH,
	CHECK,
	STUNNED,
	DISTRACTED
}

const PATROL_SPEED := 40.0
const CHASE_SPEED := 100.0
const SIGHT_RANGE := 190.0
const SEARCH_TIME := 8.0
const CATCH_RANGE := 14.0
const CHECK_CHANCE := 0.25
const SIGHT_MASK := 1 | 8    # walls and furniture, hanging sheets
const LEG_TIMEOUT := 30.0
const DISTRACTION_SPEED := 60.0

var floor_scene: Node2D
var state := State.PATROL
var last_seen := Vector2.ZERO
var search_left := 0.0
var check_spot: Marker2D
var patrol_index := 0
@onready var _agent: NavigationAgent2D = $NavigationAgent2D
@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D
var _start := Vector2.ZERO
var _leg_time := 0.0
var _leg := 0
var stun_left := 0.0
var grabbed_player := false
var distraction_target := Vector2.ZERO
var distraction_left := 0.0

func _ready() -> void:
	_start = position
	add_to_group("santas")
	
	if floor_scene != null and is_instance_valid(floor_scene.player):
		add_collision_exception_with(floor_scene.player)


func reset() -> void:
	position = _start
	velocity = Vector2.ZERO
	state = State.PATROL
	patrol_index = 0
	search_left = 0.0
	last_seen = Vector2.ZERO
	check_spot = null
	_leg_time = 0.0
	_leg = 0
	last_dir = Vector2.DOWN
	stun_left = 0.0
	grabbed_player = false
	distraction_left = 0.0
	distraction_target = Vector2.ZERO

func stun(duration: float = 5.0) -> void:
	state = State.STUNNED
	stun_left = duration
	grabbed_player = false
	velocity = Vector2.ZERO

## Line of sight: one ray from Santa to the player.
func can_see_player() -> bool:
	if ItemManager.is_invisible():
		return false
	var player: CharacterBody2D = floor_scene.player
	if floor_scene.hidden_in != null or floor_scene.is_player_safe():
		return false
	if global_position.distance_to(player.global_position) > SIGHT_RANGE:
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
		var distance := global_position.distance_to(spot.global_position)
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

	# Player detection takes highest priority
	if can_see_player():
		state = State.CHASE
		distraction_left = 0.0
		last_seen = floor_scene.player.global_position
		search_left = SEARCH_TIME
		return last_seen

	# Pebble distraction
	if state == State.DISTRACTED:
		distraction_left -= delta

		if distraction_left > 0.0:
			return distraction_target

		state = State.PATROL

	# Lost sight of player
	if state == State.CHASE:
		state = State.SEARCH

	if state == State.SEARCH:
		search_left -= delta

		if search_left <= 0.0:
			state = State.PATROL
		elif global_position.distance_to(last_seen) < 12.0:
			if not _start_check(1.0):
				state = State.PATROL

	# Check hiding spots
	if state == State.CHECK:
		if global_position.distance_to(check_spot.global_position) < 14.0:
			if floor_scene.hidden_in == check_spot:
				floor_scene.start_qte(self)
				return global_position

			state = State.PATROL
		else:
			return check_spot.global_position

	if state == State.SEARCH:
		return last_seen

	# Normal patrol
	if points.is_empty():
		return global_position

	if global_position.distance_to(points[patrol_index].global_position) < 14.0:
		patrol_index = (patrol_index + 1) % points.size()

		if _start_check(CHECK_CHANCE):
			return check_spot.global_position

	return points[patrol_index].global_position

func _physics_process(delta: float) -> void:
	if floor_scene == null:
		return
	
	if floor_scene.qte_active:
		velocity = Vector2.ZERO
		_animate(delta)
		return

	if state == State.STUNNED:
		stun_left -= delta
		velocity = Vector2.ZERO
		_animate(delta)

		if stun_left <= 0.0:
			state = State.PATROL

		return

	if NavigationServer2D.map_get_iteration_id(
		_agent.get_navigation_map()
	) == 0:
		return

	_agent.target_position = _target(delta)
	if floor_scene.qte_active:
		velocity = Vector2.ZERO
		_animate(delta)
		return

	var speed := CHASE_SPEED if state == State.CHASE else PATROL_SPEED

	if _agent.is_navigation_finished():
		velocity = Vector2.ZERO
	else:
		var next := _agent.get_next_path_position()
		velocity = global_position.direction_to(next) * speed

	move_and_slide()
	_recover(delta)
	_animate(delta)

	if can_see_player() and global_position.distance_to(
	floor_scene.player.global_position
	) < CATCH_RANGE:
		floor_scene.start_qte(self)


## Unreachable or snagged patrol point: skip it after LEG_TIMEOUT seconds.
func _recover(delta: float) -> void:
	if _leg != patrol_index or state != State.PATROL:
		_leg = patrol_index
		_leg_time = 0.0
		return

	_leg_time += delta

	var point_count := floor_scene.get_node("Patrol").get_child_count()

	if _leg_time > LEG_TIMEOUT and point_count > 0:
		patrol_index = (patrol_index + 1) % point_count
		_leg_time = 0.0


var last_dir := Vector2.DOWN

func _animate(_delta: float) -> void:
	if velocity.length() > 1.0:
		last_dir = velocity.normalized()

	var prefix := "idle"

	if velocity.length() > 1.0:
		prefix = "run" if state == State.CHASE else "walk"

	if absf(last_dir.x) > absf(last_dir.y):
		_sprite.flip_h = last_dir.x < 0
		_sprite.play(prefix + "_right")
	else:
		_sprite.flip_h = false

		if last_dir.y < 0:
			_sprite.play(prefix + "_up")
		else:
			_sprite.play(prefix + "_down")
			

func is_chasing() -> bool:
	return state == State.CHASE

func hear_noise(pos: Vector2, duration: float) -> void:
	if state == State.STUNNED:
		return

	if can_see_player():
		return

	distraction_target = pos
	distraction_left = duration
	state = State.DISTRACTED
