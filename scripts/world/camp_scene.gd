extends "res://scripts/battle/battle_scene.gd"
# A night in the wild: one of two painted camps (forest or ruined wall), everybody around the
# fire. First each person gets a task (cards at the bottom), then the fire is built up or
# kept low, somebody talks, and the night passes. Rules and talks: scripts/data/camp.gd.
#
#   1-6, Left / Right + Enter, or tap    choose        Esc / Backspace   take the last choice back
# done() in the morning; attacked() when the night goes wrong. Lies over the map or the road
# (which is paused meanwhile), so it opens the same way everywhere.

signal done
signal attacked

const Camp = preload("res://scripts/data/camp.gd")
const Missions = preload("res://scripts/data/missions.gd")
const CardsS = preload("res://scripts/ui/cards.gd")
const NeedsS = preload("res://scripts/ui/needs_bar.gd")
const DialogueS = preload("res://scripts/ui/dialogue.gd")
const SPOTS := [[240.0, false, false], [402.0, false, true], [192.0, true, false], [452.0, true, true], [500.0, false, true]]     # x, back row, looks left
const LIFT := 66.0
const PANEL_Y := 270.0

var company
var kit := true                     # a camp kit is used up (not at a place that is ours)
var safe := false
var state := ""                     # task, fire, talk, night, morning
var tasks := {}
var order: Array = []               # who has been given a task, in order
var words: Array = []               # what the night brought
var people: Array = []              # [{who, node}]
var cards
var needs
var talk
var veil: ColorRect
var _panel: Node2D


######################################### Setup ##############################################

func open(co, place: String, kit_: bool, safe_: bool) -> void:
	company = co
	kit = kit_
	safe = safe_
	process_mode = Node.PROCESS_MODE_ALWAYS
	setup(Camp.picture(place), [], [])
	layer = 6
	lift = LIFT
	hint.visible = false
	var shadows := ground.get_child(1)
	var row := ground.get_child(2)
	var members: Array = company.party.living()
	for i in mini(members.size(), SPOTS.size()):
		var s: Array = SPOTS[i]
		var f = _fighter(members[i].look(), false, s[1], s[0], row, shadows)
		f.face(s[2])
		f.mat.set_shader_parameter("light_side", 1.0)          # the picture is turned, so the fire is always ahead
		people.append({"who": members[i], "node": f})
	veil = ColorRect.new()
	veil.color = Color(0, 0, 0, 1)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	_panel = Node2D.new()
	_panel.position = ((get_viewport().get_visible_rect().size - VIEW) / 2.0).round()
	_panel.draw.connect(_paint)
	add_child(_panel)
	needs = NeedsS.new()
	needs.party = company.party
	needs.gold = company.gold
	_panel.add_child(needs)
	cards = CardsS.new()
	cards.width = 624.0
	cards.max_card = 150.0
	cards.position = Vector2(8, PANEL_Y + 22.0)
	_panel.add_child(cards)
	talk = DialogueS.new()
	add_child(talk)
	talk.layer = 7
	get_tree().paused = true
	create_tween().tween_property(veil, "color:a", 0.0, 0.5)
	_ask()


######################################### Choosing ###########################################

# Whose turn it is to be given something to do; null when all have a task.
func asked():
	return company.party.living()[order.size()] if order.size() < people.size() else null


