class_name HealthComponent # gives this script a name other scripts can use
extends Node # a plain building block with no position
## Reusable health. Zombies use it today; Jeet will use the same piece on Day 4.

signal health_changed(current: int, maximum: int) # an announcement: "my health changed"
signal died # an announcement: "I died"

@export var max_health := 100 # starting health

var health := 0 # health right now


func _ready() -> void:
	health = max_health # start at full health


func take_damage(amount: int) -> void:
	if health <= 0:
		return # already dead
	health = maxi(health - amount, 0) # subtract, but never below 0
	health_changed.emit(health, max_health) # tell anyone listening
	if health == 0:
		died.emit() # tell anyone listening


func heal(amount: int) -> void:
	health = mini(health + amount, max_health) # add, but never above max
	health_changed.emit(health, max_health)


func is_dead() -> bool:
	return health <= 0
