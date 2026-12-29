extends SceneTree
# Anurak the Lamplighter: his skills by the numbers, how hard the slime with his arm is, and
# "The Other Arm" played on the real screens, from the first word in the camp to his joining.
#   godot --headless --path . --script tests/test_lamplighter.gd      DW_PART=odds or screens

const Cfg = preload("res://scripts/core/cfg.gd")
const CompanyS = preload("res://scripts/data/company.gd")
const Rules = preload("res://scripts/battle/rules.gd")
const Skills = preload("res://scripts/data/skills.gd")
const Growth = preload("res://scripts/data/growth.gd")
const Guild = preload("res://scripts/data/guild.gd")
const L = preload("res://scripts/data/labyrinth.gd")
const RUNS := 6

var bad := 0
var n := 0
var main


func ok(v: bool, what: String) -> void:
	n += 1
	if not v:
		bad += 1
		print("FAIL ", what)


func _init() -> void:
	_go()


func _go() -> void:
	await process_frame
	if OS.get_environment("DW_PART") != "screens":
		_skills()
		_odds()
	if OS.get_environment("DW_PART") != "odds":
		await _screens(true)
		await _screens(false)
	print("ALL PASSED (%d checks)" % n if bad == 0 else "FAILED: %d" % bad)
	quit()


func _skills() -> void:
	for r in Cfg.RACES:
		ok(not "lamplighter" in Cfg.RACES[r].classes, "nobody can pick him")
	var co = CompanyS.found({"name": "T", "cls": "lamplighter", "sex": "m"})
	var r = Rules.new()
	r.begin(co.party, ["ogre", "goblin"], [])
	var u: Dictionary = r.living(false)[0]
	var x: Dictionary = r.living(true)[0]
	x.eva = 60.0
	var plain: float = r._damage(u, x, {}, 1.0)
	ok(r.chance(u, x) < 60.0, "hard to hit in the dark")
	u.use = 0
	r.act(u, "skill", x)
	ok(r.chance(u, x) == 100.0 and r._damage(u, x, {}, 1.0) > plain * 1.2, "in the light nobody misses, and it hurts more")
	for i in 2:
		ok(x.shown_t > 0, "still lit")
		r.end_turn(x)
	ok(x.shown_t == 0, "two turns, then it is dark again")
	u.use = 2
	u.hp = 5
	u.pool = u.max_pool
	ok(r.targets(u, "skill") == [u], "only himself")
	r.act(u, "skill", u)
	var was: int = u.hp
	ok(was == 5 + 28, "28 at once: %d" % was)
	for i in 3:
		var s: Dictionary = r.start_turn(u)
		ok(s.get("grown", 0) == (9 if i < 2 else 0) and u.hp == was + 3 + (9 if i < 2 else 0), "turn %d: %d" % [i, u.hp - was])
		was = u.hp
	co.party.supplies.torches = 3
	L.begin(co)
	ok(L.run(co).torch == L.TORCH + L.LAMP, "his torches burn longer")


func _odds() -> void:
	for t in [[1, 2], [3, 3], [5, 3], [5, 5]]:
		var won := 0
		var rounds := 0.0
		var left := 0.0
		for cls in Cfg.CLASSES:
			for i in RUNS:
				var co = CompanyS.found({"name": "T", "cls": cls, "sex": "m"})
				for id in ["anselm", "isolde", "jun", "bertram"].slice(0, t[0] - 1):
					co.add_candidate(id)
				for c in co.party.members:
					Growth.catch_up(c, t[1])
					Growth.auto(c)
					c.restore()
				var r = Rules.new()
				r.begin(co.party, L.ARM_FOES.slice(0, 3 if t[0] == 1 else 4), ["feldor"], Skills.MAP_EASE * L.strength(L.ARM))
				while r.result() == "":
					var u: Dictionary = r.next()
					var s: Dictionary = r.start_turn(u)
					if u.hp <= 0 or s.lose:
						continue
					var a: Array = ["attack", r.choose_foe(u)] if u.foe else r.choose_hero(u)
					r.act(u, a[0], a[1])
					r.end_turn(u)
				won += 1 if r.result() == "won" else 0
				rounds += r.round_no
				for x in r.living(false):
					left += float(x.hp) / x.max_hp / (co.party.members.size() + 1)
		var part := 100 * won / (RUNS * Cfg.CLASSES.size())
		print("the slime with the arm, party %d, level %d: won %d%%, %.1f rounds, health left %d%%" % [t[0], t[1], part, float(rounds) / (RUNS * Cfg.CLASSES.size()), 100 * left / (RUNS * Cfg.CLASSES.size())])
		ok(part >= 55, "the slime is not too hard")


func _until(what: Callable, secs := 25.0) -> bool:
	var t := Time.get_ticks_msec()
	while not what.call() and Time.get_ticks_msec() - t < secs * 1000.0:
		await process_frame
	return what.call()


# Answer whatever is said until something is true.
func _talk_until(what: Callable, pick := 0) -> bool:
	return await _until(func():
		if what.call():
			return true
		if main.screen.get("talk") != null and main.screen.talk.talking:
			main.screen.talk.auto_answer(pick)
		return false)


