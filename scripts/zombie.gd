extends CharacterBody2D # a body that moves and bumps into walls

enum State { IDLE, CHASE, ATTACK } # the 3 moods of a zombie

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

@onready var sprite: Sprite2D = $Sprite

var state := State.IDLE # current mood
var target: Node2D = null # Jeet
var _row := ROW_DOWN
var _time := 0.0
var _cooldown := 0.0 # countdown to the next hit


func _physics_process(delta: float) -> void: # runs 60 times a second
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

	move_and_slide() # move, and slide along walls
	_update_animation(delta)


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
