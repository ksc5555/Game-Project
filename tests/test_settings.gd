extends SceneTree
# The settings menu, where a retreat leads, and that losing costs more than running.
#   godot --headless --path . --script tests/test_settings.gd
const Settings = preload("res://scripts/core/settings.gd")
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


func _key(k: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k as Key
		e.keycode = k as Key
		e.pressed = down
		Input.parse_input_event(e)
	await process_frame
	await process_frame


func _tap(at: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = root.get_final_transform() * at
	Input.parse_input_event(e)
	await process_frame
	await process_frame


func _found() -> void:
	main.company = main.CompanyS.found({"name": "Elena", "cls": "archer", "sex": "f", "gift": ""})
	for id in ["bertram", "anselm", "tomas"]:
		main.company.add_candidate(id)
	main.company.flags.merge({"stage": "act1", "queen": true}, true)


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
	await process_frame
	var o = get_first_node_in_group("settings")
	# --- the menu, in a battle ---
	_found()
	main._fight("forest_road", ["goblin", "goblin"], [], func(): pass)
	paused = false
	var b = main.screen
	ok(not o.light.visible, "in the middle nothing is laid over the picture")
	Engine.time_scale = 6.0
	while b.state != "menu":
		await process_frame
	await _key(KEY_ESCAPE)
	ok(o.is_open and paused, "Esc opens it")
	var stood := {}
	for i in 20:
		stood[o.pick] = true
		ok(o.ROWS[o.pick][1] != "head", "never on a heading")
		await _key(KEY_DOWN)
	ok(main._save_now(false) == "Not during a fight" and not o._can_save(), "half a fight is not saved")
	ok(stood.size() == o.ROWS.filter(func(r): return r[1] != "head").size(), "every row can be reached")
	for i in o.ROWS.size():
		if o.ROWS[i][1] == "list":
			o.pick = i
			for k in o.LISTS[o.ROWS[i][2]]:
				await _key(KEY_RIGHT)
			ok(Settings.value(o.ROWS[i][2]) == "Normal", "once around the list")
		elif o.ROWS[i][1] == "level":
			o.pick = i
			for k in 12:
				await _key(KEY_LEFT)
			ok(Settings.value("brightness") == 1 and o.light.visible, "as dark as it goes")
			for k in 12:
				await _key(KEY_RIGHT)
			ok(Settings.value("brightness") == 9, "as light as it goes")
			for k in 4:
				await _key(KEY_LEFT)
			ok(not o.light.visible, "and back to the middle")
		elif o.ROWS[i][1] == "page":
			o.pick = i
			await _key(KEY_ENTER)
			ok(o.page == o.ROWS[i][2], "page " + o.ROWS[i][2])
			await _key(KEY_ESCAPE)
			ok(o.page == "" and o.is_open, "and back")
	Engine.time_scale = 1.0
	Settings.put("battle", "Fast")
	Settings.pace()
	ok(Engine.time_scale == 1.5, "battles are faster")
	var c := ConfigFile.new()
	ok(c.load(Settings.FILE) == OK and c.get_value("game", "battle") == "Fast", "the setting is kept")
	await _key(KEY_ESCAPE)
	ok(not o.is_open and not paused, "closed, and it goes on")
	await _tap(b.needs.cog().get_center() + b.needs.global_position)
	ok(o.is_open, "the cog opens it too")
	await _tap(Vector2(4, 200))
	ok(not o.is_open, "a tap beside it closes it")
	# --- saving by hand ---
	main._streets(5, 1, 240.0)
	await process_frame
	await process_frame
	if main.screen.talk.talking:
		ok(main._save_now(true) == "Finish talking first", "not in the middle of a talk")
		main.screen.talk.close(-1)
	main.screen.leaving = false
	main.company.gold = 777
	await _key(KEY_O)
	o.pick = o.ROWS.map(func(r): return r[1]).find("save")
	await _key(KEY_ENTER)
	ok(o._said == "Saved" and main.CompanyS.load_saved().gold == 777, "saved by hand: " + o._said)
	await _key(KEY_O)
	# --- the Abyss: back to the last safe room ---
	main._descend()
	await process_frame
	await process_frame
	ok(Engine.time_scale == 1.0, "outside of battles the usual pace")
	Settings.put("battle", "Normal")
	var L = main.Laby
	var run: Dictionary = L.run(main.company)
	var rooms: Array = L.FOES.keys().filter(func(k): return L.storey(k) == L.storey(L.START))
	main._below(rooms[0], -1)
	await process_frame
	ok(int(run.safe[0]) == L.START, "the stair was safe")
	main._below(rooms[1], -1)                  # from one room of monsters into another
	await process_frame
	ok(int(run.safe[0]) == L.START, "a room with monsters is not remembered")
	run.bag = 30
	main._run_from(true, Callable())
	await process_frame
	ok(int(run.cell) == L.START and L.waiting(main.company, run.cell).is_empty() and int(run.bag) == 19, "back in the safe room, with most of the gold: %s" % [run])
	run.safe = [rooms[0], 1, -1.0]
	run.cell = rooms[1]
	main._run_from(true, Callable())
	await process_frame
	ok(int(run.cell) == L.START, "never into a room with monsters")
	main.company.flags["lab"] = {"on": false}
	# --- losing costs more than running ---
	var left := []
	for lost in [false, true]:
		_found()
		var co = main.company
		co.gold = 100
		co.flags.merge({"on_map": true, "map_won": ["meadow"], "map_at": "bridge", "map_from": "meadow"}, true)
		if lost:
			main._fall_back()
		else:
			for m in co.party.living():
				m.hp = int(m.hp * 0.85)
			main._run_from(false, Callable())
		await process_frame
		left.append([co.party.living().reduce(func(s, m): return s + m.hp, 0), co.party.living().reduce(func(s, m): return s + m.mind, 0), int(co.party.supplies.rations), co.gold])
		ok(co.flags.map_at == "meadow" and co.flags.alert == 1, "back where we came from, and they are warned")
	for i in 4:
		ok(left[1][i] < left[0][i], "losing costs more than running: %s" % [left])
	print("ALL PASSED (%d checks)" % n if bad == 0 else "%d of %d FAILED" % [bad, n])
	quit(1 if bad > 0 else 0)
