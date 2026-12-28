extends CanvasLayer
# Equipment. The chosen person stands in the camp with what they wear round them: weapon, armour, two trinkets. Beside
# them the bag, and their numbers, with an arrow to what each would become. At the smithy it also buys, improves and sells.
#
#   arrows           move the marker: faces, what they wear, the bag (at the smithy also its tabs)
#   Enter / E        wear it, take it off, buy it, improve it, sell it
#   1 to 4           which slot         Tab   Wear, Buy, Improve, Sell         G / Esc   close
# Everything can be tapped; a second tap on the marked thing does it. Rules: scripts/data/gear.gd.

signal closed

const Sound = preload("res://scripts/core/sound.gd")
const UI = preload("res://scripts/ui/ui_theme.gd")
const Cfg = preload("res://scripts/core/cfg.gd")
const Gear = preload("res://scripts/data/gear.gd")
const Growth = preload("res://scripts/data/growth.gd")
const Advice = preload("res://scripts/data/advice.gd")
const Confirm = preload("res://scripts/ui/confirm.gd")
const Guide = preload("res://scripts/ui/guide.gd")
const Stall = preload("res://scripts/ui/stall.gd")
const BACK := preload("res://assets/sprites/ui/stall/smithy.png")
const COLS := 3                     # three on each of three shelves
const PAGE := Rect2(294, 72, 122, 160)      # the words on the paper
const DO_BTN := Rect2(294, 246, 122, 22)
const PAPER := Rect2(282, 62, 146, 216)      # covers the paper of the painting
const VIEW := Vector2(640, 360)
const CAMP := preload("res://assets/sprites/ui/city/gear_camp.png")
const CARD := Rect2(24, 44, 286, 246)       # the picture they stand in
const WORN := {"weapon": Vector2(32, 62), "armour": Vector2(32, 166), "t1": Vector2(260, 62), "t2": Vector2(260, 166)}
const TILE := Vector2(42, 42)
const BAG := Vector2(326, 62)
const WIDE := 6                             # so many things in a row of the bag, two rows are seen
const NUMBERS := Vector2(326, 168)
const INFO := Rect2(24, 300, 592, 46)
const LEAVE := Rect2(552, 9, 64, 18)
const DO_IT := Rect2(524, 314, 80, 18)
const DARK := Color(0.086, 0.067, 0.059)
const LIT := Color(0.15, 0.106, 0.078)
const TABS := ["wear", "buy", "improve", "sell"]
const TAB_NAMES := {"wear": "Wear", "buy": "Buy", "improve": "Improve weapons", "sell": "Sell"}
const DO := {"buy": "Buy", "improve": "Improve", "sell": "Sell"}

var company
var smithy := false
var tab := "wear"
var who := 0
var slot := "armour"
var pick := 0
var zone := "slots"                 # Wear: where the marker is: "faces", "slots" or "bag"
var from := 0                       # first row shown
var list: Array = []                # {id, name, icon, n, right, ok, col}
var line := ""
var tabbing := false                # the marker is on the tabs (smithy): Left / Right change them
var sheet: Node2D
var _hot: Array = []                # [{rect, call}] everything that can be tapped


func open(co, smithy_ := false) -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	company = co
	smithy = smithy_
	tab = "buy" if smithy else "wear"
	UI.veil(self, Color(0.02, 0.015, 0.015, 0.95))
	sheet = Node2D.new()
	add_child(sheet)
	sheet.position = UI.centred(self, VIEW)
	sheet.draw.connect(_paint)
	if smithy:                          # start on the best buy, and on whoever it helps
		pick = maxi(0, Gear.stock(co).find(Advice.best_buy(co)))
		if Advice.best_buy(co) != "":
			who = maxi(0, co.party.members.find(Advice.gainers(co, Advice.best_buy(co))[0]))
	fill()
	get_tree().paused = true
	if not smithy:
		Guide.tell(self, co, "gear")


func close() -> void:
	company.save()
	get_tree().paused = false
	closed.emit()
	queue_free()


