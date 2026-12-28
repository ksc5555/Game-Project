extends CanvasLayer
# The map of the capital: its eight streets as pictures, in the order one walks through them, and under each the doors one
# can enter. A pin stands where the chosen quest goes on. Choosing a place goes there at once. Opens with M in the streets,
# or a tap on the map at the top. The button "War map" shows the war map instead, from wherever we stand.
#
#   arrows, or tap    choose       Enter / tap again   go there       Tab   the war map       M / Esc   close

signal closed
signal chosen(part: int)
signal war

const UI = preload("res://scripts/ui/ui_theme.gd")
const Cfg = preload("res://scripts/core/cfg.gd")
const City = preload("res://scripts/data/city.gd")
const Advice = preload("res://scripts/data/advice.gd")
const PIN := preload("res://assets/sprites/ui/pin.png")
const VIEW := Vector2(640, 360)
const CITY := Rect2(230, 8, 88, 17)
const WAR := Rect2(322, 8, 88, 17)
const CLOSE := Rect2(552, 8, 64, 17)
const INFO := Rect2(24, 300, 592, 46)
const GO := Rect2(530, 323, 74, 16)
const CARD := Vector2(142, 80)
const DARK := Color(0.086, 0.067, 0.059)
const LIT := Color(0.15, 0.106, 0.078)

# The streets: [part, what is there, its doors [[part, the word on the button, what is there, who sells there]]]
const LIST := [
	[0, "The road out of the city", []],
	[1, "", [[10, "Cathedral", "Healing", ""]]],
	[2, "Armour and weapons", []],
	[3, "", [[8, "Guild hall", "Jobs and pay", ""], [9, "Last Lantern", "Sleep", ""]]],
	[4, "The queen", []],
	[5, "", [[11, "Food", "Food, water and torches", "nell"], [12, "Herbs", "Cures", "ottla"], [13, "Camp kits", "Camp kits, torches and medicine", "hob"]]],
	[6, "The delvers' tents", []],
	[7, "Down into the Abyss", []],
]
const BUTTONS := {-2: WAR, -3: CLOSE}      # they can be chosen like a place

var company
var here := 0
var goal := -1                      # the part where the story goes on
var quest := ""                     # and the quest it belongs to
var pics := {}                      # part -> its picture (kept here, or it is gone before it is drawn)
var spots: Array = []               # everything that can be chosen: {part, rect, word, what, seller, street}
var pick := 0
var sheet: Node2D


func open(co, part: int) -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	company = co
	here = part
	goal = Advice.city(co).get("part", -1)
	for q in Advice.pinned(co):         # the quest that is chosen in the quest book
		goal = City.PEOPLE[Advice.whom(q)].part
		quest = q.name
	_lay()
	pick = at(goal if goal >= 0 else here)
	UI.veil(self, Color(0.035, 0.027, 0.026, 0.95))
	sheet = Node2D.new()
	add_child(sheet)
	sheet.position = UI.centred(self, VIEW)
	sheet.draw.connect(_paint)
	get_tree().paused = true


func _lay() -> void:
	for k in BUTTONS:
		spots.append({"part": k, "rect": BUTTONS[k], "street": k})
	for i in LIST.size():
		var r := Rect2(Vector2(24 + i % 4 * 150, 40 + i / 4 * 128), CARD)
		spots.append({"part": LIST[i][0], "rect": r, "what": LIST[i][1], "seller": "", "street": LIST[i][0]})
		pics[LIST[i][0]] = load("res://assets/sprites/ui/city/%s.png" % City.PARTS[LIST[i][0]].place)
		var x := r.position.x + 1
		for d in LIST[i][2]:
			var w := UI.text_w(d[1], 8) + 9.0
			spots.append({"part": d[0], "rect": Rect2(x, r.end.y + 19, w, 13), "word": d[1], "what": d[2], "seller": d[3], "street": LIST[i][0]})
			x += w + 3.0


# Where a part stands in the list of what can be chosen.
func at(part: int) -> int:
	return maxi(0, spots.find_custom(func(s): return s.part == part))


func close() -> void:
	get_tree().paused = false
	closed.emit()
	queue_free()


func choose(i: int) -> void:
	pick = i
	sheet.queue_redraw()


# To the nearest one in that direction.
func move(dir: Vector2) -> void:
	var from: Vector2 = spots[pick].rect.get_center()
	var best := -1
	var least := INF
	for i in spots.size():
		var way: Vector2 = spots[i].rect.get_center() - from
		var along := way.dot(dir)
		var side := absf(way.dot(dir.orthogonal()))
		if along > 4.0 and (dir.x == 0.0 or side < 10.0) and along + side * 2.0 < least:
			best = i
			least = along + side * 2.0
	if best >= 0:
		choose(best)


func go() -> void:
	var to: int = spots[pick].part
	if to == -2:
		to_war()
		return
	close()
	if to >= 0 and to != here:
		chosen.emit(to)


func to_war() -> void:
	close()
	war.emit()


