extends AudioStreamPlayer

const AMBIENCE = preload("res://assets/audio/ambience.mp3")
const CHASE = preload("res://assets/audio/chase.mp3")
const QTE = preload("res://assets/audio/qte.mp3")


func _ready() -> void:
	play_ambience()


func play_ambience() -> void:
	_play_music(AMBIENCE)


func play_chase() -> void:
	_play_music(CHASE)


func play_qte() -> void:
	_play_music(QTE)


func _play_music(music: AudioStream) -> void:
	if stream == music and playing:
		return

	stream = music
	play()
