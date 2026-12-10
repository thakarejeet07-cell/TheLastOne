extends CharacterBody2D

enum State { IDLE, CHASE, ATTACK, DEAD }

@export_enum("normal", "runner", "brute") var kind := "normal"
@export var max_health := 100
@export var speed := 38.0
@export var detect_range := 110.0
@export var lose_range := 180.0
@export var attack_range := 16.0
@export var damage := 10
@export var attack_cooldown := 1.0

const ROW_DOWN := 0
const ROW_UP := 1
const ROW_SIDE := 2
const ANIMATIONS := {
	"idle": {"start": 0, "frames": 2, "fps": 2.0},
	"walk": {"start": 2, "frames": 4, "fps": 6.0},
	"attack": {"start": 6, "frames": 2, "fps": 3.0},
}
const TEXTURES := {
	"normal": preload("res://art/zombie.png"),
	"runner": preload("res://art/runner.png"),
	"brute": preload("res://art/brute.png"),
}
const FLASH_SHADER := preload("res://shaders/flash.gdshader")

@onready var sprite: Sprite2D = $Sprite

var state := State.IDLE
var target: Node2D = null
var health: HealthComponent
var _row := ROW_DOWN
var _time := 0.0
var _cooldown := 0.0
var _knockback := Vector2.ZERO
var _material: ShaderMaterial
var _blood: CPUParticles2D
var _stuck_time := 0.0
var _detour := 0.0
var _detour_side := 1.0
var hunting := false
var _last_hit := Vector2.RIGHT
var _drop_chance := 0.25
var _knock_resist := 1.0


func _ready() -> void:
	_apply_kind()
	health = HealthComponent.new()
	health.max_health = max_health
	add_child(health)
	health.died.connect(_on_died)

	_material = ShaderMaterial.new()
	_material.shader = FLASH_SHADER
	sprite.material = _material

	_blood = _make_blood()
	add_child(_blood)


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return

	if target == null:
		target = get_tree().get_first_node_in_group("player")
		if target == null:
			return
	if target.get("dead") == true:
		state = State.IDLE
		velocity = Vector2.ZERO
		_update_animation(delta)
		return

	var distance := global_position.distance_to(target.global_position)

	match state:
		State.IDLE:
			velocity = Vector2.ZERO
			if hunting or (distance < detect_range and _can_see_target()):
				state = State.CHASE
				_growl()
		State.CHASE:
			if distance > lose_range and not hunting:
				state = State.IDLE
			elif distance <= attack_range:
				state = State.ATTACK
				_cooldown = 0.3
			else:
				var way := global_position.direction_to(target.global_position)
				if _detour > 0.0:
					_detour -= delta
					way = way.rotated(_detour_side * PI / 2.0)
				velocity = way * speed
		State.ATTACK:
			velocity = Vector2.ZERO
			if distance > attack_range * 1.5:
				state = State.CHASE
			else:
				_cooldown -= delta
				if _cooldown <= 0.0:
					_cooldown = attack_cooldown
					if _can_see_target() and target.has_method("take_damage"):
						target.take_damage(damage)

	velocity += _knockback
	_knockback = _knockback.move_toward(Vector2.ZERO, 300.0 * delta)
	var before := global_position
	move_and_slide()
	_check_stuck(before, delta)
	_keep_on_map()
	_update_animation(delta)


func take_damage(amount: int, hit_direction := Vector2.ZERO) -> void:
	if state == State.DEAD:
		return
	_last_hit = hit_direction
	Sfx.play_at("hit", global_position, -4.0, 1.0, 0.1)
	_knockback = hit_direction * 70.0 * _knock_resist
	_cooldown = maxf(_cooldown, 0.4)
	if state == State.IDLE:
		state = State.CHASE
	_material.set_shader_parameter("flash", 1.0)
	create_tween().tween_property(_material, "shader_parameter/flash", 0.0, 0.12)
	_blood.direction = hit_direction if hit_direction != Vector2.ZERO else Vector2.RIGHT
	_blood.restart()
	_blood.emitting = true
	health.take_damage(amount)


