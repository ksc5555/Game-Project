extends SceneTree
# The guild: how often every class passes the two tests (sensible play), then the real screens:
# hiring, waiting, and both quests from the first word to the last.
#   godot --headless --path . --script tests/test_guild.gd

const Cfg = preload("res://scripts/core/cfg.gd")
const CompanyS = preload("res://scripts/data/company.gd")
const Rules = preload("res://scripts/battle/rules.gd")
const Skills = preload("res://scripts/data/skills.gd")
const Guild = preload("res://scripts/data/guild.gd")
const Growth = preload("res://scripts/data/growth.gd")
const RUNS := 30

var bad := 0
var main
var ends := 0


func ok(v: bool, what: String) -> void:
	if not v:
		bad += 1
		print("FAIL ", what)


func _init() -> void:
	_go()


func _company(cls: String, size: int, level: int):
	var co = CompanyS.found({"name": "T", "cls": cls, "sex": "m"})
	for id in ["bertram", "anselm", "jun", "isolde"].slice(0, size - 1):
		co.add_candidate(id)
	for c in co.party.members:
		Growth.catch_up(c, level)
		Growth.auto(c)
		c.restore()
	return co


func _play(id: String, cls: String, size: int, level: int) -> bool:
	var q: Dictionary = Guild.QUESTS[id]
	var co = _company(cls, size, level)
	var r = Rules.new()
	r.begin(co.party, q.foes, [q.guest] if q.has("guest") else [], Skills.MAP_EASE * Growth.toughness(level) * (float(OS.get_environment("DW_FIERCE")) if OS.has_environment("DW_FIERCE") else float(q.get("fierce", 1.0))), q.get("solo", false))
	r.hold = q.hold
	for u in r.living(true):
		u.max_hp = int(u.max_hp * float(q.get("tough", 1.0)))
		u.hp = u.max_hp
	while r.result() == "":
		var u: Dictionary = r.next()
		var s: Dictionary = r.start_turn(u)
		if u.hp <= 0 or s.lose:
			continue
		var what: Array = ["attack", r.choose_foe(u)] if u.foe else r.choose_hero(u)
		r.act(u, what[0], what[1])
		r.end_turn(u)
	return r.result() == "won"


func _go() -> void:
	await process_frame
	var part_ := OS.get_environment("DW_PART")      # "odds" or "screens"; nothing = both
	for t in [["yue", 1, 1], ["yue", 1, 4], ["tomas", 3, 2], ["tomas", 4, 3], ["tomas", 5, 6]] if part_ != "screens" else []:
		var won := 0
		var low := RUNS
		var worst := ""
		for cls in Cfg.CLASSES:
			var w := 0
			for i in RUNS:
				w += 1 if _play(t[0], cls, t[1], t[2]) else 0
			won += w
			if w < low:
				low = w
				worst = cls
		var part := 100 * won / (RUNS * Cfg.CLASSES.size())
		print("%s, party %d, level %d: %d%% (worst %s %d/%d)" % [t[0], t[1], t[2], part, worst, low, RUNS])
		ok(part >= 60 and low * 100 / RUNS >= 25, "%s is not too hard" % t[0])
	if not OS.has_environment("DW_FIERCE") and part_ != "odds":      # (only looking for the right strength)
		await _screens()
	print("ALL PASSED" if bad == 0 else "FAILED: %d" % bad)
	quit(0 if bad == 0 else 1)


func _until(what: Callable, secs := 40.0) -> bool:
	var t := Time.get_ticks_msec()
	while not what.call() and Time.get_ticks_msec() - t < secs * 1000.0:
		await process_frame
	return what.call()


# Answers everything with i until what() is true; battles play themselves.
func _on(what: Callable, i := 0) -> bool:
	return await _until(func():
		if what.call():
			return true
		if main.screen != null and is_instance_valid(main.screen):
			if main.screen.get("auto") != null:
				main.screen.auto = true
			elif main.screen.get("talk") != null and main.screen.talk != null and main.screen.talk.talking:
				main.screen.talk.auto_answer(i)
		return false)


func _at(id: String) -> void:
	main._streets(main.CityS.City.PEOPLE[id].part, 1)


