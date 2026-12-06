extends Node2D # builds the whole street when the game starts

const MAP_SIZE := Vector2(1280, 768) # size of the ground picture
const ART := "res://art/" # folder with the pictures
const LIGHT := preload("res://art/light.png") # soft light circle
const FOG := preload("res://art/fog.png") # soft fog puff

# each row: [picture name, where, size of the solid part]
# "where" = the spot where the object touches the ground
const PROPS := [
	["building_hotel", Vector2(150, 262), Vector2(176, 84)],
	["building_meds", Vector2(400, 262), Vector2(160, 80)],
	["building_store", Vector2(880, 262), Vector2(192, 76)],
	["building_meds", Vector2(1130, 262), Vector2(160, 80)],
	["building_store", Vector2(180, 650), Vector2(192, 76)],
	["building_store", Vector2(420, 650), Vector2(192, 76)],
	["building_meds", Vector2(920, 650), Vector2(160, 80)],
	["building_meds", Vector2(1150, 650), Vector2(160, 80)],
	["car_red", Vector2(300, 352), Vector2(66, 18)],
	["car_blue", Vector2(850, 440), Vector2(66, 18)],
	["car_red", Vector2(1080, 370), Vector2(66, 18)],
	["car_blue", Vector2(610, 190), Vector2(66, 18)],
	["barrier", Vector2(596, 40), Vector2(36, 10)],
	["barrier", Vector2(640, 40), Vector2(36, 10)],
	["barrier", Vector2(684, 40), Vector2(36, 10)],
	["barrier", Vector2(30, 345), Vector2(36, 10)],
	["barrier", Vector2(30, 385), Vector2(36, 10)],
	["barrier", Vector2(30, 425), Vector2(36, 10)],
	["dumpster", Vector2(275, 262), Vector2(40, 18)],
	["dumpster", Vector2(1030, 580), Vector2(40, 18)],
	["rubble", Vector2(500, 330), Vector2(40, 14)],
	["rubble", Vector2(660, 700), Vector2(40, 14)],
	["rubble", Vector2(1230, 430), Vector2(40, 14)],
]

# where the street lamps stand
const STREETLIGHTS := [
	Vector2(250, 298), Vector2(540, 298), Vector2(740, 298), Vector2(1010, 298),
	Vector2(330, 500), Vector2(740, 500), Vector2(1100, 500),
]

# neon lights: [where, colour, size]
const NEON := [
	[Vector2(150, 232), Color("e8489a"), 0.55],
	[Vector2(400, 232), Color("52e0d6"), 0.55],
	[Vector2(880, 232), Color("f2b45a"), 0.55],
	[Vector2(850, 430), Color("ff2030"), 0.45],
]


func _ready() -> void: # runs once when the game starts
	for prop in PROPS: # go through the list above
		_add_solid(prop[0], prop[1], prop[2])
	for spot in STREETLIGHTS:
		_add_solid("streetlight", spot, Vector2(8, 6))
		_add_light(spot + Vector2(0, -12), Color("ffbf6b"), 0.85, 1.25)
	for sign_data in NEON:
		var light := _add_light(sign_data[0], sign_data[1], sign_data[2], 1.2)
		_flicker(light)
	_add_boundaries()
	_add_fog()
	_add_ash()



# makes one object: picture + invisible solid box so Jeet can't walk through
func _add_solid(art_name: String, pos: Vector2, footprint: Vector2) -> void:
	var body := StaticBody2D.new() # a solid thing that never moves
	body.position = pos

	var sprite := Sprite2D.new() # the picture
	sprite.texture = load(ART + art_name + ".png")
	sprite.offset = Vector2(0, -sprite.texture.get_height() / 2.0) # bottom edge sits on pos
	body.add_child(sprite)

	var shape := CollisionShape2D.new() # the invisible box
	var rect := RectangleShape2D.new()
	rect.size = footprint
	shape.shape = rect
	shape.position = Vector2(0, -footprint.y / 2.0)
	body.add_child(shape)
	add_child(body)


# makes one light
func _add_light(pos: Vector2, colour: Color, size: float, energy: float) -> PointLight2D:
	var light := PointLight2D.new()
	light.texture = LIGHT
	light.position = pos
	light.color = colour
	light.texture_scale = size # how big
	light.energy = energy # how bright
	add_child(light)
	return light


# makes a light flicker (tween = smooth change over time)
func _flicker(light: PointLight2D) -> void:
	var tween := light.create_tween().set_loops() # loops forever
	tween.tween_interval(randf_range(0.8, 2.5)) # wait a random time
	tween.tween_property(light, "energy", 0.2, 0.05) # dim
	tween.tween_property(light, "energy", 1.2, 0.08) # bright
	tween.tween_property(light, "energy", 0.5, 0.05)
	tween.tween_property(light, "energy", 1.2, 0.1)


# invisible walls around the map edge
func _add_boundaries() -> void:
	var walls := [
		Rect2(-20, -20, MAP_SIZE.x + 40, 20),
		Rect2(-20, MAP_SIZE.y, MAP_SIZE.x + 40, 20),
		Rect2(-20, 0, 20, MAP_SIZE.y),
		Rect2(MAP_SIZE.x, 0, 20, MAP_SIZE.y),
	]
	for wall in walls:
		var body := StaticBody2D.new()
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = wall.size
		shape.shape = rect
		shape.position = wall.get_center()
		body.add_child(shape)
		add_child(body)


func _add_fog() -> void:
	var fog := _make_particles(18, 20.0) # 18 puffs
	fog.texture = FOG
	fog.scale_amount_min = 1.0
	fog.scale_amount_max = 2.2
	fog.initial_velocity_min = 3.0
	fog.initial_velocity_max = 9.0
	fog.direction = Vector2.RIGHT # drifts right
	fog.spread = 10.0


func _add_ash() -> void:
	var ash := _make_particles(220, 9.0) # 220 tiny specks
	ash.color = Color(0.8, 0.8, 0.85, 0.6)
	ash.initial_velocity_min = 5.0
	ash.initial_velocity_max = 16.0
	ash.direction = Vector2(0.5, 1.0) # falls slowly
	ash.spread = 25.0


# shared helper that makes drifting particles over the whole map
func _make_particles(amount: int, lifetime: float) -> CPUParticles2D:
	var particles := CPUParticles2D.new()
	particles.amount = amount
	particles.lifetime = lifetime
	particles.preprocess = lifetime # already floating at start
	particles.position = MAP_SIZE / 2.0
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.emission_rect_extents = MAP_SIZE / 2.0
	particles.gravity = Vector2.ZERO
	particles.z_index = 10 # drawn above everything
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	particles.color_ramp = fade
	add_child(particles)
	return particles
