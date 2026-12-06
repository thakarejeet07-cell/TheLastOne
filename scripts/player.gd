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

const CROSSHAIR := preload("res://art/crosshair.png") # NEW: the aiming cursor

@onready var sprite: Sprite2D = $Sprite # grabs the Sprite node
@onready var gun = $Gun # NEW: grabs the Gun node
@onready var camera: Camera2D = $Camera2D # NEW: for the shooting shake

var _row := ROW_DOWN # direction he faces now
var _animation := "idle" # what he is doing now
var _time := 0.0 # timer for animation
var _aim := Vector2.DOWN # NEW: direction from Jeet to the mouse


func _ready() -> void: # runs once at start
	add_to_group("player") # name tag so zombies can find him
	Input.set_custom_mouse_cursor(CROSSHAIR, Input.CURSOR_ARROW, Vector2(16, 16)) # NEW: crosshair
	gun.fired.connect(_on_gun_fired) # NEW: when the gun fires, run _on_gun_fired


func take_damage(amount: int) -> void: # zombies call this when they hit Jeet
	print("Jeet took ", amount, " damage") # real health bar comes on Day 4
	sprite.modulate = Color(1.0, 0.3, 0.3) # turn him red
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.25) # fade back to normal


func _physics_process(delta: float) -> void: # runs 60 times a second
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down") # keys pressed
	var speed := run_speed if Input.is_action_pressed("run") else walk_speed # Shift = run
	velocity = velocity.move_toward(input * speed, acceleration * delta) # smooth speed change
	move_and_slide() # move, and slide along walls

	var to_mouse := get_global_mouse_position() - (global_position + Vector2(0, -14)) # NEW: chest to mouse
	if to_mouse.length() > 4.0: # NEW: ignore when the mouse is right on him
		_aim = to_mouse.normalized() # NEW
	gun.aim(_aim) # NEW: point the gun
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): # NEW: left click held
		gun.try_fire() # NEW: shoot (the gun decides if it is ready)

	_update_animation(input, delta)


func _on_gun_fired(_direction: Vector2) -> void: # NEW: runs every shot
	camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 1.5 # little jolt
	create_tween().tween_property(camera, "offset", Vector2.ZERO, 0.08) # settle back


func _update_animation(input: Vector2, delta: float) -> void:
	var next := "idle" # standing unless moving
	if input != Vector2.ZERO and get_real_velocity().length() > 5.0: # really moving?
		next = "run" if Input.is_action_pressed("run") else "walk"

	if absf(_aim.x) >= absf(_aim.y): # NEW: face the MOUSE now, not the walking direction
		_row = ROW_SIDE
		sprite.flip_h = _aim.x < 0.0 # mirror for left
	else: # mouse is mostly above or below
		_row = ROW_DOWN if _aim.y > 0.0 else ROW_UP
		sprite.flip_h = false

	if next != _animation: # new action, restart timer
		_animation = next
		_time = 0.0

	var data: Dictionary = ANIMATIONS[_animation]
	_time += delta # delta = time since last tick
	var index := int(_time * data["fps"]) % int(data["frames"]) # which pose now
	sprite.frame_coords = Vector2i(data["start"] + index, _row) # show that pose
