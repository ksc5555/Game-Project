extends CanvasLayer
# The title screen: the name of the game over the snowy mountain pass, and Start, Settings and Quit.
# Start goes straight to the creation of a hero, or, if there are saves, to the three companies.
#   Up / Down  choose     Enter  take     Esc  back     among the companies: Left / Right  which one,
#   Up / Down  Back, Play or Delete (or X)
# It closes by itself as soon as a game is running.

signal start(slot: int)             # play this company, or found a new one there
signal remove(slot: int)

const UI = preload("res://scripts/ui/ui_theme.gd")
const Cfg = preload("res://scripts/core/cfg.gd")
const Sound = preload("res://scripts/core/sound.gd")
const CompanyS = preload("res://scripts/data/company.gd")
const VIEW := Vector2(640, 360)
const LAYERS := "res://assets/sprites/scenes/layers/%s/%s.png"
const PLACE := "mountain_pass"
const WORDS := ["Start", "Settings", "Quit"]
const DARK := Color(0.086, 0.067, 0.059)
const LIT := Color(0.15, 0.106, 0.078)

var page := "title"                 # title, slots
var pick := 0
var on_ := "play"                    # which button, among the companies: play, drop, back
var cos: Array = []                 # the company in each slot, or null
var sheet: Node2D
var back: Node2D
var _t := 0.0


func _ready() -> void:
	layer = 2
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in range(1, Cfg.SAVE_SLOTS + 1):
		cos.append(CompanyS.load_saved(CompanyS.slot_path(n)) if n in CompanyS.used_slots() else null)
	UI.veil(self, Color(0.02, 0.015, 0.015))
	back = Node2D.new()
	back.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sheet = Node2D.new()
	add_child(back)
	add_child(sheet)
	back.draw.connect(_paint_place)
	sheet.draw.connect(_paint)


func _process(dt: float) -> void:
	if get_parent().get("screen") != null:
		queue_free()
		return
	_t += dt
	sheet.position = UI.centred(self, VIEW)      # (the window can change its size at any time)
	back.queue_redraw()
	sheet.queue_redraw()


########################################### Painting #########################################

# The snowy pass, in three layers that drift a little against each other. It fills the whole window: it stands on
# the lower edge, and above it, on a high screen, the sky is dark.
func _paint_place() -> void:
	var full: Vector2 = get_viewport().get_visible_rect().size
	var sway := sin(_t * 0.12)
	var top := -12.0
	for l in [["far", 4.0], ["mid", 9.0], ["ground", 14.0]]:
		var tex := _pic(LAYERS % [PLACE, l[0]])
		top = maxf(-12.0, full.y - tex.get_height())
		back.draw_texture(tex, Vector2(roundf((full.x - tex.get_width()) / 2.0 + sway * l[1]), top))
	for i in 46:                            # snow
		var a := fposmod(_t * (0.05 + (i % 5) * 0.012) + i * 0.381, 1.0)
		var x := fposmod(i * 73.0 + sin(_t * 0.7 + i) * 9.0 + a * 46.0, full.x)
		var big := 1.0 + float(i % 3 == 0)
		back.draw_rect(Rect2(Vector2(x, a * (full.y + 10.0) - 5.0).round(), Vector2(big, big)), Color(0.85, 0.9, 1.0, 0.55))
	if top > 0.0:
		UI.shade(back, Rect2(0, 0, full.x, top), 1.0, 1.0)
	UI.shade(back, Rect2(0, maxf(top, 0.0), full.x, 170), 1.0 if top > 0.0 else 0.85, 0.0)
	UI.shade(back, Rect2(0, full.y - 110, full.x, 110), 0.0, 0.8)


var _pics := {}                     # kept, or they are gone again before they are painted

func _pic(file: String) -> Texture2D:
	if not _pics.has(file):
		_pics[file] = load(file)
	return _pics[file]


var _seen := {}                     # picture -> what of it is painted