func _on_died() -> void:
	state = State.DEAD
	Sfx.play_at("roar" if kind == "brute" else "zdie", global_position, 0.0, 1.0, 0.1)
	velocity = Vector2.ZERO
	$CollisionShape2D.set_deferred("disabled", true)
	sprite.frame_coords = Vector2i(0, ROW_DOWN)
	var fall := 1.0 if _last_hit.x >= 0.0 else -1.0
	var tween := create_tween()
	tween.tween_property(sprite, "rotation", fall * PI / 2.0, 0.25)
	tween.tween_interval(2.0)
	tween.tween_property(self, "modulate:a", 0.0, 1.0)
	tween.tween_callback(queue_free)
	if randf() < _drop_chance:
		_drop_loot.call_deferred()


func _check_stuck(before: Vector2, delta: float) -> void:
	if state != State.CHASE or _detour > 0.0:
		_stuck_time = 0.0
		return
	if global_position.distance_to(before) < speed * delta * 0.3:
		_stuck_time += delta
	else:
		_stuck_time = 0.0
	if _stuck_time > 0.5:
		_stuck_time = 0.0
		_detour = 1.2
		_detour_side = 1.0 if randf() < 0.5 else -1.0


func _keep_on_map() -> void:
	var inside := Vector2(clampf(global_position.x, 16.0, 1264.0), clampf(global_position.y, 16.0, 752.0))
	if inside != global_position:
		global_position = inside


func hunt() -> void:
	if state != State.DEAD:
		hunting = true


func _growl() -> void:
	if kind == "brute":
		Sfx.play_at("roar", global_position, -2.0)
	else:
		Sfx.play_at("growl" + str(randi_range(1, 3)), global_position, -3.0, 1.0, 0.1)


func _apply_kind() -> void:
	sprite.texture = TEXTURES[kind]
	match kind:
		"runner":
			max_health = 40
			speed = 80.0
			damage = 8
			detect_range = 170.0
			attack_cooldown = 0.8
			_drop_chance = 0.15
		"brute":
			max_health = 300
			speed = 26.0
			damage = 25
			detect_range = 140.0
			attack_range = 20.0
			attack_cooldown = 1.6
			_drop_chance = 0.6
			_knock_resist = 0.25
			sprite.offset = Vector2(0, -19)
			$Shadow.scale = Vector2(1.4, 1.4)
			var bigger := RectangleShape2D.new()
			bigger.size = Vector2(16, 10)
			$CollisionShape2D.shape = bigger
			$CollisionShape2D.position = Vector2(0, -5)


func _drop_loot() -> void:
	var pickup := Pickup.new()
	var roll := randf()
	if roll < 0.55:
		pickup.kind = "ammo"
	elif roll < 0.8:
		pickup.kind = "medkit"
	else:
		pickup.kind = "food"
	pickup.lifetime = 20.0
	get_tree().current_scene.get_node("Loot").add_child(pickup)
	pickup.global_position = global_position


func _make_blood() -> CPUParticles2D:
	var puff := CPUParticles2D.new()
	puff.emitting = false
	puff.one_shot = true
	puff.explosiveness = 1.0
	puff.amount = 10
	puff.lifetime = 0.35
	puff.local_coords = false
	puff.position = Vector2(0, -14)
	puff.spread = 35.0
	puff.gravity = Vector2.ZERO
	puff.initial_velocity_min = 40.0
	puff.initial_velocity_max = 100.0
	puff.scale_amount_min = 1.0
	puff.scale_amount_max = 2.0
	puff.color = Color("8a1c27")
	return puff


func _can_see_target() -> bool:
	var from := global_position + Vector2(0, -6)
	var to := target.global_position + Vector2(0, -6)
	var query := PhysicsRayQueryParameters2D.create(from, to, 1)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _update_animation(delta: float) -> void:
	var animation := "idle"
	if state == State.ATTACK:
		animation = "attack"
	elif state == State.CHASE:
		animation = "walk"

	if state != State.IDLE:
		var look := target.global_position - global_position
		if absf(look.x) >= absf(look.y):
			_row = ROW_SIDE
			sprite.flip_h = look.x < 0.0
		else:
			_row = ROW_DOWN if look.y > 0.0 else ROW_UP
			sprite.flip_h = false

	var data: Dictionary = ANIMATIONS[animation]
	_time += delta
	var index := int(_time * data["fps"]) % int(data["frames"])
	sprite.frame_coords = Vector2i(data["start"] + index, _row)
