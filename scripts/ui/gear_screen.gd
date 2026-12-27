extends CanvasLayer
# Equipment. On the left who, and their four slots; in the middle what there is; on the right what
# it is, and how every number would change. At the smithy it also buys, improves and sells.
#
#   Left / Right     who                1-4             which slot (Wear)
#   Up / Down        which thing        Enter / E       wear it, buy it, improve it, sell it
#   5 to 9 and 0     spend an attribute point (after a new level)
#   Tab              Wear, Buy, Improve, Sell           G / Esc   close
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
const DO_BTN := Rect2(294, 240, 122, 26)
const VIEW := Vector2(640, 360)
const LEFT := Rect2(8, 32, 196, 306)
const MID := Rect2(212, 32, 216, 306)
const RIGHT := Rect2(436, 32, 196, 306)
const ROW := 27.0
const SHOWN := 10
const LEAVE := Rect2(436, 8, 70, 18)
const DO_IT := Rect2(436, 340, 196, 18)
const TABS := ["wear", "buy", "improve", "sell"]
const TAB_NAMES := {"wear": "Wear", "buy": "Buy", "improve": "Improve weapons", "sell": "Sell"}
const DO := {"wear": "wear", "buy": "buy", "improve": "improve", "sell": "sell"}

var company
var smithy := false
var tab := "wear"
var who := 0
var slot := "armour"
var pick := 0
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
	_ink_on = UI.ink_layer(sheet, _words)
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
		"wear":
			if slot == "weapon":
				list.append({"id": "weapon", "name": Gear.weapon_name(hero()), "icon": Gear.worn_icon(hero(), "weapon"), "ok": false})
			else:
				if hero().gear[slot] != "":
					if slot == "armour":        # what they came with is never lost
						list.append({"id": "", "name": _first_name(hero()), "icon": _first_icon(hero()), "sub": "%s's own" % hero().name, "ok": true})
					else:
						list.append({"id": "", "name": "Take it off", "icon": "", "ok": true})
				for id in _stash():
					if Gear.fits(hero(), slot, id):
						var t := _thing(id, company.stash.count(id))
						if Advice.gain(hero(), id) > 0:
							t.merge({"up": true, "up_col": UI.GOOD_COL})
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
	from = clampi(from, maxi(0, pick - SHOWN + 1), pick)
	sheet.queue_redraw()


# The clothes somebody came with, whatever they wear now.
func _first_name(c) -> String:
	return _bare(c, func(): return Gear.worn_name(c, "armour"))


func _first_icon(c) -> String:
	return _bare(c, func(): return Gear.worn_icon(c, "armour"))


func _bare(c, what: Callable) -> String:
	var was: String = c.gear.armour
	c.gear.armour = ""
	var out: String = what.call()
	c.gear.armour = was
	return out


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
	if tab == "wear":
		return slot
	if not Gear.ITEMS.has(id):
		return ""
	if Gear.ITEMS[id].slot == "armour":
		return "armour" if Gear.fits(hero(), "armour", id) else ""
	return "t1" if hero().gear.t1 == "" or hero().gear.t2 != "" else "t2"


######################################### Doing It ###########################################

# Gold is only spent, and things only sold, after a second word.
func ask() -> void:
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
			var name_: String = Gear.worn_name(hero(), slot)
			var old: bool = slot == "armour" or (slot != "weapon" and hero().gear[slot] != "")
			if Gear.wear(company, hero(), slot, id):
				Sound.play("equip")
				line = ("%s wears: %s.  " % [hero().name, _first_name(hero())] if slot == "armour" else "") + "%s is in the bag." % name_ if id == "" else "%s wears: %s.%s" % [hero().name, Gear.ITEMS[id].name, "  %s is in the bag." % name_ if old else ""]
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


func spend(k: String) -> void:
	if Growth.spend(hero(), k):
		line = "%s: %s is now %d. %s" % [hero().name, Cfg.ATTR_NAMES[k], hero().attr(k), Cfg.ATTR_WORDS[k]]
		company.save()
		fill()


func set_tab(t: String) -> void:
	tab = t
	pick = 0
	line = ""
	fill()


