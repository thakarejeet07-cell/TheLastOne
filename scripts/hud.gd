extends CanvasLayer # a layer that stays on the screen, above the game
## The on-screen display: health, ammo, wave, messages, game over and victory.
## Everything is built in code, so you only add one node and attach this script.

const OUTLINE := Color(0.05, 0.04, 0.08)

var _player: Node
var _gun: Node
var _waves: Node
var _hp_fill: ColorRect
var _hp_label: Label
var _ammo_label: Label
var _reload_bar: ColorRect
var _wave_label: Label
var _count_label: Label
var _notice: Label
var _banner: Label
var _end_panel: ColorRect
var _end_title: Label
var _end_text: Label
var _arrow: Polygon2D # points at the nearest zombie when few are left
var _danger: ColorRect
var _low_health := false
var _remaining := 0
var _notice_tween: Tween
var _banner_tween: Tween


func _ready() -> void:
	layer = 10
	_build()
	_connect_everything.call_deferred() # wait until Jeet and the waves exist


func _process(_delta: float) -> void:
	_update_arrow()
	if _danger:
		var pulse := 0.12 + 0.06 * sin(Time.get_ticks_msec() * 0.008)
		_danger.color.a = pulse if _low_health else 0.0
	if _gun and _gun.reloading: # show the reload bar filling up
		_reload_bar.size.x = 70.0 * _gun.reload_progress()
	elif _reload_bar:
		_reload_bar.size.x = 0.0


# Puts the arrow on the screen edge, pointing at the closest zombie that is off screen.
func _update_arrow() -> void:
	_arrow.hide()
	if _player == null or _player.dead or _remaining == 0 or _remaining > 3:
		return
	var enemies := get_tree().current_scene.get_node_or_null("Enemies")
	if enemies == null:
		return
	var closest: Node2D = null
	for zombie in enemies.get_children():
		if zombie.has_method("hunt") and zombie.state != zombie.State.DEAD and (closest == null or zombie.global_position.distance_to(_player.global_position) < closest.global_position.distance_to(_player.global_position)):
			closest = zombie
	if closest == null:
		return
	var screen_pos: Vector2 = get_viewport().get_canvas_transform() * closest.global_position
	var screen := Rect2(Vector2.ZERO, Vector2(480, 270))
	if screen.grow(-10).has_point(screen_pos):
		return # already visible, no arrow needed
	var middle := screen.size / 2.0
	var direction := (screen_pos - middle).normalized()
	var scale_to_edge := minf((middle.x - 14.0) / maxf(absf(direction.x), 0.001), (middle.y - 14.0) / maxf(absf(direction.y), 0.001))
	_arrow.position = middle + direction * scale_to_edge
	_arrow.rotation = direction.angle()
	_arrow.show()


func _connect_everything() -> void:
	_player = get_tree().get_first_node_in_group("player")
	_waves = get_tree().get_first_node_in_group("waves")
	_gun = _player.get_node("Gun")

	_player.health.health_changed.connect(_on_health_changed) # listen for health changes
	_player.notice.connect(_show_notice)
	_player.died.connect(_on_player_died)
	_gun.ammo_changed.connect(_on_ammo_changed)
	_waves.wave_started.connect(_on_wave_started)
	_waves.wave_cleared.connect(_on_wave_cleared)
	_waves.enemies_changed.connect(_on_enemies_changed)
	_waves.all_waves_cleared.connect(_on_victory)

	_on_health_changed(_player.health.health, _player.health.max_health) # show the starting numbers
	_on_ammo_changed(_gun.ammo_in_magazine, _gun.reserve)


# ---------- building the screen ----------

