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
	_no_keys()
	await _first_lesson(o)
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
			var before = Settings.value(o.ROWS[i][2])
			for k in o.LISTS[o.ROWS[i][2]]:
				await _key(KEY_RIGHT)
			ok(Settings.value(o.ROWS[i][2]) == before, "once around the list")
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
	await _tap(o._corner() + o.BACK.get_center())
	ok(not o.is_open, "Back closes it")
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
	main.run_talk = 0.0                        # (the talks after a retreat: test_stress.gd)
	run.bag = 30
	main._run_from(true, Callable(), "")
	await process_frame
	ok(int(run.cell) == L.START and L.waiting(main.company, run.cell).is_empty() and int(run.bag) == 19, "back in the safe room, with most of the gold: %s" % [run])
	run.safe = [rooms[0], 1, -1.0]
	run.cell = rooms[1]
	main._run_from(true, Callable(), "")
	await process_frame
	ok(int(run.cell) == L.START, "never into a room with monsters")
	main.company.flags["lab"] = {"on": false}
	# --- running costs calm and rations, and they are warned ---
	_found()
	var co = main.company
	co.flags.merge({"on_map": true, "map_won": ["meadow"], "map_at": "bridge", "map_from": "meadow"}, true)
	var had := int(co.party.supplies.rations)
	main._run_from(false, Callable(), "")
	await process_frame
	ok(int(co.party.supplies.rations) < had, "running costs rations")
	ok(co.flags.map_at == "meadow" and co.flags.alert == 1, "back where we came from, and they are warned")
	print("ALL PASSED (%d checks)" % n if bad == 0 else "%d of %d FAILED" % [bad, n])
	quit(1 if bad > 0 else 0)


# The names of the keys stand in the settings, and nowhere else.
func _no_keys() -> void:
	var name := RegEx.create_from_string("\"[^\"]*(\\b(Enter|Esc|Arrows)  |[Pp]ress [A-Z]|\\b[A-Z]  [a-z]|   E\\b)[^\"]*\"")
	var found := []
	for dir in ["battle", "core", "data", "ui", "world"]:
		for f in DirAccess.get_files_at("res://scripts/" + dir):
			if not f.ends_with(".gd") or f in ["options.gd", "battle_scene.gd"]:      # (the second is only the art test)
				continue
			for l in FileAccess.get_file_as_string("res://scripts/%s/%s" % [dir, f]).split("\n"):
				if not l.strip_edges().begins_with("#") and name.search(l) != null and not l.strip_edges().begins_with("\"talk\": [\"Talking") and not l.strip_edges().begins_with("\"company\": [\"Your company"):      # (the lessons that ask for a key may)
					found.append("%s: %s" % [f, l.strip_edges()])
	ok(found.is_empty(), "no key is named on a screen: %s" % [found])


# The very first lesson leads to them, and then comes the way.
func _first_lesson(o) -> void:
	main.company = main.CompanyS.found({"name": "Edda", "cls": "oathsworn", "sex": "f"})
	main.company.flags["stage"] = "village"
	main._village(0, 1)
	paused = false
	ok(await _guide() == "walk" and not paused, "first: walking, by doing it")
	for i in 3:
		await process_frame
	main.screen.leader.position.x += 80.0
	for id in ["needs", "supplies", "book"]:
		var is_: String = await _next_guide()
		ok(is_ == id and paused, "the strip at the top: %s (%s)" % [id, is_])
		await _key(KEY_ENTER)
	ok(await _next_guide() == "keys", "then the settings and the keys")
	await _key(KEY_ESCAPE)
	ok(o.is_open and o.page == "keys" and paused, "Esc leads straight to them")
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	ok(not o.is_open and (not paused or get_first_node_in_group("guide") != null), "closed, and the game waits only for the next lesson")
	ok(await _next_guide() == "village", "then the way")
	await _key(KEY_ENTER)
	ok(await _next_guide() == "talk" and not paused, "last: talking")
	main.screen.speak(main.screen.people.keys()[0])
	for i in 5:
		await process_frame
	ok(get_first_node_in_group("guide") == null and main.company.flags.lessons == ["walk", "needs", "supplies", "book", "keys", "village", "talk"], "all learned: %s" % [main.company.flags.lessons])
	main.screen.talk.close(-1)


# The one after this one.
func _next_guide() -> String:
	await process_frame
	await create_timer(0.3).timeout
	var id: String = await _guide()
	if OS.has_environment("DW_SHOT") and DisplayServer.get_name() != "headless":
		for i in 4:
			await process_frame
		root.get_texture().get_image().save_png("%s/v_%s.png" % [OS.get_environment("DW_SHOT"), id])
	return id


func _guide() -> String:
	for i in 300:
		await process_frame
		var g = get_first_node_in_group("guide")
		if g != null:
			g._t = 1.0                      # nobody presses a key in the first moment (guide.gd)
			return g.id
	return ""