func set_who(i: int) -> void:
	who = posmod(i, company.party.members.size())
	if tab == "wear":
		pick = 0
	fill()


func set_slot(s: String) -> void:
	slot = s
	if tab != "wear":
		tab = "wear"
	pick = 0
	fill()


func _tap_row(i: int) -> void:
	if tab == "improve":
		if who == i:
			ask()
		else:
			set_who(i)
	elif pick == i:
		ask()
	else:
		pick = i
		fill()


########################################### Painting #########################################

var _words: Array = []               # what is written on the smith's paper now
var _ink_on: Node2D


func _paint() -> void:
	_hot = []
	_words.clear()
	_ink_on.queue_redraw()
	if smithy and tab != "wear":
		_paint_rack()
		return
	var x := 10.0
	for t in TABS if smithy else ["wear"]:
		var w: float = 24.0 + UI.wrap(TAB_NAMES[t], 10, 400.0)[0].length() * 5.6
		var r := Rect2(x, 8, w, 18)
		UI.draw_panel(sheet, r, UI.GOLD if t == tab else UI.EDGE, Color(0.19, 0.135, 0.095) if t == tab else Color(0.075, 0.062, 0.06))
		UI.draw_text(sheet, TAB_NAMES[t], Vector2(x, 21), 10, UI.GOLD if t == tab else UI.PARCHMENT, w, 1)
		if tabbing and t == tab:
			sheet.draw_rect(r.grow(2.0), UI.GOLD, false, 1.0)
		_hot.append({"rect": r, "call": set_tab.bind(t)})
		x += w + 6.0
	sheet.draw_texture(UI.icon("coin", true), Vector2(530, 9))
	UI.draw_text(sheet, str(company.gold), Vector2(550, 21), 10, UI.PARCHMENT)
	sheet.draw_texture(UI.icon("iron", true), Vector2(584, 9))
	UI.draw_text(sheet, str(company.iron), Vector2(604, 21), 10, UI.PARCHMENT)
	_paint_who()
	_paint_list()
	_paint_thing()
	UI.draw_button(sheet, LEAVE, "Leave" if smithy else "Close")
	_hot.append({"rect": LEAVE, "call": close})
	if not list.is_empty() and not (tab == "wear" and slot == "weapon"):
		UI.draw_button(sheet, DO_IT, UI.cap(DO[tab]), list[pick].ok)
		_hot.append({"rect": DO_IT, "call": ask})
	UI.draw_text(sheet, line, Vector2(8, 353), 9, UI.GOLD, 420, 1)


