extends SceneTree
# The level-up screen: it opens for those who rose, points go in and come back, and nothing gets lost.
#   godot --headless --path . --script tests/test_level_up.gd
const Cfg = preload("res://scripts/core/cfg.gd")
const CompanyS = preload("res://scripts/data/company.gd")
const Growth = preload("res://scripts/data/growth.gd")
const Gear = preload("res://scripts/data/gear.gd")
const LevelS = preload("res://scripts/ui/level_up.gd")
var bad := 0
var n := 0


func ok(good: bool, what: String) -> void:
	n += 1
	if not good:
		bad += 1
		print("FAIL ", what)


func _init() -> void:
	_run.call_deferred()


func _key(p, k: int) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k as Key
	e.pressed = true
	p._input(e)


func _run() -> void:
	for cls in Cfg.CLASSES:
		var co = CompanyS.found({"name": "T", "cls": cls, "sex": "f", "gift": ""})
		co.add_candidate("bertram")
		co.add_candidate("anselm")
		co.party.members[2].hp = 0
		co.party.members[2].state = "dead"
		ok(co.risen.is_empty() and LevelS.waiting(co).is_empty(), "nobody rose yet")
		Growth.reward(co, 90)
		ok(co.risen.size() == 2 and co.risen.values() == [1, 1], cls + ": who rose, and from where: %s" % [co.risen])
		var me = co.party.members[0]
		me.hp -= 5
		var before := [me.attrs.duplicate(), me.points, me.hp, me.max_hp(), me.stamina, me.magic, me.mind]
		var p = LevelS.new()
		root.add_child(p)
		p.open(co)
		ok(paused and p.people.size() == 2, "the living, and the game waits")
		await process_frame
		p._t = 1.0
		_key(p, KEY_RIGHT)
		_key(p, KEY_DOWN)
		_key(p, KEY_RIGHT)
		ok(me.points == before[1] - 2, "two points are in")
		for k in Cfg.ATTRS:
			p.add(k)
		ok(me.points == 0, "no more than there are")
		for k in Cfg.ATTRS:
			p.take(k)
			p.take(k)
			p.take(k)
			p.take(k)
		ok([me.attrs, me.points, me.hp, me.max_hp(), me.stamina, me.magic, me.mind] == before, cls + ": taken back, everything is as it was")
		_key(p, KEY_F)
		ok(me.points == before[1] and not p.has_method("for_me"), "nothing is chosen for the player")
		for k in Cfg.ATTRS:                 # what the page promises is what one more point then does
			var says: Array = Growth.brings(me, k)
			ok(me.attrs == before[0] and (not says.is_empty() or k in ["str", "int"]), cls + ": " + k + " says something, and changes nothing")
			var was: Dictionary = Gear.sheet(me)
			p.add(k)
			var now: Dictionary = Gear.sheet(me)
			for q in now:
				ok(says.any(func(w): return w.begins_with(q + " +")) == (snappedf(now[q] - was[q], 0.01) != 0.0), "%s: %s and %s %s" % [cls, k, q, says])
			p.take(k)
		while me.points > 0:
			p.add("lck")
		_key(p, KEY_ENTER)
		ok(p.who == 1, "on to the next one")
		p.add("end")
		p.set_who(0)
		p.take("lck")
		ok(me.points == 1, "still possible for the first")
		_key(p, KEY_ESCAPE)
		ok(not paused and co.risen.is_empty() and me.points == 1 and co.party.members[1].points == before[1] - 1, "later: the points stay")
		await process_frame
	var fair := true                        # what the battle shows is what the lesson then brings
	for xp in 30:
		for foes in [["goblin"], ["orc", "imp"], ["captain"], ["ogre", "hound", "hound"]]:
			var co = CompanyS.found({"name": "T", "cls": "archer", "sex": "m", "gift": ""})
			co.add_candidate("bertram")
			co.party.members[0].xp = xp
			var told: Array = Growth.rising(co, foes, 1).keys().map(func(c): return c.id)
			var levels: Array = Growth.rising(co, foes, 1).values()
			Growth.learn(co, foes, 1)
			fair = fair and levels == co.party.members.filter(func(c): return c.id in told).map(func(c): return c.level)
			fair = fair and told == co.risen.keys()
	ok(fair, "the battle shows the right people")
	print("ALL PASSED (%d checks)" % n if bad == 0 else "%d of %d FAILED" % [bad, n])
	quit(1 if bad > 0 else 0)
