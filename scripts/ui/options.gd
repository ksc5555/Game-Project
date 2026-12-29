extends CanvasLayer
# Settings, over any screen: the cog at the top, O or Esc opens them. The game waits meanwhile.
#   Up / Down  choose      Left / Right  change      Enter  open      or click
# F11, or Cmd + F (Ctrl + F), switches full screen on and off at any time.

const UI = preload("res://scripts/ui/ui_theme.gd")
const Sound = preload("res://scripts/core/sound.gd")
const Settings = preload("res://scripts/core/settings.gd")
const SIZE := Vector2(640, 360)
const ROW := 27.0
const WIDE := 288.0
const LEFT := Vector2(24, 50)         # Sound and Picture; beside them Game, and below it the buttons
const RIGHT := Vector2(328, 50)
const PLACE := [[0, 0], [0, 22], [0, 49], [0, 76], [0, 118], [0, 140], [0, 167], [0, 194], [1, 0], [1, 22], [1, 49], [1, 76], [1, 118], [1, 145], [1, 172], [1, 199]]      # each row: which side, how far down
const BACK := Rect2(552, 9, 64, 18)
const DARK := Color(0.086, 0.067, 0.059)
const LIT := Color(0.15, 0.106, 0.078)
# [title, kind, what]   kinds: head, volume, level, switch, list, page
const ROWS := [
	["Sound", "head", ""], ["Music", "volume", "Music"], ["Sounds", "volume", "Sounds"], ["Voices", "volume", "Voices"],
	["Picture", "head", ""], ["Brightness", "level", "brightness"], ["Full screen", "switch", "full"], ["Motion", "list", "speed"],
	["Game", "head", ""], ["Text speed", "list", "text"], ["Battle speed", "list", "battle"], ["Quest pin", "switch", "pins"],
	["Save the game", "save", ""], ["Controls", "page", "keys"], ["Credits", "page", "credits"], ["Quit the game", "page", "quit"]]
const LISTS := {"text": Settings.TEXT, "battle": Settings.BATTLE, "speed": Settings.SPEED}
const KEYS := [["Arrows or WASD", "walk, choose"], ["Up or W", "through a gate or a door"], ["E, Enter or Space", "talk, look, enter, confirm"], ["1 to 6", "pick a card or an answer"], ["Esc", "back, or the settings"], ["A page's own letter", "closes it again"],
	["I", "the pack"], ["Q", "quests"], ["G", "gear"], ["C", "the company"], ["R", "front or back row (in the company)"], ["F", "who stands where"], ["X", "let somebody go (in the company)"],
	["L", "level up"], ["M", "the map"], ["H", "hunt (on the war map)"],
	["V", "look at a demon (in battle)"], ["T", "light a torch, or skip a lesson"], ["O", "settings"], ["F11, Cmd + F, Ctrl + F", "full screen"]]
const CREDITS := [["Music", "Chris \"Torone\" CB, Mega Pixel Music Lab, Yubatake (CC BY 4.0)"],
	["", "Marcelo Fernandez (CC BY 3.0 and 4.0)"],
	["", "RandomMind, SubspaceAudio, isaiah658, Spring Spring, yd (CC0)"],
	["Recorded sounds", "Work With Sounds / La Fonderie (CC BY 4.0), Jnn (CC BY 2.1 JP)"],
	["", "Kenney, rubberduck, StarNinjas, qubodup and many more (CC0)"],
	["Lettering", "Almendra by Ana Sanfelippo, changed (SIL Open Font License)"],
	["Pictures", "Made with the help of PixelLab, an AI tool for pixel art"],
	["Engine", "Godot Engine, by its contributors (godotengine.org/license)"]]
const CREDITS_END := "Every name, link and licence is in Credits.txt and Licences.txt, beside the game."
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
	return Rect2(_corner() + (LEFT if PLACE[i][0] == 0 else RIGHT) + Vector2(0, PLACE[i][1]), Vector2(WIDE, ROW - 4.0))


func _bar(i: int) -> Rect2:
	return Rect2(_row(i).position + Vector2(118, 8), Vector2(130, 7))