func hero():
	return company.party.members[who]


########################################### The List #########################################

func fill() -> void:
	list = []
	match tab:
		"wear":                         # the whole bag; ok = it fits whoever stands there
			for id in _stash():
				var t := _thing(id, company.stash.count(id))
				t["ok"] = Gear.fits(hero(), _for_slot(id), id) if _for_slot(id) != "" else false
				t["up"] = t.ok and Advice.gain(hero(), id) > 0
				list.append(t)
		"buy":
			var best := Advice.best_buy(company)
			for id in Gear.stock(company):
				var t := _thing(id, 0)
				t["right"] = "%d gold" % Gear.price(id)
				t["ok"] = company.gold >= Gear.price(id)
				_advise(t, id, id == best)
				list.append(t)
		"improve":
			for c in company.party.members:
				var n := int(c.gear.weapon)
				list.append({"id": c.id, "name": Gear.weapon_name(c), "sub": c.name, "icon": Gear.worn_icon(c, "weapon"), "right": "the best" if n >= Gear.BEST else "%d gold, %d iron" % Gear.COST[n], "ok": Gear.can_improve(company, c)})
		"sell":
			for id in _stash():
				var t := _thing(id, company.stash.count(id))
				t["right"] = "%d gold" % Gear.worth(id)
				list.append(t)
	pick = clampi(pick, 0, maxi(0, list.size() - 1))
	if tab == "improve" and not list.is_empty():
		pick = who
	if tab == "wear":
		if list.is_empty() and zone == "bag":
			zone = "slots"
		from = clampi(from / WIDE, maxi(0, pick / WIDE - 1), pick / WIDE) * WIDE      # whole rows
	sheet.queue_redraw()


# A green arrow: this would help somebody (their faces are on the right). Gold: the best buy.
func _advise(t: Dictionary, id: String, best: bool) -> void:
	if id in company.stash:
		t["sub"] = "you have one"
	elif not Advice.gainers(company, id).is_empty():
		t["up"] = true
		t["up_col"] = UI.GOLD if best else UI.GOOD_COL


func _stash() -> Array:                # each thing once, the best first
	var out: Array = []
	for id in company.stash:
		if Gear.ITEMS.has(id) and not id in out:
			out.append(id)
	out.sort_custom(func(a, b): return Gear.ITEMS[a].rank > Gear.ITEMS[b].rank if Gear.ITEMS[a].rank != Gear.ITEMS[b].rank else Gear.ITEMS[a].name < Gear.ITEMS[b].name)
	return out


func _thing(id: String, n: int) -> Dictionary:
	var it: Dictionary = Gear.ITEMS[id]
	return {"id": id, "name": it.name, "icon": "g_" + id, "n": n, "right": "", "ok": true, "col": Gear.RANK_COL[it.rank]}


# The slot of the chosen person the marked thing would go to ("" = it does not fit them).
func _for_slot(id: String) -> String:
	if not Gear.ITEMS.has(id):
		return ""
	if tab == "wear" and Gear.ITEMS[id].slot != "armour" and slot in ["t1", "t2"]:
		return slot
	if Gear.ITEMS[id].slot == "armour":
		return "armour" if Gear.fits(hero(), "armour", id) else ""
	return "t1" if hero().gear.t1 == "" or hero().gear.t2 != "" else "t2"


######################################### Doing It ###########################################

# Gold is only spent, and things only sold, after a second word.
func ask() -> void:
	if tab == "wear" and zone != "bag":
		if zone == "slots" and _can_take_off():
			_put_on("")
		return
	if list.is_empty() or not list[pick].ok:
		return
	var t: Dictionary = list[pick]
	match tab:
		"buy":
			Confirm.ask(self, t.icon, "Buy %s?" % t.name, "", act, ["Buy", "No"])
		"improve":
			Confirm.ask(self, t.icon, "Improve %s?" % t.name, "", act, ["Improve", "No"])
		"sell":
			Confirm.ask(self, t.icon, "Sell %s?" % t.name, "You get %d gold." % Gear.worth(t.id), act, ["Sell", "No"])
		_:
			act()


