extends CharacterBody2D # a body that moves and bumps into walls

enum State { IDLE, CHASE, ATTACK, DEAD } # the moods of a zombie (NEW: DEAD)

@export var max_health := 100 # NEW: shots needed = health / gun damage
@export var speed := 38.0 # walking speed (Jeet walks at 70)
@export var detect_range := 110.0 # notices Jeet inside this distance
@export var lose_range := 180.0 # gives up beyond this distance
@export var attack_range := 16.0 # close enough to hit
@export var damage := 10 # damage per hit
@export var attack_cooldown := 1.0 # seconds between hits

const ROW_DOWN := 0 # front
const ROW_UP := 1 # back
const ROW_SIDE := 2 # side
const ANIMATIONS := {
	"idle": {"start": 0, "frames": 2, "fps": 2.0},
	"walk": {"start": 2, "frames": 4, "fps": 6.0},
	"attack": {"start": 6, "frames": 2, "fps": 3.0},
}
const FLASH_SHADER := preload("res://shaders/flash.gdshader") # NEW: white hit flash

@onready var sprite: Sprite2D = $Sprite

var state := State.IDLE # current mood
var target: Node2D = null # Jeet
var health: HealthComponent # NEW: the reusable health piece
var _row := ROW_DOWN
var _time := 0.0
var _cooldown := 0.0 # countdown to the next hit
var _knockback := Vector2.ZERO # NEW: push from being shot
var _material: ShaderMaterial # NEW
var _blood: CPUParticles2D # NEW
var _last_hit := Vector2.RIGHT # NEW: direction of the last shot


func _ready() -> void: # NEW: runs once when the zombie appears
	health = HealthComponent.new() # make the health piece...
	health.max_health = max_health
	add_child(health) # ...and attach it to this zombie
	health.died.connect(_on_died) # when health hits 0, run _on_died

	_material = ShaderMaterial.new() # each zombie gets its own flash material
	_material.shader = FLASH_SHADER
	sprite.material = _material

	_blood = _make_blood()
	add_child(_blood)


func _physics_process(delta: float) -> void: # runs 60 times a second
	if state == State.DEAD: # NEW: dead zombies do nothing
		return

	if target == null: # find Jeet by his "player" name tag
		target = get_tree().get_first_node_in_group("player")
		if target == null:
			return

	var distance := global_position.distance_to(target.global_position)

	match state: # do something depending on the mood
		State.IDLE:
			velocity = Vector2.ZERO # stand still
			if distance < detect_range and _can_see_target():
				state = State.CHASE
		State.CHASE:
			if distance > lose_range:
				state = State.IDLE # lost him
			elif distance <= attack_range:
				state = State.ATTACK
				_cooldown = 0.3 # tiny wind-up before the first hit
			else:
				velocity = global_position.direction_to(target.global_position) * speed
		State.ATTACK:
			velocity = Vector2.ZERO
			if distance > attack_range * 1.5:
				state = State.CHASE # he moved away
			else:
				_cooldown -= delta # count down
				if _cooldown <= 0.0:
					_cooldown = attack_cooldown
					if _can_see_target() and target.has_method("take_damage"):
						target.take_damage(damage) # hit!

	velocity += _knockback # NEW: add the push from being shot
	_knockback = _knockback.move_toward(Vector2.ZERO, 300.0 * delta) # NEW: push fades out
	move_and_slide() # move, and slide along walls
	_update_animation(delta)


# NEW: Jeet's gun calls this when a shot lands
func take_damage(amount: int, hit_direction := Vector2.ZERO) -> void:
	if state == State.DEAD:
		return
	_last_hit = hit_direction
	_knockback = hit_direction * 70.0 # shove it backwards
	_cooldown = maxf(_cooldown, 0.4) # being shot delays its next attack
	if state == State.IDLE:
		state = State.CHASE # a shot wakes it up, even from behind
	_material.set_shader_parameter("flash", 1.0) # turn white...
	create_tween().tween_property(_material, "shader_parameter/flash", 0.0, 0.12) # ...then back
	_blood.direction = hit_direction if hit_direction != Vector2.ZERO else Vector2.RIGHT
	_blood.restart() # spray blood
	_blood.emitting = true
	health.take_damage(amount) # last, because this may kill it


# NEW: runs when health reaches 0
func _on_died() -> void:
	state = State.DEAD
	velocity = Vector2.ZERO
	$CollisionShape2D.set_deferred("disabled", true) # bullets and Jeet pass through the body
	sprite.frame_coords = Vector2i(0, ROW_DOWN)
	var fall := 1.0 if _last_hit.x >= 0.0 else -1.0 # fall away from the shot
	var tween := create_tween()
	tween.tween_property(sprite, "rotation", fall * PI / 2.0, 0.25) # fall over
	tween.tween_interval(2.0) # lie there for 2 seconds
	tween.tween_property(self, "modulate:a", 0.0, 1.0) # fade away
	tween.tween_callback(queue_free) # remove the zombie from the game


# NEW: builds the blood puff once, then we reuse it for every hit
func _make_blood() -> CPUParticles2D:
	var puff := CPUParticles2D.new()
	puff.emitting = false
	puff.one_shot = true
	puff.explosiveness = 1.0 # all bits at once
	puff.amount = 10
	puff.lifetime = 0.35
	puff.local_coords = false # bits stay in the world instead of following the zombie
	puff.position = Vector2(0, -14)
	puff.spread = 35.0
	puff.gravity = Vector2.ZERO
	puff.initial_velocity_min = 40.0
	puff.initial_velocity_max = 100.0
	puff.scale_amount_min = 1.0
	puff.scale_amount_max = 2.0
	puff.color = Color("8a1c27")
	return puff


# draws an invisible line to Jeet. If a wall is in the way, the zombie can't see him
func _can_see_target() -> bool:
	var from := global_position + Vector2(0, -6)
	var to := target.global_position + Vector2(0, -6)
	var query := PhysicsRayQueryParameters2D.create(from, to, 1) # 1 = walls only
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _update_animation(delta: float) -> void:
	var animation := "idle"
	if state == State.ATTACK:
		animation = "attack"
	elif state == State.CHASE:
		animation = "walk"

	if state != State.IDLE: # face Jeet
		var look := target.global_position - global_position
		if absf(look.x) >= absf(look.y):
			_row = ROW_SIDE
			sprite.flip_h = look.x < 0.0
		else:
			_row = ROW_DOWN if look.y > 0.0 else ROW_UP
			sprite.flip_h = false

	var data: Dictionary = ANIMATIONS[animation]
	_time += delta
	var index := int(_time * data["fps"]) % int(data["frames"]) # which pose now
	sprite.frame_coords = Vector2i(data["start"] + index, _row)
