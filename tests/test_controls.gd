extends SceneTree
# The keys do what a newcomer expects: Down in the Abyss at the first press, Down through all the gear slots,
# up and down through the answers, and letting somebody go. The living come back from the guild, the buried never.
#   godot --headless --path . --script tests/test_controls.gd          (DW_SHOT = a folder for pictures, with a window)
const Gear = preload("res://scripts/data/gear.gd")
const Advice = preload("res://scripts/data/advice.gd")
var bad := 0
var n := 0
var main


func ok(good: bool, what: String) -> void:
	n += 1
	if not good:
		bad += 1
		print("FAIL ", what)


func _init() -> void:
	_go.call_deferred()


func _press(k: int, down := true) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k as Key
	e.keycode = k as Key
	e.pressed = down
	Input.parse_input_event(e)


func _key(k: int) -> void:
	_press(k)
	await process_frame
	_press(k, false)
	await process_frame
	await process_frame


func _shot(id: String) -> void:
	if OS.has_environment("DW_SHOT"):
		await create_timer(0.6).timeout
		root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("DW_SHOT"), id])


func _go() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.menu.hide()
	main.menu.is_open = false
	for c in main.get_children():
		if c.get_script() == main.CreateS:
			c.queue_free()
	paused = false
	var co = main.CompanyS.found({"name": "Edda", "cls": "oathsworn", "sex": "f"})
	for id in ["bertram", "anselm", "isolde", "jun"]:
		co.add_candidate(id)
	co.gold = 60
	co.flags.merge({"stage": "act1", "queen": true, "met": ["master"], "map_won": ["meadow"], "map_seen": ["meadow"], "map_at": "meadow", "lessons": ["skip"]}, true)
	co.party.supplies.torches = 5
	main.company = co
	await _village()
	main.company = co
	await _gear(co)
	await _abyss(co)
	await _answers()
	await _signs(co)
	await _pages(co)
	await _box()
	await _let_go(co)
	print("ALL PASSED (%d checks)" % n if bad == 0 else "%d of %d FAILED" % [bad, n])
	quit(1 if bad > 0 else 0)


# In the village: whoever joins walks behind us from that moment, and one press of Up leads out of the gate.
func _village() -> void:
	const V = preload("res://scripts/data/village.gd")
	var co = main.CompanyS.found({"name": "Yara", "cls": "archer", "sex": "f"})      # no villager: all four can be asked
	co.flags.merge({"stage": "village", "met": [V.ELDER, V.NIAMH], "lessons": ["skip"]}, true)
	main.company = co
	var asked := 0
	for id in ["bertram", "anselm", "isolde", "jun"]:
		main._village(V.PEOPLE[id].part, 1)
		paused = false
		for i in 5:
			await process_frame
		var v = main.screen
		ok(v.people.has(id) and v.walkers.size() == asked, "%s stands here, %d walk with us" % [id, asked])
		var stood: float = v._x(v.people[id])
		v.speak(id)
		v.talk.close(0)
		await process_frame
		if v.talk.talking:
			v.talk.close(-1)
		if asked < 3:
			asked += 1
		ok(v.walkers.any(func(w): return w.id == id) and not v.people.has(id) and v.walkers.size() == asked, "%s falls in at once" % id)
		v.leader.position.x = 80.0 if stood > 320.0 else 600.0
		await create_timer(1.0).timeout
		var w: Dictionary = v.walkers.filter(func(x): return x.id == id)[0]
		ok(absf(v._x(w.f) - stood) > 20.0, "%s walks along" % id)
		await _shot("village_" + id)
	ok(co.party.members.size() == 4 and co.party.find("bertram") == null, "the fourth took somebody's place")
	main._village(V.PARTS.size() - 1, -1)
	paused = false
	await process_frame
	await process_frame
	var last = main.screen
	ok(not last.people.has("jun"), "nobody stands in two places")
	await _key(KEY_UP)
	for i in 900:
		await process_frame
		if main.screen != last:
			break
	ok(co.flags.stage == "forest" and main.screen != last, "one press of Up leads out to the forest")


