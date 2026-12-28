extends SceneTree
# A preview of the whole game: every place, scripted scene, battle and screen for a few seconds
# each, in the order of the story. A new hero leads each time, so all classes are seen.
#   HOME=<a scratch folder> godot --path . --fullscreen --script tests/preview.gd
# DW_SECS=5 (seconds each)  DW_START=40 (begin at this number)  DW_SHOTS=/dir (a picture of each)
# N next, B back, P pause, Esc close.

const Cfg = preload("res://scripts/core/cfg.gd")
const Prologue = preload("res://scripts/data/prologue.gd")
const Meetings = preload("res://scripts/data/meetings.gd")
const Growth = preload("res://scripts/data/growth.gd")

var main
var co
var list: Array = []                # [part, name, callable, seconds]
var at := 0
var secs := float(OS.get_environment("DW_SECS")) if OS.has_environment("DW_SECS") else 5.0
var shots := OS.get_environment("DW_SHOTS")
var part: Label
var title: Label
var t := 0.0
var talk_t := 0.0
var shot := false
var held := false
var ready_ := false


# Hears the keys before the game does, and runs even while a screen has paused the game.
class Hand extends Node:
	var tour
	func _process(dt): tour.tick(dt)
	func _input(e):
		if e is InputEventKey and e.pressed and not e.echo:
			tour.key(e.physical_keycode)
		if e is InputEventKey or e is InputEventMouseButton:
			get_viewport().set_input_as_handled()


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	await process_frame
	main = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(main)
	await process_frame
	main.menu.hide()
	for c in main.get_children():      # the creation screen or title that opened by itself
		if c.get_script() == main.CreateS:
			c.queue_free()
	var top := CanvasLayer.new()
	top.layer = 120
	root.add_child(top)
	part = _label(top, 27, 9, Color(0.85, 0.72, 0.45))
	title = _label(top, 37, 15, Color(0.96, 0.92, 0.84))
	_fill()
	at = clampi(int(OS.get_environment("DW_START")) - 1, 0, list.size() - 1)
	print("PREVIEW %d items" % list.size())
	var h := Hand.new()
	h.tour = self
	h.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(h)
	_open()


func _label(top: Node, y: float, size: int, col: Color) -> Label:
	var l := Label.new()
	l.position = Vector2(120, y)
	l.size = Vector2(400, 20)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", preload("res://scripts/ui/ui_theme.gd").body())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.05))
	l.add_theme_constant_override("outline_size", 5)
	top.add_child(l)
	return l


######################################## One item ############################################

# A fresh company of five; the leader's class changes with every item.
func _company(i: int) -> void:
	var keys: Array = Cfg.CLASSES.keys()
	var cls: String = keys[i % keys.size()]
	co = main.CompanyS.found({"name": "Aldric" if i % 2 == 0 else "Elena", "cls": cls, "sex": "m" if i % 2 == 0 else "f"})
	var n := 0
	for k in Cfg.CANDIDATES.size():
		var c: Dictionary = Cfg.CANDIDATES[(k + i) % Cfg.CANDIDATES.size()]
		if n < 4 and c.cls != cls:
			co.add_candidate(c.id)
			n += 1
	co.flags.merge({"queen": true, "lab_gate": true, "way": 0, "prep": 0, "niamh_here": false, "stage": "act1"}, true)
	main.company = co


func _open() -> void:
	if at >= list.size():
		print("PREVIEW DONE")
		quit()
		return
	paused = false
	main.menu.hide()
	main.quest = {}
	_company(at)
	part.text = "%s   %d / %d" % [list[at][0], at + 1, list.size()]
	title.text = list[at][1]
	part.visible = at > 0 and list[at][0] != "Your company"     # those screens have their own titles there
	title.visible = part.visible
	print("%d %s: %s" % [at + 1, list[at][0], list[at][1]])
	t = 0.0
	talk_t = 0.0
	shot = false
	list[at][2].call()
	ready_ = true


func tick(dt: float) -> void:
	if held or not ready_:
		return
	t += dt
	var s = main.screen
	if is_instance_valid(s) and s.get("talk") != null and is_instance_valid(s.talk) and s.talk.talking:
		talk_t += dt
		if talk_t > 2.0:                 # time to read a line, then on with the scene
			talk_t = 0.0
			s.talk.auto_answer(0)
	if shots != "" and not shot and t > secs * 0.8:
		shot = true
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png("%s/%03d.png" % [shots, at + 1])
	if t >= secs:
		_step(1)


func _step(d: int) -> void:
	ready_ = false
	at = maxi(0, at + d)
	_open()


func key(k: int) -> void:
	match k:
		KEY_N, KEY_RIGHT: held = false; paused = false; _step(1)
		KEY_B, KEY_LEFT: held = false; paused = false; _step(-1)
		KEY_P, KEY_SPACE:
			held = not held
			paused = held
		KEY_ESCAPE: quit()


