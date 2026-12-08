extends Node2D
## Places the loot around the map. To add or move loot, edit this list.

# [kind, position]. Kinds: "ammo", "medkit", "food", "upgrade"
const LOOT := [
	["ammo", Vector2(260, 285)],
	["ammo", Vector2(1000, 490)],
	["ammo", Vector2(552, 120)],
	["ammo", Vector2(80, 600)],
	["medkit", Vector2(400, 490)],
	["medkit", Vector2(900, 285)],
	["food", Vector2(728, 150)],
	["food", Vector2(150, 490)],
	["food", Vector2(1100, 490)],
	["upgrade", Vector2(1230, 60)], # hidden in a corner: exploring is rewarded
	["upgrade", Vector2(60, 700)],
]


func _ready() -> void:
	for entry in LOOT:
		var pickup := Pickup.new() # make a pickup...
		pickup.kind = entry[0]
		pickup.position = entry[1]
		add_child(pickup) # ...and put it in the world
