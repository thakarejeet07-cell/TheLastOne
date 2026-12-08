extends Control
## The opening story. Text types out line by line, then a phone message arrives.
## Click or press SPACE to skip.

const LINES := [
	"DAY 3.",
	"THE SIRENS STOPPED YESTERDAY.",
	"I AM JEET THAKARE.",
	"I THINK I AM THE LAST ONE.",
]
const PHONE_FROM := "UNKNOWN NUMBER"
const PHONE_TEXT := "JEET. DON'T GO OUTSIDE.\nTHEY ARE ALREADY FOR YOU."

var _label: Label
var _going := false


func _ready() -> void:
	Sfx.init()
	Sfx.play_music()
	theme = UiTheme.get_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(black)
	_label = UiTheme.label(self, "", 10, Vector2(40, 100), Vector2(400, 70), HORIZONTAL_ALIGNMENT_CENTER)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_story()


func _unhandled_input(event: InputEvent) -> void:
	var skip: bool = event is InputEventMouseButton and event.pressed
	if event is InputEventKey and event.pressed and not event.echo:
		skip = true
	if skip:
		_start_game()


func _story() -> void:
	await get_tree().create_timer(0.8).timeout
	for line in LINES:
		await _type(_label, line)
		await get_tree().create_timer(1.1).timeout
	_label.text = ""
	Sfx.play("phone")
	_label.text = "NEW MESSAGE\nFROM: %s" % PHONE_FROM
	_label.add_theme_color_override("font_color", UiTheme.AMBER)
	await get_tree().create_timer(1.6).timeout
	_label.add_theme_color_override("font_color", UiTheme.TEXT)
	await _type(_label, PHONE_TEXT)
	await get_tree().create_timer(2.2).timeout
	_start_game()


func _type(label: Label, text: String) -> void:
	label.text = text
	label.visible_characters = 0
	for i in text.length():
		if _going:
			return
		label.visible_characters = i + 1
		if text[i] != " " and text[i] != "\n":
			Sfx.play("type", -8.0, 1.0, 0.1)
		await get_tree().create_timer(0.05).timeout


func _start_game() -> void:
	if _going:
		return
	_going = true
	get_tree().change_scene_to_file("res://scenes/main.tscn")
