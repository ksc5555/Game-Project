extends SceneTree
# An answer is remembered and comes back: bread for the soldiers, the young runaway, the demons' depot.
const M = preload("res://scripts/data/missions.gd")
const Meet = preload("res://scripts/data/meetings.gd")
const City = preload("res://scripts/data/city.gd")
const Steps = preload("res://scripts/data/save_steps.gd")
var n := 0
var bad := 0


func ok(what: bool, words: String) -> void:
	n += 1
	if not what:
		bad += 1
		print("FAIL " + words)


func _init() -> void: _go.call_deferred()


func co_() -> Variant:
	var co = load("res://scripts/data/company.gd").found({"name": "T", "cls": "oathsworn", "sex": "m", "gift": ""})
	for id in ["anselm", "jun", "bertram"]:
		co.add_candidate(id)
	co.flags.merge({"stage": "act1", "queen": true, "map_won": [], "met": []}, true)
	co.party.supplies.rations = 9
	return co


func answer(co, id: String, way: int) -> Array:
	co.flags["way"] = way
	return Meet.settle(co, id)


func _go() -> void:
	# ---- bread for the queen's Third
	var plain: Array = M.fights(co_(), "field", 0)[0]
	for w in 2:
		var co = co_()
		for c in co.party.members:
			c.mind = 20
		var words: Array = answer(co, "march", w)
		var foes: Array = M.fights(co, "field", 0)[0]
		ok(foes.size() == plain.size() + (-1 if w == 0 else 1), "the Third at the Long Field, answer %d: %s" % [w, foes])
		ok(Meet.LATER["bread" if w == 0 else "no_bread"] in words, "it is said that they will remember")
		var a: int = co.party.find("anselm").mind
		var j: int = co.party.find("jun").mind
		ok(a > j if w == 0 else j > a, "a friend is glad and a friend is not: %d %d" % [a, j])
		var s: Dictionary = M.scene(co, "m_field_before")
		ok(s.cast.has("third") == (w == 0), "they stand in the scene only when we shared")
		ok(str(s.steps).contains("shared your bread" if w == 0 else "look for bread"), "and it is spoken about")
	var poor = co_()
	poor.party.supplies.rations = 0
	answer(poor, "march", 0)
	ok(not poor.flags.has("deeds"), "promised, but not paid: nothing to remember")
	ok(int(poor.party.supplies.rations) == 0, "and nothing below zero")
	# ---- the young soldier
	var home = co_()
	answer(home, "deserter", 1)
	ok(M.alert(home) == 1 and Meet.did(home, "let_go") and City.is_out(home, "citizens/washerwoman"), "let go: the bridge is a spear short, his mother is in the city")
	ok(not City.is_out(co_(), "citizens/washerwoman"), "otherwise she is one of the crowd")
	for has in [false, true]:
		var co = home if has else co_()
		var st = load("res://scripts/world/city_scene.gd").new()
		root.add_child(st)
		st.open(co, 0, 1)
		await process_frame
		ok(st.people.has("maud") == has, "she can be spoken to only then")
		if has:
			for k in 2:
				st.speak("maud")
				st.talk.close() if st.talk.has_method("close") else null
			ok(co.stash.count("string") == 1, "one gift, once: %s" % [co.stash])
		paused = false
		st.queue_free()
		await process_frame
	var back = co_()
	answer(back, "deserter", 0)
	ok(Meet.did(back, "sent_back") and M.alert(back) == 0, "sent back")
	# ---- the depot
	var bread: Array = City.GOODS.nell[0]
	var base: int = City.price(co_(), bread)
	for q in [["burnt", 2, 2], ["food", -1, 3]]:
		var co = co_()
		co.flags.map_won = ["depot", "fort"]
		var way: Dictionary = M.TALES.depot.ways.filter(func(x): return x.get("deed", "") == q[0])[0]
		ok(Meet.LATER[q[0]] in Meet.remember(co, way), "the depot is remembered: " + q[0])
		ok(City.price(co, bread) == base + q[1], "bread costs %d" % City.price(co, bread))
		ok(City.price(co, City.GOODS.nell[1]) == int(City.GOODS.nell[1][2]), "only bread")
		ok(M.fights(co, "captain", 0)[0].size() == q[2], "his raiders: %s" % [M.fights(co, "captain", 0)[0]])
		ok(str(M.scene(co, "m_captain_before").steps).contains("burned my bread") == (q[0] == "burnt"), "he speaks of it")
	ok("deeds" in Steps.NOTES["[]"], "a damaged note is mended")
	print("%d checks, %d wrong: %s" % [n, bad, "ALL PASSED" if bad == 0 else "FAILED"])
	quit(0 if bad == 0 else 1)
