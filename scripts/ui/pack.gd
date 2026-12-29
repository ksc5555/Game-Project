extends CanvasLayer
# The pack: how everybody is, and what can be done about it. Opens on the road and in the city
# with I (or a tap on the strip at the top). The game stands still while it is open.
#
#   1-4, Left / Right + Enter, or tap    eat, drink, medicine (then for whom), make camp
#   I / Esc                              close (or back from choosing for whom)
# Rules: scripts/data/party_state.gd. can_camp is false inside walls (there is a tavern).

signal closed
signal camp                         # "Make camp" was chosen (the pack has closed itself)

const UI = preload("res://scripts/ui/ui_theme.gd")
const Cfg = preload("res://scripts/core/cfg.gd")
const Sound = preload("res://scripts/core/sound.gd")
const CardsS = preload("res://scripts/ui/cards.gd")
const Skills = preload("res://scripts/data/skills.gd")
const NeedsS = preload("res://scripts/ui/needs_bar.gd")
const VIEW := Vector2(640, 360)

var party
var company
var can_camp := false
var cards
var needs
var sheet: Node2D
var line := ""                      # what was just done
var whom := false                   # the cards are our people now: who gets the medicine?
var _lit := 0


func open(co, can_camp_: bool) -> void:
	layer = 4
	process_mode = Node.PROCESS_MODE_ALWAYS
	company = co
	party = co.party
	can_camp = can_camp_
	UI.veil(self, Color(0.02, 0.015, 0.015, 0.94))
	sheet = Node2D.new()
	add_child(sheet)
	UI.keep_centred(self, sheet, VIEW)
	sheet.draw.connect(_paint)
	needs = NeedsS.new()
	needs.party = party
	needs.gold = company.gold
	sheet.add_child(needs)
	cards = CardsS.new()
	cards.width = 624.0
	cards.max_card = 153.0
	cards.position = Vector2(8, 274)
	sheet.add_child(cards)
	line = ""
	_fill()
	get_tree().paused = true


func _fill() -> void:
	var s: Dictionary = party.supplies
	if whom:
		cards.show_cards(party.members.map(_person), cards.pick)
		sheet.queue_redraw()
		return
	cards.show_cards([
		{"icon": UI.icon("bread"), "title": "Eat", "sub": "%d of %d rations" % [party.ration_cost(), s.rations], "text": "A meal for everyone. It eases hunger.",
			"ok": int(s.rations) >= party.ration_cost() and party.needs.hunger > 0.0},
		{"icon": UI.icon("water"), "title": "Drink", "sub": "1 of %d skins" % s.water, "text": "Everyone shares a waterskin. It eases thirst.",
			"ok": int(s.water) > 0 and party.needs.thirst > 0.0},
		{"icon": UI.icon("medicine"), "title": "Medicine", "sub": "1 of %d bottles" % s.medicine, "text": "Heals one of us, and binds their wounds.",
			"ok": int(s.medicine) > 0 and party.members.any(party.needs_medicine)},
		{"icon": UI.icon("tent"), "title": "Make camp", "sub": "%d kit, %d rations" % [mini(1, s.camp_kits), party.ration_cost()] if can_camp else "the tavern has beds",
			"text": "Sleep and eat. Everyone grows calmer and heals.", "ok": can_camp and int(s.camp_kits) > 0},
	], cards.pick)
	sheet.queue_redraw()


# One of us as a card: what a bottle would do for them.
func _person(c) -> Dictionary:
	var gets: int = mini(int(Skills.ITEMS.medicine.heal), c.max_hp() - c.hp)
	var cut: bool = c.injuries.values().has("untreated")
	var text := "Doesn't need it."
	if not c.alive():
		text = "Too late for that."
	elif c.away != 0:
		text = "Ran away."
	elif cut:
		text = "Heals %d, binds wounds." % gets if gets > 0 else "Binds the wounds."
	elif gets > 0:
		text = "Heals %d." % gets
	return {"title": c.name, "sub": "%d / %d" % [c.hp, c.max_hp()], "part": float(c.hp) / maxi(1, c.max_hp()), "text": text, "ok": party.needs_medicine(c)}


func _give(c) -> void:
	var cut: bool = c.injuries.values().has("untreated")
	var got: int = party.use_medicine(c)
	line = "%s: %s." % [c.name, " and ".join((["%d health back" % got] if got > 0 else []) + (["the wounds are bound"] if cut else []))]
	if int(party.supplies.medicine) <= 0 or not party.members.any(party.needs_medicine):
		_back()


func _back() -> void:
	whom = false
	cards.pick = 2
	_lit = 2                            # what was just done stays on the page


func choose(i: int) -> void:
	if i >= cards.list.size():
		return
	cards.pick = i
	if not cards.list[i].ok:
		_fill()
		return
	if whom:
		Sound.play("bandage")
		_lit = i
		_give(party.members[i])
		company.save()
		_fill()
		return
	if i == 2:
		whom = true
		var first: Array = party.members.filter(party.needs_medicine)
		first.sort_custom(func(a, b): return float(a.hp) / a.max_hp() < float(b.hp) / b.max_hp())
		cards.pick = party.members.find(first[0])      # the worst off
		_lit = cards.pick
		line = ""
		_fill()
		return
	Sound.play(["eat", "drink", "", "guard"][i])
	match i:
		0:
			party.eat()
			line = "Everyone eats. Nobody talks for a while, and that is a good sign."
		1:
			party.drink()
			line = "The waterskin goes around, and it comes back lighter."
		3:
			close()
			camp.emit()
			return
	company.save()
	_fill()


