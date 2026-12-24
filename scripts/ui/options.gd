extends CanvasLayer
# Sound settings and the credits, over any screen: O opens it, O or Esc closes it. The game waits meanwhile.
#   Up / Down  choose      Left / Right  softer, louder      or click
# F11, or Cmd + F (Ctrl + F), switches full screen on and off at any time.

const UI = preload("res://scripts/ui/ui_theme.gd")
const Sound = preload("res://scripts/core/sound.gd")
const SIZE := Vector2(300, 190)
const ROWS := ["Music", "Sounds", "Voices"]
const CREDITS := ["Music by Chris \"Torone\" CB (CC BY 4.0)", "Sounds: Kenney and rubberduck (CC0)", "All the names and links are in CREDITS.md."]

var is_open := false
var pick := 0
var sheet: Node2D
var _was := false                   # the game was waiting already


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	sheet = Node2D.new()
	sheet.draw.connect(_paint)
	add_child(sheet)
	visible = false


func toggle() -> void:
	is_open = not is_open
	visible = is_open
	if is_open:
		_was = get_tree().paused
		get_tree().paused = true
	else:
		get_tree().paused = _was
	Sound.ui("ui_open")
	sheet.queue_redraw()


func _corner() -> Vector2:
	return ((sheet.get_viewport_rect().size - SIZE) / 2.0).round()


func _bar(i: int) -> Rect2:
	return Rect2(_corner() + Vector2(96, 42 + i * 24), Vector2(150, 8))


func change(by: float) -> void:
	Sound.volume(ROWS[pick], Sound.volume(ROWS[pick]) + by)
	if ROWS[pick] == "Voices":
		Sound.say(["plain_f", 1.0], "a", [0, 1, 2, -1][randi() % 4], 0.0)
	else:
		Sound.ui("ui_pick")
	sheet.queue_redraw()


func _paint() -> void:
	sheet.draw_rect(Rect2(Vector2.ZERO, sheet.get_viewport_rect().size), Color(0, 0, 0, 0.55))
	var o := _corner()
	UI.draw_panel(sheet, Rect2(o, SIZE))
	UI.draw_text(sheet, "Sound", o + Vector2(0, 22), 14, UI.GOLD, SIZE.x, 1)
	for i in ROWS.size():
		var on := i == pick
		var b := _bar(i)
		UI.draw_text(sheet, ROWS[i], Vector2(o.x + 24, b.position.y + 8), 11, UI.GOLD if on else UI.PARCHMENT)
		UI.draw_bar(sheet, b.position, b.size, Sound.volume(ROWS[i]), UI.GOLD if on else UI.BRONZE)
		UI.draw_text(sheet, "%d" % roundi(Sound.volume(ROWS[i]) * 10.0), b.position + Vector2(158, 8), 10, UI.PARCHMENT)
	for i in CREDITS.size():
		UI.draw_text(sheet, CREDITS[i], o + Vector2(0, 122 + i * 12), 8, UI.DIM, SIZE.x, 1)
	UI.draw_text(sheet, "Arrows  choose and change      F11  full screen      O  close", o + Vector2(0, SIZE.y - 11), 8, UI.PARCHMENT, SIZE.x, 1)


func full_screen() -> void:
	if Engine.is_embedded_in_editor():       # inside Godot's own Game tab there is no window to enlarge
		return
	var on := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if on else DisplayServer.WINDOW_MODE_FULLSCREEN)


# Open: it takes every key and click before anybody else.
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and (event.physical_keycode == KEY_F11 or (event.physical_keycode == KEY_F and event.is_command_or_control_pressed())):
		full_screen()
		get_viewport().set_input_as_handled()
		return
	if not is_open:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in ROWS.size():
			var b := _bar(i)
			if b.grow(7).has_point(event.position):
				pick = i
				change((event.position.x - b.position.x) / b.size.x - Sound.volume(ROWS[i]))
	elif event is InputEventKey and event.pressed:
		match event.physical_keycode:
			KEY_UP, KEY_W, KEY_DOWN, KEY_S:
				pick = posmod(pick + (-1 if event.physical_keycode in [KEY_UP, KEY_W] else 1), ROWS.size())
			KEY_LEFT, KEY_A:
				change(-0.1)
			KEY_RIGHT, KEY_D:
				change(0.1)
			KEY_O, KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER:
				if not event.echo:
					toggle()
		sheet.queue_redraw()
	else:
		return
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_O:
		toggle()
		get_viewport().set_input_as_handled()
