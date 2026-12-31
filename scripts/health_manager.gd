extends Node

signal health_changed(current_health: int)
signal game_over

const MAX_HEALTH := 3

var health := MAX_HEALTH


func take_damage(amount: int = 1) -> void:
	if health <= 0:
		return

	health = maxi(health - amount, 0)
	health_changed.emit(health)

	if health == 0:
		game_over.emit()


func heal(amount: int = 1) -> void:
	if health <= 0:
		return

	health = mini(health + amount, MAX_HEALTH)
	health_changed.emit(health)


func reset_health() -> void:
	health = MAX_HEALTH
	health_changed.emit(health)