func _screens(along: bool) -> void:
	Engine.time_scale = 8.0
	main = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(main)
	await process_frame
	main.menu.hide()
	paused = false
	for c in main.get_children():
		if c.get_script() == main.CreateS:
			c.queue_free()
	var co = CompanyS.found({"name": "Aldric", "cls": "oathsworn", "sex": "m"})
	for id in ["anselm", "isolde"] + ([] if along else ["jun", "bertram"]):
		co.add_candidate(id)
	for c in co.party.members:
		Growth.catch_up(c, 4)
		c.restore()
	co.party.supplies.torches = 3
	main.company = co
	co.flags["queen"] = true
	var camp: int = main.CityS.City.PEOPLE.feldor.part
	main._streets(camp, 1, 500.0)
	ok(not Guild.ready(co, "feldor"), "not before the Abyss is open")
	main.screen.speak("feldor")
	ok(main.screen.talk.options.is_empty(), "until then he only talks about hands")
	await _talk_until(func(): return not main.screen.talk.talking)
	co.flags["lab_open"] = true
	ok(L.waiting(co, L.ARM).is_empty() and L.mark(co, 59).is_empty() and L.guests(co, 66).is_empty(), "nothing in the Abyss before we say yes")
	main.screen.speak("feldor")
	ok(await _talk_until(func(): return "feldor" in Guild.open_(co)), "accepted")
	await _talk_until(func(): return not main.screen.talk.talking)
	main._streets(camp, 1, 500.0)
	ok(not main.screen.people.has("feldor"), "he has gone ahead")
	main.company.flags["ulric"] = true       # his scene has been played (test_mulu.gd)
	main._descend()
	ok(not main.screen.walkers.any(func(w): return w.id == "feldor") and L.waiting(co, L.ARM).is_empty(), "not while his quest is switched off")
	co.flags["follow"] = "The Other Arm"
	main._descend()
	ok(main.screen.walkers.any(func(w): return w.id == "feldor"), "he waits on the stair and comes along")
	ok(L.run(co).torch == L.TORCH + L.LAMP, "and looks after the torch: %d" % L.run(co).torch)
	L.run(co)["done"] = [58, 59]
	for cell in L.ARM_MARKS:
		main._below(cell, -1)
		ok(main.screen.rooms.PEOPLE.has("mark") and L.letter(cell) != " ", "a mark in square %d" % cell)
	main._below(L.ARM, -1)
	ok(main.screen.danger.get("foes", []) == L.ARM_FOES, "the slime waits")
	main.screen._meet()
	ok(await _talk_until(func(): return main.screen.get("rules") != null), "the arm waves, and the fight begins")
	var b = main.screen
	ok(b.rules.living(false).size() == co.party.members.size() + 1 and b.rules.living(false).any(func(u): return u.id == "feldor"), "he fights in the hidden spot")
	for u in b.rules.living(false):
		u.max_hp = 900
		u.hp = 900
	b.auto = true
	var fight_id: int = b.get_instance_id()
	b = null
	ok(await _until(func(): return main.screen.get_instance_id() != fight_id and main.screen.get("talk") != null and main.screen.talk.talking), "the slime is beaten")
	ok(not Guild.done(co, "feldor"), "first the ring")
	var xp: int = co.party.leader().xp + co.party.leader().level * 1000
	ok(await _talk_until(func(): return Guild.done(co, "feldor"), 0 if along else 1), "he has his ring")
	ok(co.party.leader().xp + co.party.leader().level * 1000 > xp, "and we have learnt something")
	await _talk_until(func(): return not main.screen.talk.talking, 0 if along else 1)
	var him = co.party.find("feldor")
	ok(him != null and him.cls == "lamplighter" and him.name == "Anurak" and him in co.party.members if along else him == null, "he walks with us: %s" % along)
	ok(main.screen.walkers.any(func(w): return w.id == "feldor") == along, "seen walking: %s" % along)
	ok(L.waiting(co, L.ARM).is_empty() and L.guests(co, 66).is_empty(), "the square is quiet from now on")
	main._below(45, -1)
	ok(main.screen.walkers.filter(func(w): return w.id == "feldor").size() == (1 if along else 0), "there is only one of him")
	L.begin(co)
	ok(L.run(co).torch == L.TORCH + (L.LAMP if along else 0), "longer light only when he is with us")
	main._streets(camp, 1, 500.0)
	ok(main.screen.people.has("feldor") != along, "in the camp only when we said no")
	if not along:                           # and there he can still be asked
		main.screen.speak("feldor")
		ok(main.screen.talk.options.size() == 2, "he can be asked in the camp")
	if along:                               # everywhere else he has to be drawn
		var again = CompanyS.from_dict(JSON.parse_string(JSON.stringify(co.to_dict())))
		ok(again.party.find("feldor").cls == "lamplighter", "saved and loaded")
		var r = load("res://scripts/world/rest_scene.gd").new()
		main._show(r)
		r.sleep(co.party)
		ok(r.sleepers.size() == co.party.members.size(), "he has a bed")
	Engine.time_scale = 1.0
	main.queue_free()
	await process_frame
