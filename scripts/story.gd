extends CanvasLayer
## The story: phone messages, notes lying around the map, and the ending.
## Add this as a node in Main. It listens to the waves, like the HUD does.

const NOTES := [
	{"pos": Vector2(1200, 80), "from": "LAB NOTE",
	"text": "SUBJECT J.T. SHOWS NO SYMPTOMS. IMMUNE. DO NOT LET HIM LEAVE THE CITY."},
	{"pos": Vector2(95, 690), "from": "TORN PAGE",
	"text": "THE RADIO TOWER IS STILL ON. SOMEONE IS CALLING THE ZOMBIES TO ONE PLACE. THE PLACE IS HIM."},
]
const MESSAGES := {
	"start": ["UNKNOWN", "STAY ALIVE. THEY SMELL YOU. THE STREETS WILL FILL UP."],
	"wave_2": ["MAA", "BETA, WE LEFT THE CITY. DON'T COME LOOKING FOR US. BE SAFE."],
	"wave_4": ["UNKNOWN", "YOU WERE NEVER BITTEN, WERE YOU? THAT IS WHY THEY KEEP COMING."],
	"end": ["UNKNOWN", "WELL DONE JEET. NOW COME TO THE CRIB. I WILL TELL YOU WHAT YOU REALLY ARE."],
}

var _player: Node2D
var _box: ColorRect
var _from: Label
var _body: Label
var _queue: Array = []
var _busy := false
var _read := {}


func _ready() -> void:
	layer = 11
	_build()
	_connect.call_deferred()
	Sfx.play_music()


func _process(_delta: float) -> void:
	if _player == null:
		return
	for index in NOTES.size(): # is Jeet standing next to a note?
		if not _read.has(index) and _player.global_position.distance_to(NOTES[index]["pos"]) < 22.0:
			_read[index] = true
			_say(NOTES[index]["from"], NOTES[index]["text"])
			if _read.size() == NOTES.size():
				_say("JEET", "TWO NOTES. SO THAT'S WHY. I HAVE TO GET TO THE CRIB.")


func _connect() -> void:
	_player = get_tree().get_first_node_in_group("player")
	var waves := get_tree().get_first_node_in_group("waves")
	waves.wave_started.connect(_on_wave_started)
	waves.all_waves_cleared.connect(func(): _say(MESSAGES["end"][0], MESSAGES["end"][1]))
	_place_notes()
	await get_tree().create_timer(1.5).timeout
	_say(MESSAGES["start"][0], MESSAGES["start"][1])


func _on_wave_started(number: int, _total: int) -> void:
	if MESSAGES.has("wave_%d" % number):
		_say(MESSAGES["wave_%d" % number][0], MESSAGES["wave_%d" % number][1])


# little "?" signs in the world so notes can be found
func _place_notes() -> void:
	for note in NOTES:
		var mark := Label.new()
		mark.theme = UiTheme.get_theme()
		mark.text = "?"
		mark.add_theme_font_size_override("font_size", 10)
		mark.add_theme_color_override("font_color", UiTheme.AMBER)
		mark.add_theme_color_override("font_outline_color", UiTheme.OUTLINE)
		mark.add_theme_constant_override("outline_size", 3)
		mark.position = note["pos"] - Vector2(4, 22)
		mark.z_index = 5
		get_parent().add_child(mark)
		var tween := mark.create_tween().set_loops()
		tween.tween_property(mark, "position:y", mark.position.y - 3, 0.6)
		tween.tween_property(mark, "position:y", mark.position.y, 0.6)


func _say(from: String, text: String) -> void:
	_queue.append([from, text])
	if not _busy:
		_show_next()


func _show_next() -> void:
	_busy = true
	while not _queue.is_empty():
		var message: Array = _queue.pop_front()
		_from.text = message[0]
		_body.text = message[1]
		_body.visible_characters = 0
		_box.show()
		Sfx.play("phone")
		for i in message[1].length():
			_body.visible_characters = i + 1
			if i % 2 == 0:
				Sfx.play("type", -12.0, 1.2, 0.1)
			await get_tree().create_timer(0.03).timeout
		await get_tree().create_timer(3.5).timeout
	_box.hide()
	_busy = false


func _build() -> void:
	var root := Control.new()
	root.theme = UiTheme.get_theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_box = ColorRect.new()
	_box.color = Color(0.05, 0.04, 0.09, 0.9)
	_box.position = Vector2(110, 176)
	_box.size = Vector2(260, 50)
	_box.hide()
	root.add_child(_box)
	_from = UiTheme.label(_box, "", 8, Vector2(6, 5), Vector2(248, 10), HORIZONTAL_ALIGNMENT_LEFT, UiTheme.AMBER)
	_body = UiTheme.label(_box, "", 8, Vector2(6, 18), Vector2(248, 30))
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD
