extends CanvasLayer
# Settings, over any screen: the cog at the top, O or Esc opens them. The game waits meanwhile.
#   Up / Down  choose      Left / Right  change      Enter  open      or click
# F11, or Cmd + F (Ctrl + F), switches full screen on and off at any time.

const UI = preload("res://scripts/ui/ui_theme.gd")
const Sound = preload("res://scripts/core/sound.gd")
const Settings = preload("res://scripts/core/settings.gd")
const SIZE := Vector2(330, 332)
const ROW := 18.0
# [title, kind, what]   kinds: head, volume, level, switch, list, page
const ROWS := [
	["Sound", "head", ""], ["Music", "volume", "Music"], ["Sounds", "volume", "Sounds"], ["Voices", "volume", "Voices"],
	["Picture", "head", ""], ["Brightness", "level", "brightness"], ["Full screen", "switch", "full"],
	["Game", "head", ""], ["Text speed", "list", "text"], ["Battle speed", "list", "battle"], ["Quest pin", "switch", "pins"],
	["Save the game", "save", ""], ["Controls", "page", "keys"], ["Credits", "page", "credits"], ["Quit the game", "page", "quit"]]
const LISTS := {"text": Settings.TEXT, "battle": Settings.BATTLE}
const KEYS := [["Arrows or WASD", "walk, choose"], ["Up or W", "through a gate or a door"], ["E, Enter or Space", "talk, look, enter, confirm"], ["1 to 6", "pick a card or an answer"], ["Esc", "back, or the settings"], ["A page's own letter", "closes it again"],
	["I", "the pack"], ["Q", "quests"], ["G", "gear"], ["C", "the company"], ["R", "front or back row (in the company)"], ["X", "let somebody go (in the company)"],
	["L", "level up"], ["M", "the map"], ["H", "hunt (on the war map)"],
	["T", "light a torch, or skip a lesson"], ["O", "settings"], ["F11, Cmd + F, Ctrl + F", "full screen"]]
const CREDITS := ["Music by Chris \"Torone\" CB (CC BY 4.0)", "Sounds: Kenney and rubberduck (CC0)", "All the names and links are in CREDITS.md."]
const DARKER := 0.09                # for each step below the middle
const LIGHTER := 0.022              # and above it

var is_open := false
var pick := 1
var page := ""                      # "" = the settings, or keys, credits, quit
var sheet: Node2D
var light: ColorRect                # brightness: a plain cover, hidden in the middle, so it costs nothing
var saver := Callable()             # from main.gd: saves, and returns what to say about it; with false it only says whether it could
var _said := ""                     # beside "Save the game"
var _was := false                   # the game was waiting already


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("settings")
	sheet = Node2D.new()
	sheet.draw.connect(_paint)
	sheet.visible = false
	add_child(sheet)
	light = ColorRect.new()
	light.set_anchors_preset(Control.PRESET_FULL_RECT)
	light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(light)
	_light()


func _light() -> void:
	var n: int = int(Settings.value("brightness")) - Settings.MIDDLE
	light.visible = n != 0
	light.color = Color(0, 0, 0, -n * DARKER) if n < 0 else Color(1.0, 0.97, 0.92, n * LIGHTER)


# Open on the page with all the keys: the first lesson leads there.
func show_keys() -> void:
	if not is_open:
		toggle()
	page = "keys"
	sheet.queue_redraw()


func toggle() -> void:
	is_open = not is_open
	sheet.visible = is_open
	page = ""
	_said = ""
	if is_open:
		_was = get_tree().paused
		get_tree().paused = true
	else:
		get_tree().paused = _was
	Sound.ui("ui_open")
	sheet.queue_redraw()


######################################### Changing ###########################################

# The rows one can stand on.
func _go(by: int) -> void:
	pick = posmod(pick + by, ROWS.size())
	while ROWS[pick][1] == "head":
		pick = posmod(pick + by, ROWS.size())


