extends SceneTree
# The lessons of the first fights: one new thing a turn, what was not explained yet is closed, and T skips them.
#   godot --headless --path . --script tests/test_lessons.gd          (DW_SHOT = a folder for pictures, with a window)

const MainS = preload("res://scripts/core/main.gd")
const Lessons = preload("res://scripts/battle/lessons.gd")
const Ailments = preload("res://scripts/battle/ailments.gd")
const Skills = preload("res://scripts/data/skills.gd")

var fails := 0
var checks := 0
var main
var won := false
var well := true


func _init() -> void:
	_go()


func ok(good: bool, what: String) -> void:
	checks += 1
	if not good:
		fails += 1
		print("FAIL ", what)


func _go() -> void:
	await process_frame
	main = MainS.new()
	root.add_child(main)
	await process_frame
	main.menu.hide()
	for c in main.get_children():
		if c.get_script() == main.CreateS:
			c.queue_free()
	paused = false
	await process_frame
	_words()
	await _first()
	await _second()
	await _third()
	await _skip()
	_back()
	_pools()
	_later()
	print("ALL PASSED (%d checks)" % checks if fails == 0 else "FAILED: %d" % fails)
	quit(0 if fails == 0 else 1)


func _found(stage: String) -> void:
	main.company = main.CompanyS.found({"name": "Edda", "cls": "oathsworn", "sex": "f"})
	main.company.flags["stage"] = stage


# Short, and in the order they come.
func _words() -> void:
	for l in Lessons.LIST:
		for s in l.say:
			ok(l.say[s].length() <= 70, "%s is short (%d)" % [l.id, l.say[s].length()])
	ok(Lessons.LIST.map(func(l): return l.id) == ["welcome", "attack", "health", "hit", "skills", "defend", "pack", "hero", "ailments", "stress", "needs", "suits"], "the order")
	var names := []
	for cls in Skills.SKILLS:
		for s in Skills.SKILLS[cls]:
			names.append(s.name)
			ok(Lessons.TIPS.get(s.name, "").length() in range(5, 80), "%s: %s has a tip, and it is short" % [cls, s.name])
	ok(Lessons.TIPS.keys().all(func(n): return n in names), "nothing is explained that does not exist")
	ok(names.all(func(n): return names.count(n) == 1), "every skill has its own name")


func _start(place: String, foes: Array):
	won = false
	main._fight(place, foes, [], func(): won = true)
	paused = false
	Engine.time_scale = 8.0
	return main.screen


func _key(k: int) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = true
	Input.parse_input_event(e)
	await process_frame
	await process_frame


# Until somebody of ours is asked, or it is over.
func _asked(b) -> bool:
	var n := 0
	while n < 6000 and not won and (not is_instance_valid(b) or not b.state in ["menu", "read"]):
		n += 1
		if well and is_instance_valid(b):   # nobody bleeds by chance while the order of the lessons is tested
			_cure(b)
		await process_frame
	return not won and is_instance_valid(b)


func _shot(n: String) -> void:
	if OS.has_environment("DW_SHOT"):
		for i in 4:
			await process_frame
		root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("DW_SHOT"), n])


func _open(b) -> Array:                 # which cards can be chosen
	return b.cards.list.map(func(c): return c.get("ok", true))


# The whole party is strong and the demons are tough, so that nobody falls while we learn.
func _tough(b) -> void:
	for u in b.rules.units:
		u.max_hp = 900
		u.hp = 900


