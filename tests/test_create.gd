extends SceneTree
# Creating a character: every race and class, all three pages, the points, and what the hero really starts with.
#   godot --headless --path . --script tests/test_create.gd
const CreateS = preload("res://scripts/ui/create.gd")
const Cfg = preload("res://scripts/core/cfg.gd")
const CompanyS = preload("res://scripts/data/company.gd")
var bad := 0
var n := 0
var made := {}


func ok(good: bool, what: String) -> void:
	n += 1
	if not good:
		bad += 1
		print("FAIL ", what)


func _init() -> void:
	_go.call_deferred()


func key(k: int) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k as Key
	e.pressed = true
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _go() -> void:
	await process_frame
	for r in Cfg.RACE_ORDER.size():
		for i in Cfg.RACES[Cfg.RACE_ORDER[r]].classes.size():
			var c = CreateS.new()
			root.add_child(c)
			c.done.connect(func(h): made = h)
			ok(c.page == "race" and c.hits.size() == Cfg.RACE_ORDER.size() + 1, "first the races")
			for k in r:
				key(KEY_RIGHT)
			ok(c.race_i == r, "one race to the right")
			for l in c.card.get_children():
				if l is Label:
					ok(l.position.y + c._height(l) < (280.0 if l.position.y < 240.0 else 302.0), "race: fits, %s" % l.text)
					ok(not Cfg.RACES[Cfg.RACE_ORDER[r]].classes.any(func(q): return Cfg.CLASSES[q].name in l.text), "no class is told yet")
			key(KEY_ENTER)
			ok(c.page == "class", "then its classes")
			key(KEY_ESCAPE)
			ok(c.page == "race" and c.race_i == r, "and back to the same race")
			key(KEY_ENTER)
			c.pick_class(i)
			var cls: String = c._cls()
			var free: int = CompanyS.start_points(cls)
			ok(free == (3 if Cfg.RACE_ORDER[r] == "lowlander" else 2), cls + ": points")
			key(KEY_ENTER)
			ok(c.page == "stats", "Enter turns the page")
			await process_frame
			for l in c.card.get_children():
				if l is Label:
					ok(l.position.y + c._height(l) < 304.0 and l.position.x + l.size.x < 632.0, "%s: fits, %s" % [cls, l.text])
			for k in 5:
				key(KEY_RIGHT)
			ok(c.put.str == free and c._made().points == 0, cls + ": no more than there are")
			key(KEY_LEFT)
			key(KEY_DOWN)
			key(KEY_RIGHT)
			ok(c.put.str == free - 1 and c.put.end == 1, "taken back, and put elsewhere")
			key(KEY_ESCAPE)
			ok(c.page == "class" and c.put.end == 1, "back, and nothing is lost")
			c.pick_class(i)
			ok(c.put.is_empty(), "another class starts again")
			key(KEY_ENTER)
			key(KEY_F)
			ok(c._made().points == free, "nothing is chosen for the player")
			key(KEY_LEFT)
			c.put = {"lck": 1}
			var plain = CompanyS.found({"name": "X", "cls": cls, "sex": "m"}).party.leader()
			key(KEY_ENTER)
			var hero = CompanyS.found(made).party.leader()
			ok(not paused and hero.attrs.lck == plain.attrs.lck + 1 and hero.points == free - 1 and hero.hp == hero.max_hp(), cls + ": begins with it, the rest is kept")
			await process_frame
	print("ALL PASSED (%d checks)" % n if bad == 0 else "%d of %d FAILED" % [bad, n])
	quit(1 if bad > 0 else 0)
