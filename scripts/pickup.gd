class_name Pickup
extends Area2D # an invisible zone that notices when Jeet walks into it
## Something Jeet can collect. We build it all in code, so you only choose the kind.

@export var kind := "ammo" # "ammo", "medkit", "food" or "upgrade"
@export var lifetime := 0.0 # 0 = stays forever. Loot dropped by zombies disappears after a while.

const SHEET := preload("res://art/pickups.png") # 4 icons in a row
const LIGHT := preload("res://art/light.png")
const DATA := {
	"ammo": {"frame": 0, "amount": 12, "glow": Color("f2b45a")},
	"medkit": {"frame": 1, "amount": 40, "glow": Color("ff4050")},
	"food": {"frame": 2, "amount": 15, "glow": Color("ffa040")},
	"upgrade": {"frame": 3, "amount": 8, "glow": Color("52e0d6")},
}


func _ready() -> void:
	collision_layer = 8 # layer 4: "I am a pickup"
	collision_mask = 2 # I notice layer 2: Jeet

	var shape := CollisionShape2D.new() # the invisible zone
	var circle := CircleShape2D.new()
	circle.radius = 9.0
	shape.shape = circle
	shape.position = Vector2(0, -6)
	add_child(shape)

	var halo := Sprite2D.new() # soft coloured glow under the icon
	halo.texture = LIGHT
	halo.scale = Vector2(0.14, 0.14)
	halo.position = Vector2(0, -6)
	halo.modulate = DATA[kind]["glow"]
	halo.modulate.a = 0.6
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD # glow adds light instead of covering
	halo.material = additive
	add_child(halo)

	var icon := Sprite2D.new() # the picture
	icon.texture = SHEET
	icon.hframes = 4
	icon.frame = DATA[kind]["frame"]
	icon.position = Vector2(0, -7)
	add_child(icon)

	var bob := icon.create_tween().set_loops() # float up and down forever
	bob.tween_property(icon, "position:y", -9.0, 0.6).set_trans(Tween.TRANS_SINE)
	bob.tween_property(icon, "position:y", -7.0, 0.6).set_trans(Tween.TRANS_SINE)

	if lifetime > 0.0:
		var fade := create_tween() # wait, fade out, vanish
		fade.tween_interval(maxf(lifetime - 2.0, 0.1))
		fade.tween_property(self, "modulate:a", 0.0, 2.0)
		fade.tween_callback(queue_free)


func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies(): # who is standing on me?
		if body.has_method("collect") and body.collect(kind, DATA[kind]["amount"]):
			Sfx.play("pickup")
			queue_free() # taken!
			return