func _first() -> void:
	_found("forest")
	var b = _start("forest_deep", ["hound", "imp"])
	_tough(b)
	await _asked(b)
	ok(b.state == "read" and b.teach.now.id == "welcome" and not true in _open(b), "first only words")
	ok(b._shown("welcome") and not b._shown("health"), "the order of turns stands in the gold frame")
	await _shot("1_welcome")
	await _key(KEY_1)
	ok(b.state == "read", "a number does nothing yet")
	await _key(KEY_ENTER)
	ok(b.state == "menu" and b.teach.now.id == "attack" and _open(b) == [true, false, false, false], "only attack is open")
	ok(b.cards.list[2].sub == "later" and b.cards.list[2].veil, "the pack is dark")
	await _shot("2_attack")
	await _key(KEY_2)
	await _key(KEY_RIGHT)
	ok(b.state == "menu" and b.cards.pick == 0, "a dark card does not open, nor take the light")
	await _key(KEY_ENTER)
	ok(b.state == "target" and b.cards.list.all(func(c): return not c.has("mark")), "whom to hit, without strong or weak")
	await _shot("3_target")
	await _key(KEY_ENTER)
	ok("attack" in main.company.flags.lessons, "learned: attack")
	await _asked(b)
	ok(b.state == "read" and b.teach.now.id == "health", "then health")
	await _shot("3a_health")
	await _key(KEY_ENTER)
	ok(b.state == "menu" and _open(b) == [true, false, false, false], "skills are still dark")
	await _key(KEY_ENTER)
	ok(b.state == "target" and b.teach.now.id == "hit" and b._note()[1].size() <= 2, "the second time, the chance to hit is explained")
	ok(b.cards.list.all(func(c): return c.gold and c.text.begins_with("Hit ")), "and it stands in gold on the cards")
	await _shot("3c_hit")
	await _key(KEY_ESCAPE)
	ok(b.state == "menu" and _open(b) == [true, false, false, false], "going back closes nothing")
	await _key(KEY_ENTER)
	await _key(KEY_ENTER)
	await _asked(b)
	ok(b.state == "read" and b.teach.now.id == "pool_Stamina", "then Stamina")
	await _shot("3b_stamina")
	ok(b._shown("pool_Stamina") and not b._shown("health"), "its bar stands in the gold frame")
	await _key(KEY_ENTER)
	ok(b.teach.now.id == "skills" and _open(b) == [false, true, false, false] and b.cards.pick == 1, "only skills are open")
	await _shot("4_skills")
	await _key(KEY_ENTER)
	ok(b.state == "skills", "the skills")
	ok(b._note()[0] == "Sworn Shield", "the first skill is explained")
	await _shot("5_skill_1")
	for i in 2:
		await _key(KEY_RIGHT)
		ok(b._note()[0] == Skills.SKILLS.oathsworn[i + 1].name, "and each of the others")
		await _shot("5_skill_%d" % (i + 2))
	await _key(KEY_1)
	ok(b.state == "skills" and b.cards.pick == 0, "a number or a tap only shows a new skill")
	await _key(KEY_LEFT)
	ok(b._note().is_empty(), "nothing to say about going back")
	await _key(KEY_ESCAPE)
	ok(b.state == "menu" and _open(b) == [false, true, false, false], "back, and still the same lesson")
	await _key(KEY_ENTER)
	for i in b.cards.list.size():
		if b.state == "skills" and b.cards.list[i].get("ok", true):
			b._choose(i)
			break
	if b.state == "target":
		await _key(KEY_ENTER)
	await _asked(b)
	ok(b.teach.now.id == "defend" and _open(b) == [false, false, false, true], "only defending is open")
	await _shot("6_defend")
	await _key(KEY_ENTER)
	await _asked(b)
	ok(b.teach.now.is_empty() and _open(b) == [true, true, false, true] and b._note().is_empty(), "then they are free, but the pack stays dark")
	await _shot("7_free")
	b._skills(0)
	await process_frame
	ok(not b._note().is_empty() and not b._teaching(), "of a skill that was used only the facts are told")
	await _key(KEY_RIGHT)
	ok(b._note()[0] == "Shield bash" and b._teaching(), "the others are still explained")
	ok(b._shown("pool_Stamina") and b._gain("pool") == -float(b.rules.cost(b.actor, Skills.SKILLS.oathsworn[1])), "the bar shows what it costs")
	await _key(KEY_ESCAPE)
	ok(main.company.flags.lessons == ["welcome", "attack", "health", "hit", "pool_Stamina", "skills", "Sworn Shield", "defend"], "all this is learned in the first fight")


func _second() -> void:
	var b = _start("forest_dead", ["goblin", "hound", "thrall"])
	_tough(b)
	await _asked(b)
	ok(b.teach.now.id == "pack" and _open(b) == [false, false, true, false], "only the pack is open")
	await _shot("8_pack")
	await _key(KEY_ENTER)
	ok(b.state == "items" and not b._note().is_empty(), "what is in it")
	await _shot("9_inside")
	await _key(KEY_ESCAPE)
	ok(b.state == "menu" and not false in _open(b), "after a look everything is open")
	await _key(KEY_4)
	for id in ["hero", "ailments", "stress"]:
		await _asked(b)
		ok(b.state == "read" and b.teach.now.id == id, "to read: " + id)
		await _shot("a_" + id)
		await _key(KEY_ENTER)
		ok(b.state == "menu" and not false in _open(b), "then they choose freely")
		await _key(KEY_4)
	await _asked(b)
	ok(b.state == "menu" and b._note().is_empty(), "nothing more in the forest")
	await _ailing(b)