func _gear(co) -> void:
	var g = load("res://scripts/ui/gear_screen.gd").new()
	root.add_child(g)
	g.open(co)
	var seen: Array = [g.slot]
	for k in [KEY_UP, KEY_RIGHT, KEY_DOWN]:
		await _key(k)
		seen.append(g.slot)
	ok(Gear.SLOTS.all(func(s): return s in seen), "the arrows reach every slot: %s" % [seen])
	co.stash.assign(["coin", "lens"])
	g.fill()
	await _key(KEY_RIGHT)
	ok(g.zone == "bag", "and the bag")
	await _shot("gear")
	var id: String = g.list[g.pick].id
	await _key(KEY_ENTER)
	ok(co.party.leader().gear.t2 == id and co.stash.size() == 1, "Enter wears it")
	for k in [KEY_LEFT, KEY_ENTER]:
		await _key(k)
	ok(co.party.leader().gear.t2 == "" and co.stash.size() == 2, "and takes it off")
	for i in 3:
		await _key(KEY_UP)
	ok(g.zone == "faces", "Up leads to the faces")
	await _key(KEY_DOWN)
	ok(g.zone == "slots", "and Down back")
	co.stash.clear()
	g.close()
	await process_frame


# From every room that has a way back towards us, one press of Down is enough: standing, and while still walking.
func _abyss(co) -> void:
	var L = main.Laby
	main._descend()
	await create_timer(0.3).timeout
	L.run(co)["done"] = range(L.STOREY * 3)
	for held in [0, KEY_RIGHT, KEY_LEFT]:
		var tried := 0
		for cell in L.STOREY:
			if L.letter(cell) in ["", " "] or L.way(cell, "s") != "go" and not L.open_way(co, cell, "s"):
				continue
			tried += 1
			if tried > 4:
				break
			L.run(co)["cell"] = cell
			main._below(cell, 1, 480.0)
			paused = false
			for i in 5:
				await process_frame
			var v = main.screen
			v.danger = {}
			if held != 0:
				_press(held)
				await process_frame
			for i in 300:
				if not v.arriving and not v.leaving and not v.talk.talking:
					break
				await process_frame
			_press(KEY_DOWN)
			_press(KEY_DOWN, false)
			for i in 600:
				await process_frame
				if not is_instance_valid(v) or main.screen != v or v.leaving or v.talk.talking:
					break
			ok(not is_instance_valid(v) or main.screen != v or v.leaving or v.talk.talking, "one press leads down from %d (held %d)" % [cell, held])
			if held != 0:
				_press(held, false)
			await create_timer(0.5).timeout
		ok(tried > 0, "there are such rooms")
	var l: Dictionary = L.run(co)
	l.torch = L.TORCH
	ok(L.glow(co) == "bright", "a new torch is bright")
	l.torch = L.LOW
	ok(L.glow(co) == "low", "and burns low")
	l.torch = 0
	ok(L.glow(co) == "dark", "and out")
	for f in 3:
		ok(L.WANDER.bright[f] * 4.0 < L.WANDER.low[f] and L.WANDER.low[f] < L.WANDER.dark[f], "the less light, the more of them")


func _answers() -> void:
	main._streets(main.CityS.City.GUILD, 1, 300.0)
	paused = false
	await create_timer(0.8).timeout
	var t = main.screen.talk
	t.open(main.screen.leader, "Hale", ["What do you want?"], [{"text": "Not possible", "ok": false}, {"text": "One"}, {"text": "Not possible", "ok": false}, {"text": "Two"}], func(_i): pass)
	for i in 200:
		await process_frame
		if t.can_choose():
			break
		if i % 20 == 0:
			t.tap(Vector2(320, 300)) if t.has_method("tap") else null
	ok(t.pick == 1, "starts on an answer that can be given")
	await _key(KEY_DOWN)
	ok(t.pick == 3, "Down steps over the dark one")
	await _key(KEY_DOWN)
	ok(t.pick == 1, "and round again")
	await _shot("answers")
	t.close(-1)
	await process_frame