func _paint_who() -> void:
	UI.draw_panel(sheet, LEFT)
	var p := LEFT.position
	var c = hero()
	for i in company.party.members.size():
		var m = company.party.members[i]
		var r := Rect2(p + Vector2(8 + i * 37, 8), Vector2(34, 34))
		sheet.draw_rect(r, UI.GOLD if i == who else UI.BRONZE.darkened(0.45))
		sheet.draw_rect(r.grow(-1), Color(0.17, 0.145, 0.135))
		var f := UI.portrait(m.look())
		if f != null:
			sheet.draw_texture(f, r.position + Vector2.ONE, Color.WHITE if i == who else Color(0.55, 0.53, 0.53))
		if tab == "buy" and not list.is_empty() and Advice.gain(m, list[pick].id) > 0:      # it would help them
			UI.draw_arrow_up(sheet, r.end - Vector2(6, 11), UI.GOOD_COL)
		_hot.append({"rect": r, "call": set_who.bind(i)})
	UI.draw_text(sheet, c.name, p + Vector2(10, 60), 12, UI.GOLD)
	UI.draw_text(sheet, "%s %s" % [c.race_name(), c.class_title()], p + Vector2(10, 73), 8, UI.DIM)
	UI.draw_text(sheet, "Can wear: %s" % {"light": "light armour", "medium": "light and medium armour", "heavy": "any armour"}[c.armour], p + Vector2(10, 85), 8, UI.DIM)
	for i in Gear.SLOTS.size():
		var s: String = Gear.SLOTS[i]
		var r := Rect2(p + Vector2(8, 94 + i * 40), Vector2(180, 37))
		var on: bool = tab == "wear" and s == slot
		sheet.draw_rect(r, UI.GOLD if on else UI.BRONZE.darkened(0.45))
		sheet.draw_rect(r.grow(-1), Color(0.19, 0.135, 0.095) if on else Color(0.1, 0.082, 0.077))
		var ic := Gear.worn_icon(c, s)
		if ic != "":
			var plain: bool = s == "armour" and c.gear.armour == ""
			sheet.draw_texture(UI.icon(ic), r.position + Vector2(5, 4), Color(0.6, 0.58, 0.56) if plain else Color.WHITE)
		UI.draw_text(sheet, Gear.SLOT_NAMES[s], r.position + Vector2(39, 14), 8, UI.DIM)
		var worn: bool = s != "weapon" and Gear.ITEMS.has(c.gear[s])
		UI.draw_text(sheet, Gear.worn_name(c, s), r.position + Vector2(39, 28), 9, Gear.RANK_COL[Gear.ITEMS[c.gear[s]].rank] if worn else (UI.PARCHMENT if s == "weapon" or s == "armour" else UI.DIM))
		_hot.append({"rect": r, "call": set_slot.bind(s)})
	# Level, experience, and the attributes; with a point to spend every one of them is a button.
	UI.draw_text(sheet, "Level %d" % c.level, p + Vector2(10, 60), 10, UI.PARCHMENT, 176, 2)
	var full: bool = c.level >= Growth.MAX
	var bar := Rect2(p + Vector2(120, 66), Vector2(66, 4))
	sheet.draw_rect(bar, Color(0.06, 0.05, 0.05))
	sheet.draw_rect(Rect2(bar.position, Vector2(bar.size.x * (1.0 if full else float(c.xp) / Growth.NEED[c.level - 1]), 4)), UI.GOLD)
	if c.points > 0:
		UI.draw_text(sheet, "%d point%s to spend: choose one" % [c.points, "" if c.points == 1 else "s"], p + Vector2(8, 266), 8, UI.GOLD, 180, 1)
	for i in Cfg.ATTRS.size():
		var k: String = Cfg.ATTRS[i]
		var r := Rect2(p + Vector2(8 + (i % 4) * 45.5, 270 + (i / 4) * 17), Vector2(43.5, 15))
		if c.points > 0 and c.attrs[k] < Growth.most(c, k):
			sheet.draw_rect(r, UI.GOLD)
			sheet.draw_rect(r.grow(-1), Color(0.19, 0.135, 0.095))
			_hot.append({"rect": r, "call": spend.bind(k)})
		UI.draw_text(sheet, "%s %d" % [str(Cfg.ATTR_NAMES[k]) if k in ["lck", "spd"] else str(Cfg.ATTR_NAMES[k]).substr(0, 3), c.attr(k)], r.position + Vector2(0, 11), 8, UI.PARCHMENT, 43.5, 1)


