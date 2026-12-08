extends Node2D # a gun: it has a position and can rotate
## A hitscan gun with ammo and reloading.

signal fired(direction: Vector2) # announcement: "I just shot"
signal ammo_changed(in_magazine: int, in_reserve: int) # the HUD listens to this
signal out_of_ammo # announcement: "I tried to shoot but have nothing"

@export var damage := 34 # damage per shot (a zombie has 100 health, so 3 shots)
@export var fire_delay := 0.28 # seconds between shots
@export var max_range := 240.0 # how far the shot reaches
@export var magazine_size := 12 # bullets in one magazine
@export var max_reserve := 96 # most spare bullets Jeet can carry
@export var reload_time := 1.1 # seconds to reload

const LIGHT := preload("res://art/light.png") # soft light for the muzzle flash

@onready var gun_sprite: Sprite2D = $GunSprite # the gun picture

var ammo_in_magazine := 12 # bullets loaded right now
var reserve := 36 # spare bullets
var reloading := false # true while reloading

var _aim := Vector2.RIGHT # direction the gun points
var _cooldown := 0.0 # countdown until the next shot is allowed
var _reload_left := 0.0 # countdown until the reload ends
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
	if reloading:
		_reload_left -= delta
		if _reload_left <= 0.0:
			_finish_reload()


# The player calls this every frame: point the gun at the mouse.
func aim(direction: Vector2) -> void:
	_aim = direction
	rotation = direction.angle() # turn the gun
	gun_sprite.flip_v = direction.x < 0.0 # keep the gun upright when aiming left
	show_behind_parent = direction.y < -0.5 # aiming up: gun goes behind Jeet


func try_fire() -> void:
	if _cooldown > 0.0 or reloading:
		return # not ready yet
	if ammo_in_magazine <= 0:
		if reserve > 0:
			reload() # empty magazine: reload by itself
		else:
			_cooldown = 0.6
			Sfx.play("empty") # dry click
			out_of_ammo.emit() # nothing left at all
		return
	_cooldown = fire_delay
	ammo_in_magazine -= 1
	ammo_changed.emit(ammo_in_magazine, reserve)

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
	Sfx.play("shot", 0.0, 1.0, 0.05) # bang, with a tiny random pitch change
	fired.emit(_aim) # announce the shot
	if ammo_in_magazine == 0 and reserve > 0:
		reload() # that was the last bullet: reload by itself


func reload() -> void:
	if reloading or ammo_in_magazine >= magazine_size or reserve <= 0:
		return # already reloading, magazine full, or nothing to load
	reloading = true
	Sfx.play("reload")
	_reload_left = reload_time
	gun_sprite.modulate = Color(0.6, 0.6, 0.6) # dim the gun while reloading


func _finish_reload() -> void:
	var needed := magazine_size - ammo_in_magazine # empty slots
	var taken := mini(needed, reserve) # take what we have
	ammo_in_magazine += taken
	reserve -= taken
	reloading = false
	gun_sprite.modulate = Color.WHITE
	ammo_changed.emit(ammo_in_magazine, reserve)


# 0.0 = just started, 1.0 = done. The HUD uses this for the reload bar.
func reload_progress() -> float:
	if not reloading:
		return 1.0
	return 1.0 - _reload_left / reload_time


func add_ammo(amount: int) -> void: # a pickup calls this
	reserve = mini(reserve + amount, max_reserve)
	ammo_changed.emit(ammo_in_magazine, reserve)


func upgrade(extra_damage: int) -> void: # a weapon upgrade pickup calls this
	damage += extra_damage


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