######################################## Everything ##########################################

func _add(p: String, n: String, f: Callable) -> void:
	list.append([p, n, f])


func _walk(p: String, script, i: int, n: String, x := 300.0) -> void:
	_add(p, n, func():
		var s = script.new()
		main._show(s)
		if script == main.VillageS:
			s.open(co, i, -1)
		else:
			s.open(co, i, -1, x))


func _tale(p: String, id: String, n: String, won := []) -> void:
	_add(p, n, func():
		co.flags["map_won"] = won
		if id == "q_tomas_before":
			co.flags["guild"] = []
		var s = main.StoryS.new()
		main._show(s)
		s.play(co, id))


func _battle(p: String, n: String, place: String, foes: Array, guests := [], level := 1, cell := -1, solo := false) -> void:
	_add(p, n, func():
		if cell >= 0:
			main.Laby.begin(co)
			main.Laby.run(co).cell = cell
		Growth.catch_up(co.party.leader(), level)
		var b = main.FightS.new()
		b.auto = true
		main._show(b)
		b.fight(co, place, foes, guests, 1.0, solo))


func _fill() -> void:
	var M = main.Missions
	var L = main.Laby
	var P := "Prologue"
	_add("The beginning", "Creating your leader", func():
		var c = main.CreateS.new()
		main._show(c))
	for i in 4:
		_walk(P, main.VillageS, i, ["The longhouse", "The chapel green", "The houses", "The forge"][i])
	for i in 4:
		_walk(P, main.ForestS, i, ["The forest edge", "The deep forest", "The dead forest", "The red light"][i], 200.0)
	_battle(P, "Battle: the deep forest", "forest_deep", ["hound", "imp"])
	_battle(P, "Battle: the dead forest", "forest_dead", ["goblin", "hound", "thrall"])
	_tale(P, "overheard", "What was overheard at the war camp")
	_tale(P, "warning", "The warning")
	var fights: Dictionary = Prologue.FIGHTS
	for x in [["raid", "The raid begins", "raid_1", "Battle: the first wave"], ["second_wave", "More of them", "raid_2", "Battle: the second wave"], ["third_wave", "The ogre", "raid_ogre", "Battle: the third wave"], ["knight_comes", "The black knight comes", "knight", "Battle: the black knight"]]:
		_tale(P, x[0], x[1])
		_battle(P, x[3], fights[x[2]].place, fights[x[2]].foes, fights[x[2]].guests)
	_tale(P, "knight_rises", "He kneels, and rises")
	_battle(P, "Battle: his Aura", fights.knight_aura.place, fights.knight_aura.foes, fights.knight_aura.guests)
	_tale(P, "the_fall", "The fall")
	_tale(P, "black", "Nothing but dark")
	_tale(P, "wake", "The same morning")
	_tale(P, "again", "The night again")
	_battle(P, "Battle: the second time", fights.raid_3.place, fights.raid_3.foes, fights.raid_3.guests)
	_tale(P, "escape", "The escape")
	_tale(P, "west_end", "The west end of the village")
	for i in 3:
		_walk(P, main.TrekS, i, ["The night road", "The mountain pass", "The last hill"][i], 200.0)
	_battle(P, "Battle: the mountain pass", "mountain_pass", ["hound", "hound", "imp"])

	P = "The Morrowgard"
	_tale(P, "city_gate", "The city gate")
	_tale(P, "capital", "Into the capital")
	for i in main.CityS.City.PARTS.size():
		_walk(P, main.CityS, i, main.CityS.City.PARTS[i].name)
		if i == main.CityS.City.CASTLE:
			_tale(P, "queen_speaks", "The queen speaks")
	_add(P, "A night at the tavern", func():
		var r = main.RestS.new()
		main._show(r)
		r.sleep(co.party))
	_tale(P, "q_yue_before", "Shi Yue's test")
	_battle(P, "Battle: the duel with Shi Yue", "city_guild", ["yue"], [], 3, -1, true)

	P = "Your company"
	_add(P, "The company screen", func():
		var r = main.RosterS.new()
		main._show(r)
		r.setup(co))
	for x in [["Equipment", 0], ["The smithy", 1], ["The pack", 2]]:
		_add(P, x[0], func():
			co.stash = main.Gear.ITEMS.keys().slice(0, 9)
			co.gold = 400
			co.iron = 12
			var c = main.CityS.new()
			main._show(c)
			c.open(co, 2, -1, 300.0)
			if x[1] == 2:
				c.open_pack()
			else:
				c.open_gear(x[1] == 1))

	P = "The war map"
	var order: Array = ["meadow", "chapel", "fields", "camp", "bridge", "field", "fort", "mine", "depot", "forest", "village", "edge", "deadwood", "captain"]
	_map(P, "The beginning of Act 1", [], "city")
	for k in order.size():
		var id: String = order[k]
		var won: Array = order.slice(0, k)
		var n: String = M.NODES[id].name
		_tale(P, "m_%s_before" % id, n, won)
		var probe = main.CompanyS.found({"name": "Aldric", "cls": "oathsworn", "sex": "m"})
		probe.flags["map_won"] = won
		var waves: Array = M.fights(probe, id, 0)
		for w in waves.size():
			if w > 0:
				_tale(P, "m_%s_%s" % [id, M.between(id, waves.size() - w)], n + ": deeper in" if id != "captain" else n + ": the next rank", won)
			if not waves[w].is_empty():
				_battle(P, "Battle: " + n + (" (%d of %d)" % [w + 1, waves.size()] if waves.size() > 1 else ""), M.NODES[id].place, waves[w], [M.HELP[id]] if M.HELP.has(id) else [], M.level(id))
		_tale(P, "m_%s_after" % id, n + ": afterwards", won)
		if id == "captain":
			for x in [["e_home", "The ending: home"], ["e_council", "The ending: the queen's council"], ["e_pass", "The ending: the pass"]]:
				_tale(P, x[0], x[1], order)
			_add(P, "The ending: the card", func():
				var c = main.EndCardS.new()
				main._show(c)
				c.open("End of Act 1", "Ashes of Home", main.Ending.tally(co), "When the snow melts", "Act 2: The Sect Lands"))
		if id == "bridge":
			_tale(P, "q_tomas_before", "The Last Wall: Tekle's quest", won)
			_battle(P, "Battle: The Last Wall", "stone_bridge", ["orc", "goblin", "orc", "hound"], ["tomas"], 3)
			_tale(P, "q_tomas_after", "The Last Wall: afterwards", won)
			_map(P, "Halfway through Act 1", won + ["bridge"], "bridge")
	P = "On the road"
	for id in Meetings.MEETS:
		_tale(P, "r_" + id, "A meeting")
	for safe in [false, true]:
		_add(P, "Night camp in the ruins" if safe else "Night camp in the forest", func():
			var c = load("res://scripts/world/camp_scene.gd").new()
			main._show(c)
			c.open(co, "village_ruins" if safe else "forest_road", true, safe))
	for l in M.ROAMERS:
		for foes in M.ROAMERS[l]:
			_battle(P, "Battle: hunting demons, level %d" % l, {1: "burned_fields", 3: "forest_road", 5: "forest_dead"}[l], foes, [], l)

	P = "The Abyss"
	var seen: Array = []
	var kinds: Array = []
	for floor_ in [0, 1]:
		for c in L.total():
			if L.letter(c) in [".", " ", "", "#"] or mini(L.storey(c), 2) / 2 != floor_:
				continue
			var r: Array = L.room(c)
			if not r[0] in seen:
				seen.append(r[0])
				_room(P, "Floor %d: %s" % [floor_ + 1, r[1]], c, false)
		_room(P, "The map of floor %d" % (floor_ + 1), L.START if floor_ == 0 else L.PRISON, true)
		for c in L.FOES:
			var foes: Array = L.FOES[c].duplicate()
			var kind := foes.duplicate()
			kind.sort()
			if L.storey(c) / 2 != floor_ or str(kind) in kinds or c in [L.NEST, L.PRISON]:
				continue
			kinds.append(str(kind))
			_battle(P, "Battle: floor %d" % (floor_ + 1), L.room(c)[0], foes, [], 3 + floor_ * 3, c)
		var boss: int = L.NEST if floor_ == 0 else L.PRISON
		_battle(P, "Boss: the Gnaw-mother" if floor_ == 0 else "Boss: the Unremembered", L.room(boss)[0], L.FOES[boss], [], 5 + floor_ * 3, boss)
		if floor_ == 1:
			_add(P, "The rescue of Mulu", func():
				_company(0)
				L.begin(co)
				L.run(co).cell = boss
				L.run(co).done = [boss]
				co.flags.merge({"lab_mother": true, "lab_gate": true, "lab_two": true, "lab_mulu": true}, true)
				var f = main.LabyS.new()
				main._show(f)
				f.open(co, boss, -1, 300.0)
				f.rescue())


func _map(p: String, n: String, won: Array, here: String) -> void:
	_add(p, n, func():
		co.flags["map_won"] = won
		co.flags["map_at"] = here
		co.flags["on_map"] = true
		var m = main.MapS.new()
		main._show(m)
		m.open(co, []))


func _room(p: String, n: String, cell: int, big: bool) -> void:
	_add(p, n, func():
		var L = main.Laby
		L.begin(co)
		if big:                         # as if every square had been walked
			for c in L.total():
				if not c in L.seen(co):
					L.seen(co).append(c)
		L.run(co).cell = cell
		var f = main.LabyS.new()
		main._show(f)
		f.open(co, cell, -1, 300.0)
		if big:
			f.show_map())