# The same keys on every page: the arrows move the marker, Esc and the page's own letter close it.
func _pages(co) -> void:
	main._company_screen()
	paused = false
	await create_timer(0.3).timeout
	var r = main.screen
	var first: int = r.sel
	await _key(KEY_LEFT)
	ok(r.sel != first, "company: Left goes to the next one")
	await _key(KEY_DOWN)
	ok(r.at == 1, "company: Down goes to the next button")
	await _shot("company_keys")
	var was: String = co.party.row_of(r.figures[r.sel].c)
	await _key(KEY_E)
	ok(paused, "company: E presses it, and the page of who stands where opens")
	await _key(KEY_R)
	await _key(KEY_ESCAPE)
	ok(not paused and co.party.row_of(r.figures[r.sel].c) != was, "company: the one we chose is in the other row")
	await _key(KEY_ESCAPE)
	await create_timer(0.4).timeout
	ok(main.screen != r and get_nodes_in_group("settings").all(func(o): return not o.is_open), "company: Esc leads back, not to the settings")
	paused = false
	for p in [["pack", KEY_I], ["gear_screen", KEY_G], ["quest_log", KEY_Q], ["level_up", KEY_L]]:
		for k in [KEY_ESCAPE, KEY_BACKSPACE, p[1]]:
			var g = load("res://scripts/ui/%s.gd" % p[0]).new()
			root.add_child(g)
			co.party.members[0].points = 1      # (the level page only opens with something to spend)
			if p[0] == "pack":
				g.open(co, false)
			else:
				g.open(co)
			await process_frame
			if p[0] == "pack":
				var i: int = g.cards.pick
				await _key(KEY_DOWN)
				ok(g.cards.pick != i, "pack: Down moves too")
			if p[0] == "level_up":
				await create_timer(0.6).timeout      # (it takes no key at first)
			await _key(k)
			ok(not is_instance_valid(g) or g.is_queued_for_deletion(), "%s: %s closes it" % [p[0], OS.get_keycode_string(k)])
	# the smithy: every tab with the arrows alone
	var g = load("res://scripts/ui/gear_screen.gd").new()
	root.add_child(g)
	g.open(co, true)
	await process_frame
	var seen := {}
	for i in 6:
		await _key(KEY_UP)
	ok(g.tabbing, "smithy: Up leads to the tabs")
	for i in 4:
		seen[g.tab] = true
		if i == 1:
			await _shot("smithy_tabs")
		await _key(KEY_RIGHT)
	ok(seen.size() == 4, "and Right goes through them: %s" % [seen.keys()])
	await _key(KEY_DOWN)
	ok(not g.tabbing, "Down goes back to the things")
	g.close()
	await process_frame


# The box with a question.
func _box() -> void:
	var got := []
	for t in [[[KEY_ENTER], 1], [[KEY_DOWN, KEY_E], 3], [[KEY_UP, KEY_SPACE], 3], [[KEY_2], 1], [[KEY_ESCAPE], 3]]:
		main.menu.open("A question", "What now?", [{"text": "Not possible", "ok": false}, {"text": "One"}, {"text": "Not possible", "ok": false}, {"text": "Two", "back": true}], func(r): got.append(r))
		await create_timer(0.35).timeout
		await _shot("box")
		for k in t[0]:
			await _key(k)
		ok(not main.menu.is_open and got[-1] == [t[1]], "the box: %s gives %s" % [t, got])
	paused = false


func _signs(co) -> void:
	co.flags["map_won"] = []
	co.flags["bounties"] = []
	main._streets(main.CityS.City.GUILD, 1, 200.0)
	paused = false
	await _shot("take_a_job")
	ok(main.screen.next().id == "quests", "first a job")
	co.flags["map_won"] = ["meadow"]
	co.flags["bounties"] = [{"id": "goblins", "got": {"goblin": 99}}]
	main._streets(main.CityS.City.GUILD, 1, 200.0)
	paused = false
	await _shot("hand_in")
	ok(main.screen.next().id == "master" and main.screen.next().flag == "Hand in", "then to Hale")
	main._map()
	paused = false
	await _shot("map")
	co.flags["bounties"] = []


func _let_go(co) -> void:
	co.flags["farewells"] = ["bertram", "jun", "isolde", "anselm"]      # (their scenes: test_ending.gd)
	main._company_screen()
	paused = false
	await create_timer(0.3).timeout
	var r = main.screen
	r.sel = 0
	r.let_go()
	ok(co.party.members.size() == 5 and r.said != "", "the leader stays")
	var them = r.figures[1].c
	r.sel = 1
	r._refresh()
	await _shot("company")
	r.let_go()
	await _shot("let_go")
	r.get_child(-1).answer(true)
	await process_frame
	ok(them in co.party.reserve and not them in co.party.members and not co.is_ash(them.id), "the living wait at the guild")
	ok(co.party.from_reserve(them), "and come back")
	r._place()
	var dead = co.party.members[1]
	dead.state = "dead"
	dead.gear["t1"] = Gear.ITEMS.keys().filter(func(i): return Gear.ITEMS[i].slot != "armour")[0]
	var worn: String = dead.gear.t1
	r.sel = r.figures.map(func(f): return f.c).find(dead)
	r._refresh()
	r.let_go()
	await _shot("bury")
	r.get_child(-1).answer(true)
	await process_frame
	ok(co.is_ash(dead.id) and co.party.find(dead.id) == null and worn in co.stash, "the buried are gone, their things stay")
	var again = main.CompanyS.from_dict(JSON.parse_string(JSON.stringify(co.to_dict())))
	ok(again.is_ash(dead.id) and again.party.find(dead.id) == null, "after loading, too")
