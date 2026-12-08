extends CharacterBody2D # this script controls a movable body

signal notice(text: String) # announcement for the HUD: "+12 AMMO" etc.
signal died # announcement: Jeet died

@export var walk_speed := 70.0 # walking speed
@export var run_speed := 125.0 # running speed
@export var acceleration := 900.0 # how fast he speeds up and stops
@export var max_health := 100 # NEW: Jeet's health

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

const CROSSHAIR := preload("res://art/crosshair.png") # the aiming cursor

@onready var sprite: Sprite2D = $Sprite # grabs the Sprite node
@onready var gun = $Gun # grabs the Gun node
@onready var camera: Camera2D = $Camera2D # for the shake

var health: HealthComponent # NEW: the reusable health piece
var dead := false # NEW: true after Jeet dies
var _row := ROW_DOWN # direction he faces now
var _animation := "idle" # what he is doing now
var _time := 0.0 # timer for animation
var _aim := Vector2.DOWN # direction from Jeet to the mouse
var _invulnerable := 0.0 # NEW: short protection after being hit


var _tag: Label # the floating name


func _ready() -> void: # runs once at start
	Sfx.init() # start the sound system
	_make_nametag() # the floating "JEET" above his head
	add_to_group("player") # name tag so zombies can find him
	health = HealthComponent.new() # NEW: same piece the zombies use
	health.max_health = max_health
	add_child(health)
	health.died.connect(_on_died)
	Input.set_custom_mouse_cursor(CROSSHAIR, Input.CURSOR_ARROW, Vector2(16, 16)) # crosshair
	gun.fired.connect(_on_gun_fired) # when the gun fires, run _on_gun_fired
	gun.out_of_ammo.connect(func(): notice.emit("NO AMMO")) # NEW: tell the HUD


func take_damage(amount: int) -> void: # zombies call this when they hit Jeet
	if dead or _invulnerable > 0.0:
		return
	Sfx.play("hurt", 0.0, 1.0, 0.05)
	_invulnerable = 0.25 # can't be hit again for a moment
	sprite.modulate = Color(1.0, 0.3, 0.3) # turn him red
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.25) # fade back to normal
	camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 3.0 # bigger jolt
	create_tween().tween_property(camera, "offset", Vector2.ZERO, 0.15)
	health.take_damage(amount) # last, because this may kill him


# A pickup calls this. Returns true if Jeet took it, false if he did not need it.
func collect(kind: String, amount: int) -> bool:
	match kind:
		"ammo":
			if gun.reserve >= gun.max_reserve:
				return false # carrying the maximum already
			gun.add_ammo(amount)
			notice.emit("+%d AMMO" % amount)
		"medkit", "food":
			if health.health >= health.max_health:
				return false # no need, leave it for later
			health.heal(amount)
			notice.emit("+%d HEALTH" % amount)
		"upgrade":
			gun.upgrade(amount)
			notice.emit("WEAPON UPGRADE! DAMAGE %d" % gun.damage)
	return true


func _unhandled_input(event: InputEvent) -> void: # NEW: runs for key presses
	if dead:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		gun.reload() # R = reload
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		gun.aim(_aim) # NEW: a quick click always counts, even between two frames
		gun.try_fire()


func _physics_process(delta: float) -> void: # runs 60 times a second
	if dead: # NEW: a dead Jeet does nothing
		velocity = Vector2.ZERO
		return
	_invulnerable = maxf(_invulnerable - delta, 0.0) # NEW

	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down") # keys pressed
	var speed := run_speed if Input.is_action_pressed("run") else walk_speed # Shift = run
	velocity = velocity.move_toward(input * speed, acceleration * delta) # smooth speed change
	move_and_slide() # move, and slide along walls

	var to_mouse := get_global_mouse_position() - (global_position + Vector2(0, -14)) # chest to mouse
	if to_mouse.length() > 4.0: # ignore when the mouse is right on him
		_aim = to_mouse.normalized()
	gun.aim(_aim) # point the gun
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): # left click held
		gun.try_fire() # shoot (the gun decides if it is ready)

	_update_animation(input, delta)


func _on_died() -> void: # NEW: runs when health reaches 0
	dead = true
	if _tag:
		_tag.hide()
	Sfx.play("death")
	gun.hide()
	var tween := create_tween()
	tween.tween_property(sprite, "rotation", PI / 2.0, 0.3) # fall over
	Input.set_custom_mouse_cursor(null) # normal mouse arrow back, for the menu buttons
	died.emit() # tell the HUD


func _on_gun_fired(_direction: Vector2) -> void: # runs every shot
	camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 1.5 # little jolt
	create_tween().tween_property(camera, "offset", Vector2.ZERO, 0.08) # settle back


func _update_animation(input: Vector2, delta: float) -> void:
	var next := "idle" # standing unless moving
	if input != Vector2.ZERO and get_real_velocity().length() > 5.0: # really moving?
		next = "run" if Input.is_action_pressed("run") else "walk"

	if absf(_aim.x) >= absf(_aim.y): # face the MOUSE, not the walking direction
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


# A small floating name above Jeet. It is a child of Jeet, so it follows him.
func _make_nametag() -> void:
	_tag = Label.new()
	_tag.theme = UiTheme.get_theme() # pixel font
	_tag.text = "JEET"
	_tag.add_theme_font_size_override("font_size", 8)
	_tag.add_theme_color_override("font_color", UiTheme.AMBER)
	_tag.add_theme_color_override("font_outline_color", UiTheme.OUTLINE)
	_tag.add_theme_constant_override("outline_size", 3)
	_tag.size = Vector2(40, 10)
	_tag.position = Vector2(-20, -46) # centred above his head
	_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tag.z_index = 10 # always drawn on top
	add_child(_tag)
