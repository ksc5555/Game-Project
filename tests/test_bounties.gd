extends SceneTree
# Bounties: every paper can be finished, is paid once, survives the save; demons carry no gold.
#   godot --headless --path . --script tests/test_bounties.gd

const CompanyS = preload("res://scripts/data/company.gd")
const Skills = preload("res://scripts/data/skills.gd")
const B = preload("res://scripts/data/bounties.gd")
const Growth = preload("res://scripts/data/growth.gd")
const M = preload("res://scripts/data/missions.gd")
var bad := 0
var n := 0
var finished := false


func ok(v: bool, what: String) -> void:
	n += 1
	if not v:
		bad += 1
		print("FAIL ", what)


func _init() -> void:
	_go()


func _go() -> void:
	await process_frame
	var co = CompanyS.found({"name": "T", "cls": "oathsworn", "sex": "m"})
	ok(B.open_(co).size() == 3, "three kinds of paper at the start")
	for id in B.LIST:
		var d: Dictionary = B.LIST[id]
		for f in d.kill:
			ok(Skills.FOES.has(f), "%s: %s exists" % [id, f])
		ok(not d.has("after") or M.NODES.has(d.after), id + ": the place exists")
	co.flags.merge({"queen": true, "lab_gate": true, "map_won": M.NODES.keys()}, true)
	ok(B.open_(co).size() == B.LIST.size(), "all of them, later")
	for id in B.LIST:
		var gold: int = co.gold
		ok(B.take(co, id) and not B.take(co, id), id + " is taken once")
		B.count(co, ["thrall"])
		ok(B.pay(co) == 0, id + " is not paid before")
		var all: Array = []
		for f in B.LIST[id].kill:
			for i in B.LIST[id].kill[f]:
				all.append(f)
		B.count(co, all.slice(1))
		co = CompanyS.from_dict(JSON.parse_string(JSON.stringify(co.to_dict())))      # quit and come back
		ok(B.ready(co).is_empty(), id + ": one is missing")
		var words: Array = B.count(co, [all[0], all[0]])
		ok(words.size() == 1 and words[0].begins_with("Job done"), id + ": " + str(words))
		ok(B.lesson(co) == B.LIST[id].xp and B.LIST[id].xp > 0, id + " teaches the first time")
		ok(B.pay(co) == B.LIST[id].gold and co.gold == gold + B.LIST[id].gold and B.pay(co) == 0, id + " is paid once")
		ok((id in B.open_(co)) != B.LIST[id].get("once", false), id + " comes back, or not")
	B.take(co, "goblins")
	B.count(co, ["goblin", "goblin", "goblin"])
	ok(B.ready(co).size() == 1 and B.lesson(co) == 0, "the second time there is only gold")
	B.pay(co)
	var was: int = co.party.leader().level * 1000 + co.party.leader().xp
	ok(not Growth.reward(co, 60).is_empty() and co.party.leader().level * 1000 + co.party.leader().xp > was, "a quest teaches")
	for id in ["imps", "orcs", "ogre", "hounds"]:
		B.take(co, id)
	ok(not B.take(co, "rats"), "no more than four")
	B.count(co, ["orc", "orc", "imp"])
	B.give_back(co, "ogre")
	ok(B.taken(co).size() == 3 and B.take(co, "rats"), "one goes back, another comes")
	await _screens(co)
	ok(finished, "played to the end")
	print("ALL PASSED (%d checks)" % n if bad == 0 else "FAILED: %d" % bad)
	quit(0 if bad == 0 else 1)


# The board, a fight, and Hale, on the real screens.
func _screens(co) -> void:
	Engine.time_scale = 8.0
	var main = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(main)
	await create_timer(0.4).timeout
	main.menu.hide()
	main.menu.is_open = false
	paused = false
	main.company = co
	co.flags.merge({"stage": "act1", "met": ["master"], "bounties": [], "contracts_done": main.CityS.City.CONTRACTS.keys(), "contract": "", "map_at": "bridge", "map_from": "city"}, true)
	main._streets(8, 1)
	while main.screen.arriving:
		await process_frame
	main.screen.speak("quests")
	var board = main.screen.pack
	ok(board != null and paused, "the board opens, the game waits")
	for i in B.SLOTS:
		var free_: Array = range(board.papers.size()).filter(func(k): return board.papers[k].state == "open")
		board.choose(free_[0])
		var id: String = board.papers[board.pick].id
		board.act()
		ok(B.taken(co).size() == i + 1 and B.taken(co)[i].id == id, "taken at the board")
	ok(not board.papers.any(func(p): return p.state == "open") and board.deed() == "Put back", "four taken; now they can be put back")
	board.close()
	await process_frame
	ok(not paused, "and goes on")

	# ---- the war map from inside the city, and back to the same spot ----
	co.risen = {}                       # nobody waits to level up: that page would stop the fight below
	co.flags["map_at"] = "city"
	var street = main.screen
	var x: float = street._x(street.leader)
	street.open_places()
	street.pack.to_war()
	ok(main.screen != street and main.screen.home.is_valid() and not paused, "the war map from the guild")
	main.screen.back()
	ok(main.screen.get("part") == 8 and absf(main.screen._x(main.screen.leader) - x) < 2.0 and not co.flags.on_map, "back where we stood")
	while main.screen.arriving:
		await process_frame
	main.screen.open_places()
	main.screen.pack.to_war()
	main.screen._travel("meadow")
	ok(not main.screen.home.is_valid(), "once on the road, the city is entered by its gate")
	co.flags.merge({"map_at": "bridge", "map_goal": ""}, true)
	co.flags["bounties"] = [{"id": "goblins", "got": {"goblin": 1}}]
	var gold: int = co.gold
	main._fight("stone_bridge", ["goblin", "goblin"], [], func(): main._map(main._spoils(["goblin", "goblin"])))
	for u in main.screen.rules.living(true):
		u.hp = 1
		u.def = 0
		u.eva = 0
	main.screen.auto = true
	var t := Time.get_ticks_msec()
	while main.screen.get("rules") != null and Time.get_ticks_msec() - t < 25000:
		await process_frame
	ok(B.ready(co).size() == 1 and co.gold == gold, "the goblins count, and carry no gold")
	main._streets(8, 1)
	main.screen.speak("master")
	ok(co.gold == gold + B.LIST.goblins.gold, "Hale pays")
	main.screen.talk.auto_answer(0)
	finished = true
	Engine.time_scale = 1.0