# What we should buy there, or "".
func need(s: Dictionary) -> String:
	var k: String = Advice.missing(company, s.seller) if s.get("seller", "") != "" else ""
	return "You need %s" % Cfg.SUPPLY_NAMES[k].to_lower() if k != "" else ""


######################################## Drawing #############################################

func _button(r: Rect2, text: String, on: bool, col := UI.PARCHMENT, size := 9) -> void:
	sheet.draw_rect(r, UI.GOLD if on else UI.BRONZE.darkened(0.45))
	sheet.draw_rect(r.grow(-1), LIT if on else DARK)
	UI.draw_text(sheet, text, r.position + Vector2(0, r.size.y - 4.5), size, UI.GOLD if on else col, r.size.x, 1)


func _paint() -> void:
	sheet.draw_string(UI.TITLE_FONT, Vector2(24, 23), "Morrowgard", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UI.GOLD)
	sheet.draw_rect(Rect2(CITY.position + Vector2(0, 17), Vector2(CITY.size.x, 1)), UI.GOLD)      # the page we are on
	_button(CITY, "City", false, UI.GOLD)
	_button(WAR, "War map", spots[pick].part == -2)
	_button(CLOSE, "Close", spots[pick].part == -3)
	for i in spots.size():
		var s: Dictionary = spots[i]
		if s.part >= 0:
			if s.has("word"):
				_button(s.rect, s.word, i == pick, UI.BAD_COL if need(s) != "" else (UI.GOLD if s.part == goal else UI.PARCHMENT), 8)
			else:
				_card(s, i == pick)
	_info(spots[pick])


func _card(s: Dictionary, on: bool) -> void:
	var r: Rect2 = s.rect
	var mine: bool = spots[pick].street == s.part      # it, or one of its doors, is chosen
	sheet.draw_rect(r.grow(2), Color(0.04, 0.03, 0.03))
	sheet.draw_rect(r.grow(1), UI.GOLD if on else UI.BRONZE.darkened(0.2 if mine else 0.45))
	sheet.draw_texture(pics[s.part], r.position, Color.WHITE if mine else Color(0.76, 0.76, 0.76))
	UI.draw_text(sheet, UI.cap(str(City.PARTS[s.part].name).trim_prefix("The ")), Vector2(r.position.x + 1, r.end.y + 14), 10, UI.GOLD if mine else UI.PARCHMENT)
	if s.part == spots[at(here)].street:
		var w := UI.text_w("You are here", 8) + 10.0
		sheet.draw_rect(Rect2(r.position, Vector2(w, 13)), Color(0.04, 0.03, 0.03, 0.85))
		UI.draw_text(sheet, "You are here", r.position + Vector2(5, 9.5), 8, UI.GOLD)
	if goal >= 0 and s.part == spots[at(goal)].street:
		sheet.draw_texture(PIN, Vector2(r.end.x - PIN.get_width() - 4, r.position.y + 4))


func _info(s: Dictionary) -> void:
	sheet.draw_rect(INFO, UI.GOLD)
	sheet.draw_rect(INFO.grow(-1), DARK)
	if s.part < 0:
		UI.draw_text(sheet, "War map" if s.part == -2 else "Close the map", INFO.position + Vector2(12, 28), 12, UI.GOLD)
		return
	UI.draw_text(sheet, City.PARTS[s.part].name, INFO.position + Vector2(12, 18), 12, UI.GOLD)
	UI.draw_text(sheet, s.what, INFO.position + Vector2(12, 35), 9, UI.PARCHMENT)
	var word := need(s)
	if word != "":
		UI.draw_text(sheet, word, INFO.position + Vector2(0, 16), 9, UI.BAD_COL, INFO.size.x - 12, 2)
	elif s.part == goal:
		UI.draw_text(sheet, quest if quest != "" else "Next", INFO.position + Vector2(0, 16), 9, UI.GOLD, INFO.size.x - 12, 2)
	_button(GO, "Go there" if s.part != here else "Stay here", false)


######################################### Input ##############################################

func _tap(p: Vector2) -> void:
	if GO.has_point(p):
		go()
		return
	for i in spots.size():
		if spots[i].rect.has_point(p):
			if i == pick or spots[i].part < 0:
				pick = i
				go()
			else:
				choose(i)
			return


func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_tap(event.position - sheet.position)
	elif event is InputEventKey and event.pressed:
		var k: int = event.physical_keycode
		if k in [KEY_UP, KEY_W]:
			move(Vector2.UP)
		elif k in [KEY_DOWN, KEY_S]:
			move(Vector2.DOWN)
		elif k in [KEY_LEFT, KEY_A]:
			move(Vector2.LEFT)
		elif k in [KEY_RIGHT, KEY_D]:
			move(Vector2.RIGHT)
		elif event.echo:
			pass
		elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E]:
			go()
		elif k == KEY_TAB:
			to_war()
		elif k in [KEY_M, KEY_ESCAPE, KEY_BACKSPACE]:
			close()
	else:
		return
	get_viewport().set_input_as_handled()
