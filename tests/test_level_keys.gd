extends SceneTree
# Every key and the mouse on the level up page, with real key events.
#   godot --headless --path . --script tests/test_level_keys.gd
const Cfg = preload("res://scripts/core/cfg.gd")
const CompanyS = preload("res://scripts/data/company.gd")
const Growth = preload("res://scripts/data/growth.gd")
const LevelS = preload("res://scripts/ui/level_up.gd")
var bad := 0
var n := 0
var co
var p


func ok(good: bool, what: String) -> void:
	n += 1
	if not good:
		bad += 1
		print("FAIL ", what)


func _init() -> void:
	_run.call_deferred()


func _key(k: int, echo := false) -> void:
	for down in ([true] if echo else [true, false]):
		var e := InputEventKey.new()
		e.physical_keycode = k as Key
		e.keycode = k as Key
		e.pressed = down
		e.echo = echo
		Input.parse_input_event(e)
	Input.flush_buffered_events()
	await process_frame


func _click(at: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = p.sheet.position + at
	root.push_input(e, true)
	await process_frame
	await process_frame


func _page(wait := true) -> void:
	co = CompanyS.found({"name": "T", "cls": "archer", "sex": "f", "gift": ""})
	co.add_candidate("bertram")
	co.add_candidate("anselm")
	for c in co.party.members:
		c.points = 3
	p = LevelS.new()
	root.add_child(p)
	p.open(co)
	for c in p.get_children():
		if c.get_script() != null and c.get_script().resource_path.ends_with("guide.gd"):
			c.free()
	await process_frame
	if wait:
		await create_timer(0.6).timeout


func _gone() -> bool:
	return not is_instance_valid(p) or p.is_queued_for_deletion()


func _off() -> void:
	if not _gone():
		p.close()
	await process_frame
	await process_frame


func _run() -> void:
	var last: int = Cfg.ATTRS.size() - 1
	await _page()
	# up and down, round the ends, also held
	for t in [[KEY_S, KEY_W, "W S"], [KEY_DOWN, KEY_UP, "arrows"]]:
		p.pick = 0
		await _key(t[0])
		ok(p.pick == 1, t[2] + ": down")
		await _key(t[1])
		ok(p.pick == 0, t[2] + ": up")
		await _key(t[1])
		ok(p.pick == last, t[2] + ": up from the first is the last")
		await _key(t[0])
		ok(p.pick == 0, t[2] + ": down from the last is the first")
		await _key(t[0], true)
		ok(p.pick == 1, t[2] + ": held, it goes on")
	# spend and take back, on every attribute
	for t in [[KEY_D, KEY_A, "A D"], [KEY_RIGHT, KEY_LEFT, "arrows"], [KEY_EQUAL, KEY_MINUS, "= -"], [KEY_KP_ADD, KEY_KP_SUBTRACT, "number pad"]]:
		for i in Cfg.ATTRS.size():
			var k: String = Cfg.ATTRS[i]
			p.pick = i
			var was: int = p.hero().attrs[k]
			await _key(t[1])
			ok(p.hero().attrs[k] == was and p.hero().points == 3, "%s %s: nothing to take back" % [t[2], k])
			await _key(t[0])
			ok(p.hero().attrs[k] == was + 1 and p.hero().points == 2, "%s %s: one point in" % [t[2], k])
			await _key(t[0], true)
			ok(p.hero().points == 2, "%s %s: holding the key spends no more" % [t[2], k])
			await _key(t[1])
			ok(p.hero().attrs[k] == was and p.hero().points == 3, "%s %s: and back out" % [t[2], k])
	p.pick = 0
	for i in 5:
		await _key(KEY_D)
	ok(p.hero().points == 0, "never more than there are")
	# from one person to another
	await _key(KEY_TAB)
	ok(p.who == 1 and p.pick == 0, "Tab: the next one")
	for i in 3:
		await _key(KEY_1 + i)
		ok(p.who == i, "%d: that one" % (i + 1))
	await _off()
	# done: on to the next with points, then it closes; and the keys that close at once
	for k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E]:
		await _page()
		for who in 3:
			ok(not _gone() and p.who == who, "%s: person %d" % [OS.get_keycode_string(k), who + 1])
			for i in 3:
				p.pick = i
				await _key(KEY_D)
			await _key(k)
		ok(_gone() and not paused, "%s: closed after the last, and the game goes on" % OS.get_keycode_string(k))
		await _off()
	for k in [KEY_ESCAPE, KEY_BACKSPACE, KEY_L]:
		await _page()
		await _key(k)
		ok(_gone() and not paused, "%s closes it" % OS.get_keycode_string(k))
		await _off()
	# right after it opens nothing is spent or closed by accident
	await _page(false)
	for k in [KEY_D, KEY_ENTER, KEY_SPACE]:
		await _key(k)
	ok(not _gone() and p.hero().points == 3, "the first half second takes no key but up and down")
	await create_timer(0.6).timeout
	# the mouse: plus, minus, a line
	for i in Cfg.ATTRS.size():
		var r := Rect2(LevelS.LIST.position + Vector2(0, i * LevelS.ROW), LevelS.LIST.size)
		await _click(r.position + Vector2(276, 10))
		ok(p.pick == i and p.hero().points == 2, "mouse: + on " + Cfg.ATTRS[i])
		await _click(r.position + Vector2(216, 10))
		ok(p.hero().points == 3, "mouse: - on " + Cfg.ATTRS[i])
		p.pick = (i + 1) % 3
		await _click(r.position + Vector2(60, 10))
		ok(p.pick == i, "mouse: the line " + Cfg.ATTRS[i])
	await _off()
	print("LEVEL KEYS %d checks, %s" % [n, "ALL PASSED" if bad == 0 else "%d FAILED" % bad])
	quit(1 if bad else 0)
