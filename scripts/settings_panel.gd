class_name SettingsPanel
extends PanelContainer

signal closed


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visibility_changed.connect(_centre)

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
				Sfx.play("ui_move"))
		slider.drag_ended.connect(func(_changed: bool): Sfx.save_settings())
		row.add_child(slider)

	var back := UiTheme.button(box, "BACK", Vector2.ZERO, Vector2.ZERO)
	back.custom_minimum_size = Vector2(0, 16)
	back.pressed.connect(func(): closed.emit())
	_centre.call_deferred()


func _centre() -> void:
	size = Vector2.ZERO
	position = ((Vector2(480, 270) - get_combined_minimum_size()) / 2.0).round()


func _add_text(parent: Node, text: String, font_size: int, color := UiTheme.TEXT) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label
