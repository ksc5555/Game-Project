extends CanvasLayer
# The quest book: what we have promised to do on the left, the chosen quest on the right.
# The quest that is chosen here is the one the gold pin on the city map and the signs in the streets lead to
# (advice.gd: followed). Opens with Q, or a tap on the book beside the needs.
#
#   Up / Down, tap, or the arrows below   another quest      Left / Right / Tab   finished ones
#   Q, Enter or Esc                       close

signal closed

const UI = preload("res://scripts/ui/ui_theme.gd")
const Quests = preload("res://scripts/data/quests.gd")
const Advice = preload("res://scripts/data/advice.gd")
const M = preload("res://scripts/data/missions.gd")
const VIEW := Vector2(640, 360)
const LEFT := Rect2(28, 48, 278, 290)      # what may be written on, on each page
const RIGHT := Rect2(340, 42, 264, 296)
const CLOSE := Rect2(520, 6, 92, 28)
const FOLLOW := Rect2(340, 312, 264, 24)
const ROW := 32.0
const FITS := 9                     # lines on the page at once
const TABS := {"now": "Active", "done": "Finished"}
const INK := Color("2a1a19")
const PALE := Color("452a21")
const RED := Color("8e1a12")

# ---- The art, painted by Race Sprites/_tier1_tools/quest_book.py at half size ----
const ART := "res://assets/sprites/ui/book/"
const PAGES := preload("res://assets/sprites/ui/book/book.png")
const TAB := preload("res://assets/sprites/ui/book/tab.png")
const TAB_ON := preload("res://assets/sprites/ui/book/tab_on.png")
const STRAP := preload("res://assets/sprites/ui/book/strap.png")
const LINE := preload("res://assets/sprites/ui/book/line.png")

# Quests whose next step is no place on the war map: where to go. And who each quest is about.
const PLACE := {"The noise beyond the forest": "village_left", "The road to Morrowgard": "city_hill", "Take back our home": "city_castle",
	"News from the mine": "city_labyrinth", "A letter for the knights": "knights_hall", "Beat Me First": "city_guild", "The Other Arm": "city_camp", "The lost expedition": "laby_nest"}
const WHO := {"The noise beyond the forest": "elder", "The road to Morrowgard": "queen", "Take back our home": "raid_captain",
	"The army's march": "saintess", "News from the mine": "archmage", "A letter for the knights": "knight_maude", "The last town": "knight_rowan", "The raiders' stores": "war_goblin", "The lost patrol": "guard_c",
	"The crown's pay": "guildmaster", "The lost expedition": "runesmith_f", "The chapel on the road": "thrall_slave", "Hounds in the burned fields": "horned_hound"}

var company
var all: Array = []
var quests: Array = []              # the ones in this list
var tab := "now"
var pick := 0
var sheet: Node2D
var _top := 0                       # the first row that is shown


func open(co) -> void:
	layer = 4
	process_mode = Node.PROCESS_MODE_ALWAYS
	company = co
	all = Quests.all(co).filter(func(q): return q.group != "open")      # who has work for us must be found first
	UI.veil(self, Color(0.02, 0.015, 0.015, 0.94))
	sheet = Node2D.new()
	add_child(sheet)
	UI.keep_centred(self, sheet, VIEW)
	sheet.draw.connect(_paint)
	_ink_on = UI.ink_layer(sheet, _words)
	var was: String = Advice.followed(co).get("name", "")
	set_tab("now")
	for i in quests.size():             # start on the one the signs lead to
		if quests[i].name == was:
			choose(i)
	get_tree().paused = true


func close() -> void:
	company.save()
	get_tree().paused = false
	closed.emit()
	queue_free()


func of(t: String) -> Array:
	return all.filter(func(q): return (q.group in ["main", "quest", "bounty"]) if t == "now" else q.group == t)


func set_tab(t: String) -> void:
	tab = t
	quests = of(t)
	pick = 0
	_top = 0
	sheet.queue_redraw()


func choose(i: int) -> void:
	if quests.is_empty():
		return
	pick = clampi(i, 0, quests.size() - 1)
	_top = clampi(_top, maxi(0, pick - FITS + 1), pick)
	if tab == "now":
		company.flags["follow"] = quests[pick].name
	sheet.queue_redraw()


