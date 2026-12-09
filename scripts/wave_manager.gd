extends Node
## Sends the zombies in waves. Edit WAVES to change the difficulty.

signal wave_started(number: int, total: int)
signal wave_cleared(number: int, total: int)
signal enemies_changed(remaining: int) # zombies still alive or still to come
signal all_waves_cleared # Jeet survived everything

const ZOMBIE := preload("res://scenes/zombie.tscn")

# One row per wave: how many of each kind.
const WAVES := [
	{"normal": 4},
	{"normal": 5, "runner": 2},
	{"normal": 6, "runner": 4},
	{"normal": 6, "runner": 4, "brute": 1},
	{"normal": 8, "runner": 6, "brute": 2},
]

# Places zombies can come from (roads and open spots around the map).
const SPAWN_POINTS := [
	Vector2(80, 384), Vector2(1200, 384), Vector2(640, 70), Vector2(640, 730),
	Vector2(300, 490), Vector2(980, 490), Vector2(540, 150), Vector2(740, 600),
]

const START_DELAY := 3.0 # seconds before wave 1
const BREAK_TIME := 6.0 # seconds of rest between waves
const SPAWN_GAP := 0.7 # seconds between zombies of a wave
const MAX_ALIVE := 14 # never more than this many at once
const MIN_SPAWN_DISTANCE := 200.0 # zombies never appear closer to Jeet than this

var _alive := 0 # zombies alive right now
var _waiting_to_spawn := 0 # zombies in this wave that have not appeared yet
var _player: Node2D
var _enemies: Node2D


func _ready() -> void:
	add_to_group("waves") # name tag so the HUD can find us
	_run.call_deferred() # start after everything is ready


func _run() -> void:
	_enemies = get_node("../Enemies") # the container node in Main
	_player = get_tree().get_first_node_in_group("player") # Jeet
	await get_tree().create_timer(START_DELAY).timeout
	for index in WAVES.size():
		if _player.dead:
			return
		var number := index + 1
		Sfx.play("wave")
		wave_started.emit(number, WAVES.size())
		_hunt_later(number)
		await _spawn_wave(WAVES[index])
		while _alive > 0: # wait until every zombie is dead
			if _player.dead:
				return
			await get_tree().create_timer(0.25).timeout
		wave_cleared.emit(number, WAVES.size())
		if number == WAVES.size():
			Sfx.play("victory")
			all_waves_cleared.emit() # that was the last one: victory
			return
		_drop_reward() # survival reward
		await get_tree().create_timer(BREAK_TIME).timeout


var _current_wave := 0


# 12 seconds into a wave (or as soon as 3 or fewer are left), every zombie
# starts coming for Jeet, so nobody stays hidden and the wave always ends.
func _hunt_later(number: int) -> void:
	_current_wave = number
	await get_tree().create_timer(12.0).timeout
	while _current_wave == number and not _player.dead:
		for zombie in _enemies.get_children():
			if zombie.has_method("hunt"):
				zombie.hunt()
		await get_tree().create_timer(1.0).timeout


func _spawn_wave(wave: Dictionary) -> void:
	var queue: Array[String] = [] # a list of kinds, like ["normal", "normal", "runner"]
	for kind in wave:
		for i in wave[kind]:
			queue.append(kind)
	queue.shuffle() # mix them up
	_waiting_to_spawn = queue.size()
	enemies_changed.emit(_alive + _waiting_to_spawn)

	for kind in queue:
		while _alive >= MAX_ALIVE: # too crowded: wait
			await get_tree().create_timer(0.5).timeout
		if _player.dead:
			return
		_waiting_to_spawn -= 1 # first: this zombie is no longer "waiting"...
		_spawn(kind) # ...then it appears (so it is never counted twice)
		await get_tree().create_timer(SPAWN_GAP).timeout


func _spawn(kind: String) -> void:
	var zombie := ZOMBIE.instantiate()
	zombie.kind = kind # must be set BEFORE add_child
	zombie.position = _pick_spawn_point() + Vector2(randf_range(-14, 14), randf_range(-8, 8)) # spread out so zombies never overlap exactly
	_enemies.add_child(zombie)
	_alive += 1
	zombie.health.died.connect(_on_zombie_died) # listen for its death
	enemies_changed.emit(_alive + _waiting_to_spawn)


func _on_zombie_died() -> void:
	_alive -= 1
	if _alive + _waiting_to_spawn <= 3: # last few: no hiding
		for zombie in _enemies.get_children():
			if zombie.has_method("hunt"):
				zombie.hunt()
	enemies_changed.emit(_alive + _waiting_to_spawn)


# A random spawn point that is far enough away from Jeet.
func _pick_spawn_point() -> Vector2:
	var far: Array[Vector2] = []
	var farthest: Vector2 = SPAWN_POINTS[0]
	for point in SPAWN_POINTS:
		var distance: float = point.distance_to(_player.global_position)
		if distance >= MIN_SPAWN_DISTANCE:
			far.append(point)
		if distance > farthest.distance_to(_player.global_position):
			farthest = point
	if far.is_empty():
		return farthest
	return far.pick_random()


# After each wave, a little loot appears next to Jeet.
func _drop_reward() -> void:
	var kinds := ["ammo", "medkit"]
	for i in kinds.size():
		var pickup := Pickup.new()
		pickup.kind = kinds[i]
		pickup.position = _player.global_position + Vector2(-16 + i * 32, 6)
		get_node("../Loot").add_child(pickup)