func _ask() -> void:
	var c = asked()
	if c == null:
		state = "fire"
		var list := [
			{"id": "big", "icon": UI.icon("fire"), "title": "Build it up", "text": "Everyone calms down more." + ("" if safe else " It can be seen for miles.")},
			{"id": "low", "icon": UI.icon("moon"), "title": "Keep it low", "text": "Everyone's hands stay cold." + ("" if safe else " You are harder to find in the dark.")},
		]
		if not safe:
			for f in list:
				var r: float = Camp.risk(tasks, company.party, f.id, Missions.alert(company), safe)
				f["sub"] = "attack: %d%%" % int(round(r * 100.0))
				f["sub_col"] = UI.BAD_COL if r > 0.25 else UI.DIM
		cards.show_cards(list, 0)
	else:
		state = "task"
		var list: Array = []
		for t in Camp.TASKS:
			if t != "sleep" and t in tasks.values():
				continue
			var d: Dictionary = Camp.TASKS[t]
			var able: bool = Camp.good(c, t)
			list.append({"id": t, "icon": UI.icon(d.icon), "title": d.name, "sub": "good at this" if able else "", "sub_col": UI.GOLD, "text": d.text})
		cards.show_cards(list, 0)
	_panel.queue_redraw()


func choose(i: int) -> void:
	if i < 0 or i >= cards.list.size():
		return
	var id: String = cards.list[i].id
	if state == "task":
		var c = asked()
		tasks[c.id] = id
		order.append(c.id)
		_ask()
	elif state == "fire":
		fire.self_modulate.a = 1.0 if id == "big" else 0.55
		_night(id)


func undo() -> void:
	if state in ["task", "fire"] and not order.is_empty():
		tasks.erase(order.pop_back())
		_ask()


######################################### Night ##############################################

func _night(fire: String) -> void:
	state = "talk"
	cards.visible = false
	_panel.queue_redraw()
	await _talk()
	state = "night"
	_panel.queue_redraw()
	var risk: float = Camp.risk(tasks, company.party, fire, Missions.alert(company), safe)
	var watched: bool = "watch" in tasks.values()
	var tw := create_tween().set_parallel()          # everyone but the watch goes into the tent
	for p in people:
		if tasks.get(p.who.id, "") != "watch":
			tw.tween_property(p.node, "modulate:a", 0.0, 0.7)
			tw.tween_property(p.node.shadow, "modulate:a", 0.0, 0.7)
	tw.tween_property(veil, "color", Color(0.01, 0.015, 0.05, 0.45), 1.1)
	await tw.finished
	await get_tree().create_timer(1.1).timeout
	words = Camp.night(company, tasks, fire, kit)
	if randf() < risk:
		if not watched:
			for c in company.party.living():
				c.lose_mind(Camp.STARTLED)
		company.save()
		shake = 5.0
		words = ["%s shouts a warning. There are a lot of eyes in the dark." % _watcher() if watched else "Nobody was on watch. Something is already inside the camp."]
		state = "attack"
		_panel.queue_redraw()
		return
	company.flags["alert"] = maxi(0, Missions.alert(company) - (1 if safe else 0))
	company.save()
	for p in people:
		p.node.modulate.a = 1.0
		p.node.shadow.modulate.a = 1.0
	await create_tween().tween_property(veil, "color", Color(1.0, 0.82, 0.58, 0.14), 0.9).finished
	if words.is_empty():
		words = ["Everyone slept deeply."]
	state = "morning"
	_panel.queue_redraw()


func _watcher() -> String:
	for p in people:
		if tasks.get(p.who.id, "") == "watch":
			return p.who.name
	return "Somebody"


signal _spoken(i: int)

# Tonight's story, if somebody still has one.
func _talk() -> void:
	var t: Dictionary = Camp.talk(company)
	if t.is_empty():
		return
	var p: Dictionary = people.filter(func(x): return x.who.id == t.id)[0]
	var lead: Dictionary = people.filter(func(x): return x.who.is_leader)[0] if people.any(func(x): return x.who.is_leader) else p
	var fill := func(s): return s.replace("{name}", lead.who.name).replace("{sib}", "Sister" if lead.who.sex == "f" else "Brother")
	var a: Array = t.talk.answers
	talk.open(p.node, p.who.name, t.talk.say.map(fill), a.map(func(x): return {"text": x[0]}), func(i): _spoken.emit.call_deferred(i))
	var i: int = maxi(0, await _spoken)
	talk.open(p.node, p.who.name, [fill.call(a[i][1])], [], func(k): _spoken.emit.call_deferred(k))
	await _spoken
	p.who.gain_mind(5)
	Camp.heard(company, t.id, t.get("kin", false))


