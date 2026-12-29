extends SceneTree
# The Black Knight at the end of the prologue: beat him and his Aura breaks out; lose, and the two in the dark come at once.
# With his Aura he goes for whoever stands in his way, and not only for the leader.
#   godot --headless --path . --script tests/test_knight.gd

const MainS = preload("res://scripts/core/main.gd")
const Prologue = preload("res://scripts/data/prologue.gd")
const Rules = preload("res://scripts/battle/rules.gd")

var fails := 0
var checks := 0


func _init() -> void:
	_go.call_deferred()


func ok(good: bool, what: String) -> void:
	checks += 1
	if not good:
		fails += 1
		print("FAIL ", what)


func _go() -> void:
	await process_frame
	var main = MainS.new()
	root.add_child(main)
	await process_frame
	main.menu.hide()
	main.menu.is_open = false
	for c in main.get_children():
		if c.get_script() == main.CreateS:
			c.queue_free()
	paused = false
	for way in ["lost", "won"]:
		main.company = main.CompanyS.found({"name": "Edda", "cls": "oathsworn", "sex": "f"})
		main.company.add_candidate("bertram")
		main.company.flags.merge({"stage": "stand", "lessons": ["skip"]}, true)
		main._last_stand()
		var b = await _until(main, "knight")
		ok(b != null, "he comes")
		if b == null:
			continue
		for u in b.rules.units:
			if u.foe == (way == "won") or b.rules._leads(u):
				u.hp = 0 if u.foe == (way == "won") else u.hp
		b.ended.emit(way)
		for i in 5:
			await process_frame
		var s = main.screen
		ok(s.get("script_id") == ("black" if way == "lost" else "knight_rises"), "%s: then %s" % [way, s.get("script_id")])
		ok(main.company.flags.stage == ("black" if way == "lost" else "stand"), "%s: the night %s" % [way, main.company.flags.stage])
		if way == "lost":
			ok(main.company.party.living().size() == main.company.party.members.size(), "everybody is whole again for the new morning")
	_targets(main)
	print("ALL PASSED (%d checks)" % checks if fails == 0 else "FAILED: %d" % fails)
	quit(0 if fails == 0 else 1)


# Plays scenes and wins fights until this demon stands there.
func _until(main, foe: String):
	Engine.time_scale = 20.0
	for i in 20000:
		var s = main.screen
		if is_instance_valid(s):
			if s.get("rules") != null and s.rules.units.size() > 0:
				if s.rules.units.any(func(u): return u.id == foe):
					Engine.time_scale = 1.0
					return s
				s.ended.emit("won")
			elif s.get("talk") != null and s.talk.talking:
				s.talk.close(0)
		await process_frame
	return null


func _targets(main) -> void:
	var r = Rules.new()
	r.begin(main.company.party, Prologue.FIGHTS.knight_aura.foes, Prologue.FIGHTS.knight_aura.guests)
	r.round_no = 1
	var he: Dictionary = r.living(true)[0]
	var n := {}
	for i in 400:
		var x: Dictionary = r.choose_foe(he)
		n[x.name] = int(n.get(x.name, 0)) + 1
	ok(n.size() == r.living(false).size(), "he strikes at everybody: %s" % [n])
	ok(int(n.get("Edda", 0)) > 400 / r.living(false).size(), "but at the leader most of all")
	var other: Dictionary = r.living(false).filter(func(u): return not r._leads(u))[0]
	other.guard = true
	ok(range(60).all(func(_i): return is_same(r.choose_foe(he), other)), "whoever guards the others is his only target")
