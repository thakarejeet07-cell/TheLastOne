class_name UiTheme
extends RefCounted
## The look of every menu: pixel font, dark panels, amber highlights.
## Also has small helpers so menus take few lines to build.

const FONT := preload("res://fonts/PressStart2P.ttf")
const TEXT := Color(0.88, 0.88, 0.92)
const AMBER := Color("f2b45a")
const OUTLINE := Color(0.05, 0.04, 0.08)

static var _theme: Theme


static func get_theme() -> Theme:
	if _theme:
		return _theme
	var font: FontFile = FONT
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE # sharp pixels, no blur
	font.hinting = TextServer.HINTING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED

	_theme = Theme.new()
	_theme.default_font = font
	_theme.default_font_size = 8
	_theme.set_color("font_color", "Label", TEXT)

	# buttons: invisible until hovered, then a dark red box and amber text
	_theme.set_stylebox("normal", "Button", _box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0))
	_theme.set_stylebox("hover", "Button", _box(Color(0.2, 0.07, 0.11, 0.85), Color("c8323c"), 1))
	_theme.set_stylebox("pressed", "Button", _box(Color(0.3, 0.1, 0.15, 0.95), AMBER, 1))
	_theme.set_stylebox("focus", "Button", _box(Color(0.2, 0.07, 0.11, 0.85), Color("c8323c"), 1))
	_theme.set_color("font_color", "Button", TEXT)
	_theme.set_color("font_hover_color", "Button", AMBER)
	_theme.set_color("font_pressed_color", "Button", AMBER)
	_theme.set_color("font_focus_color", "Button", AMBER)

	# panels
	_theme.set_stylebox("panel", "PanelContainer", _box(Color(0.05, 0.04, 0.09, 0.96), Color(0.55, 0.2, 0.35), 1, 10))

	# sliders
	_theme.set_stylebox("slider", "HSlider", _box(Color(0.16, 0.14, 0.22), Color(0, 0, 0, 0), 0, 0, 2))
	_theme.set_stylebox("grabber_area", "HSlider", _box(Color("c8323c"), Color(0, 0, 0, 0), 0, 0, 2))
	_theme.set_stylebox("grabber_area_highlight", "HSlider", _box(AMBER, Color(0, 0, 0, 0), 0, 0, 2))
	var knob := _knob(AMBER)
	_theme.set_icon("grabber", "HSlider", knob)
	_theme.set_icon("grabber_highlight", "HSlider", knob)
	_theme.set_icon("grabber_disabled", "HSlider", knob)
	return _theme


# Makes a label with the outline already set up.
static func label(parent: Node, text: String, size: int, pos: Vector2, box := Vector2.ZERO,
		align := HORIZONTAL_ALIGNMENT_LEFT, color := TEXT) -> Label:
	var node := Label.new()
	node.text = text
	node.position = pos
	if box != Vector2.ZERO:
		node.size = box
	node.horizontal_alignment = align
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	node.add_theme_color_override("font_outline_color", OUTLINE)
	node.add_theme_constant_override("outline_size", 2)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node


# Makes a menu button with hover and click sounds.
static func button(parent: Node, text: String, pos: Vector2, box: Vector2, size := 8) -> Button:
	var node := Button.new()
	node.text = text
	node.position = pos
	node.size = box
	node.alignment = HORIZONTAL_ALIGNMENT_LEFT
	node.add_theme_font_size_override("font_size", size)
	node.process_mode = Node.PROCESS_MODE_ALWAYS
	node.mouse_entered.connect(func(): Sfx.play("ui_move", -6.0))
	node.pressed.connect(func(): Sfx.play("ui_click"))
	parent.add_child(node)
	return node


static func _box(fill: Color, border: Color, border_width: int, margin := 4, track := 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_content_margin_all(margin)
	if track > 0:
		box.content_margin_top = track
		box.content_margin_bottom = track
	return box


static func _knob(color: Color) -> ImageTexture:
	var image := Image.create(5, 11, false, Image.FORMAT_RGBA8)
	image.fill(color)
	return ImageTexture.create_from_image(image)