func _screens() -> void:
	Engine.time_scale = 8.0
	main = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(main)
	await create_timer(0.4).timeout
	main.menu.hide()
	main.menu.is_open = false
	paused = false
	var co = _company("oathsworn", 4, 8)
	co.gold = 100
	co.flags.merge({"stage": "act1", "queen": true, "met": [], "map_won": []}, true)
	main.company = co
	var guild: int = main.CityS.City.GUILD
	_at("brigid")
	ok(not main.screen.people.has("brigid"), "Brigid comes later")
	_at("dawit")
	ok(not main.screen.people.has("dawit"), "Dawit comes later")
	_at("tomas")
	main.screen.speak("tomas")
	ok(main.screen.talk.options.size() == 2, "Tekle asks from the first day")
	main.screen.talk.auto_answer(1)
	_at("bailian")
	main.screen.speak("bailian")
	main.screen.talk.auto_answer(0)
	ok(co.party.find("bailian") != null and co.gold == 40 and co.party.members.size() == 5, "hired: %d gold left" % co.gold)
	await create_timer(0.1).timeout
	main.screen.talk.auto_answer(0)
	_at("hiraya")
	main.screen.speak("hiraya")
	main.screen.talk.auto_answer(0)
	ok(co.party.find("hiraya") == null and co.gold == 40, "not without the gold")
	main.screen.talk.auto_answer(1)
	_at("bailian")
	co.gold = 500
	for i in 2:                             # asking again straight away must not hire them twice
		main.screen._recruit("bailian", main.screen.people.values()[0], "x", false)
		main.screen.talk.auto_answer(0)
	ok(co.gold == 500 and not co.add_candidate("bailian"), "nobody is hired twice")
	co.gold = 90
	_at("hiraya")
	main.screen.speak("hiraya")
	main.screen.talk.auto_answer(0)
	ok(co.party.reserve.size() == 1 and co.gold == 0, "the sixth waits at the guild")
	main.screen.talk.auto_answer(0)
	# --- Hale's list: one stays, one comes
	main._streets(guild, 1)
	co.flags.met.append("master")
	main.screen.speak("master")
	ok(not main.screen.talk.options[0].ok, "no room yet")
	main.screen.talk.auto_answer(2)
	main.screen.talk.auto_answer(0)
	ok(co.party.members.size() == 4 and co.party.reserve.size() == 2, "one stays behind")
	main.screen.talk.auto_answer(0)
	main.screen.talk.auto_answer(0)
	ok(co.party.members.size() == 5 and co.party.reserve.size() == 1 and co.party.find("hiraya") in co.party.members, "and Hiraya comes along")
	main.screen.talk.auto_answer(1)
	# --- both quests
	co.flags.map_won = ["bridge", "fort"]
	for id in ["yue", "tomas"]:
		for who in ["brigid", "dawit", id]:
			_at(who)
			ok(main.screen.people.has(who), who + " is there")
		var hp: int = co.party.leader().hp
		if id == "tomas":                   # nothing happens at the bridge before he has our word
			co.flags.merge({"map_at": "bridge", "map_from": "city"}, true)
			main._map()
			main.screen.choose("bridge")
			ok(main.screen.action() != "quest", "the bridge is quiet before we accept")
			_at(id)
		main.screen.speak(id)
		main.screen.talk.auto_answer(0)
		if id == "tomas":
			ok(main.screen.talk.talking and main.screen.get("rules") == null, "he goes ahead, and we are still in the guild")
			main.screen.talk.auto_answer(0)
			_at(id)
			ok(not main.screen.people.has(id), "he is not in the guild now")
			main._map()
			main.screen.choose("bridge")
			ok(main.screen.action() == "quest", "he waits at the bridge")
			main.screen.act()
		ok(await _on(func(): return main.screen != null and main.screen.get("rules") != null), id + ": the fight begins")
		var b = main.screen
		ok(b.rules.hold == Guild.QUESTS[id].hold and b.rules.living(false).size() == (1 if id == "yue" else 6), "%s: the right people fight" % id)
		ok(not b.rules.mortal, id + ": nobody dies for it")
		if id == "yue":                     # a lost duel leads back to the guild, and hurts nobody
			for u in b.rules.living(false):
				u.hp = 1
				u.eva = 0.0
				u.def = 0.0
				u.pool = 0                  # no skill, no guard: it must be lost
			for u in b.rules.living(true):
				u.acc = 999.0
				u.atk = 999.0
			b.auto = true
			ok(await _until(func(): return main.menu.is_open), "knocked down")
			paused = false
			main.menu._close([1])
			ok(await _until(func(): return main.screen.get("people") != null), "back at the guild: menu %s, result %s" % [main.menu.is_open, main.screen.rules.result() if main.screen.get("rules") != null else "-"])
			ok(not Guild.done(co, id) and co.party.leader().hp == hp, "nothing lost")
			main.menu.hide()
			paused = false
			main.screen.talk.auto_answer(0)
			main.screen.speak(id)
			main.screen.talk.auto_answer(0)
			ok(await _on(func(): return main.screen != b and main.screen != null and main.screen.get("rules") != null), "once more")
			b = main.screen
		for u in b.rules.living(false):
			u.max_hp = 900
			u.hp = 900
		ok(await _on(func(): return Guild.done(co, id)), id + ": done")
		ok(b == null or not is_instance_valid(b) or b.rules.round_no == b.rules.hold or b.rules.living(true).is_empty(), id + ": it ended in time")
		if id == "tomas":
			ok(await _on(func(): return main.screen != null and main.screen.get("pick") != null and main.screen.get("marks") != null), "back on the map")
			_at(id)
			main.screen.speak(id)
		ok(await _on(func(): return co.party.find(id) != null), id + " joins")
		ends += 1
		ok(co.party.find(id) in co.party.reserve, id + " waits, because the party is full")
	ok(ends == 2, "both quests were played to the end")
	Engine.time_scale = 1.0
