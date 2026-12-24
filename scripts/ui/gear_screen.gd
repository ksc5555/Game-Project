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
const VIEW := Vector2(640, 360)
const LEFT := Rect2(8, 32, 196, 306)
const MID := Rect2(212, 32, 216, 306)
const RIGHT := Rect2(436, 32, 196, 306)
const ROW := 27.0
const SHOWN := 10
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
var sheet: Node2D
var _hot: Array = []                # [{rect, call}] everything that can be tapped


func open(co, smithy_ := false) -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	company = co
	smithy = smithy_
	tab = "buy" if smithy else "wear"
	var dark := ColorRect.new()
	dark.color = Color(0.02, 0.015, 0.015, 0.95)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dark)
	sheet = Node2D.new()
	add_child(sheet)
	sheet.position = ((get_viewport().get_visible_rect().size - VIEW) / 2.0).round()
	sheet.draw.connect(_paint)
	fill()
	get_tree().paused = true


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
					list.append({"id": "", "name": "Take it off", "icon": "", "ok": true})
				for id in _stash():
					if Gear.fits(hero(), slot, id):
						list.append(_thing(id, company.stash.count(id)))
		"buy":
			for id in Gear.stock(company):
				var t := _thing(id, 0)
				t["right"] = "%d gold" % Gear.price(id)
				t["ok"] = company.gold >= Gear.price(id)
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

func act() -> void:
	if list.is_empty() or not list[pick].ok:
		return
	var id: String = list[pick].id
	match tab:
		"wear":
			var name_: String = Gear.worn_name(hero(), slot)
			if Gear.wear(company, hero(), slot, id):
				Sound.play("equip")
				line = "%s takes off: %s." % [hero().name, name_] if id == "" else "%s wears: %s." % [hero().name, Gear.ITEMS[id].name]
		"buy":
			if Gear.buy(company, id):
				line = "Sold: %s. It is with your things; Tab, then Wear." % Gear.ITEMS[id].name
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
			act()
		else:
			set_who(i)
	elif pick == i:
		act()
	else:
		pick = i
		fill()


########################################### Painting #########################################

func _paint() -> void:
	_hot = []
	var x := 10.0
	for t in TABS if smithy else ["wear"]:
		var w: float = 24.0 + UI.wrap(TAB_NAMES[t], 10, 400.0)[0].length() * 5.6
		var r := Rect2(x, 8, w, 18)
		UI.draw_panel(sheet, r, UI.GOLD if t == tab else UI.EDGE, Color(0.19, 0.135, 0.095) if t == tab else Color(0.075, 0.062, 0.06))
		UI.draw_text(sheet, TAB_NAMES[t], Vector2(x, 21), 10, UI.GOLD if t == tab else UI.PARCHMENT, w, 1)
		_hot.append({"rect": r, "call": set_tab.bind(t)})
		x += w + 6.0
	sheet.draw_texture(UI.icon("coin", true), Vector2(530, 9))
	UI.draw_text(sheet, str(company.gold), Vector2(550, 21), 10, UI.PARCHMENT)
	sheet.draw_texture(UI.icon("iron", true), Vector2(584, 9))
	UI.draw_text(sheet, str(company.iron), Vector2(604, 21), 10, UI.PARCHMENT)
	_paint_who()
	_paint_list()
	_paint_thing()
	var keys := "Left / Right  who      Up / Down  choose      Enter  %s      %s      G  close" % [DO[tab], "Tab  next page" if smithy else "1-4  slot"]
	UI.draw_text(sheet, keys if line == "" else line, Vector2(0, 353), 8 if line == "" else 9, UI.DIM if line == "" else UI.GOLD, 640, 1)