# by: -1 or 1. Or a click at a part of the bar (0 to 1).
func change(by: int, part := -1.0) -> void:
	var what: String = ROWS[pick][2]
	match ROWS[pick][1]:
		"volume":
			Sound.volume(what, clampf(part if part >= 0.0 else Sound.volume(what) + by * 0.1, 0.0, 1.0))
			if what == "Voices":
				Sound.say(["plain_f", 1.0], "a", [0, 1, 2, -1][randi() % 4], 0.0)
		"level":
			Settings.put(what, clampi(1 + roundi(part * 8.0) if part >= 0.0 else int(Settings.value(what)) + by, 1, 9))
			_light()
		"switch":
			if what == "full":
				full_screen()
			else:
				Settings.put(what, not Settings.value(what))
		"list":
			var names: Array = LISTS[what].keys()
			Settings.put(what, names[posmod(names.find(Settings.value(what)) + by, names.size())])
			Settings.pace()
	if ROWS[pick][2] != "Voices":
		Sound.ui("ui_pick")
	sheet.queue_redraw()


func _enter() -> void:
	if page == "" and ROWS[pick][1] == "save":
		_said = saver.call(true) if saver.is_valid() else ""
		Sound.ui("ui_pick")
	elif page == "quit":
		if _can_save():
			saver.call(true)
		if "--script" in OS.get_cmdline_args():      # a test: only close
			toggle()
		else:
			get_tree().quit()
	elif page != "":
		page = ""
	elif ROWS[pick][1] == "page":
		page = ROWS[pick][2]
		Sound.ui("ui_pick")
	else:
		change(1)


func _can_save() -> bool:
	return saver.is_valid() and saver.call(false) == ""


func _back() -> void:
	if page != "":
		page = ""
	else:
		toggle()


func full_screen() -> void:
	if Engine.is_embedded_in_editor():       # inside Godot's own Game tab there is no window to enlarge
		return
	var on := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if on else DisplayServer.WINDOW_MODE_FULLSCREEN)
	Settings.put("full", not on)
	sheet.queue_redraw()


######################################### Drawing ############################################

func _corner() -> Vector2:
	return ((sheet.get_viewport_rect().size - SIZE) / 2.0).round()


func _row(i: int) -> Rect2:
	return Rect2(_corner() + Vector2(16, 34 + i * ROW), Vector2(SIZE.x - 32, ROW))


func _bar(i: int) -> Rect2:
	return Rect2(_corner().x + (SIZE.x - 140) / 2.0, _row(i).position.y + 5, 140, 8)       # in the middle of the panel


func _paint() -> void:
	sheet.draw_rect(Rect2(Vector2.ZERO, sheet.get_viewport_rect().size), Color(0, 0, 0, 0.6))
	var o := _corner()
	UI.draw_panel(sheet, Rect2(o, SIZE))
	UI.draw_text(sheet, {"": "Settings", "keys": "Controls", "credits": "Credits", "quit": "Quit the game?"}[page], o + Vector2(0, 24), 14, UI.GOLD, SIZE.x, 1)
	var foot := "Esc  back"
	match page:
		"":
			foot = "Arrows  choose and change      Enter  open      Esc  close"
			for i in ROWS.size():
				_paint_row(i)
		"keys":
			for i in KEYS.size():
				UI.draw_text(sheet, KEYS[i][0], o + Vector2(20, 48 + i * 16.5), 9, UI.GOLD)
				UI.draw_text(sheet, UI.cap(KEYS[i][1]), o + Vector2(134, 48 + i * 16.5), 9, UI.PARCHMENT)
		"credits":
			for i in CREDITS.size():
				UI.draw_text(sheet, CREDITS[i], o + Vector2(0, 70 + i * 18), 9, UI.PARCHMENT, SIZE.x, 1)
		"quit":
			var words := ["The game is saved first."] if _can_save() else ["The game cannot be saved here.", "You go on from the last \"Saved\"."]
			for i in words.size():
				UI.draw_text(sheet, words[i], o + Vector2(0, 118 + i * 16), 9, UI.PARCHMENT, SIZE.x, 1)
			foot = "Enter  %s      Esc  stay" % ("save and quit" if _can_save() else "quit")
	UI.draw_text(sheet, foot, o + Vector2(0, SIZE.y - 9), 8, UI.DIM, SIZE.x, 1)


