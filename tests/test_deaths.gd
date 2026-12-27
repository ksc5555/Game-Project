extends SceneTree
# godot --headless --path . --script tests/test_deaths.gd
# The leader's death: it ends the fight, is counted and saved, brings the right scene, and leads to a new try or
# back to the day that was kept. Plays every talk to its end.

const CompanyS = preload("res://scripts/data/company.gd")
const Rules = preload("res://scripts/battle/rules.gd")
const Deaths = preload("res://scripts/data/deaths.gd")
const StoryS = preload("res://scripts/world/story_scene.gd")
const FightS = preload("res://scripts/battle/battle.gd")

var fails := 0
var checks := 0
var main


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL  ", what)


func _init() -> void:
	_go.call_deferred()


func _co(friends := ["jun", "anselm"]):
	var co = CompanyS.found({"name": "Robin", "cls": "oathsworn", "sex": "f", "gift": ""})
	for id in friends:
		co.add_candidate(id)
	co.flags.merge({"met": [], "stage": "act1", "on_map": false, "queen": true}, true)
	return co


# Plays on until what() is true.
func _until(what: Callable) -> bool:
	for i in 2500:
		await process_frame
		if what.call():
			return true
		var t = main.screen.get("talk") if main.screen != null else null
		if t != null and t.talking and main.screen.get_script() == StoryS:
			t.auto_answer(0)
	return false


func _fall(b) -> void:
	for u in b.rules.living(false):
		if b.rules._leads(u):
			u.hp = 1
			u.eva = 0.0
			u.def = 0.0
			u.pool = 0
	for u in b.rules.living(true):
		u.acc = 999.0
		u.atk = 999.0
	b.auto = true


