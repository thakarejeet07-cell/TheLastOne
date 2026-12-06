extends Node2D # a gun: it has a position and can rotate
## A hitscan gun: the shot hits instantly along a line.

signal fired(direction: Vector2) # announcement: "I just shot"

@export var damage := 34 # damage per shot (zombie has 100 health, so 3 shots)
@export var fire_delay := 0.28 # seconds between shots
@export var max_range := 240.0 # how far the shot reaches

const LIGHT := preload("res://art/light.png") # soft light for the muzzle flash

@onready var gun_sprite: Sprite2D = $GunSprite # the gun picture

var _aim := Vector2.RIGHT # direction the gun points
var _cooldown := 0.0 # countdown until the next shot is allowed
var _tracer: Line2D # the thin yellow line you see for a moment
var _tracer_tween: Tween
var _flash: PointLight2D # the little light at the gun's mouth


func _ready() -> void:
	# We build these two in code, so you have fewer nodes to click together.
	_tracer = Line2D.new()
	_tracer.width = 1.0
	_tracer.default_color = Color(1.0, 0.9, 0.55)
	_tracer.top_level = true # use world positions, ignore the gun's rotation
	_tracer.z_index = 5 # draw above things
	_tracer.hide()
	add_child(_tracer)

	_flash = PointLight2D.new()
	_flash.texture = LIGHT
	_flash.color = Color(1.0, 0.8, 0.5)
	_flash.texture_scale = 0.6
	_flash.energy = 0.0 # off until we shoot
	_flash.position = Vector2(13, 0) # at the gun's mouth
	add_child(_flash)


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0) # count down to zero


# The player calls this every frame: point the gun at the mouse.
func aim(direction: Vector2) -> void:
	_aim = direction
	rotation = direction.angle() # turn the gun
	gun_sprite.flip_v = direction.x < 0.0 # keep the gun upright when aiming left
	show_behind_parent = direction.y < -0.5 # aiming up: gun goes behind Jeet


func try_fire() -> void:
	if _cooldown > 0.0:
		return # not ready yet
	_cooldown = fire_delay

	# The line runs at feet height, where walls and zombies have their solid boxes.
	var origin := global_position + Vector2(0, 10)
	var end := origin + _aim * max_range
	var query := PhysicsRayQueryParameters2D.create(origin, end, 5) # 5 = walls (1) + zombies (3)
	var hit := get_world_2d().direct_space_state.intersect_ray(query) # shoot the line

	var hit_point := end # if nothing is hit, the shot goes to max range
	if not hit.is_empty():
		hit_point = hit["position"]
		var victim: Object = hit["collider"] # what we hit
		if victim.has_method("take_damage"):
			victim.take_damage(damage, _aim) # zombie: hurt it

	_show_tracer(global_position + _aim * 12.0, hit_point + Vector2(0, -10))
	_show_flash()
	fired.emit(_aim) # announce the shot


func _show_tracer(from: Vector2, to: Vector2) -> void:
	_tracer.clear_points()
	_tracer.add_point(from)
	_tracer.add_point(to)
	_tracer.modulate.a = 1.0 # fully visible
	_tracer.show()
	if _tracer_tween:
		_tracer_tween.kill() # stop the old fade
	_tracer_tween = create_tween()
	_tracer_tween.tween_property(_tracer, "modulate:a", 0.0, 0.08) # fade out quickly
	_tracer_tween.tween_callback(_tracer.hide)


func _show_flash() -> void:
	_flash.energy = 1.4 # bright...
	create_tween().tween_property(_flash, "energy", 0.0, 0.07) # ...then off