# Just bought: put it on whoever it helps, at once. What they wore goes into the bag.
func _offer(id: String) -> void:
	var c = hero()
	var s := ""
	if Gear.ITEMS[id].slot == "armour":
		if Advice.gain(c, id) == 0:
			var some: Array = Advice.gainers(company, id)
			if some.is_empty():
				return
			c = some[0]
		s = "armour"
	else:
		s = "t1" if c.gear.t1 == "" else ("t2" if c.gear.t2 == "" else "")
		if s == "":
			return
	var old: String = Gear.worn_name(c, s) if s == "armour" or c.gear[s] != "" else ""
	Confirm.ask(self, "g_" + id, "Wear it now?", "For %s." % c.name + (" %s goes into the bag." % old if old != "" else ""), func():
		if Gear.wear(company, c, s, id):
			Sound.play("equip")
			line = "%s wears: %s.%s" % [c.name, Gear.ITEMS[id].name, "  %s is in the bag." % old if old != "" else ""]
			company.save()
			fill(), ["Wear it", "Later"])


func act() -> void:
	if list.is_empty() or not list[pick].ok:
		return
	var id: String = list[pick].id
	match tab:
		"wear":
			slot = _for_slot(id)
			_put_on(id)
			return
		"buy":
			if Gear.buy(company, id):
				line = "%s is in the bag." % Gear.ITEMS[id].name
				_offer(id)
		"improve":
			if Gear.improve(company, hero()):
				Sound.play("anvil")
				line = "The hammer rings until dark. %s." % Gear.weapon_name(hero())
		"sell":
			if Gear.sell(company, id):
				line = "%s, %d gold. \"Fair is fair.\"" % [Gear.ITEMS[id].name, Gear.worth(id)]
	company.save()
	fill()


func _can_take_off() -> bool:
	return slot != "weapon" and hero().gear[slot] != ""


# Onto the chosen slot, or off it (""). What was there goes into the bag.
func _put_on(id: String) -> void:
	var old: String = Gear.worn_name(hero(), slot) if _can_take_off() else ""
	if not Gear.wear(company, hero(), slot, id):
		return
	Sound.play("equip")
	line = ("%s wears: %s.  " % [hero().name, Gear.ITEMS[id].name] if id != "" else "") + ("%s is in the bag." % old if old != "" else "")
	company.save()
	fill()


func set_tab(t: String) -> void:
	tab = t
	pick = 0
	line = ""
	fill()


func set_who(i: int) -> void:
	who = posmod(i, company.party.members.size())
	fill()


func set_slot(s: String) -> void:
	slot = s
	if tab != "wear":
		tab = "wear"
	zone = "slots"
	fill()


func _tap_row(i: int) -> void:
	if tab == "improve":
		if who == i:
			ask()
		else:
			set_who(i)
	elif tab == "wear":
		var again := zone == "bag" and pick == i
		_mark(i)
		if again:
			ask()
	elif pick == i:
		ask()
	else:
		pick = i
		fill()


########################################### Painting #########################################

func _paint() -> void:
	_hot = []
	if smithy and tab != "wear":
		_paint_rack()
		return
	_paint_wear()


# ---- what they wear ----

func _box(r: Rect2, edge: Color, lit := false) -> void:
	sheet.draw_rect(r, edge)
	sheet.draw_rect(r.grow(-1), LIT if lit else DARK)


# A thing in its box, with the colour of its rank below. here = the marker is on it.
func _tile(at: Vector2, icon: String, rank: int, on: bool, here: bool, tint := Color.WHITE) -> void:
	var r := Rect2(at, TILE)
	if here:
		sheet.draw_rect(r.grow(2), UI.GOLD.lightened(0.25))
	_box(r, UI.GOLD if on else UI.BRONZE.darkened(0.45), on)
	if icon != "":
		sheet.draw_texture(UI.icon(icon), at + Vector2(7, 5), tint)
		sheet.draw_rect(Rect2(at + Vector2(3, 38), Vector2(36, 2)), Gear.RANK_COL[rank].darkened(0.0 if tint == Color.WHITE else 0.5))