func _paint_list() -> void:
	UI.draw_panel(sheet, MID)
	var p := MID.position
	var head: String = {"wear": "%s: what fits" % Gear.SLOT_NAMES[slot], "buy": "Almaz has", "improve": "Make a weapon better", "sell": "In the bag"}[tab]
	UI.draw_text(sheet, head, p + Vector2(10, 17), 10, UI.GOLD)
	if list.is_empty():
		UI.draw_text(sheet, "Nothing yet.", p + Vector2(10, 40), 9, UI.PARCHMENT)
		var y := 54.0
		for l in UI.wrap("Chests, monsters and demons leave things behind. Almaz sells the rest.", 8, MID.size.x - 20.0):
			UI.draw_text(sheet, l, p + Vector2(10, y), 8, UI.DIM)
			y += 11.0
		return
	from = clampi(from, 0, maxi(0, list.size() - SHOWN))      # the list may have become shorter
	for k in mini(SHOWN, list.size()):
		var i := from + k
		var t: Dictionary = list[i]
		var r := Rect2(p + Vector2(6, 25 + k * ROW), Vector2(MID.size.x - 12, ROW - 2))
		var on := i == pick
		sheet.draw_rect(r, UI.GOLD if on else UI.BRONZE.darkened(0.55))
		sheet.draw_rect(r.grow(-1), Color(0.19, 0.135, 0.095) if on else Color(0.1, 0.082, 0.077))
		if t.icon != "":
			sheet.draw_texture(UI.icon(t.icon, true), r.position + Vector2(5, 4))
		var col: Color = t.get("col", UI.PARCHMENT)
		UI.draw_text(sheet, t.name + ("  x%d" % t.n if t.get("n", 0) > 1 else ""), r.position + Vector2(26, 11 if t.has("sub") else 16), 9, col if t.ok or tab == "wear" else col.darkened(0.35))
		if t.has("sub"):
			UI.draw_text(sheet, UI.cap(t.sub), r.position + Vector2(26, 21), 8, UI.DIM)
		if t.get("up", false):
			UI.draw_arrow_up(sheet, r.position + Vector2(r.size.x - 58, 8), t.up_col)
		UI.draw_text(sheet, t.get("right", ""), r.position + Vector2(0, 16), 8, UI.GOLD if t.ok else UI.BAD_COL, r.size.x - 6, 2)
		_hot.append({"rect": r, "call": _tap_row.bind(i)})
	if list.size() > SHOWN:
		UI.draw_text(sheet, "%d of %d" % [pick + 1, list.size()], p + Vector2(0, 17), 8, UI.DIM, MID.size.x - 10, 2)


# ---- the smithy: things on a rack, and one paper about the chosen one ----

func _ink(text: String, at: Vector2, size: int, col := Stall.INK, w := -1.0, align := 0) -> void:
	_words.append([text, at.round(), size + 3, col, w, align])


func _paint_rack() -> void:
	Stall.twice(sheet, BACK, Vector2.ZERO)
	sheet.draw_rect(Rect2(0, 0, 640, 40), Color(0.03, 0.02, 0.02, 0.45))
	var x := 8.0
	for t in TABS:
		var r := Rect2(x, 5, 76, 28)
		Stall.tab(sheet, r, {"improve": "Improve"}.get(t, TAB_NAMES[t]), t == tab)
		if tabbing and t == tab:
			sheet.draw_rect(r.grow(1.0), UI.GOLD, false, 1.0)
		_hot.append({"rect": r, "call": set_tab.bind(t)})
		x += 82.0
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
		_ink("Nothing to sell", PAGE.position + Vector2(0, 26), 13, Stall.INK, PAGE.size.x, 1)
		return
	_paint_paper(list[pick])
	Stall.strap(sheet, DO_BTN, UI.cap(DO[tab]) if list[pick].ok else {"buy": "Too dear", "improve": "The best" if int(hero().gear.weapon) >= Gear.BEST else "We need more"}.get(tab, UI.cap(DO[tab])), list[pick].ok)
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
		_ink(l, p + Vector2(0, y), 12, Stall.INK, w, 1)
		y += 15.0
	var after: Dictionary = {}
	if Gear.ITEMS.has(t.id):
		var it: Dictionary = Gear.ITEMS[t.id]
		_ink(UI.cap(it.weight + " armour" if it.slot == "armour" else "trinket"), p + Vector2(0, y - 1), 10, Stall.PALE, w, 1)
		y += 22.0
		if tab == "sell" or it.slot != "armour":      # what it does
			var e: Array = Gear.effects(t.id)
			for l in (e if e.size() <= 4 else ["+1 to every attribute"]):
				for v in UI.wrap(l, 13, w, true):
					_ink(v, p + Vector2(0, y), 10, Stall.INK, w, 1)
					y += 15.0
			return
		var s := _for_slot(t.id)
		if s == "":
			for l in UI.wrap("Too heavy for %s" % c.name, 14, w, true):
				_ink(l, p + Vector2(0, y), 11, Stall.RED, w, 1)
				y += 15.0
			return
		after = Gear.sheet(c, s, t.id)
	else:
		_ink(c.name, p + Vector2(0, y - 1), 10, Stall.PALE, w, 1)
		y += 22.0
		var n := int(c.gear.weapon)
		if n >= Gear.BEST:
			return
		after = Gear.sheet(c, "weapon", n + 1)
		_ink("%d gold, %d iron" % Gear.COST[n], p + Vector2(0, y), 10, Stall.INK if t.ok else Stall.RED, w, 1)
		y += 20.0
	var now: Dictionary = Gear.sheet(c)
	var some := false
	for k in now:
		var a := int(round(now[k]))
		var b := int(round(after.get(k, now[k])))
		if a == b:
			continue
		some = true
		_ink(k, p + Vector2(0, y), 10, Stall.PALE)
		_ink(str(a), p + Vector2(44, y), 10, Stall.INK, 26, 2)
		Stall.becomes(sheet, p + Vector2(81, y - 4))
		_ink(str(b), p + Vector2(100, y), 10, Stall.GREEN if b > a else Stall.RED)
		y += 16.0
	if not some:
		_ink("No change", p + Vector2(0, y), 10, Stall.PALE, w, 1)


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


