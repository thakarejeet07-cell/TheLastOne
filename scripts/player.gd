extends CharacterBody2D

signal notice(text: String)
signal died

@export var walk_speed := 70.0
@export var run_speed := 125.0
@export var acceleration := 900.0
@export var max_health := 100

const ROW_DOWN := 0
const ROW_UP := 1
const ROW_SIDE := 2

const ANIMATIONS := {
	"idle": {"start": 0, "frames": 2, "fps": 2.0},
	"walk": {"start": 2, "frames": 4, "fps": 8.0},
	"run": {"start": 6, "frames": 4, "fps": 12.0},
}

const CROSSHAIR := preload("res://art/crosshair.png")

@onready var sprite: Sprite2D = $Sprite
@onready var gun = $Gun
@onready var camera: Camera2D = $Camera2D

var health: HealthComponent
var dead := false
var _row := ROW_DOWN
var _animation := "idle"
var _time := 0.0
var _aim := Vector2.DOWN
var _invulnerable := 0.0

var _tag: Label


func _ready() -> void:
	Sfx.init()
	_make_nametag()
	add_to_group("player")
	health = HealthComponent.new()
	health.max_health = max_health
	add_child(health)
	health.died.connect(_on_died)
	Input.set_custom_mouse_cursor(CROSSHAIR, Input.CURSOR_ARROW, Vector2(16, 16))
	gun.fired.connect(_on_gun_fired)
	gun.out_of_ammo.connect(func(): notice.emit("NO AMMO"))


func take_damage(amount: int) -> void:
	if dead or _invulnerable > 0.0:
		return
	Sfx.play("hurt", 0.0, 1.0, 0.05)
	_invulnerable = 0.25
	sprite.modulate = Color(1.0, 0.3, 0.3)
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.25)
	camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 3.0
	create_tween().tween_property(camera, "offset", Vector2.ZERO, 0.15)
	health.take_damage(amount)


func collect(kind: String, amount: int) -> bool:
	match kind:
		"ammo":
			if gun.reserve >= gun.max_reserve:
				return false
			gun.add_ammo(amount)
			notice.emit("+%d AMMO" % amount)
		"medkit", "food":
			if health.health >= health.max_health:
				return false
			health.heal(amount)
			notice.emit("+%d HEALTH" % amount)
		"upgrade":
			gun.upgrade(amount)
			notice.emit("WEAPON UPGRADE! DAMAGE %d" % gun.damage)
	return true


func _unhandled_input(event: InputEvent) -> void:
	if dead:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		gun.reload()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		gun.aim(_aim)
		gun.try_fire()


func _physics_process(delta: float) -> void:
	if dead:
		velocity = Vector2.ZERO
		return
	_invulnerable = maxf(_invulnerable - delta, 0.0)

	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var speed := run_speed if Input.is_action_pressed("run") else walk_speed
	velocity = velocity.move_toward(input * speed, acceleration * delta)
	move_and_slide()

	var to_mouse := get_global_mouse_position() - (global_position + Vector2(0, -14))
	if to_mouse.length() > 4.0:
		_aim = to_mouse.normalized()
	gun.aim(_aim)
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		gun.try_fire()

	_update_animation(input, delta)


func _on_died() -> void:
	dead = true
	if _tag:
		_tag.hide()
	Sfx.play("death")
	gun.hide()
	var tween := create_tween()
	tween.tween_property(sprite, "rotation", PI / 2.0, 0.3)
	Input.set_custom_mouse_cursor(null)
	died.emit()


func _on_gun_fired(_direction: Vector2) -> void:
	camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 1.5
	create_tween().tween_property(camera, "offset", Vector2.ZERO, 0.08)


func _update_animation(input: Vector2, delta: float) -> void:
	var next := "idle"
	if input != Vector2.ZERO and get_real_velocity().length() > 5.0:
		next = "run" if Input.is_action_pressed("run") else "walk"

	if absf(_aim.x) >= absf(_aim.y):
		_row = ROW_SIDE
		sprite.flip_h = _aim.x < 0.0
	else:
		_row = ROW_DOWN if _aim.y > 0.0 else ROW_UP
		sprite.flip_h = false

	if next != _animation:
		_animation = next
		_time = 0.0

	var data: Dictionary = ANIMATIONS[_animation]
	_time += delta
	var index := int(_time * data["fps"]) % int(data["frames"])
	sprite.frame_coords = Vector2i(data["start"] + index, _row)


func _make_nametag() -> void:
	_tag = Label.new()
	_tag.theme = UiTheme.get_theme()
	_tag.text = "JEET"
	_tag.add_theme_font_size_override("font_size", 8)
	_tag.add_theme_color_override("font_color", UiTheme.AMBER)
	_tag.add_theme_color_override("font_outline_color", UiTheme.OUTLINE)
	_tag.add_theme_constant_override("outline_size", 3)
	_tag.size = Vector2(40, 10)
	_tag.position = Vector2(-20, -46)
	_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tag.z_index = 10
	add_child(_tag)