# On from the last words: into the fight, or into the morning.
func leave() -> void:
	if state in ["attack", "morning"]:
		var bad := state == "attack"
		state = "over"
		get_tree().paused = false
		queue_free()
		if bad:
			attacked.emit()
		else:
			done.emit()


######################################### Drawing ############################################

func _process(dt: float) -> void:
	super(dt)
	_panel.queue_redraw()


func _slide() -> float:
	return 0.0


func _paint() -> void:
	needs.visible = state in ["task", "fire", "morning"]
	if state in ["talk", "over"]:
		return
	for p in people:                      # what each of them is doing, over their heads
		var at: Vector2 = p.node.position - Vector2((ART.x - VIEW.x) / 2.0, 20.0 + lift + p.node.height + 9.0)
		if state in ["task", "fire"] and tasks.has(p.who.id):
			_panel.draw_texture(UI.icon(Camp.TASKS[tasks[p.who.id]].icon, true), (at - Vector2(7, 9)).round())
		elif state == "task" and p.who == asked():
			var y := at.y + 2.0 * sin(_t * 5.0)
			_panel.draw_colored_polygon(PackedVector2Array([Vector2(at.x - 5, y - 6), Vector2(at.x + 5, y - 6), Vector2(at.x, y)]), UI.GOLD)
	UI.draw_tray(_panel, PANEL_Y)
	match state:
		"task":
			var c = asked()
			UI.draw_text(_panel, c.name, Vector2(12, PANEL_Y + 14), 10, UI.GOLD)
			UI.draw_text(_panel, "What should they do tonight?", Vector2(20 + UI.text_w(c.name, 10), PANEL_Y + 14), 8, UI.PARCHMENT)
			if not order.is_empty():
				UI.draw_text(_panel, "Esc  back", Vector2(12, PANEL_Y + 14), 8, UI.DIM, 616, 2)
		"fire":
			UI.draw_text(_panel, "The fire", Vector2(12, PANEL_Y + 14), 10, UI.GOLD)
			UI.draw_text(_panel, "Esc  back", Vector2(12, PANEL_Y + 14), 8, UI.DIM, 616, 2)
		"attack", "morning":
			UI.draw_text(_panel, "Morning" if state == "morning" else "To arms!", Vector2(16, PANEL_Y + 17), 10, UI.GOLD if state == "morning" else UI.BAD_COL.lightened(0.2))
			for k in mini(words.size(), 4):
				UI.draw_text(_panel, words[k], Vector2(16, PANEL_Y + 33 + k * 13), 9, UI.PARCHMENT)
			UI.draw_text(_panel, "Enter", Vector2(12, PANEL_Y + 80), 8, UI.DIM, 616, 2)


######################################### Input ##############################################

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if talk.talking:
			talk.tap(event.position)
		elif cards.visible:
			choose(cards.at(event.position - _panel.position - cards.position))
		else:
			leave()
	elif event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.physical_keycode
		var enter := k in [KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
		if talk.talking:
			if enter:
				talk.advance()
			elif k >= KEY_1 and k <= KEY_9:
				talk.choose(k - KEY_1)
			else:
				return                      # Up / Down belong to the answers
		elif not cards.visible:
			if enter:
				leave()
		elif enter:
			choose(cards.pick)
		elif k >= KEY_1 and k <= KEY_6:
			choose(k - KEY_1)
		elif k in [KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D]:
			cards.pick = posmod(cards.pick + (-1 if k in [KEY_LEFT, KEY_A] else 1), cards.list.size())
		elif k in [KEY_ESCAPE, KEY_BACKSPACE]:
			undo()
	else:
		return
	get_viewport().set_input_as_handled()