# Who can wear this armour: a green arrow = better than what they have, a red cross = too heavy.
func _paint_wearers(id: String, y: float) -> float:
	UI.draw_text(sheet, "Who can wear it", RIGHT.position + Vector2(10, y + 6), 8, UI.DIM)
	var i := 0
	for m in company.party.members:
		var r := Rect2(RIGHT.position + Vector2(10 + i * 35, y + 11), Vector2(32, 32))
		var can: bool = Gear.fits(m, "armour", id)
		var up: bool = Advice.gain(m, id) > 0
		sheet.draw_rect(r, UI.GOOD_COL if up else (UI.BRONZE if can else UI.BAD_COL.darkened(0.3)))
		sheet.draw_rect(r.grow(-1), Color(0.17, 0.145, 0.135))
		var f := UI.portrait(m.look())
		if f != null:
			sheet.draw_texture_rect(f, r.grow(-1), false, Color.WHITE if can else Color(0.35, 0.3, 0.3))
		if up:
			UI.draw_arrow_up(sheet, r.end - Vector2(6, 10), UI.GOOD_COL)
		elif not can:
			for k in [Color(0.05, 0.03, 0.03), UI.BAD_COL]:
				var w := 4.0 if k != UI.BAD_COL else 2.0
				sheet.draw_line(r.position + Vector2(8, 8), r.end - Vector2(8, 8), k, w)
				sheet.draw_line(r.position + Vector2(24, 8), r.position + Vector2(8, 24), k, w)
		i += 1
	return y + 46.0