func _paint_wear() -> void:
	var c = hero()
	var who_ := "%s, level %d" % [c.class_title(), c.level]
	if smithy:
		_paint_tabs()
	else:
		sheet.draw_string(UI.TITLE_FONT, Vector2(24, 25), c.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UI.GOLD)
		UI.draw_text(sheet, who_, Vector2(34 + UI.TITLE_FONT.get_string_size(c.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x, 25), 9, UI.DIM)
	UI.draw_button(sheet, LEAVE, "Leave" if smithy else "Close")
	_hot.append({"rect": LEAVE, "call": close})
	for i in company.party.members.size():
		var r := Rect2(_face(i), Vector2(34, 34))
		if zone == "faces" and i == who and not tabbing:
			sheet.draw_rect(r.grow(2), UI.GOLD.lightened(0.25))
		_box(r, UI.GOLD if i == who else UI.BRONZE.darkened(0.45), i == who)
		var f := UI.portrait(company.party.members[i].look())
		if f != null:
			sheet.draw_texture(f, r.position + Vector2.ONE, Color.WHITE if i == who else Color(0.55, 0.53, 0.53))
		_hot.append({"rect": r, "call": set_who.bind(i)})
	# ---- who, and what they wear ----
	sheet.draw_rect(CARD.grow(2), Color(0.04, 0.03, 0.03))
	sheet.draw_rect(CARD.grow(1), UI.BRONZE.darkened(0.45))
	sheet.draw_texture(CAMP, CARD.position)
	Stall.person(sheet, c.look(), 167.0, 276.0)
	if smithy:
		UI.draw_text(sheet, "%s   %s" % [c.name, who_], CARD.position + Vector2(0, 241), 9, UI.PARCHMENT, CARD.size.x, 1)
	else:
		UI.shade(sheet, Rect2(CARD.position + Vector2(0, CARD.size.y - 30), Vector2(CARD.size.x, 30)), 0.0, 0.85)
		UI.draw_xp(sheet, CARD.position + Vector2(10, 236), CARD.size.x - 20, Growth.share(c.level, c.xp), Growth.bar_words(c.level, c.xp), "To level %d" % (c.level + 1) if c.level < Growth.MAX else "Experience")
	for s in Gear.SLOTS:
		var at: Vector2 = WORN[s]
		var id: String = c.gear[s] if s != "weapon" else ""
		sheet.draw_rect(Rect2(at + Vector2(0, 42), Vector2(42, 15)), Color(0.063, 0.047, 0.043, 0.9))
		_tile(at, Gear.worn_icon(c, s), Gear.ITEMS[id].rank if Gear.ITEMS.has(id) else 0, s == slot, s == slot and zone == "slots" and not tabbing, Color(0.75, 0.72, 0.7) if s == "armour" and id == "" else Color.WHITE)
		UI.draw_text(sheet, Gear.SLOT_NAMES[s], at + Vector2(0, 53), 8, UI.GOLD if s == slot else UI.PARCHMENT, 42, 1)
		_hot.append({"rect": Rect2(at, Vector2(42, 57)), "call": set_slot.bind(s)})
	# ---- the bag ----
	UI.draw_text(sheet, "In the bag", BAG + Vector2(0, -7), 11, UI.GOLD)
	for k in WIDE * 2:
		var at := BAG + Vector2(roundf(k % WIDE * 49.6), k / WIDE * 49)
		if from + k >= list.size():
			_tile(at, "", 0, false, false)
			continue
		var t: Dictionary = list[from + k]
		var on: bool = zone == "bag" and from + k == pick
		_tile(at, t.icon, Gear.ITEMS[t.id].rank, on, on and not tabbing, Color.WHITE if t.ok else Color(0.4, 0.37, 0.36))
		if t.get("up", false):
			UI.draw_arrow_up(sheet, at + Vector2(35, 5), UI.GOOD_COL)
		if t.n > 1:
			UI.draw_text(sheet, str(t.n), at + Vector2(0, 35), 8, UI.PARCHMENT, 38, 2)
		_hot.append({"rect": Rect2(at, TILE), "call": _tap_row.bind(from + k)})
	for way in [-1, 1]:                 # more above or below
		if (way < 0 and from > 0) or (way > 0 and from + WIDE * 2 < list.size()):
			for k in 4:
				sheet.draw_rect(Rect2(610 - k, (48 if way < 0 else 163) + (k if way < 0 else -k), 1 + k * 2, 1), UI.GOLD)
	_paint_numbers()
	_paint_info()
	UI.draw_text(sheet, line, Vector2(24, 356), 8, UI.GOLD, 592, 1)


func _face(i: int) -> Vector2:
	return Vector2((344 if smithy else 326) + i * 40, 4)


# The person's numbers; what would change with the marked thing on is green or red.
func _paint_numbers() -> void:
	var c = hero()
	var now: Dictionary = Gear.sheet(c)
	var after: Dictionary = {}
	if zone == "bag" and list[pick].ok:
		after = Gear.sheet(c, _for_slot(list[pick].id), list[pick].id)
	var i := 0
	for k in now:
		var r := Rect2(NUMBERS + Vector2(roundf(i % 3 * 99.4), i / 3 * 41), Vector2(92, 37))
		var a := int(round(now[k]))
		var b := int(round(after.get(k, now[k])))
		var col: Color = UI.GOOD_COL if b > a else UI.BAD_COL
		_box(r, col.darkened(0.45) if a != b else UI.BRONZE.darkened(0.6))
		UI.draw_text(sheet, k, r.position + Vector2(8, 13), 8, UI.PARCHMENT if a != b else UI.DIM)
		UI.draw_text(sheet, str(a), r.position + Vector2(8, 30), 13, UI.PARCHMENT if a == b else UI.DIM)
		if a != b:
			var m := r.position + Vector2(17 + UI.text_w(str(a), 13), 21)
			for q in 5:                 # an arrow to the new number
				sheet.draw_rect(Rect2(m + Vector2(q, q), Vector2(1, 9 - q * 2)), col)
			UI.draw_text(sheet, str(b), m + Vector2(12, 9), 13, col)
		i += 1


# The bar at the bottom: the marked thing, what it does, and the button.
func _paint_info() -> void:
	_box(INFO, UI.GOLD)
	var c = hero()
	var bag := zone == "bag"
	var id: String = list[pick].id if bag else (c.gear[slot] if slot != "weapon" else "")
	var what := Gear.SLOT_NAMES[slot] as String
	var does: Array = []
	var col := UI.GOLD
	if Gear.ITEMS.has(id):
		var it: Dictionary = Gear.ITEMS[id]
		what = UI.cap(it.weight + " armour" if it.slot == "armour" else "trinket")
		does = Gear.effects(id)
		if does.size() > 4:
			does = ["+1 to every attribute"]
		col = Gear.RANK_COL[it.rank] if it.rank > 0 else UI.GOLD
	UI.draw_text(sheet, Gear.ITEMS[id].name if bag else Gear.worn_name(c, slot), INFO.position + Vector2(12, 20), 13, col)
	UI.draw_text(sheet, what, INFO.position + Vector2(12, 36), 9, UI.PARCHMENT)
	for i in does.size():
		UI.draw_text(sheet, does[i], INFO.position + Vector2(210 + i % 2 * 145, (27 if does.size() < 3 else 19) + i / 2 * 17), 10, UI.GOOD_COL if does[i].begins_with("+") else (UI.BAD_COL if does[i].begins_with("-") else UI.PARCHMENT))
	if bag and not list[pick].ok:
		UI.draw_text(sheet, "Too heavy for %s" % c.name, INFO.position + Vector2(0, 27), 9, UI.BAD_COL, INFO.size.x - 12, 2)
	elif bag or _can_take_off():
		UI.draw_button(sheet, DO_IT, "Wear" if bag else "Take off", true)
		_hot.append({"rect": DO_IT, "call": ask})


# ---- the smithy: things on a rack, and one page about the chosen one ----

func _paint_tabs() -> void:
	for i in TABS.size():
		var r := Rect2(24 + i * 74, 9, 70, 18)
		Stall.tab(sheet, r, {"improve": "Improve"}.get(TABS[i], TAB_NAMES[TABS[i]]), TABS[i] == tab)
		if tabbing and TABS[i] == tab:
			sheet.draw_rect(r.grow(2.0), UI.GOLD.lightened(0.25), false, 1.0)
		_hot.append({"rect": r.grow(4), "call": set_tab.bind(TABS[i])})


func _say(text: String, at: Vector2, size: int, col: Color, w := -1.0, align := 0) -> void:
	UI.draw_text(sheet, text, at.round(), size, col, w, align)


func _paint_rack() -> void:
	Stall.twice(sheet, BACK, Vector2.ZERO)
	Stall.top(sheet)
	_paint_tabs()
	_box(PAPER, UI.GOLD)
	Stall.purse(sheet, company.gold, company.iron)
	_hot.append({"rect": Stall.LEAVE, "call": close})
	# ---- who: large, beside the fire ----
	Stall.person(sheet, hero().look(), 204.0, 312.0)
	_paint_faces(list[pick].id if tab == "buy" and not list.is_empty() else "", Vector2(200.0, 320.0))
	# ---- the things on the shelves ----
	from = clampi(from / COLS, maxi(0, pick / COLS - 2), pick / COLS) * COLS      # whole rows
	for k in mini(COLS * 3, list.size() - from):
		var t: Dictionary = list[from + k]
		var at := Vector2(462.0 + (k % COLS) * 68.0, 126.0 + (k / COLS) * 90.0)
		Stall.goods(sheet, at, t.icon, str(t.right).get_slice(",", 0), from + k == pick, 0 if t.ok else 2, 12.0, t.get("up_col", Color.TRANSPARENT))
		if t.get("n", 0) > 1:
			Stall.say(sheet, "%d x" % t.n, at + Vector2(-34, -40), 11, UI.PARCHMENT)
		_hot.append({"rect": Rect2(at - Vector2(33, 58), Vector2(66, 89)), "call": _tap_row.bind(from + k)})
	for way in [-1, 1]:                 # more above or below
		if (way < 0 and from > 0) or (way > 0 and from + COLS * 3 < list.size()):
			var r := Rect2(512, 43 if way < 0 else 340, 36, 16)
			for k in 5:
				sheet.draw_rect(Rect2(530 - 2 - k * 2, r.position.y + (2 + k * 2 if way < 0 else 10 - k * 2), 4 + k * 4, 2), UI.GOLD)
			_hot.append({"rect": r, "call": _shelf.bind(way)})
	if line != "":
		Stall.speech(sheet, UI.wrap(line, 12, 170.0, true), Vector2(16, 50), 190.0)
	if list.is_empty():
		_say("Nothing to sell", PAGE.position + Vector2(0, 26), 13, UI.PARCHMENT, PAGE.size.x, 1)
		return
	_paint_paper(list[pick])
	UI.draw_button(sheet, DO_BTN, DO[tab] if list[pick].ok else {"buy": "Too dear", "improve": "The best" if int(hero().gear.weapon) >= Gear.BEST else "We need more"}.get(tab, DO[tab]), list[pick].ok)
	_hot.append({"rect": DO_BTN, "call": ask})


func _shelf(way: int) -> void:
	if tab == "improve" or list.is_empty():
		return
	pick = clampi(pick + way * COLS, 0, list.size() - 1)
	fill()


# The name, and only the numbers that change for whoever stands before the fire.
func _paint_paper(t: Dictionary) -> void:
	var p := PAGE.position
	var w := PAGE.size.x
	var c = hero()
	var y := 20.0
	for l in UI.wrap(t.name, 15, w, true):
		_say(l, p + Vector2(0, y), 12, UI.PARCHMENT, w, 1)
		y += 15.0
	var after: Dictionary = {}
	if Gear.ITEMS.has(t.id):
		var it: Dictionary = Gear.ITEMS[t.id]
		_say(UI.cap(it.weight + " armour" if it.slot == "armour" else "trinket"), p + Vector2(0, y - 1), 10, UI.DIM, w, 1)
		y += 22.0
		if tab == "sell" or it.slot != "armour":      # what it does
			var e: Array = Gear.effects(t.id)
			for l in (e if e.size() <= 4 else ["+1 to every attribute"]):
				for v in UI.wrap(l, 13, w, true):
					_say(v, p + Vector2(0, y), 10, UI.PARCHMENT, w, 1)
					y += 15.0
			return
		var s := _for_slot(t.id)
		if s == "":
			for l in UI.wrap("Too heavy for %s" % c.name, 14, w, true):
				_say(l, p + Vector2(0, y), 11, UI.BAD_COL, w, 1)
				y += 15.0
			return
		after = Gear.sheet(c, s, t.id)
	else:
		_say(c.name, p + Vector2(0, y - 1), 10, UI.DIM, w, 1)
		y += 22.0
		var n := int(c.gear.weapon)
		if n >= Gear.BEST:
			return
		after = Gear.sheet(c, "weapon", n + 1)
		_say("%d gold, %d iron" % Gear.COST[n], p + Vector2(0, y), 10, UI.PARCHMENT if t.ok else UI.BAD_COL, w, 1)
		y += 20.0
	var now: Dictionary = Gear.sheet(c)
	var some := false
	for k in now:
		var a := int(round(now[k]))
		var b := int(round(after.get(k, now[k])))
		if a == b:
			continue
		some = true
		_say(k, p + Vector2(0, y), 10, UI.DIM)
		_say(str(a), p + Vector2(44, y), 10, UI.PARCHMENT, 26, 2)
		Stall.becomes(sheet, p + Vector2(81, y - 4))
		_say(str(b), p + Vector2(100, y), 10, UI.GOOD_COL if b > a else UI.BAD_COL)
		y += 16.0
	if not some:
		_say("No change", p + Vector2(0, y), 10, UI.DIM, w, 1)


# Our faces: a green arrow = better than what they have, a cross = too heavy. Tap one to see it on them.
func _paint_faces(id: String, mid: Vector2) -> void:
	var some: Array = company.party.members
	var x := mid.x - some.size() * 18.0 + 1.0
	var armour: bool = Gear.ITEMS.has(id) and Gear.ITEMS[id].slot == "armour"
	for i in some.size():
		var m = some[i]
		var r := Rect2(x + i * 36.0, mid.y, 34, 34)
		var can: bool = not armour or Gear.fits(m, "armour", id)
		sheet.draw_rect(r, UI.GOLD if i == who else Color("4a3024"))
		sheet.draw_rect(r.grow(-1), Color(0.16, 0.11, 0.1))
		var f := UI.portrait(m.look())
		if f != null:
			sheet.draw_texture_rect(f, r.grow(-1), false, (Color.WHITE if i == who else Color(0.7, 0.65, 0.63)) if can else Color(0.32, 0.26, 0.25))
		if not can:
			for d in 9:
				for v in [d, 8 - d]:
					sheet.draw_rect(Rect2(r.position + Vector2(8 + d * 2, 8 + v * 2), Vector2(2, 2)), Color("9c3a2e"))
		elif id != "" and Advice.gain(m, id) > 0:
			UI.draw_arrow_up(sheet, r.end - Vector2(7, 12), UI.GOOD_COL)
		_hot.append({"rect": r, "call": set_who.bind(i)})


############################################ Input ###########################################

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			for h in _hot:
				if h.rect.has_point(event.position - sheet.position):
					tabbing = false
					h.call.call()
					break
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var d := -1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1
			if tab != "wear":
				_move(d)
			elif not list.is_empty():
				_mark(clampi(pick + d * WIDE, 0, list.size() - 1))
	elif event is InputEventKey and event.pressed:
		var k: int = event.physical_keycode
		var racked: bool = smithy and tab != "wear"
		if tabbing and k in [KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D]:
			set_tab(TABS[posmod(TABS.find(tab) + (-1 if k in [KEY_LEFT, KEY_A] else 1), TABS.size())])
		elif tabbing and k in [KEY_DOWN, KEY_S, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E]:
			tabbing = false
			sheet.queue_redraw()
		elif tabbing and k in [KEY_UP, KEY_W]:
			pass
		elif smithy and k in [KEY_UP, KEY_W] and _top():
			tabbing = true
			sheet.queue_redraw()
		elif racked and k in [KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D]:
			_move(-1 if k in [KEY_LEFT, KEY_A] else 1)
		elif racked and k in [KEY_UP, KEY_W, KEY_DOWN, KEY_S]:
			if tab == "improve":
				set_who(clampi(who + (-COLS if k in [KEY_UP, KEY_W] else COLS), 0, list.size() - 1))
			elif not list.is_empty():
				pick = clampi(pick + (-COLS if k in [KEY_UP, KEY_W] else COLS), 0, list.size() - 1)
				fill()
		elif k in [KEY_UP, KEY_W]:
			_step(Vector2i.UP)
		elif k in [KEY_DOWN, KEY_S]:
			_step(Vector2i.DOWN)
		elif k in [KEY_LEFT, KEY_A]:
			_step(Vector2i.LEFT)
		elif k in [KEY_RIGHT, KEY_D]:
			_step(Vector2i.RIGHT)
		elif event.echo:
			pass
		elif k in [KEY_G, KEY_ESCAPE, KEY_BACKSPACE]:
			close()
		elif k == KEY_TAB and smithy:
			set_tab(TABS[(TABS.find(tab) + 1) % TABS.size()])
		elif k >= KEY_1 and k <= KEY_4:
			set_slot(Gear.SLOTS[k - KEY_1])
		elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E]:
			ask()
	else:
		return
	get_viewport().set_input_as_handled()


