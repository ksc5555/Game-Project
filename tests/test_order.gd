extends SceneTree
# Who stands where: every key and tap, the rows, the save, the lesson before the first battle,
# and that a battle puts people where they were put.
#   godot --headless --path . --script tests/test_order.gd        (SHOT=folder saves pictures, without --headless)
const OrderS = preload("res://scripts/ui/order.gd")
const Rules = preload("res://scripts/battle/rules.gd")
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

func key(k: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.pressed = down
		root.push_input(e)
	await process_frame
	await process_frame

func shot(name: String) -> void:
	if OS.has_environment("SHOT"):
		for i in 6: await process_frame
		root.get_texture().get_image().save_png(OS.get_environment("SHOT") + "/" + name + ".png")

func guide():
	return get_first_node_in_group("guide")

func names(row: String) -> Array:
	return main.company.party.in_row(row, false).map(func(c): return c.id)

func _go() -> void:
	await process_frame
	main = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(main)
	await create_timer(0.3).timeout
	for c in main.get_children():
		if c.get_script() == main.CreateS: c.queue_free()
	main.menu.hide(); main.menu.is_open = false; paused = false
	var co = main.CompanyS.found({"name": "Edda", "cls": "archer", "sex": "f"})
	for id in ["bertram", "anselm", "isolde"]: co.add_candidate(id)
	co.flags.merge({"stage": "village", "lessons": ["walk", "needs", "supplies", "book", "keys", "village", "talk"], "met": ["elder", "bertram", "anselm", "isolde", "niamh"]}, true)
	main.company = co
	# ---- the gate asks nothing; in the deep forest the page and its three lessons, then the ambush
	main._village(main.VillageS.Village.PARTS.size() - 1, -1)
	await create_timer(0.5).timeout
	await shot("0_village")
	var v = main.screen
	v.arriving = false
	v._gate()
	await create_timer(0.5).timeout
	ok(main.screen.get_script() == main.ForestS and guide() == null, "out of the gate without a lesson")
	co.flags["stage"] = "forest"
	main._forest(1, -1)
	await create_timer(0.4).timeout
	v = main.screen
	paused = false
	await create_timer(1.5).timeout
	ok(guide() != null and guide().id == "company" and v.pack == null and not paused, "a sign says which key to press, and the game goes on")
	if guide() != null:
		ok(guide().lines().size() == 1 and Rect2(0, 0, 640, 360).encloses(guide().box()) and guide().lit.has_area(), "the sign: one line, on the screen, with a gold frame")
	v._walk_to(v.danger.block + 2.0)
	await create_timer(0.3).timeout
	ok(guide() != null and guide().id == "company" and v.guards.is_empty() and v._x(v.leader) <= v.danger.block, "no demons before the page was seen")
	await key(KEY_F)
	await create_timer(0.3).timeout
	for id in ["front_row", "back_row", "places"]:
		ok(guide() != null and guide().id == id, "lesson " + id)
		if guide() == null: break
		ok(guide().lines().size() == 1 and Rect2(0, 0, 640, 360).encloses(guide().box()), id + ": one line, on the screen")
		ok(guide().lit.has_area(), id + ": a gold frame")
		await shot("1_" + id)
		await create_timer(0.3).timeout
		await key(KEY_ENTER)
	ok(guide() == null and main.screen == v and v.pack.get_script() == OrderS, "the page stays open after the lessons")
	var o = v.pack
	# ---- the keys
	print("   front %s back %s" % [names("front"), names("back")])
	o.sel = 0
	var first = o.line()[0]
	ok(names("front") == [first.id], "Bertram stands in front alone")
	await key(KEY_ENTER)
	ok(o.held, "Enter picks up")
	await shot("2_held")
	await key(KEY_LEFT)
	ok(names("front").is_empty() and names("back")[0] == first.id, "Left: over the line into the back row")
	await shot("3_nobody_in_front")
	await key(KEY_LEFT)
	ok(names("back")[1] == first.id and o.line()[o.sel] == first, "Left again: one place further back")
	for i in 9: await key(KEY_LEFT)
	ok(names("back")[-1] == first.id, "and no further than the last place")
	for i in 9: await key(KEY_RIGHT)
	ok(names("front") == [first.id], "Right: all the way to the front")
	await key(KEY_ENTER)
	ok(not o.held, "Enter puts down")
	await key(KEY_LEFT)
	ok(o.sel == 1, "Left chooses the next one")
	await key(KEY_R)
	ok(names("front").size() == 2, "R: the other row")
	# ---- taps
	var a = o.line()[0]
	var b = o.line()[3]
	o._tap(Vector2(o.spot(0), 180)); o._tap(Vector2(o.spot(0), 180)) if not o.held else null
	o._tap(Vector2(o.spot(3), 180))
	ok(o.line()[3] == a and o.line()[0] == b and not o.held, "two taps: they change places")
	ok(co.party.members.size() == 4 and co.party.leader() != null, "nobody is lost")
	await shot("4_done")
	# ---- off we go, once
	var front := names("front")
	var back := names("back")
	await key(KEY_ESCAPE)
	ok(not v.leaving and guide() == null, "the page closes, and we walk on")
	v._walk_to(v.danger.block + 2.0)
	ok(v.leaving, "then the demons come")
	main._forest(0, -1)                  # (another part of the forest, without demons)
	await create_timer(0.4).timeout
	paused = false
	var again = main.CompanyS.PartyS.from_dict(JSON.parse_string(JSON.stringify(co.party.to_dict()))) if "PartyS" in main.CompanyS else co.party
	ok(again.in_row("front").map(func(c): return c.id) == front and again.in_row("back").map(func(c): return c.id) == back, "the save keeps it")
	var r = Rules.new()
	r.begin(co.party, ["orc"], [])
	ok(r.units.filter(func(u): return not u.foe).map(func(u): return u.id).size() == 4 and r.units.filter(func(u): return not u.foe and u.row == "front").map(func(u): return u.who.id) == front, "the battle too")
	# ---- F on the road, and no lesson twice
	await key(KEY_F)
	ok(main.screen.pack != null and main.screen.pack.get_script() == OrderS and guide() == null, "F opens it on the road, without a lesson")
	await key(KEY_F)
	ok(not paused, "F closes it")
	await shot("5_forest")
	# ---- the others: the capital, the map, the company page; full, and alone
	co.add_candidate("jun")
	co.flags.merge({"stage": "act1", "queen": true, "map_won": ["meadow", "camp"], "map_seen": ["meadow", "camp"], "map_at": "camp"}, true)
	co.party.leader().points = 2
	for where in ["city", "map", "company"]:
		match where:
			"city": main._streets(0, 1, 300.0)
			"map": main._map()
			"company": main._company_screen()
		await create_timer(0.8).timeout
		paused = false
		co.risen = {}
		await shot("6_" + where)
		if where != "company":
			ok(main.screen.needs.order().has_area() and not main.screen.needs.order().intersects(main.screen.needs.rise()) and not main.screen.needs.order().intersects(main.screen.needs.cog()), where + ": the sign has its own place")
		await key(KEY_F)
		ok(get_nodes_in_group("x").is_empty() and paused, where + ": F opens it")
		await shot("7_" + where)
		await key(KEY_ESCAPE)
		ok(not paused, where + ": Esc closes it")
	for c in co.party.members.duplicate():
		if not c.is_leader: co.party.remove(c)
	main._streets(0, 1, 300.0)
	await create_timer(0.5).timeout
	paused = false
	await key(KEY_F)
	ok(not paused and not main.screen.needs.order().has_area(), "alone: nothing to place")
	# ---- who skipped the lessons goes straight on
	var co2 = main.CompanyS.found({"name": "Edda", "cls": "archer", "sex": "f"})
	co2.add_candidate("bertram")
	co2.flags.merge({"stage": "village", "lessons": ["skip"], "met": ["elder", "bertram", "niamh"]}, true)
	main.company = co2
	co2.flags["stage"] = "forest"
	main._forest(1, -1)
	await create_timer(0.4).timeout
	paused = false
	main.screen._walk_to(main.screen.danger.block + 2.0)
	await process_frame
	ok(main.screen.leaving and not paused, "lessons skipped: straight to the demons")
	print("ALL PASSED (%d checks)" % n if bad == 0 else "FAILED: %d of %d" % [bad, n])
	quit(1 if bad > 0 else 0)