# The marked thing, and the chosen person's numbers with it on.
func _paint_thing() -> void:
	UI.draw_panel(sheet, RIGHT)
	var p := RIGHT.position
	var id: String = list[pick].id if not list.is_empty() else ""
	var c = hero()
	var y := 0.0
	var after: Dictionary = {}
	var note := ""
	if Gear.ITEMS.has(id):
		var it: Dictionary = Gear.ITEMS[id]
		sheet.draw_texture(UI.icon("g_" + id), p + Vector2(10, 9))
		UI.draw_text(sheet, it.name, p + Vector2(44, 21), 10, Gear.RANK_COL[it.rank])
		UI.draw_text(sheet, "%s %s" % [Gear.RANKS[it.rank], it.weight + " armour" if it.slot == "armour" else "trinket"], p + Vector2(44, 34), 8, UI.DIM)
		y = 53.0
		var e: Array = Gear.effects(id)
		if e.size() > 4:
			e = ["+1 to every attribute"]
		for l in e:
			UI.draw_text(sheet, l, p + Vector2(10, y), 9, UI.PARCHMENT)
			y += 12.0
		y += 2.0
		if it.slot == "armour":
			y = _paint_wearers(id, y)
		for l in UI.wrap(it.text, 8, RIGHT.size.x - 20.0) if it.slot != "armour" else []:
			UI.draw_text(sheet, l, p + Vector2(10, y), 8, UI.DIM)
			y += 10.5
		var s := _for_slot(id)
		if s != "":
			after = Gear.sheet(c, s, id)
		else:
			note = "Too heavy for %s" % c.name
	elif tab == "improve" or slot == "weapon":
		var n := int(c.gear.weapon)
		sheet.draw_texture(UI.icon(Gear.worn_icon(c, "weapon")), p + Vector2(10, 9))
		UI.draw_text(sheet, Gear.weapon_name(c), p + Vector2(44, 21), 10, UI.PARCHMENT)
		UI.draw_text(sheet, "%s's own" % c.name, p + Vector2(44, 34), 8, UI.DIM)
		y = 53.0
		var words := "As good as a weapon gets." if n >= Gear.BEST else ("+%d for %d gold and %d demon iron. Orcs, ogres and captains carry it." % [n + 1, Gear.COST[n][0], Gear.COST[n][1]] if tab == "improve" else "Nobody swaps this one. Almaz, in Smiths' street, can make it better.")
		for l in UI.wrap(words, 9, RIGHT.size.x - 20.0):
			UI.draw_text(sheet, l, p + Vector2(10, y), 9, UI.PARCHMENT)
			y += 12.0
		if tab == "improve" and n < Gear.BEST:
			after = Gear.sheet(c, "weapon", n + 1)
	elif tab == "wear" and not list.is_empty():
		UI.draw_text(sheet, list[pick].name, p + Vector2(10, 21), 10, UI.PARCHMENT)
		after = Gear.sheet(c, slot, "")
	var now: Dictionary = Gear.sheet(c)
	var top := RIGHT.size.y - 12.0 - now.size() * 13.0
	UI.draw_text(sheet, c.name if note == "" else note, p + Vector2(10, top - 9), 9, UI.GOLD if note == "" else UI.BAD_COL)
	for k in now:
		UI.draw_text(sheet, k, p + Vector2(10, top + 5), 9, UI.DIM)
		var a := int(round(now[k]))
		var b := int(round(after.get(k, now[k])))
		UI.draw_text(sheet, str(a), p + Vector2(0, top + 5), 9, UI.PARCHMENT, 118, 2)
		if a != b:
			UI.draw_text(sheet, "to", p + Vector2(122, top + 5), 8, UI.DIM)
			UI.draw_text(sheet, "%d  (%s%d)" % [b, "+" if b > a else "", b - a], p + Vector2(136, top + 5), 9, UI.GOOD_COL if b > a else UI.BAD_COL)
		top += 13.0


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
			_move(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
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
		elif k in [KEY_UP, KEY_W, KEY_DOWN, KEY_S]:
			_move(-1 if k in [KEY_UP, KEY_W] else 1)
		elif event.echo:
			pass
		elif k in [KEY_G, KEY_ESCAPE, KEY_BACKSPACE]:
			close()
		elif k in [KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D]:
			set_who(who + (-1 if k in [KEY_LEFT, KEY_A] else 1))
		elif k == KEY_TAB and smithy:
			set_tab(TABS[(TABS.find(tab) + 1) % TABS.size()])
		elif k >= KEY_1 and k <= KEY_4:
			set_slot(Gear.SLOTS[k - KEY_1])
		elif k in [KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_MINUS]:
			spend(Cfg.ATTRS[[KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_MINUS].find(k)])
		elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E]:
			ask()
	else:
		return
	get_viewport().set_input_as_handled()


# Nothing above the marked thing but the tabs.
func _top() -> bool:
	return pick < COLS if tab != "wear" else pick == 0 and slot == Gear.SLOTS[0]


func _move(d: int) -> void:
	if tab == "improve":
		set_who(who + d)
		return
	if tab == "wear" and (pick + d < 0 or pick + d >= list.size()):      # past the end of the list: on to the next slot (weapon, armour, trinkets)
		set_slot(Gear.SLOTS[posmod(Gear.SLOTS.find(slot) + d, Gear.SLOTS.size())])
		pick = 0 if d > 0 else maxi(0, list.size() - 1)
		fill()
		return
	if list.is_empty():
		return
	pick = posmod(pick + d, list.size())
	line = ""
	fill()