# The next one or the one before, round and round.
func turn(by: int) -> void:
	if not quests.is_empty():
		choose(posmod(pick + by, quests.size()))


########################################## Drawing ###########################################

func _tab_rect(i: int) -> Rect2:
	return Rect2(28 + i * 96, 4, 92, 36)


# One size of pixel for everything that is painted.
func _twice(pic: Texture2D, at: Vector2, col := Color.WHITE) -> void:
	sheet.draw_texture_rect(pic, Rect2(at, pic.get_size() * 2.0), false, col)


# Ink on paper: no dark edge. align: 0 left, 1 middle, 2 right.
func _ink(text: String, at: Vector2, size: int, col := INK, w := -1.0, align := 0) -> void:
	if col in [INK, PALE, RED]:         # on paper: it soaks in
		_words.append([text, at.round(), size + 3, col.lightened(0.12), w, align])
	else:                               # on cloth
		sheet.draw_string(UI.hand(), at.round(), text, align as HorizontalAlignment, w, size + 3, col)


var _art := {}
func _sketch(file: String) -> Texture2D:
	if not _art.has(file):
		_art[file] = load(ART + file + ".png") if ResourceLoader.exists(ART + file + ".png") else null
	return _art[file]


var _words: Array = []               # what is written on the pages now
var _ink_on: Node2D

func _paint() -> void:
	_words.clear()
	_ink_on.queue_redraw()
	_twice(PAGES, Vector2.ZERO)
	for i in TABS.size():
		var t: String = TABS.keys()[i]
		var r := _tab_rect(i)
		_twice(TAB_ON if t == tab else TAB, r.position if t == tab else r.position + Vector2(0, 8))
		_ink("%s  %d" % [TABS[t], of(t).size()], r.position + Vector2(0, 23 if t == tab else 26), 11, UI.GOLD if t == tab else UI.PARCHMENT, r.size.x, 1)
	_twice(TAB, CLOSE.position + Vector2(0, 6))
	_ink("Close", CLOSE.position + Vector2(0, 24), 11, UI.PARCHMENT, CLOSE.size.x, 1)
	if quests.is_empty():
		_ink("Nothing is written here yet." if tab != "done" else "Nothing finished yet.", LEFT.position + Vector2(0, 24), 10, PALE, LEFT.size.x, 1)
		return
	for k in mini(FITS, quests.size() - _top):
		_line(_top + k, row(k))
	if _top > 0:
		_arrow(Vector2(LEFT.end.x - 6, LEFT.position.y - 4), -1.0)
	if _top + FITS < quests.size():
		_arrow(Vector2(LEFT.end.x - 6, LEFT.end.y + 2), 1.0)
	_page(quests[pick])
	_leaf()


func row(k: int) -> Rect2:
	return Rect2(LEFT.position + Vector2(0, ROW * k), Vector2(LEFT.size.x, ROW))


# One line of the list: the name, strokes for every step (dark when it is behind us), a seal on the one we follow.
func _line(i: int, r: Rect2) -> void:
	var q: Dictionary = quests[i]
	var on := i == pick
	var x := 10.0
	if on:                              # an ink arrow, and the words move in a little
		_twice(LINE, r.position)
		_twice(LINE, r.position)
		for k in 5:
			sheet.draw_rect(Rect2(r.position + Vector2(8 + k * 2, 6 + k * 2), Vector2(2, 18 - k * 4)), RED)
		x = 24.0
	_ink(q.name, r.position + Vector2(x, 14), 11, RED if q.group == "main" else INK)
	if tab == "done":
		_ink("Done", r.position + Vector2(x, 27), 9, PALE)
	elif q.need > 1:
		_ink("%d of %d" % [q.got, q.need], r.position + Vector2(x, 27), 9, PALE)


func _where(q: Dictionary) -> String:
	var step: Array = q.steps.back() if q.group == "done" else Quests.now(q)
	if not step.is_empty():
		if step[2] != "":
			return M.NODES[step[2]].place
		if step[0] == Quests.HALE or "guild" in step[0]:
			return "city_guildhall"
	if q.group == "bounty":
		return "laby_hall" if q.name.begins_with("Abyss") else "burned_fields"
	return PLACE.get(q.name, "city_guildhall")


