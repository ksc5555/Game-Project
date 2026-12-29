extends SceneTree
# Demons who wait for us stand in the room (or the scene) from the start, and nobody talks before the
# fight. Only an ambush rushes in and gets a line.

var wrong := 0
var checks := 0
var main


func ok(right: bool, what: String) -> void:
	checks += 1
	if not right:
		wrong += 1
		print("FAIL ", what)


func _init() -> void:
	_go.call_deferred()


func _until(done: Callable, secs := 12.0) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		paused = false
		await process_frame
		if done.call():
			return true
	return false


func _company(friends: Array):
	var co = main.CompanyS.found({"name": "Aldric", "cls": "oathsworn", "sex": "m"})
	main.company = co
	co.flags.merge({"stage": "act1", "queen": true, "lessons": ["skip"]}, true)
	for id in friends:
		co.add_candidate(id)
	return co


func _go() -> void:
	await process_frame
	main = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(main)
	await process_frame
	main.menu.hide()
	paused = false
	var L = main.Laby

	# ---- every room of the Abyss with monsters in it, from both sides
	for friends in [["bertram", "yue", "isolde"], []]:
		var co = _company(friends)
		for cell in L.FOES:
			for side in [-1, 1]:
				L.begin(co)
				var foes: Array = L.waiting(co, cell)
				if foes.is_empty() or foes[0] == "swallower":
					continue
				main._below(cell, side)
				var v = main.screen
				var n: int = main._for_party(foes).size()
				ok(v.guards.size() == n, "room %d: %d stand there, %d fight" % [cell, v.guards.size(), n])
				ok(v.guards.all(func(g): return absf(v._x(g) - v._x(v.leader)) > v.NEAR), "room %d side %d: not on top of us" % [cell, side])
				ok(not v.talk.talking, "room %d: nobody talks" % cell)

	# ---- walking up to them starts the fight without a word
	var co = _company(["bertram", "yue", "isolde"])
	L.begin(co)
	main._below(61, -1)
	var v = main.screen
	var spoke := [false]
	ok(await _until(func():
		if main.screen != v:
			return true
		spoke[0] = spoke[0] or v.talk.talking
		v.goal_x = 600.0
		return false), "the fight begins")
	ok(main.screen.get("rules") != null and not spoke[0], "and nobody has said anything")

	# ---- an ambush: an empty room, then they rush in, then one line
	co = _company(["bertram", "yue", "isolde"])
	L.begin(co)
	var l: Dictionary = L.run(co)
	l.cell = 61
	l.done.append(61)
	co.flags["lab_seen"] = L.seen(co) + [61]
	l["wander"] = ["rat", "rat", "dreg"]
	main._below(61, -1)
	v = main.screen
	ok(v.guards.is_empty(), "the room looks empty")
	ok(await _until(func():
		v.goal_x = 400.0
		return v.talk.talking), "somebody shouts")
	ok(v.guards.size() == 3, "and they are here")

	# ---- the war map: the same in the scenes where only we would talk
	var M = main.Missions
	for friends in [["bertram", "anselm"], []]:
		co = _company(friends)
		for id in ["chapel", "depot", "forest"]:
			for lit in [true, false]:
				co.flags["lit"] = lit
				var s: Dictionary = M.scene(co, "m_%s_before" % id)
				var there: Array = s.cast.keys().filter(func(k): return s.cast[k].get("foe", false) and s.cast[k].x < 640.0)
				ok(not there.is_empty(), "%s: demons stand there" % id)
				ok(s.steps.filter(func(w): return w[0] in ["say", "with", "reply"]).is_empty(), "%s: no talk before the fight" % id)
				ok(s.steps.any(func(w): return w[0] == "ask"), "%s: but we choose" % id)
				for w in M.TALES[id].ways.size():
					var come: Dictionary = s.steps.filter(func(q): return q[0] == "come")[0][2][w]
					ok(there.size() + come.size() == main._for_party(M.fights(co, id, w)[0]).size(), "%s: exactly those who fight, way %d" % [id, w])
				ok(not "torch" in str(s.steps), "%s: no torch by daylight" % id)
				ok(there.all(func(k): return ResourceLoader.exists(s.cast[k].file)), "%s: pictures" % id)
	print("%d checks, %d wrong: %s" % [checks, wrong, "ALL PASSED" if wrong == 0 else "FAILED"])
	quit(0 if wrong == 0 else 1)
