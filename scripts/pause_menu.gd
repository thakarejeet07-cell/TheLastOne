extends CanvasLayer
## Press ESC (or P) to pause. Add this as a node in Main.

var _root: Control
var _panel: SettingsPanel
var _menu: Control


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS # keeps working while the game is frozen
	_root = Control.new()
	_root.theme = UiTheme.get_theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.hide()
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.04, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	_menu = Control.new()
	_root.add_child(_menu)
	UiTheme.label(_menu, "PAUSED", 16, Vector2(0, 70), Vector2(480, 20), HORIZONTAL_ALIGNMENT_CENTER, UiTheme.AMBER)
	var resume := UiTheme.button(_menu, "RESUME", Vector2(180, 110), Vector2(120, 18))
	var settings := UiTheme.button(_menu, "SETTINGS", Vector2(180, 134), Vector2(120, 18))
	var quit := UiTheme.button(_menu, "MAIN MENU", Vector2(180, 158), Vector2(120, 18))
	for button in [resume, settings, quit]:
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	resume.pressed.connect(_set_paused.bind(false))
	settings.pressed.connect(func(): _menu.hide(); _panel.show())
	quit.pressed.connect(_to_main_menu)

	_panel = SettingsPanel.new()
	_panel.hide()
	_panel.closed.connect(func(): _panel.hide(); _menu.show())
	_root.add_child(_panel)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.physical_keycode != KEY_ESCAPE and event.physical_keycode != KEY_P:
		return
	var player := get_tree().get_first_node_in_group("player")
	if player and player.dead:
		return # no pausing on the game over screen
	_set_paused(not get_tree().paused)
	get_viewport().set_input_as_handled()


func _set_paused(paused: bool) -> void:
	get_tree().paused = paused
	_root.visible = paused
	_menu.show()
	_panel.hide()
	if paused:
		Input.set_custom_mouse_cursor(null) # normal arrow to click the buttons
	else:
		Input.set_custom_mouse_cursor(load("res://art/crosshair.png"), Input.CURSOR_ARROW, Vector2(16, 16))


func _to_main_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