func _go() -> void:
	# --- the rule
	var r = Rules.new()
	r.begin(_co().party, ["goblin"], [])
	ok(r.result() == "", "it goes on")
	r.units.filter(func(u): return u.id == "jun")[0].hp = 0
	ok(r.result() == "", "a companion on the ground does not end it")
	r.units.filter(func(u): return r._leads(u))[0].hp = 0
	ok(r.result() == "lost" and not r.living(false).is_empty(), "the leader's death ends it, whoever still stands")
	r.living(true)[0].hp = 0
	ok(r.result() == "lost", "even if the last demon falls with them")
	# --- who speaks, and when
	for n in range(1, 131):
		var want := "" if n % 5 > 0 else ("d_both" if n == 30 else ("d_both_more" if n % 30 == 0 else "d_ledger_%d" % n))
		ok(Deaths.who_waits(n) == want, "after %d deaths" % n)
	ok(Deaths.words(5) == "five" and Deaths.words(30) == "thirty" and Deaths.words(35) == "thirty-five" and Deaths.words(115) == "one hundred and fifteen", "numbers in words")
	# --- the days that are kept
	var co = _co()
	co.gold = 77
	co.keep("a good day")
	co.gold = 3
	co.party.leader().hp = 1
	co.flags["deaths"] = 9
	co.flags["map_won"] = ["meadow"]
	var again = CompanyS.from_dict(JSON.parse_string(JSON.stringify(co.to_dict()))).gone_back()
	ok(again.gold == 77 and again.party.leader().hp > 1 and not again.flags.has("map_won"), "nothing since that day has happened")
	ok(Deaths.count(again) == 9 and again.kept.when == "a good day" and not again.kept.co.get("kept", {}).has("co"), "but the deaths are counted, and the day stays")
	ok(again.party.members.size() == 3, "everybody is there")
	# --- every talk, to its end
	main = load("res://scenes/main.tscn").instantiate() if ResourceLoader.exists("res://scenes/main.tscn") else load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(main)
	await process_frame
	main.menu.hide()
	main.menu.is_open = false
	paused = false
	Engine.time_scale = 14.0
	var kinds := ["goblin", "orc", "captain", "unremembered", "mother", "ironogre"]
	for n in [2, 3, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60, 65]:
		Deaths.foe = kinds[n % 6]
		main.company = _co([] if n == 3 else ["jun", "anselm"])
		main.company.flags["deaths"] = n
		var over := [false]
		var id: String = Deaths.who_waits(n) if n % 5 == 0 else "d_dead"
		Deaths.place = "forest_deep"
		var text: String = str(Deaths.scene(main.company, id))
		ok(not RegEx.create_from_string("\\{(foe|Foe|weak|deaths|Deaths)\\}").search(text) and not text.to_lower().contains("the hour") and not text.contains("Grave"), "%d: words, and no names of theirs" % n)
		for step in Deaths.scene(main.company, id).steps:      # the two of them speak the old way: never "you", never "don't"
			if step[0] in ["say", "ask"] and step[1] in ["ledger", "hour"]:
				ok(RegEx.create_from_string("(?i)\\b(you|your|yours|does|has|doesn't|don't|isn't|it's|i'm|i'll|can't)\\b").search(" ".join(step[2])) == null, "the old way: %s" % [step[2]])
		main._story(id, func(): over[0] = true)
		ok(await _until(func(): return over[0]), "%s plays to its end" % id)
	# --- in the game: fall, fight again, fall, go back
	co = _co()
	co.keep("the morning in the tavern")
	co.flags["on_map"] = true
	co.flags["deaths"] = 3
	co.gold = 5
	main.company = co
	ok(co.save(), "saved")
	var won := [false]
	main._fight("forest_deep", ["goblin", "goblin"], [], func(): won[0] = true, 0.0, main._map)
	var first = main.screen
	_fall(first)
	ok(await _until(func(): return main.menu.is_open), "dead, and asked what to do")
	ok(main.menu.options.size() == 2 and main.menu.options[1].text.contains("the morning in the tavern"), "two ways on")
	ok(Deaths.count(CompanyS.load_saved()) == 4, "the death is in the saved game already")
	paused = false
	main.menu._close([0])
	ok(await _until(func(): return main.screen.get_script() == FightS and main.screen != first), "the same fight again")
	ok(main.screen.rules.living(false).size() == 3 and main.screen.rules.living(true).size() == 2 and not won[0], "as it began")
	_fall(main.screen)
	var talked := [false]
	ok(await _until(func():
		talked[0] = talked[0] or (main.screen.get_script() == StoryS and main.screen.script_id == "d_ledger_5")
		return main.menu.is_open), "dead again")
	ok(talked[0], "at the fifth death he speaks")
	paused = false
	main.menu._close([1])
	await process_frame
	ok(Deaths.count(main.company) == 5 and main.company.gold != 5 or main.company.gold == 5 and not main.company.flags.get("on_map", false), "back on that day")
	ok(not main.company.flags.get("on_map", false) and main.screen.get("people") != null, "in the city")
	# --- the dead lie still
	main.company = _co()
	main._fight("forest_deep", ["goblin", "moth"], [], func(): pass)
	for f in [main.screen.node_of(main.screen.rules.living(false)[1]), main.screen.node_of(main.screen.rules.living(true)[1])]:
		f.fall().custom_step(9.0)
		var seen := {}
		for i in 60:
			await process_frame
			seen[[f.mat.get_shader_parameter("breath"), f.sprite.position.y, f.rotation]] = true
		ok(seen.size() == 1 and f.mat.get_shader_parameter("breath") == 0.0 and f.sprite.position.y == 0.0, "no breath in the dead: %s" % [seen.keys()])
	# --- before the first death nobody counts
	main.company = _co()
	main.company.flags["stage"] = "forest"
	main._fight("forest_deep", ["goblin"], [], func(): pass)
	_fall(main.screen)
	ok(await _until(func(): return main.menu.is_open), "dead in the forest")
	ok(main.menu.options.size() == 2 and Deaths.count(main.company) == 1, "two ways, and no count")
	main.company.flags["lessons"] = ["skip"]
	paused = false
	main.menu._close([1])
	await process_frame
	ok(main.screen.get_script() != FightS and main.company.flags.lessons == ["skip"], "back where it was saved, and nothing learned is lost")
	paused = false
	Engine.time_scale = 1.0
	print("ALL PASSED (%d checks)" % checks if fails == 0 else "FAILED %d of %d" % [fails, checks])
	quit(1 if fails > 0 else 0)