func _paint_who() -> void:
	UI.draw_panel(sheet, LEFT)
	var p := LEFT.position
	var c = hero()
	for i in company.party.members.size():
		var m = company.party.members[i]
		var r := Rect2(p + Vector2(8 + i * 37, 8), Vector2(34, 34))
		sheet.draw_rect(r, UI.GOLD if i == who else UI.BRONZE.darkened(0.45))
		sheet.draw_rect(r.grow(-1), Color(0.17, 0.145, 0.135))
		var f := UI.portrait(Cfg.anim_def(m.sheet()).file)
		if f != null:
			sheet.draw_texture(f, r.position + Vector2.ONE, Color.WHITE if i == who else Color(0.55, 0.53, 0.53))
		_hot.append({"rect": r, "call": set_who.bind(i)})
	UI.draw_text(sheet, c.name, p + Vector2(10, 60), 12, UI.GOLD)
	UI.draw_text(sheet, "%s %s" % [c.race_name(), c.class_title()], p + Vector2(10, 73), 8, UI.DIM)
	UI.draw_text(sheet, "Can wear: %s" % {"light": "light armour", "medium": "light and medium armour", "heavy": "any armour"}[c.armour], p + Vector2(10, 85), 8, UI.DIM)
	UI.draw_text(sheet, "Speed %d" % c.speed(), p + Vector2(10, 85), 8, UI.PARCHMENT, 176, 2)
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
		UI.draw_text(sheet, "%d  %s" % [i + 1, Gear.SLOT_NAMES[s]], r.position + Vector2(39, 14), 8, UI.DIM)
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
		var r := Rect2(p + Vector2(8 + (i % 3) * 61, 270 + (i / 3) * 17), Vector2(58, 15))
		if c.points > 0 and c.attrs[k] < Growth.most(c):
			sheet.draw_rect(r, UI.GOLD)
			sheet.draw_rect(r.grow(-1), Color(0.19, 0.135, 0.095))
			_hot.append({"rect": r, "call": spend.bind(k)})
		var main: bool = k in c.class_def().main
		UI.draw_text(sheet, "%s%s %d" % ["%d  " % ((i + 5) % 10) if c.points > 0 else "", "Luck" if k == "lck" else str(Cfg.ATTR_NAMES[k]).substr(0, 3), c.attr(k)], r.position + Vector2(0, 11), 9, UI.GOLD if main else UI.PARCHMENT, 58, 1)


func _paint_list() -> void:
	UI.draw_panel(sheet, MID)
	var p := MID.position
	var head: String = {"wear": "%s: what fits" % Gear.SLOT_NAMES[slot], "buy": "Almaz has", "improve": "Make a weapon better", "sell": "What nobody wears"}[tab]
	UI.draw_text(sheet, head, p + Vector2(10, 17), 10, UI.GOLD)
	if list.is_empty():
		UI.draw_text(sheet, "Nothing yet.", p + Vector2(10, 40), 9, UI.PARCHMENT)
		var y := 54.0
		for l in UI.wrap("Chests, monsters and demons leave things behind. Almaz sells the rest.", 8, MID.size.x - 20.0):
			UI.draw_text(sheet, l, p + Vector2(10, y), 8, UI.DIM)
			y += 11.0
		return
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
		UI.draw_text(sheet, t.get("right", ""), r.position + Vector2(0, 16), 8, UI.GOLD if t.ok else UI.BAD_COL, r.size.x - 6, 2)
		_hot.append({"rect": r, "call": _tap_row.bind(i)})
	if list.size() > SHOWN:
		UI.draw_text(sheet, "%d of %d" % [pick + 1, list.size()], p + Vector2(0, 17), 8, UI.DIM, MID.size.x - 10, 2)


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
		for l in UI.wrap(it.text, 8, RIGHT.size.x - 20.0):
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
		UI.draw_text(sheet, "Take it off", p + Vector2(10, 21), 10, UI.PARCHMENT)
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
					h.call.call()
					break
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_move(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
	elif event is InputEventKey and event.pressed:
		var k: int = event.physical_keycode
		if k in [KEY_UP, KEY_W, KEY_DOWN, KEY_S]:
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
		elif k in [KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0]:
			spend(Cfg.ATTRS[posmod(k - KEY_5, 10) if k != KEY_0 else 5])
		elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E]:
			act()
	else:
		return
	get_viewport().set_input_as_handled()


func _move(d: int) -> void:
	if list.is_empty():
		return
	if tab == "improve":
		set_who(who + d)
		return
	pick = posmod(pick + d, list.size())
	line = ""
	fill()