func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE # clicks pass through to the game
	root.theme = UiTheme.get_theme() # pixel font for everything inside
	add_child(root)

	# red screen edge when health is low (pulses in _process)
	_danger = ColorRect.new()
	_danger.color = Color(0.8, 0.0, 0.05, 0.0)
	_danger.set_anchors_preset(Control.PRESET_FULL_RECT)
	_danger.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_danger)

	# arrow at the screen edge pointing to the nearest zombie (only when 3 or fewer are left)
	_arrow = Polygon2D.new()
	_arrow.polygon = PackedVector2Array([Vector2(7, 0), Vector2(-5, -6), Vector2(-5, 6)])
	_arrow.color = Color(0.95, 0.25, 0.3)
	_arrow.hide()
	root.add_child(_arrow)

	# health bar (top left)
	var hp_back := ColorRect.new()
	hp_back.color = Color(0.05, 0.04, 0.08, 0.85)
	hp_back.position = Vector2(6, 6)
	hp_back.size = Vector2(78, 9)
	root.add_child(hp_back)
	_hp_fill = ColorRect.new()
	_hp_fill.color = Color("c8323c")
	_hp_fill.position = Vector2(8, 8)
	_hp_fill.size = Vector2(74, 5)
	root.add_child(_hp_fill)
	_hp_label = _make_label(root, "", 8, Vector2(88, 4), Vector2(80, 12), HORIZONTAL_ALIGNMENT_LEFT)

	# wave info (top centre)
	_wave_label = _make_label(root, "", 10, Vector2(140, 3), Vector2(200, 14), HORIZONTAL_ALIGNMENT_CENTER)
	_count_label = _make_label(root, "", 8, Vector2(140, 15), Vector2(200, 12), HORIZONTAL_ALIGNMENT_CENTER)

	# ammo (bottom right)
	_ammo_label = _make_label(root, "", 14, Vector2(360, 244), Vector2(114, 18), HORIZONTAL_ALIGNMENT_RIGHT)
	_reload_bar = ColorRect.new()
	_reload_bar.color = Color("f2b45a")
	_reload_bar.position = Vector2(404, 264)
	_reload_bar.size = Vector2(0, 2)
	root.add_child(_reload_bar)

	# pickup message (bottom centre) and wave banner (centre)
	_notice = _make_label(root, "", 10, Vector2(90, 210), Vector2(300, 14), HORIZONTAL_ALIGNMENT_CENTER)
	_notice.modulate.a = 0.0
	_banner = _make_label(root, "", 22, Vector2(40, 60), Vector2(400, 30), HORIZONTAL_ALIGNMENT_CENTER)
	_banner.modulate.a = 0.0

	# game over / victory screen
	_end_panel = ColorRect.new()
	_end_panel.color = Color(0.03, 0.02, 0.05, 0.8)
	_end_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_panel.visible = false
	root.add_child(_end_panel)
	_end_title = _make_label(_end_panel, "", 28, Vector2(40, 80), Vector2(400, 36), HORIZONTAL_ALIGNMENT_CENTER)
	_end_text = _make_label(_end_panel, "", 10, Vector2(40, 120), Vector2(400, 14), HORIZONTAL_ALIGNMENT_CENTER)
	var button := UiTheme.button(_end_panel, "TRY AGAIN", Vector2(170, 150), Vector2(140, 18))
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.pressed.connect(func(): get_tree().reload_current_scene()) # restart the game
	var menu_button := UiTheme.button(_end_panel, "MAIN MENU", Vector2(170, 172), Vector2(140, 18))
	menu_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/menu.tscn"))


func _make_label(parent: Node, text: String, size: int, pos: Vector2, box: Vector2, align: int) -> Label:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.size = box
	label.horizontal_alignment = align as HorizontalAlignment
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_outline_color", OUTLINE)
	label.add_theme_constant_override("outline_size", 3)
	parent.add_child(label)
	return label


# ---------- reacting to the game ----------

func _on_health_changed(current: int, maximum: int) -> void:
	_hp_fill.size.x = 74.0 * float(current) / float(maximum)
	_hp_label.text = "%d" % current
	_low_health = current > 0 and current <= maximum * 0.3


func _on_ammo_changed(in_magazine: int, in_reserve: int) -> void:
	_ammo_label.text = "%d / %d" % [in_magazine, in_reserve]


func _on_wave_started(number: int, total: int) -> void:
	_wave_label.text = "WAVE %d / %d" % [number, total]
	_show_banner("WAVE %d" % number)


func _on_wave_cleared(number: int, _total: int) -> void:
	_show_banner("WAVE %d CLEARED" % number)


func _on_enemies_changed(remaining: int) -> void:
	_remaining = remaining
	_count_label.text = "ZOMBIES: %d" % remaining


func _on_player_died() -> void:
	await get_tree().create_timer(1.2).timeout # let him fall first
	_show_end("YOU DIED", "They got you. Try again.", "TRY AGAIN")


func _on_victory() -> void:
	await get_tree().create_timer(1.5).timeout
	_show_end("YOU SURVIVED", "The streets are quiet. But who was texting me?", "PLAY AGAIN")


func _show_end(title: String, text: String, button_text: String) -> void:
	_end_title.text = title
	_end_text.text = text
	(_end_panel.get_child(2) as Button).text = button_text
	_end_panel.show()


func _show_notice(text: String) -> void:
	_notice.text = text
	_notice.modulate.a = 1.0
	if _notice_tween:
		_notice_tween.kill()
	_notice_tween = create_tween()
	_notice_tween.tween_interval(1.0)
	_notice_tween.tween_property(_notice, "modulate:a", 0.0, 0.6)


func _show_banner(text: String) -> void:
	_banner.text = text
	_banner.modulate.a = 1.0
	if _banner_tween:
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.tween_interval(1.4)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.8)
