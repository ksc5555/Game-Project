extends CanvasLayer
# Every place in the capital on one page: what is there, where the next step is, and what we are
# short of. Choosing one goes there at once. Opens with M in the streets, or a tap on "Map" or on the
# gold line. The button "War map" shows the war map instead, from wherever we stand.
#
#   Up / Down, or tap    choose        Enter / tap again   go there        M / Esc   close
#   Left / Right / Tab   the war map

signal closed
signal chosen(part: int)
signal war

const UI = preload("res://scripts/ui/ui_theme.gd")
const Cfg = preload("res://scripts/core/cfg.gd")
const City = preload("res://scripts/data/city.gd")
const Advice = preload("res://scripts/data/advice.gd")
const PIN := preload("res://assets/sprites/ui/pin.png")
const VIEW := Vector2(640, 360)
const ROW := 27.0
const TOP := 48.0
const CITY := Rect2(60, 8, 90, 18)
const WAR := Rect2(154, 8, 90, 18)
const CLOSE := Rect2(510, 8, 70, 18)

# [part, icon, what is there, who sells there]
const LIST := [
	[0, "tower", "The road out", []],
	[1, "sun", "", []],
	[10, "heart", "Healing", []],
	[2, "anvil", "Armour and weapons", []],
	[3, "sword", "", []],
	[8, "book", "Jobs and pay", []],
	[9, "moon", "Sleep", []],
	[4, "shield", "The queen", []],
	[5, "bread", "Food, water, camp kits, cures", ["nell", "hob", "ottla"]],
	[6, "tent", "", []],
	[7, "torch", "Down into the Abyss", []],
]

var company
var here := 0
var next := -1                      # the part where the next step is
var pick := 0
var sheet: Node2D


func open(co, part: int) -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	company = co
	here = part
	next = street(Advice.city(co).get("part", -1))
	for i in LIST.size():
		if LIST[i][0] == (next if next >= 0 else street(here)):
			pick = i
	UI.veil(self, Color(0.02, 0.015, 0.015, 0.95))
	sheet = Node2D.new()
	add_child(sheet)
	sheet.position = UI.centred(self, VIEW)
	sheet.draw.connect(_paint)
	get_tree().paused = true


# A shop has no row of its own: it counts as the street its door is in.
static func street(part: int) -> int:
	return part if part < 0 or LIST.any(func(l): return l[0] == part) else int(City.PARTS[part].out[0])


func close() -> void:
	get_tree().paused = false
	closed.emit()
	queue_free()


func choose(i: int) -> void:
	pick = posmod(i, LIST.size())
	sheet.queue_redraw()


func go() -> void:
	var to: int = LIST[pick][0]
	close()
	if to != here:
		chosen.emit(to)


# [words, colour] at the right end of a row.
func mark(i: int) -> Array:
	var part: int = LIST[i][0]
	if part == street(here):
		return ["You are here", UI.DIM]
	if part == next:
		return ["Next", UI.GOLD]
	for s in LIST[i][3]:
		var k := Advice.missing(company, s)
		if k != "":
			return ["You need %s" % Cfg.SUPPLY_NAMES[k].to_lower(), UI.BAD_COL]
	return ["", UI.DIM]


func row(i: int) -> Rect2:
	return Rect2(60, TOP + i * ROW, 520, ROW - 3)


func _paint() -> void:
	UI.draw_button(sheet, CITY, "City", true)
	UI.draw_button(sheet, WAR, "War map")
	UI.draw_button(sheet, CLOSE, "Close")
	var g: Dictionary = Advice.city(company)
	if not g.is_empty():
		UI.draw_text(sheet, "Next: %s" % g.words, Vector2(0, 41), 9, UI.GOLD, 640, 1)
	for i in LIST.size():
		var r := row(i)
		var on := i == pick
		sheet.draw_rect(r, UI.GOLD if on else UI.BRONZE.darkened(0.55))
		sheet.draw_rect(r.grow(-1), Color(0.19, 0.135, 0.095) if on else Color(0.1, 0.082, 0.077))
		sheet.draw_texture(UI.icon(LIST[i][1], true), r.position + Vector2(6, 4))
		UI.draw_text(sheet, City.PARTS[LIST[i][0]].name, r.position + Vector2(30, 16), 10, UI.GOLD if on else UI.PARCHMENT)
		UI.draw_text(sheet, LIST[i][2], r.position + Vector2(190, 16), 9, UI.PARCHMENT if on else UI.DIM.lightened(0.12))
		var on_map: Array = Advice.pinned(company).filter(func(q): return street(City.PEOPLE[Advice.whom(q)].part) == LIST[i][0])
		if not on_map.is_empty():           # the quest that is chosen in the quest book
			sheet.draw_texture(PIN, r.end - Vector2(19, 19))
			UI.draw_text(sheet, on_map.back().name + ("  +%d" % (on_map.size() - 1) if on_map.size() > 1 else ""), r.position + Vector2(0, 16), 9, UI.GOLD, r.size.x - 26, 2)
			continue
		var m := mark(i)
		UI.draw_text(sheet, m[0], r.position + Vector2(0, 16), 9, m[1], r.size.x - 8, 2)


func _tap_row(at: Vector2) -> void:
	for i in LIST.size():
		if row(i).has_point(at):
			if i == pick:
				go()
			else:
				choose(i)
			return


func to_war() -> void:
	close()
	war.emit()


func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if WAR.has_point(event.position - sheet.position):
			to_war()
		elif CLOSE.has_point(event.position - sheet.position):
			close()
		else:
			_tap_row(event.position - sheet.position)
	elif event is InputEventKey and event.pressed:
		var k: int = event.physical_keycode
		if k in [KEY_UP, KEY_W, KEY_DOWN, KEY_S]:
			choose(pick + (-1 if k in [KEY_UP, KEY_W] else 1))
		elif event.echo:
			pass
		elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E]:
			go()
		elif k in [KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D, KEY_TAB]:
			to_war()
		elif k in [KEY_M, KEY_ESCAPE, KEY_BACKSPACE]:
			close()
	else:
		return
	get_viewport().set_input_as_handled()
