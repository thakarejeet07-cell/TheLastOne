extends Control
## The title screen. Built in code: background picture, title, 3 buttons.

func _ready() -> void:
	Sfx.init()
	Sfx.play_music()
	theme = UiTheme.get_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Input.set_custom_mouse_cursor(null) # normal arrow cursor in menus

	var bg := TextureRect.new()
	bg.texture = load("res://art/menu_bg.png")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var shade := ColorRect.new() # dark strip on the left so the text is easy to read
	shade.color = Color(0.02, 0.01, 0.04, 0.55)
	shade.size = Vector2(170, 180)
	add_child(shade)

	UiTheme.label(self, "THE LAST ONE", 16, Vector2(14, 34), Vector2(180, 20), HORIZONTAL_ALIGNMENT_LEFT, Color("e04650"))
	UiTheme.label(self, "JEET'S STORY", 8, Vector2(16, 58), Vector2(170, 10), HORIZONTAL_ALIGNMENT_LEFT, UiTheme.AMBER)

	var play := UiTheme.button(self, "> PLAY", Vector2(14, 84), Vector2(130, 18))
	var settings := UiTheme.button(self, "> SETTINGS", Vector2(14, 108), Vector2(130, 18))
	play.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/intro.tscn"))
	var panel := SettingsPanel.new()
	panel.hide()
	add_child(panel)
	settings.pressed.connect(func(): panel.show())
	panel.closed.connect(func(): panel.hide())
	if not OS.has_feature("web"): # a browser game cannot "quit"
		var quit := UiTheme.button(self, "> QUIT", Vector2(14, 132), Vector2(130, 18))
		quit.pressed.connect(func(): get_tree().quit())
	play.grab_focus()

	UiTheme.label(self, "WASD MOVE  MOUSE SHOOT  R RELOAD  ESC PAUSE", 8,
			Vector2(0, 258), Vector2(480, 10), HORIZONTAL_ALIGNMENT_CENTER, Color(0.7, 0.7, 0.8))
