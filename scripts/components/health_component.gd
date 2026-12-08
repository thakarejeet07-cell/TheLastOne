class_name HealthComponent
extends Node
## Reusable health. Zombies use it today; Jeet will use the same piece on Day 4.

signal health_changed(current: int, maximum: int)  # UI listens to this later
signal died

@export var max_health := 100

var health := 0


func _ready() -> void:
	health = max_health


func take_damage(amount: int) -> void:
	if health <= 0:
		return  # already dead
	health = maxi(health - amount, 0)
	health_changed.emit(health, max_health)
	if health == 0:
		died.emit()


func heal(amount: int) -> void:
	health = mini(health + amount, max_health)
	health_changed.emit(health, max_health)


func is_dead() -> bool:
	return health <= 0
