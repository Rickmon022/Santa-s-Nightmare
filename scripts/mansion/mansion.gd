extends Node2D
signal stairs_used

const PLAYER_SCENE := "res://scenes/player.tscn"
var player: CharacterBody2D
var _prompt := ""
var _time := 0.0
var _message_left := 0.0

const SANTA_SCENE := preload("res://scenes/santa.tscn")

const SANTA_SPAWNS := [
	Vector2(27, 15) * 16,
	Vector2(50, 27) * 16
]

var santas: Array[CharacterBody2D] = []
var hidden_in: Marker2D = null

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.02, 0.015, 0.02))
	var spawn: Vector2 = $Spawn.position
	if ResourceLoader.exists(PLAYER_SCENE):
		player = load(PLAYER_SCENE).instantiate()
		if player.get_script() == null and ResourceLoader.exists("res://scripts/player.gd"):
			player.set_script(load("res://scripts/player.gd"))
	else:
		player = _fallback_player()
	player.position = spawn
	$World.add_child(player)
	if player.find_children("*", "Camera2D", true, false).is_empty():
		var cam := Camera2D.new()
		cam.zoom = Vector2(3, 3)
		cam.position_smoothing_enabled = true
		cam.position_smoothing_speed = 6.0
		player.add_child(cam)
		cam.make_current()
	for a: Area2D in $Interactions.get_children():
		a.body_entered.connect(_on_enter.bind(a))
		a.body_exited.connect(_on_exit)
	for i in range(SANTA_SPAWNS.size()):
		var santa = SANTA_SCENE.instantiate()
		santa.name = "Santa" + str(i + 1)
		santa.floor_scene = self
		santa.position = SANTA_SPAWNS[i]

		$World.add_child(santa)
		santas.append(santa)
	
func is_player_safe() -> bool:
	return false
	
func caught() -> void:
	player.position = $Spawn.position
	player.velocity = Vector2.ZERO

	for santa in santas:
		santa.reset()

	$UI/Prompt.text = "He found you."
	_message_left = 3.0

func _fallback_player() -> CharacterBody2D:
	var p := CharacterBody2D.new()
	p.set_script(load("res://scripts/mansion/fallback_player.gd"))
	var s := Sprite2D.new()
	s.name = "Sprite2D"
	s.texture = load("res://assets/mansion_gf/walk.png")
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.hframes = 5
	s.vframes = 4
	s.offset = Vector2(0, -12)
	p.add_child(s)
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(12, 8)
	c.shape = r
	c.position = Vector2(0, -2)
	p.add_child(c)
	return p

func _on_enter(body: Node2D, area: Area2D) -> void:
	if body == player:
		_prompt = area.get_meta("text")
		$UI/Prompt.text = "[E]"
		$UI/Prompt.set_meta("area", area.name)

func _on_exit(body: Node2D) -> void:
	if body == player:
		$UI/Prompt.text = ""
		_prompt = ""

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E and _prompt != "":
		$UI/Prompt.text = _prompt
		if $UI/Prompt.get_meta("area") == &"Stairs":
			stairs_used.emit()

func _process(delta: float) -> void:
	_time += delta

	if _message_left > 0.0:
		_message_left -= delta

		if _message_left <= 0.0:
			$UI/Prompt.text = "[E]" if _prompt != "" else ""

	for l: PointLight2D in get_tree().get_nodes_in_group("flicker"):
		l.energy = float(l.get_meta("base")) \
			+ sin(_time * 11.0 + l.position.x) * 0.06 \
			+ sin(_time * 23.0) * 0.04
