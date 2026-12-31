extends SceneTree
# The misty war map: what can be seen, walking to unknown places, any order, and the lines that fit it.
# godot --headless --path . --script tests/test_explore.gd

const CompanyS = preload("res://scripts/data/company.gd")
const M = preload("res://scripts/data/missions.gd")
const MapS = preload("res://scripts/world/map_scene.gd")
const Advice = preload("res://scripts/data/advice.gd")
const Settings = preload("res://scripts/core/settings.gd")
var good := 0
var bad := 0


func ok(is_: bool, what: String) -> void:
	if is_:
		good += 1
	else:
		bad += 1
		print("FAIL: ", what)


func _init() -> void:
	_run()


func fresh(won := []) -> Variant:
	var co = CompanyS.found({"name": "T", "cls": "oathsworn", "sex": "m"})
	co.flags.merge({"stage": "act1", "queen": true, "map_won": won, "met": load("res://scripts/data/meetings.gd").MEETS.keys()}, true)
	co.party.supplies.rations = 99
	return co


func words(what: Variant) -> Array:
	if what is String:
		return [what]
	var out := []
	if what is Array:
		for w in what:
			out += words(w)
	return out


func _run() -> void:
	await process_frame
	# ---- what can be seen ----
	var co = fresh()
	ok(M.seen(co) == ["city"] and M.edge(co) == ["meadow"], "at first only the city, and one road")
	for id in M.NODES:
		if id == M.LAST:                 # nobody knows of it yet
			ok(M.path(co, M.START, id).is_empty() and not M.path(fresh([M.BOSS]), M.START, id).is_empty(), "the last battle is known after the Raid Captain")
		elif id != M.START:
			ok(not M.path(co, M.START, id).is_empty() and M.way(co, M.START, id) == ["meadow"], id + ": can be walked to, up to the first unknown place")
	# ---- the shortest way, along the painted roads ----
	var all_ = fresh(["meadow", "chapel", "fields", "camp", "field", "bridge"])
	for w in [["city", "field", ["field"]], ["city", "fields", ["chapel", "fields"]], ["chapel", "fields", ["fields"]], ["field", "city", ["city"]], ["meadow", "city", ["city"]], ["fields", "bridge", ["camp", "bridge"]]]:
		ok(M.path(all_, w[0], w[1]) == w[2], "%s to %s: %s" % [w[0], w[1], M.path(all_, w[0], w[1])])
	ok(M.edge(fresh(["meadow"])).has("chapel") and M.edge(fresh(["meadow"])).has("field"), "after the Queen's fields we know the other roads")
	# ---- walking ----
	Engine.time_scale = 12.0
	var m = MapS.new()
	root.add_child(m)
	m.open(co)
	var got := []
	m.arrived.connect(func(id): got.append(id))
	m.ambush.connect(func(_f): got.append("ambush"))
	paused = false
	ok(m.pick == "meadow" and m.action() == "go", "the first step is offered")
	m.choose("captain")                  # as far as anybody can point
	m.act()
	for i in 600:
		await process_frame
		paused = false
		if not m.going:
			break
	ok(m.at() == "meadow" and got.is_empty() and "meadow" in M.seen(co) and m.pick == "meadow", "we stop before the first unknown place")
	ok(co.flags.map_goal == "" and not "meadow" in M.won(co), "nothing has begun")
	ok(m._clear.get_pixel(42, 63).r > 0.9 and m._clear.get_pixel(150, 24).r < 0.1, "the mist is gone here, and only here")
	m.choose("camp")                     # past it, without going in
	m.act()
	for i in 600:
		await process_frame
		paused = false
		if not m.going:
			break
	ok(m.at() == "camp" and got.is_empty(), "a place can be passed by")
	m.act()
	await process_frame
	ok(got == ["camp"], "going in is its own step")
	m.queue_free()
	Engine.time_scale = 1.0
	# ---- the pin ----
	ok(Advice.pinned(co).size() == 1, "the chosen quest has a pin")
	var was: bool = Settings.value("pins")
	Settings.put("pins", false)
	ok(Advice.pinned(co).is_empty() and not Advice.followed(co).is_empty(), "switched off in the settings; the signs stay")
	Settings.put("pins", was)
	# ---- every place first and every place last: the scenes exist, and the lines fit ----
	var used := {}
	for id in M.TALES:
		for won in [[], M.TALES.keys().filter(func(k): return k != id)]:
			var c = fresh(won)
			for part in ["before", "after"] + (["burning"] if id == M.LAST else []):
				var said := words(M.scene(c, "m_%s_%s" % [id, part]).steps)
				for l in M.INSTEAD:
					if (l[0] in won) == l[1]:
						ok(not l[2] in said, "%s %s: %s" % [id, part, l[2]])
						if l[3] in said:
							used[l[3]] = true
			ok(M.goal(c, id) != "" and M.fights(c, id, 0).size() > 0, id + ": works")
	ok(used.size() == M.INSTEAD.size(), "every other line is said somewhere: %d of %d" % [used.size(), M.INSTEAD.size()])
	# ---- the Raid Captain first ----
	var c = fresh(["meadow"])
	ok(words(M.scene(c, "m_castle_after").steps).any(func(w): return "They're running" in w), "his demons run")
	M.scatter(c)
	ok("edge" in M.won(c), "nobody has to fight for the edge of the wood any more")
	ok("village" in M.won(c) and "deadwood" in M.won(c), "home is free")
	c.flags["map_won"] = M.won(c) + ["captain", "castle"]
	var main_: Array = load("res://scripts/data/quests.gd").all(c).filter(func(q): return q.name == "Take back our home")
	ok(main_[0].group == "done", "and the quest is done")
	print("ALL PASSED (%d checks)" % good if bad == 0 else "%d FAILED of %d" % [bad, good + bad])
	quit(0 if bad == 0 else 1)