func _figure(file: String, x: float, floor_y: float, k: float, on: Node2D) -> void:
	var tex: Texture2D = _pic(file)
	if not _seen.has(file):
		_seen[file] = tex.get_image().get_used_rect()
	var used: Rect2i = _seen[file]
	for i in 4:
		on.draw_set_transform(Vector2(x, floor_y - 2.0 * k), 0.0, Vector2(1.0, 0.16))
		on.draw_circle(Vector2.ZERO, (25.0 - i * 5.0) * k, Color(0, 0, 0, 0.16))
	on.draw_set_transform(Vector2(x, floor_y), 0.0, Vector2(k, k))
	on.draw_texture(tex, Vector2(-(used.position.x + used.size.x / 2), -used.end.y))
	on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _paint() -> void:
	if page == "slots":
		_paint_slots()
		return
	var font: Font = UI.TITLE_FONT
	var w := font.get_string_size("Unclaimed", HORIZONTAL_ALIGNMENT_LEFT, -1, 76).x
	var at := Vector2(roundf(320.0 - w / 2.0), 104)
	sheet.draw_string_outline(font, at + Vector2(0, 3), "Unclaimed", HORIZONTAL_ALIGNMENT_LEFT, -1, 76, 12, Color(0.02, 0.01, 0.01, 0.75))
	sheet.draw_string(font, at + Vector2(0, 2), "Unclaimed", HORIZONTAL_ALIGNMENT_LEFT, -1, 76, UI.BRONZE.darkened(0.45))
	sheet.draw_string(font, at, "Unclaimed", HORIZONTAL_ALIGNMENT_LEFT, -1, 76, Color(0.92, 0.82, 0.62))
	for side in [-1.0, 1.0]:                # a thin line with a diamond under the name
		sheet.draw_line(Vector2(320 + side * 9, 122.5), Vector2(320 + side * 130, 122.5), Color(UI.GOLD, 0.55), 1.0)
	sheet.draw_colored_polygon(PackedVector2Array([Vector2(320, 118), Vector2(325, 122.5), Vector2(320, 127), Vector2(315, 122.5)]), UI.GOLD)
	for i in WORDS.size():
		var r := _word(i)
		if i == pick:
			var g := 0.75 + 0.25 * sin(_t * 3.0)
			UI.draw_button(sheet, r, "", true)
			sheet.draw_rect(r, Color(UI.GOLD, g), false, 1.0)
		else:
			sheet.draw_rect(r, Color(0.03, 0.022, 0.02, 0.62))
		UI.draw_text(sheet, WORDS[i], r.position + Vector2(0, 17 if i == 0 else 15), 13 if i == 0 else 10, UI.GOLD if i == pick else UI.PARCHMENT, r.size.x, 1)


func _word(i: int) -> Rect2:
	return Rect2(250, 164, 140, 25) if i == 0 else Rect2(250, 173 + i * 25, 140, 21)


func _slot(i: int) -> Rect2:
	return Rect2(24 + i * 200, 44, 192, 250)


func _paint_slots() -> void:
	sheet.draw_rect(Rect2(-400, -300, 1440, 960), Color(0.02, 0.015, 0.015, 0.78))
	sheet.draw_string(UI.TITLE_FONT, Vector2(24, 25), "Choose a company", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UI.GOLD)
	UI.draw_button(sheet, BACK, "Back", on_ == "back")
	for i in cos.size():
		var r := _slot(i)
		var on := i == pick and on_ != "back"
		sheet.draw_rect(r.grow(1), Color(0.02, 0.015, 0.015))
		sheet.draw_rect(r, UI.GOLD if on else UI.BRONZE.darkened(0.5))
		sheet.draw_rect(r.grow(-1), LIT if on else DARK)
		var foot := Vector2(r.get_center().x, 214)
		var co = cos[i]
		if co == null:
			var used: bool = (i + 1) in CompanyS.used_slots()
			UI.draw_text(sheet, "Cannot be opened" if used else "Empty", r.position + Vector2(0, 110), 13, UI.DIM, r.size.x, 1)
			UI.draw_button(sheet, Rect2(r.position + Vector2(36, 222), Vector2(120, 19)), "Delete" if used else "New company", on)
			continue
		var c = co.party.leader()
		for q in 6:
			sheet.draw_circle(foot - Vector2(0, 76), 78.0 - q * 11.0, Color(UI.GOLD, 0.014))
		_figure(c.look(), foot.x, foot.y, 2.0, sheet)
		var x := r.position.x
		UI.draw_text(sheet, c.name, Vector2(x + 10, r.position.y + 19), 13, UI.GOLD)
		UI.draw_text(sheet, "Level %d" % c.level, Vector2(x, r.position.y + 19), 10, UI.PARCHMENT, 182, 2)
		UI.draw_text(sheet, c.class_title(), Vector2(x + 10, r.position.y + 32), 9, UI.PARCHMENT)
		UI.draw_text(sheet, co._where(), Vector2(x, 232), 9, UI.PARCHMENT, r.size.x, 1)
		var k := 0
		for m in co.party.living():                 # who is with them
			var f := UI.portrait(m.look())
			if not m.is_leader and f != null and k < 4:
				sheet.draw_texture_rect(f, Rect2(x + 28 + k * 35, 236, 32, 32), false, Color(0.8, 0.78, 0.78))
				k += 1
		UI.draw_button(sheet, _play(i), "Play", on and on_ == "play")
		UI.draw_button(sheet, _drop(i), "Delete", on and on_ == "drop")


