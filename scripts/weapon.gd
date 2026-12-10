extends Node2D

signal fired(direction: Vector2)
signal ammo_changed(in_magazine: int, in_reserve: int)
signal out_of_ammo

@export var damage := 34
@export var fire_delay := 0.28
@export var max_range := 240.0
@export var magazine_size := 12
@export var max_reserve := 96
@export var reload_time := 1.1

const LIGHT := preload("res://art/light.png")

@onready var gun_sprite: Sprite2D = $GunSprite

var ammo_in_magazine := 12
var reserve := 36
var reloading := false

var _aim := Vector2.RIGHT
var _cooldown := 0.0
var _reload_left := 0.0
var _tracer: Line2D
var _tracer_tween: Tween
var _flash: PointLight2D


func _ready() -> void:
	_tracer = Line2D.new()
	_tracer.width = 1.0
	_tracer.default_color = Color(1.0, 0.9, 0.55)
	_tracer.top_level = true
	_tracer.z_index = 5
	_tracer.hide()
	add_child(_tracer)

	_flash = PointLight2D.new()
	_flash.texture = LIGHT
	_flash.color = Color(1.0, 0.8, 0.5)
	_flash.texture_scale = 0.6
	_flash.energy = 0.0
	_flash.position = Vector2(13, 0)
	add_child(_flash)


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if reloading:
		_reload_left -= delta
		if _reload_left <= 0.0:
			_finish_reload()


func aim(direction: Vector2) -> void:
	_aim = direction
	rotation = direction.angle()
	gun_sprite.flip_v = direction.x < 0.0
	show_behind_parent = direction.y < -0.5


func try_fire() -> void:
	if _cooldown > 0.0 or reloading:
		return
	if ammo_in_magazine <= 0:
		if reserve > 0:
			reload()
		else:
			_cooldown = 0.6
			Sfx.play("empty")
			out_of_ammo.emit()
		return
	_cooldown = fire_delay
	ammo_in_magazine -= 1
	ammo_changed.emit(ammo_in_magazine, reserve)

	var origin := global_position + Vector2(0, 10)
	var end := origin + _aim * max_range
	var query := PhysicsRayQueryParameters2D.create(origin, end, 5)
	var hit := get_world_2d().direct_space_state.intersect_ray(query)

	var hit_point := end
	if not hit.is_empty():
		hit_point = hit["position"]
		var victim: Object = hit["collider"]
		if victim.has_method("take_damage"):
			victim.take_damage(damage, _aim)

	_show_tracer(global_position + _aim * 12.0, hit_point + Vector2(0, -10))
	_show_flash()
	Sfx.play("shot", 0.0, 1.0, 0.05)
	fired.emit(_aim)
	if ammo_in_magazine == 0 and reserve > 0:
		reload()


func reload() -> void:
	if reloading or ammo_in_magazine >= magazine_size or reserve <= 0:
		return
	reloading = true
	Sfx.play("reload")
	_reload_left = reload_time
	gun_sprite.modulate = Color(0.6, 0.6, 0.6)


func _finish_reload() -> void:
	var needed := magazine_size - ammo_in_magazine
	var taken := mini(needed, reserve)
	ammo_in_magazine += taken
	reserve -= taken
	reloading = false
	gun_sprite.modulate = Color.WHITE
	ammo_changed.emit(ammo_in_magazine, reserve)


func reload_progress() -> float:
	if not reloading:
		return 1.0
	return 1.0 - _reload_left / reload_time


func add_ammo(amount: int) -> void:
	reserve = mini(reserve + amount, max_reserve)
	ammo_changed.emit(ammo_in_magazine, reserve)


func upgrade(extra_damage: int) -> void:
	damage += extra_damage


func _show_tracer(from: Vector2, to: Vector2) -> void:
	_tracer.clear_points()
	_tracer.add_point(from)
	_tracer.add_point(to)
	_tracer.modulate.a = 1.0
	_tracer.show()
	if _tracer_tween:
		_tracer_tween.kill()
	_tracer_tween = create_tween()
	_tracer_tween.tween_property(_tracer, "modulate:a", 0.0, 0.08)
	_tracer_tween.tween_callback(_tracer.hide)


func _show_flash() -> void:
	_flash.energy = 1.4
	create_tween().tween_property(_flash, "energy", 0.0, 0.07)