func _paint_row(i: int) -> void:
	var r := _row(i)
	var on := i == pick
	var what: String = ROWS[i][2]
	var col: Color = UI.GOLD if on else UI.PARCHMENT
	if ROWS[i][1] == "head":
		UI.draw_text(sheet, ROWS[i][0], r.position + Vector2(0, 13), 8, UI.DIM)
		sheet.draw_rect(Rect2(r.position + Vector2(44, 10), Vector2(r.size.x - 44, 1)), UI.BRONZE.darkened(0.5))
		return
	if on:
		sheet.draw_rect(r, Color(0.19, 0.135, 0.095))
	UI.draw_text(sheet, ROWS[i][0], r.position + Vector2(10, 13), 10, col)
	var b := _bar(i)
	match ROWS[i][1]:
		"volume":
			UI.draw_bar(sheet, b.position, b.size, Sound.volume(what), UI.GOLD if on else UI.BRONZE)
			UI.draw_text(sheet, "%d" % roundi(Sound.volume(what) * 10.0), b.position + Vector2(0, 8), 9, UI.PARCHMENT, 164, 2)
		"level":
			UI.draw_bar(sheet, b.position, b.size, (int(Settings.value(what)) - 1) / 8.0, UI.GOLD if on else UI.BRONZE)
			UI.draw_text(sheet, "%d" % Settings.value(what), b.position + Vector2(0, 8), 9, UI.PARCHMENT, 164, 2)
		"save":
			UI.draw_text(sheet, _said, b.position + Vector2(0, 8), 10, UI.PARCHMENT, b.size.x, 1)
		"switch", "list":
			var word: String = Settings.value(what) if ROWS[i][1] == "list" else ("On" if (DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN if what == "full" else Settings.value(what)) else "Off")
			UI.draw_text(sheet, word, b.position + Vector2(0, 8), 10, col, b.size.x, 1)
			for side in 2:                  # little arrows: it can be changed
				var x := b.position.x + (2.0 if side == 0 else b.size.x - 2.0)
				var d := -1.0 if side == 0 else 1.0
				sheet.draw_colored_polygon(PackedVector2Array([Vector2(x, b.position.y), Vector2(x + 5 * d, b.position.y + 4), Vector2(x, b.position.y + 8)]), UI.GOLD if on else UI.BRONZE)


########################################## Input #############################################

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
		_tap(event.position)
	elif event is InputEventKey and event.pressed:
		match event.physical_keycode:
			KEY_UP, KEY_W, KEY_DOWN, KEY_S:
				if page == "":
					_go(-1 if event.physical_keycode in [KEY_UP, KEY_W] else 1)
			KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D:
				if page == "" and not ROWS[pick][1] in ["page", "save"]:
					change(-1 if event.physical_keycode in [KEY_LEFT, KEY_A] else 1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
				if not event.echo:
					_enter()
			KEY_ESCAPE, KEY_BACKSPACE:
				if not event.echo:
					_back()
			KEY_O:
				if not event.echo:
					toggle()
		sheet.queue_redraw()
	else:
		return
	get_viewport().set_input_as_handled()


func _tap(at: Vector2) -> void:
	if not Rect2(_corner(), SIZE).has_point(at):      # beside the panel: close it
		_back()
		return
	if page == "":
		for i in ROWS.size():
			if ROWS[i][1] != "head" and _row(i).has_point(at):
				pick = i
				var part := (at.x - _bar(i).position.x) / _bar(i).size.x
				if ROWS[i][1] in ["volume", "level"]:
					if part > -0.05:
						change(0, clampf(part, 0.0, 1.0))
				elif ROWS[i][1] == "list":
					change(-1 if part < 0.5 and part > -0.05 else 1)
				else:
					_enter()
	elif page != "quit":                   # a tap never quits
		page = ""
	sheet.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_O, KEY_ESCAPE]:
		toggle()
		get_viewport().set_input_as_handled()