func _who(q: Dictionary) -> String:
	if q.face != "":
		return q.face.get_file().get_basename()
	for b in Quests.Bounties.LIST.values():
		if b.name == q.name:
			return Quests.Skills.FOES[b.kill.keys()[0]].file
	return WHO.get(q.name, "guildmaster")


func _page(q: Dictionary) -> void:
	var p := RIGHT.position
	var w := RIGHT.size.x
	var place := _sketch("at_" + _where(q))
	if place != null:
		_twice(place, p)
	# ---- who, what it is called, who wants it, what it pays ----
	var y := p.y + 96.0
	var who := _sketch("who_" + _who(q))
	if who != null:
		_twice(who, Vector2(p.x, y))
	var x := p.x + 66.0
	var names: Array = UI.wrap(q.name, 17, w - 68.0, true)
	for k in names.size():
		_ink(names[k], Vector2(x, y + 13 + k * 15), 14)
	var ny := y + 14.0 + names.size() * 14.0
	_ink("For: " + UI.cap(q.from), Vector2(x, ny), 9, PALE)
	var pay: Array = UI.wrap(q.pay, 12, w - 68.0, true) if q.pay != "" else []
	for k in pay.size():
		_ink(pay[k], Vector2(x, ny + 13 + k * 12), 9, RED)
	# ---- why ----
	y += 74.0
	for l in UI.wrap(q.about, 12, w, true):
		_ink(l, Vector2(p.x, y), 9)
		y += 13.0
	# ---- what to do next ----
	if q.group == "done":
		return
	y = maxf(y + 7.0, p.y + 216.0)
	_ink("Next", Vector2(p.x, y), 11, RED)
	var todo: Array = q.steps.filter(func(s): return not s[1])
	for s in todo:
		for l in UI.wrap(s[0], 13, w, true):
			y += 14.0
			_ink(l, Vector2(p.x, y), 10)


# Under the page: leaf to the quest before or the next one.
func _leaf() -> void:
	if quests.size() < 2:
		return
	_twice(STRAP, FOLLOW.position)
	_ink("%d of %d" % [pick + 1, quests.size()], FOLLOW.position + Vector2(0, 16), 11, UI.PARCHMENT, FOLLOW.size.x, 1)
	_ink("Previous", FOLLOW.position + Vector2(24, 16), 11, UI.GOLD)
	_ink("Next quest", FOLLOW.position + Vector2(0, 16), 11, UI.GOLD, FOLLOW.size.x - 24, 2)
	for k in 5:
		sheet.draw_rect(Rect2(FOLLOW.position + Vector2(8 + k * 2, 11 - k * 2), Vector2(2, 2 + k * 4)), UI.GOLD)
		sheet.draw_rect(Rect2(Vector2(FOLLOW.end.x - 10 - k * 2, FOLLOW.position.y + 11 - k * 2), Vector2(2, 2 + k * 4)), UI.GOLD)


func _arrow(c: Vector2, way: float) -> void:
	sheet.draw_colored_polygon(PackedVector2Array([c + Vector2(-5, -2 * way), c + Vector2(5, -2 * way), c + Vector2(0, 4 * way)]), RED)


########################################### Input ############################################

func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			choose(pick + (-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1))
		elif event.button_index == MOUSE_BUTTON_LEFT:
			var p: Vector2 = event.position - sheet.position
			for i in TABS.size():
				if _tab_rect(i).has_point(p):
					set_tab(TABS.keys()[i])
			for k in mini(FITS, quests.size() - _top):
				if row(k).has_point(p):
					choose(_top + k)
			if FOLLOW.has_point(p) and quests.size() > 1:
				turn(-1 if p.x < FOLLOW.get_center().x else 1)
			elif CLOSE.has_point(p):
				close()
	elif event is InputEventKey and event.pressed:
		var k: int = event.physical_keycode
		if k in [KEY_UP, KEY_W, KEY_DOWN, KEY_S]:      # held down, it runs on
			turn(-1 if k in [KEY_UP, KEY_W] else 1)
		elif event.echo:
			pass
		elif k in [KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D, KEY_TAB]:
			set_tab(TABS.keys()[posmod(TABS.keys().find(tab) + (-1 if k in [KEY_LEFT, KEY_A] else 1), TABS.size())])
		elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E]:
			close()
		elif k in [KEY_Q, KEY_ESCAPE, KEY_BACKSPACE]:
			close()
	else:
		return
	get_viewport().set_input_as_handled()