func _cure(b) -> void:
	for x in b.rules.units:
		for a in Ailments.LIST:
			x[Ailments.LIST[a].key] = false if a == "stun" else 0


# Everything that can happen to somebody is explained the first time, one thing a turn.
func _ailing(b) -> void:
	well = false
	var ours: Dictionary = b.rules.living(false)[0]
	var foe: Dictionary = b.rules.living(true)[0]
	for id in ["poison", "burn", "cut", "weak", "mute", "dream", "ward", "edge", "bare"]:
		await _key(KEY_ESCAPE if b.state != "menu" else KEY_4)
		var u: Dictionary = foe if id in ["bare", "weak"] else ours
		_cure(b)
		u[Ailments.LIST[id].key] = 3
		if id in ["poison", "cut", "burn", "bare", "ward"]:
			u[{"bare": "bare", "ward": "ward"}.get(id, id)] = 4
		await _asked(b)
		if b.state == "read":
			ok(b.teach.now.id.begins_with("ail_") and b._note()[1].size() <= 3, "explained: " + b.teach.now.id)
			await _shot("c_" + b.teach.now.id)
			await _key(KEY_ENTER)
			ok(b.state == "menu", "then they go on")
			await _shot("d_" + id)
	ok(main.company.flags.lessons.filter(func(l): return l.begins_with("ail_")).size() >= 7, "most ailments were met: %s" % [main.company.flags.lessons])
	well = true


func _third() -> void:
	main.company.flags["stage"] = "raid"
	var b = _start("village_left_burning", ["orc", "ironclad", "hound"])
	_tough(b)
	await _asked(b)
	ok(b.state == "read" and b.teach.now.id == "needs", "first the bars of the whole party")
	await _shot("b_needs")
	await _key(KEY_ENTER)
	ok(b.state == "menu", "and then the turn")
	var seen := false
	for i in 8:
		if not await _asked(b) or seen:
			break
		await _key(KEY_1)
		if b.cards.list.any(func(c): return c.has("mark")):
			ok(b.teach.now.get("id", "") == "suits" and not b._note().is_empty(), "strong and weak are explained")
			await _shot("b_suits")
			seen = true
		await _key(KEY_ENTER)
	ok(seen and Lessons.LIST.all(func(l): return l.id in main.company.flags.lessons), "everything is learned")
	main.company.flags["stage"] = "act1"
	var later = Lessons.due(main.company, "forest_road")
	later.next([])
	ok(later.now.is_empty() and later.open("pack") and later.tip("Hook") != "", "later only new skills are explained")


func _skip() -> void:
	_found("forest")
	var b = _start("forest_deep", ["hound", "imp"])
	_tough(b)
	await _asked(b)
	await _key(KEY_T)
	ok(b.state == "menu" and not false in _open(b) and b._note().is_empty(), "T skips everything")
	ok(Lessons.due(main.company, "forest_dead") == null, "for good")
	_found("forest")
	b = _start("forest_deep", ["hound", "imp"])
	_tough(b)
	await _asked(b)
	b._tap(Vector2(320, 100))
	await process_frame
	ok(b.state == "menu" and b.teach.now.id == "attack", "a tap reads on")
	b._tap(b._skip_rect(b._note()[1].size()).get_center() + b.hud.position)
	await process_frame
	ok(b.state == "menu" and not false in _open(b), "a tap on the words skips, in the menu too")


# Mana, Faith and Qi: each is explained once, to the first one who has it.
func _pools() -> void:
	var l = Lessons.new()
	ok(not l.pool("Mana"), "not before health")
	l.known = ["welcome", "attack", "health"]
	for p in ["Stamina", "Mana", "Faith", "Qi"]:
		ok(l.pool(p) and l.words("read", "Edda", p)[1].contains(p), p + " is explained")
		l.done()
		ok(not l.pool(p), "once")


# Going back in time does not teach everything again.
func _back() -> void:
	_found("forest")
	main.company.keep("a test")
	main.company.flags["lessons"] = ["welcome", "attack"]
	ok(main.company.gone_back().flags.lessons == ["welcome", "attack"], "learned is learned")


# Nobody is taught after the prologue, or halfway through it from an old save.
func _later() -> void:
	for s in ["act1", "trek", "raid", "again", ""]:
		_found(s)
		ok(Lessons.due(main.company, "forest_road") == null, "no lessons: " + s)
