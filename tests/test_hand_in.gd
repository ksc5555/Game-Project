extends SceneTree
# What the guild and the crown want done is handed in to Hale, and only then paid: once, all of it, and for good.
#   godot --headless --path . --script tests/test_hand_in.gd
var main
var bad := 0
var n := 0


func ok(good: bool, what: String) -> void:
	n += 1
	if not good:
		bad += 1
		print("FAIL ", what)


func _init() -> void:
	_go.call_deferred()


func _tell(who := "master") -> Array:   # what they say, page by page
	main._streets(main.CityS.City.PEOPLE[who].part, 1, 120.0)
	await process_frame
	await process_frame
	if main.screen.talk.talking:
		main.screen.talk.close(-1)
	main.screen.leaving = false
	main.screen.speak(who)
	return main.screen.talk.pages.duplicate()


func _go() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.menu.hide()
	paused = false
	for c in main.get_children():
		if c.get_script() == main.CreateS:
			c.queue_free()
	for met in [false, true]:
		var co = main.CompanyS.found({"name": "Elena", "cls": "archer", "sex": "f", "gift": ""})
		main.company = co
		co.add_candidate("bertram")
		co.flags.merge({"stage": "act1", "queen": true, "met": ["master"] if met else [], "contract": "", "contracts_done": [], "map_at": "camp", "map_from": "meadow"}, true)
		co.gold = 100
		# ---- out there: nothing is paid ----
		for id in ["camp", "bridge", "field", "mine"]:
			main._mission_won(id, {})
			await process_frame
		var crown := 0
		for id in ["camp", "bridge", "field", "mine"]:
			crown += int(main.Missions.NODES[id].gold)
		ok(co.gold == 100 and main.Guild.owed(co).size() == 4 and co.iron == 3, "won, not paid; what lay there is ours")
		co.flags["contract"] = "fields"
		co.flags["contract_won"] = true
		co.flags["bounties"] = [{"id": "goblins", "got": {"goblin": 3}}, {"id": "imps", "got": {"imp": 1}}]
		main.company = main.CompanyS.from_dict(JSON.parse_string(JSON.stringify(co.to_dict())))      # it waits after loading, too
		co = main.company
		# ---- at the guild ----
		var job: Dictionary = main.CityS.City.CONTRACTS.fields
		var all: int = crown + int(job.gold) + 30
		var before: int = co.party.leader().level
		var pages: Array = await _tell()
		var said := " ".join(pages)
		ok(co.gold == 100 + all and ("your %d gold" % all) in said, "all of it at once: %d of %d, %s" % [co.gold - 100, all, said])
		ok(co.party.leader().level > before, "and the lessons")
		ok(main.Guild.owed(co).is_empty() and co.flags.contract == "" and "fields" in co.flags.contracts_done and co.flags.bounties.size() == 1, "the table is empty, the open bounty stays")
		ok(met or pages.size() > 2, "he still introduces himself")
		for p in pages:
			ok(p.length() < 230, "it fits in the box: %d" % p.length())
		for i in 12:                    # through the talk, as a player would
			if main.screen.talk.talking:
				main.screen.talk.close(-1)
			await create_timer(0.1).timeout
		var page = null
		for i in 40:
			for c in main.find_children("*", "", true, false):
				if c.get_script() != null and c.get_script().resource_path.ends_with("level_up.gd") and c.visible:
					page = c
			if page != null:
				break
			await create_timer(0.1).timeout
		ok(page != null, "the level-up screen opens by itself after his talk")
		if page != null:
			page.close()
		paused = false
		co.risen = {}
		await _tell()
		ok(co.gold == 100 + all, "only once")
	print("ALL PASSED (%d checks)" % n if bad == 0 else "%d of %d FAILED" % [bad, n])
	quit(1 if bad > 0 else 0)
