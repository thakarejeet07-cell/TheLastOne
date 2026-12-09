class_name SettingsPanel
extends PanelContainer
## A small window with three volume sliders. The main menu and the pause menu both use it.

signal closed # announcement: "the player pressed BACK"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # must work while the game is paused
	visibility_changed.connect(_centre) # centre it every time it is shown

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	_add_text(box, "SETTINGS", 16, UiTheme.AMBER)

	for entry in [["MASTER", "master"], ["MUSIC", "music"], ["SOUND FX", "sfx"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		box.add_child(row)
		var name_label := _add_text(row, entry[0], 8)
		name_label.custom_minimum_size = Vector2(72, 0)
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = Sfx.get_volume(entry[1])
		slider.custom_minimum_size = Vector2(120, 12)
		slider.value_changed.connect(func(value: float):
			Sfx.set_volume(entry[1], value)
			if entry[1] == "sfx":
				Sfx.play("ui_move")) # a little sound so you can hear the new volume
		slider.drag_ended.connect(func(_changed: bool): Sfx.save_settings()) # remember the choice
		row.add_child(slider)

	var back := UiTheme.button(box, "BACK", Vector2.ZERO, Vector2.ZERO)
	back.custom_minimum_size = Vector2(0, 16)
	back.pressed.connect(func(): closed.emit())
	_centre.call_deferred()


# Puts the window in the middle of the 480 x 270 screen. Done after the size is known.
func _centre() -> void:
	size = Vector2.ZERO # shrink to fit the contents
	position = ((Vector2(480, 270) - get_combined_minimum_size()) / 2.0).round()


func _add_text(parent: Node, text: String, font_size: int, color := UiTheme.TEXT) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label