# What the lit card would help against: what it does to the party now.
func _burden() -> String:
	if whom:
		return ""
	match cards.pick:
		0: return party.burden("hunger")
		1: return party.burden("thirst")
		3: return "   ".join([party.burden("tiredness"), party.burden("stress")].filter(func(w): return w != ""))
	return ""


func _process(_dt: float) -> void:
	if cards.pick != _lit:              # another card: what was just done is said, now the next thing
		_lit = cards.pick
		line = ""
		sheet.queue_redraw()


func close() -> void:
	get_tree().paused = false
	closed.emit()
	queue_free()


# Everybody in a row each: face, bars, wounds.
func _paint() -> void:
	UI.draw_panel(sheet, Rect2(8, 35, 624, 217))
	var n: int = party.members.size()
	var h := 42.0
	var y := 35.0 + (217.0 - h * n) / 2.0
	for c in party.members:
		var p := Vector2(18, y)
		sheet.draw_rect(Rect2(p + Vector2(0, 3), Vector2(34, 34)), Color(0.03, 0.025, 0.025))
		var face := UI.portrait(c.look())
		if face != null:
			sheet.draw_texture(face, p + Vector2(1, 4))
		UI.draw_text(sheet, c.name, p + Vector2(42, 15), 10, UI.GOLD)
		UI.draw_text(sheet, "%s %s" % [c.race_name(), c.class_title()], p + Vector2(42, 29), 8, UI.DIM)
		_meter(p + Vector2(170, 10), "Health", c.hp, c.max_hp(), UI.HP_COL)
		if c.magic_pool() != "":
			_meter(p + Vector2(272, 10), c.magic_name(), c.magic, c.max_magic(), UI.pool_col(c.magic_name()))
		else:
			_meter(p + Vector2(272, 10), "Stamina", c.stamina, c.max_stamina(), UI.STAM_COL)
		var v: float = party.stress_of(c)
		UI.draw_text(sheet, "Stress", p + Vector2(374, 17), 8, UI.DIM)
		UI.draw_text(sheet, Cfg.STRESS_STAGES[party.stress_stage(v)], p + Vector2(374, 17), 8, UI.PARCHMENT, 88, 2)
		UI.draw_bar(sheet, p + Vector2(374, 22), Vector2(88, 5), v, UI.STRESS_COL)
		var w: Array = []
		for loc in c.injuries:
			w.append("%s wound%s" % [Cfg.INJURY_NAMES[loc], "" if c.injuries[loc] == "untreated" else " (bandaged)"])
		if not c.alive():
			w = ["Dead. Carry them", "to the cathedral."]
		elif c.away != 0:
			w = ["Ran away.", "Will come back."]
		for k in maxi(1, mini(3, w.size())):
			UI.draw_text(sheet, "No wounds" if w.is_empty() else w[k], p + Vector2(478, 23 if w.size() < 2 else 14 + k * 10), 8, UI.DIM if w.is_empty() else UI.BAD_COL.lightened(0.2))
		y += h
	var bad := _burden() if line == "" else ""
	UI.draw_text(sheet, bad if bad != "" else (line if line != "" else ("Who gets the medicine?" if whom else "What does the party need?")), Vector2(8, 265), 9, UI.PARCHMENT if bad == "" else UI.BAD_COL.lightened(0.3), 624, 1)
	var cures: Array = Cfg.CURES.map(func(k): return "%s %d" % [Cfg.SUPPLY_NAMES[k], int(party.supplies[k])])
	UI.draw_text(sheet, "For fights:  " + ",  ".join(cures), Vector2(8, 352), 8, UI.DIM)


func _meter(p: Vector2, word: String, v: int, top: int, col: Color) -> void:
	UI.draw_text(sheet, word, p + Vector2(0, 7), 8, UI.DIM)
	UI.draw_text(sheet, "%d / %d" % [v, top], p + Vector2(0, 7), 8, UI.PARCHMENT, 88, 2)
	UI.draw_bar(sheet, p + Vector2(0, 12), Vector2(88, 5), float(v) / maxi(1, top), col)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var i: int = cards.at(event.position - sheet.position - cards.position)
		if i >= 0:
			choose(i)
		elif whom:
			_back()
			line = ""
			_fill()
		else:
			close()
	elif event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.physical_keycode
		if whom and k in [KEY_ESCAPE, KEY_BACKSPACE]:
			_back()
			line = ""
			_fill()
		elif k in [KEY_I, KEY_ESCAPE, KEY_BACKSPACE]:
			close()
		elif k >= KEY_1 and k <= KEY_9:
			choose(k - KEY_1)
		elif k in [KEY_LEFT, KEY_A, KEY_UP, KEY_W, KEY_RIGHT, KEY_D, KEY_DOWN, KEY_S]:
			cards.pick = posmod(cards.pick + (-1 if k in [KEY_LEFT, KEY_A, KEY_UP, KEY_W] else 1), cards.list.size())
		elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E]:
			choose(cards.pick)
	else:
		return
	get_viewport().set_input_as_handled()
