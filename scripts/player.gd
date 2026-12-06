extends CharacterBody2D # this script controls a movable body

@export var walk_speed := 70.0 # walking speed
@export var run_speed := 125.0 # running speed
@export var acceleration := 900.0 # how fast he speeds up and stops

# which row of jeet.png to use
const ROW_DOWN := 0 # front
const ROW_UP := 1 # back
const ROW_SIDE := 2 # side

# start = first column, frames = how many, fps = speed of animation
const ANIMATIONS := {
	"idle": {"start": 0, "frames": 2, "fps": 2.0},
	"walk": {"start": 2, "frames": 4, "fps": 8.0},
	"run": {"start": 6, "frames": 4, "fps": 12.0},
}

@onready var sprite: Sprite2D = $Sprite # grabs the Sprite node

var _row := ROW_DOWN # direction he faces now
var _animation := "idle" # what he is doing now
var _time := 0.0 # timer for animation


func _ready() -> void: # runs once at start
	add_to_group("player") # name tag so zombies can find him

func take_damage(amount: int) -> void: # zombies call this when they hit him
	print("Jeet took ", amount, " damage") # real health bar comes Day 4
	sprite.modulate = Color(1.0, 0.3, 0.3) # flash red...
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.25) # ...then back to normal

func _physics_process(delta: float) -> void: # runs 60 times a second
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down") # keys pressed
	var speed := run_speed if Input.is_action_pressed("run") else walk_speed # Shift = run
	velocity = velocity.move_toward(input * speed, acceleration * delta) # smooth speed change
	move_and_slide() # move, and slide along walls
	_update_animation(input, delta)


func _update_animation(input: Vector2, delta: float) -> void:
	var next := "idle" # standing unless moving
	if input != Vector2.ZERO and get_real_velocity().length() > 5.0: # really moving?
		next = "run" if Input.is_action_pressed("run") else "walk"

	if input != Vector2.ZERO: # choose direction
		if absf(input.x) >= absf(input.y): # mostly sideways
			_row = ROW_SIDE
			sprite.flip_h = input.x < 0.0 # mirror for left
		else: # mostly up or down
			_row = ROW_DOWN if input.y > 0.0 else ROW_UP
			sprite.flip_h = false

	if next != _animation: # new action, restart timer
		_animation = next
		_time = 0.0

	var data: Dictionary = ANIMATIONS[_animation]
	_time += delta # delta = time since last tick
	var index := int(_time * data["fps"]) % int(data["frames"]) # which pose now
	sprite.frame_coords = Vector2i(data["start"] + index, _row) # show that pose