func _paint() -> void:
	sheet.draw_rect(Rect2(Vector2.ZERO, sheet.get_viewport_rect().size), Color(0.02, 0.015, 0.015))
	var o := _corner()
	sheet.draw_string(UI.TITLE_FONT, o + Vector2(24, 25), {"": "Settings", "keys": "Controls", "credits": "Credits", "quit": "Quit the game?"}[page], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UI.GOLD)
	UI.draw_button(sheet, Rect2(o + BACK.position, BACK.size), "Back")
	match page:
		"":
			for i in ROWS.size():
				_paint_row(i)
			UI.draw_text(sheet, "Arrows  choose and change          Enter  open          Esc  close", o + Vector2(0, 340), 9, UI.DIM, SIZE.x, 1)
		"keys":
			for i in KEYS.size():               # two columns
				var r := Rect2(o + (LEFT if i < 9 else RIGHT) + Vector2(0, (i % 9) * ROW), Vector2(WIDE, ROW - 4.0))
				_box(r)
				UI.draw_text(sheet, KEYS[i][0], r.position + Vector2(10, 16), 10, UI.GOLD)
				UI.draw_text(sheet, UI.cap(KEYS[i][1]), r.position + Vector2(0, 16), 9, UI.PARCHMENT, WIDE - 10, 2)
		"credits":
			for i in CREDITS.size():
				UI.draw_text(sheet, CREDITS[i][0], o + Vector2(40, 80 + i * 26), 11, UI.GOLD)
				UI.draw_text(sheet, CREDITS[i][1], o + Vector2(150, 80 + i * 26), 11, UI.PARCHMENT)
			UI.draw_text(sheet, CREDITS_END, o + Vector2(0, 310), 10, UI.DIM, SIZE.x, 1)
		"quit":
			var words := ["The game is saved first."] if _can_save() else ["The game cannot be saved here.", "You go on from the last \"Saved\"."]
			for i in words.size():
				UI.draw_text(sheet, words[i], o + Vector2(0, 150 + i * 20), 11, UI.PARCHMENT, SIZE.x, 1)
			UI.draw_text(sheet, "Enter  %s          Esc  stay" % ("save and quit" if _can_save() else "quit"), o + Vector2(0, 210), 10, UI.GOLD, SIZE.x, 1)


func _box(r: Rect2, lit := false) -> void:
	sheet.draw_rect(r, UI.GOLD if lit else UI.BRONZE.darkened(0.6))
	sheet.draw_rect(r.grow(-1), LIT if lit else DARK)


func _paint_row(i: int) -> void:
	var r := _row(i)
	var on := i == pick
	var what: String = ROWS[i][2]
	var kind: String = ROWS[i][1]
	var col: Color = UI.GOLD if on else UI.PARCHMENT
	if kind == "head":
		UI.draw_text(sheet, ROWS[i][0], r.position + Vector2(0, 14), 12, UI.GOLD)
		sheet.draw_rect(Rect2(r.position + Vector2(UI.text_w(ROWS[i][0], 12) + 10.0, 10), Vector2(r.size.x - UI.text_w(ROWS[i][0], 12) - 10.0, 1)), UI.BRONZE.darkened(0.4))
		return
	_box(r, on)
	if kind == "page":                      # a button: its word stands in the middle
		UI.draw_text(sheet, ROWS[i][0], r.position + Vector2(0, 16), 10, col, r.size.x, 1)
		return
	if kind == "save":
		UI.draw_text(sheet, _said if _said != "" else ROWS[i][0], r.position + Vector2(0, 16), 10, col, r.size.x, 1)
		return
	UI.draw_text(sheet, ROWS[i][0], r.position + Vector2(10, 16), 10, col)
	var b := _bar(i)
	match kind:
		"volume":
			UI.draw_bar(sheet, b.position, b.size, Sound.volume(what), UI.GOLD if on else UI.BRONZE)
			UI.draw_text(sheet, "%d" % roundi(Sound.volume(what) * 10.0), Vector2(r.position.x, r.position.y + 16), 10, col, WIDE - 12, 2)
		"level":
			UI.draw_bar(sheet, b.position, b.size, (int(Settings.value(what)) - 1) / 8.0, UI.GOLD if on else UI.BRONZE)
			UI.draw_text(sheet, "%d" % Settings.value(what), Vector2(r.position.x, r.position.y + 16), 10, col, WIDE - 12, 2)
		"switch", "list":
			var word: String = Settings.value(what) if kind == "list" else ("On" if (DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN if what == "full" else Settings.value(what)) else "Off")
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
	if not Rect2(_corner(), SIZE).has_point(at) or Rect2(_corner() + BACK.position, BACK.size).has_point(at):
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
