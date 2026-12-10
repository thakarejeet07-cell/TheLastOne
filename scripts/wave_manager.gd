extends Node

signal wave_started(number: int, total: int)
signal wave_cleared(number: int, total: int)
signal enemies_changed(remaining: int)
signal all_waves_cleared

const ZOMBIE := preload("res://scenes/zombie.tscn")

const WAVES := [
	{"normal": 4},
	{"normal": 5, "runner": 2},
	{"normal": 6, "runner": 4},
	{"normal": 6, "runner": 4, "brute": 1},
	{"normal": 8, "runner": 6, "brute": 2},
]

const SPAWN_POINTS := [
	Vector2(80, 384), Vector2(1200, 384), Vector2(640, 70), Vector2(640, 730),
	Vector2(300, 490), Vector2(980, 490), Vector2(540, 150), Vector2(740, 600),
]

const START_DELAY := 3.0
const BREAK_TIME := 6.0
const SPAWN_GAP := 0.7
const MAX_ALIVE := 14
const MIN_SPAWN_DISTANCE := 200.0

var _alive := 0
var _waiting_to_spawn := 0
var _player: Node2D
var _enemies: Node2D


func _ready() -> void:
	add_to_group("waves")
	_run.call_deferred()


func _run() -> void:
	_enemies = get_node("../Enemies")
	_player = get_tree().get_first_node_in_group("player")
	await get_tree().create_timer(START_DELAY).timeout
	for index in WAVES.size():
		if _player.dead:
			return
		var number := index + 1
		Sfx.play("wave")
		wave_started.emit(number, WAVES.size())
		_hunt_later(number)
		await _spawn_wave(WAVES[index])
		while _alive > 0:
			if _player.dead:
				return
			await get_tree().create_timer(0.25).timeout
		wave_cleared.emit(number, WAVES.size())
		if number == WAVES.size():
			Sfx.play("victory")
			all_waves_cleared.emit()
			return
		_drop_reward()
		await get_tree().create_timer(BREAK_TIME).timeout


var _current_wave := 0


func _hunt_later(number: int) -> void:
	_current_wave = number
	await get_tree().create_timer(12.0).timeout
	while _current_wave == number and not _player.dead:
		for zombie in _enemies.get_children():
			if zombie.has_method("hunt"):
				zombie.hunt()
		await get_tree().create_timer(1.0).timeout


func _spawn_wave(wave: Dictionary) -> void:
	var queue: Array[String] = []
	for kind in wave:
		for i in wave[kind]:
			queue.append(kind)
	queue.shuffle()
	_waiting_to_spawn = queue.size()
	enemies_changed.emit(_alive + _waiting_to_spawn)

	for kind in queue:
		while _alive >= MAX_ALIVE:
			await get_tree().create_timer(0.5).timeout
		if _player.dead:
			return
		_waiting_to_spawn -= 1
		_spawn(kind)
		await get_tree().create_timer(SPAWN_GAP).timeout


func _spawn(kind: String) -> void:
	var zombie := ZOMBIE.instantiate()
	zombie.kind = kind
	zombie.position = _pick_spawn_point() + Vector2(randf_range(-14, 14), randf_range(-8, 8))
	_enemies.add_child(zombie)
	_alive += 1
	zombie.health.died.connect(_on_zombie_died)
	enemies_changed.emit(_alive + _waiting_to_spawn)


func _on_zombie_died() -> void:
	_alive -= 1
	if _alive + _waiting_to_spawn <= 3:
		for zombie in _enemies.get_children():
			if zombie.has_method("hunt"):
				zombie.hunt()
	enemies_changed.emit(_alive + _waiting_to_spawn)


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


func _drop_reward() -> void:
	var kinds := ["ammo", "medkit"]
	for i in kinds.size():
		var pickup := Pickup.new()
		pickup.kind = kinds[i]
		pickup.position = _player.global_position + Vector2(-16 + i * 32, 6)
		get_node("../Loot").add_child(pickup)