# Nothing above the marked thing but the tabs.
func _top() -> bool:
	return pick < COLS if tab != "wear" else zone == "faces"


func _move(d: int) -> void:
	if tab == "improve":
		set_who(who + d)
	elif not list.is_empty():
		pick = posmod(pick + d, list.size())
		line = ""
		fill()


# The marker onto a thing in the bag; the slot it would go to lights up.
func _mark(i: int) -> void:
	zone = "bag"
	pick = i
	line = ""
	if list[pick].ok:
		slot = _for_slot(list[pick].id)
	fill()


# Wear: one step of the marker. Faces above, what they wear on the left (two by two), the bag on the right.
func _step(d: Vector2i) -> void:
	line = ""
	var at: int = Gear.SLOTS.find(slot)              # weapon, armour | trinket, trinket
	match zone:
		"faces":
			if d.x != 0:
				set_who(who + d.x)
			elif d.y > 0:
				zone = "slots"
		"slots":
			if d.y != 0:
				if posmod(at, 2) + d.y < 0:
					zone = "faces"
				elif at % 2 + d.y < 2:
					slot = Gear.SLOTS[at + d.y]
			elif at + d.x * 2 >= 4 and not list.is_empty():
				_mark(clampi(from + (WIDE if at % 2 == 1 else 0), 0, list.size() - 1))
			elif at + d.x * 2 in [0, 1, 2, 3]:
				slot = Gear.SLOTS[at + d.x * 2]
		"bag":
			if d.x < 0 and pick % WIDE == 0:
				zone = "slots"                  # back to the slot that is lit
			elif d.y < 0 and pick < WIDE:
				zone = "faces"
			elif d.x != 0 and pick + d.x < list.size() and (d.x < 0 or pick % WIDE < WIDE - 1):
				_mark(pick + d.x)
			elif d.y > 0 and pick / WIDE < (list.size() - 1) / WIDE or d.y < 0:
				_mark(mini(pick + d.y * WIDE, list.size() - 1))
	fill()