const BACK := Rect2(552, 9, 64, 18)

func _play(i: int) -> Rect2:
	return Rect2(_slot(i).position + Vector2(10, 226), Vector2(104, 18))


func _drop(i: int) -> Rect2:
	return Rect2(_slot(i).position + Vector2(120, 226), Vector2(62, 18))


############################################ Input ###########################################

func _count() -> int:
	return WORDS.size() if page == "title" else cos.size()


func turn(to: String) -> void:
	page = to
	pick = 0
	on_ = "play"
	Sound.ui("ui_pick")


func enter() -> void:
	if page == "slots":
		if on_ == "back":
			turn("title")
			return
		if on_ == "drop":
			remove.emit(pick + 1)
			return
		if cos[pick] == null and (pick + 1) in CompanyS.used_slots():
			remove.emit(pick + 1)
			return
		Sound.ui("ui_pick")
		start.emit(pick + 1)
		return
	match WORDS[pick]:
		"Start":
			if CompanyS.used_slots().is_empty():
				Sound.ui("ui_pick")
				start.emit(1)
			else:
				turn("slots")
		"Settings":
			get_tree().call_group("settings", "toggle")
		"Quit":
			get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_tap(event.position - sheet.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_UP, KEY_W, KEY_DOWN, KEY_S when page == "slots":
				_up_down(-1 if event.physical_keycode in [KEY_UP, KEY_W] else 1)
			KEY_UP, KEY_W, KEY_LEFT, KEY_A:
				pick = posmod(pick - 1, _count())
				_still_there()
			KEY_DOWN, KEY_S, KEY_RIGHT, KEY_D:
				pick = posmod(pick + 1, _count())
				_still_there()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
				enter()
			KEY_X:
				if page == "slots" and (pick + 1) in CompanyS.used_slots():
					remove.emit(pick + 1)
			KEY_ESCAPE, KEY_BACKSPACE:
				if page != "slots":
					return                  # Esc opens the settings here
				turn("title")
			_:
				return
	else:
		return
	get_viewport().set_input_as_handled()


# Among the companies: Back is above them, Delete is beside Play.
func _up_down(d: int) -> void:
	var all := ["back", "play", "drop"] if cos[pick] != null else ["back", "play"]
	on_ = all[clampi(all.find(on_) + d, 0, all.size() - 1)]


func _still_there() -> void:
	if on_ == "back" or cos[pick] == null:
		on_ = "play"


func _tap(at: Vector2) -> void:
	if page == "title":
		for i in WORDS.size():
			if _word(i).has_point(at):
				pick = i
				enter()
				return
		return
	if BACK.has_point(at):
		turn("title")
		return
	for i in cos.size():
		if _slot(i).has_point(at):
			pick = i
			on_ = "play"
			if cos[i] != null and _drop(i).has_point(at):
				remove.emit(i + 1)
			else:
				enter()
			return
