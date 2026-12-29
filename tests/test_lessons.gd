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
	main.menu.is_open = false
	for c in main.get_children():
		if c.get_script() == main.CreateS:
			c.queue_free()
	paused = false
	await process_frame
	_words()
	await _demon_first()
	await _first()
	await _skip()
	await _runs()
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
	ok(Lessons.LIST.map(func(l): return l.id) == ["welcome", "attack", "health", "hero", "hit", "kinds", "skills", "defend", "retreat", "stress", "suits", "look", "pack"], "the order")
	var names := []
	for cls in Skills.SKILLS:
		for s in Skills.SKILLS[cls]:
			names.append(s.name)
			ok(Lessons.TIPS.get(s.name, "").length() in range(5, 80), "%s: %s has a tip, and it is short" % [cls, s.name])
	ok(Lessons.TIPS.keys().all(func(n): return n in names), "nothing is explained that does not exist")
	ok(names.all(func(n): return names.count(n) == 1), "every skill has its own name")


func _start(place: String, foes: Array):
	won = false
	main._fight(place, foes, [], func(): won = true, 0.0, func(): pass)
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


# A demon is faster than all of us: the lesson about turns still comes before its blow.
func _demon_first() -> void:
	_found("forest")
	var b = _start("forest_deep", ["hound", "imp"])
	for u in b.rules.units:
		u.spd = 60 if u.foe else 1
	var had: Array = b.rules.living(false).map(func(u): return u.hp)
	while b.state != "read":
		await process_frame
	ok(b.actor.foe and b.teach.now.id == "welcome", "a demon goes first, and still the lesson comes before")
	ok(b._note()[1][0].contains("The horned hound goes first") or b._note()[1][-1].contains("goes first"), "it says who: %s" % [b._note()])
	ok(b.rules.living(false).map(func(u): return u.hp) == had, "nobody was hurt yet")
	await _key(KEY_ENTER)
	await _asked(b)
	ok(b.state == "read" and b.teach.now.id == "health" and not b.actor.foe, "then they act, and our first turn begins with health")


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
	await _asked(b)                         # (a demon may be faster)
	ok(b.state == "read" and b.teach.now.id == "health" and b.rules.round_no == 1, "round 1: first what health is")
	await _shot("3a_health")
	await _key(KEY_ENTER)
	ok(b.state == "read" and b.teach.now.id == "pool_Stamina", "then Stamina")
	await _shot("3b_stamina")
	ok(b._shown("pool_Stamina") and not b._shown("health"), "its bar stands in the gold frame")
	await _key(KEY_ENTER)
	ok(b.state == "read" and b.teach.now.id == "kinds" and b._note()[1].size() == 5, "then which kinds of skills there are: %s" % [b._note()])
	await _shot("3d_kinds")
	await _key(KEY_ENTER)
	ok(b.state == "menu" and b.teach.now.id == "buff" and _open(b) == [false, true, false, false, true] and b.cards.pick == 1, "the Oathsworn has buffs: right away only skills are open")
	ok(b.cards.list[2].sub == "later" and b.cards.list[2].veil, "the pack is dark")
	await _shot("4_buff")
	await _key(KEY_1)
	ok(b.state == "menu" and b.cards.pick == 1, "a dark card does not open")
	await _key(KEY_RIGHT)
	ok(b.state == "menu" and b.cards.pick == 4, "nor take the light: the next one is Retreat")
	await _key(KEY_LEFT)
	await _key(KEY_ENTER)
	ok(b.state == "skills" and _open(b) == [true, false, true, true], "and of those only the buffs: %s" % [_open(b)])
	ok(b._note()[0] == "Sworn Shield", "the first one is lit and explained")
	await _shot("5_buffs")
	await _key(KEY_ESCAPE)
	ok(b.state == "menu" and _open(b) == [false, true, false, false, true], "back, and still the same lesson")
	await _key(KEY_ENTER)
	ok(not b.cards.list[2].new and b.cards.list[1].shade, "the other buff is not dark, Shield bash is")
	b._choose(2)                             # Rally
	if b.state == "target":
		await _key(KEY_ENTER)
	await _asked(b)
	ok("buff" in b.teach.known and "skills" in b.teach.known, "learned: buffs, and skills with them")
	ok(b.state == "read" and b.teach.now.id == "hero", "whose health matters most")
	await _key(KEY_ENTER)
	for id in Lessons.GOOD:
		ok(b.state == "read" and b.teach.now.get("picture", "") == id and b._note()[1].size() == 1, "every buff is shown: " + id)
		await _shot("6_" + id)
		await _key(KEY_ENTER)
	ok(b.state == "menu" and b.teach.now.id == "attack" and _open(b) == [true, false, false, false, true], "then attack")
	await _shot("2_attack")
	await _key(KEY_1)
	ok(b.state == "target" and b.cards.list.all(func(c): return c.get("mark", "") == "strong" and c.mark_gold and not c.gold), "a sword on bare flesh: strong, on the cards from the first attack on")
	ok(b._note()[0] == "Strong and weak" and b._note()[1].size() <= 2, "and explained right there: %s" % [b._note()])
	await _shot("3_target")
	await _key(KEY_ENTER)
	ok("attack" in main.company.flags.lessons and "suits" in main.company.flags.lessons, "learned: attack, strong and weak")
	await _asked(b)
	ok(b.state == "menu" and b.teach.now.id == "defend" and _open(b) == [false, false, false, true, true] and b.cards.pick == 3, "only defending is open")
	await _shot("7_defend")
	await _key(KEY_1)
	ok(b.state == "menu", "but it has to be tried")
	await _key(KEY_4)
	for pair in [["retreat", "stress"], ["look"]]:
		await _asked(b)
		for id in pair:
			ok(b.state == "read" and b.teach.now.id == id, "to read: " + id)
			if id == "look":
				var d: Dictionary = b._to_look_at()
				ok(not d.is_empty() and d.foe, "it points at a demon, not at us")
				var row: Array = b._in_order()
				ok(row.filter(func(u): return is_same(u, d)).size() == 1, "and that demon stands in the turn order, once")
				var at: int = row.find_custom(func(u): return is_same(u, d))
				ok(is_same(b._foe_at(b._face_rect(at, row.size()).get_center() + b.hud.position), d), "where a click finds it, too")
				ok(b._foe_at(b._top(b.node_of(d)) + Vector2(0, 20) + b.stage.position) == d, "and a click there finds it")
			ok(id != "retreat" or b.cards.pick == 4, "the card it speaks of is lit")
			await _shot("a_" + id)
			await _key(KEY_ENTER)
		ok(b.state == "menu" and _open(b) == [true, true, false, true, true], "then they choose freely, but the pack waits for the first wound")
		if pair == ["look"]:
			await _key(KEY_1)
			ok(b.cards.list.any(func(c): return c.has("mark")), "strong or weak")
			ok(b.teach.now.id == "hit" and b._note()[1].size() <= 2 and b.cards.list.all(func(c): return c.gold and not c.mark_gold), "the second time, the chance to hit is explained")
			await _shot("a_marks")
			await _key(KEY_ESCAPE)
		await _key(KEY_4)
	for id in ["ward", "edge"]:             # a buff on everyone is told of everyone
		for u in b.rules.living(false):
			u[Ailments.LIST[id].key] = 2
			u.ward = 5
		var one: Dictionary = b.rules.living(false)[0]
		var many: bool = b.rules.living(false).size() > 1
		ok(b._all_have(one, id) == many and Ailments.tell(one, id, true, true).begins_with("Your whole party is"), "%s: the whole party" % id)
		one[Ailments.LIST[id].key] = 0
		ok(not b._all_have(b.rules.living(false)[-1], id), "%s: not everyone any more" % id)
		b.teach.known.append("cure")
		ok(not b.teach.ail(id, "x", "y"), "%s: not explained a second time" % id)
		b.teach.known.erase("cure")
		for u in b.rules.living(false):
			u[Ailments.LIST[id].key] = 0
	await _wound(b)
	ok(Lessons.LIST.all(func(l): return l.id in main.company.flags.lessons), "all of it in the first fight")
	await _early()
	await _flasks()
	main.company.flags["stage"] = "act1"
	ok(Lessons.due(main.company) == null, "after the village no fight teaches anything")


# In round 1 nothing is left behind; in round 2 a demon leaves one of us bleeding, whoever it is and whatever the dice say.
func _early() -> void:
	for foes in [["hound", "imp"], ["imp", "imp"]]:
		well = false
		_found("forest")
		main.company.add_candidate("bertram")
		var b = _start("forest_deep", foes)
		ok(main.company.party.supplies.bandages >= 1, "there is always a bandage for it")
		ok(b.may_ail and b.rules.mild == 2, "the first fight teaches the ailments")
		_tough(b)
		var hurt := 0
		while not (b.state == "read" and b.teach.touring) and b.rules.round_no < 5:
			await _asked(b)
			if b.rules.round_no < 2:
				hurt += b.rules.living(false).filter(func(u): return not Ailments.bad(u).is_empty()).size()
			if b.state == "read":
				if b.teach.touring:
					break
				await _key(KEY_ENTER)
			elif b.state == "menu":
				b.teach.now = {}
				b._answered.emit(["defend", null])
				await process_frame
		ok(hurt == 0, "%s: no ailment in round 1" % [foes])
		ok(b.teach.touring and b.rules.round_no in [2, 3], "%s: and a wound in round 2 (seen in %d)" % [foes, b.rules.round_no])
		well = true


# Whatever the alchemist throws in the first fight hits, and burns. Afterwards it is as it always was.
func _flasks() -> void:
	var r = load("res://scripts/battle/rules.gd").new()
	main.company = main.CompanyS.found({"name": "Edda", "cls": "alchemist", "sex": "f"})
	r.begin(main.company.party, ["hound", "imp"], [])
	var u: Dictionary = r.living(false)[0]
	ok(is_equal_approx(r.skills(u)[0].burn, 0.45) and not r.skills(u)[1].has("sure"), "as always")
	r.sure_flasks = true
	ok(r.skills(u)[0].burn == 1.0 and r.skills(u)[0].sure and r.skills(u)[1].sure and not r.skills(u)[2].has("sure"), "always, while we learn")
	ok(b_facts(u, r.skills(u)[0]).contains("100%"), "and the words say so")
	ok(is_equal_approx(Skills.SKILLS.alchemist[0].burn, 0.45), "the skill itself is not changed")
	_found("forest")


func b_facts(u: Dictionary, s: Dictionary) -> String:
	return load("res://scripts/battle/tells.gd").facts(u, s)


# A demon leaves one of us bleeding, every ailment is shown, and the wound has to be closed.
func _wound(b) -> void:
	main.company.party.supplies.bandages = 1
	well = false
	for turn in 30:
		await _asked(b)
		if b.state == "read":
			break
		await _key(KEY_4)
	ok(b.state == "read" and b.teach.touring and b.patient.cut_t > 0, "somebody bleeds")
	for i in Lessons.TOUR.size():
		ok(b.state == "read" and b.teach.now.picture == Lessons.TOUR.keys()[i] and b._note()[1].size() == 1, "shown: " + Lessons.TOUR.keys()[i])
		await _shot("c_%d_%s" % [i, b.teach.now.picture])
		await _key(KEY_ENTER)
	ok(Lessons.TOUR.keys().all(func(k): return not Ailments.LIST[k].get("good", false)) and Lessons.TOUR.size() == Ailments.LIST.values().filter(func(a): return not a.get("good", false)).size() - 1 and Lessons.TOUR.keys().all(func(k): return Ailments.LIST.has(k)), "every ailment there is (only a lamplighter lights somebody up, and his card says so)")
	ok(b.state == "menu" and b.teach.now.id == "cure" and _open(b) == [false, false, true, false, true], "now the pack, and nothing else")
	await _shot("d_cure_1")
	await _key(KEY_ENTER)
	ok(b.state == "items" and b._packed()[b.cards.pick] == "cures", "the cures are lit")
	await _shot("d_cure_2")
	await _key(KEY_ESCAPE)
	ok(b.state == "menu" and _open(b) == [false, false, true, false, true], "looking is not enough")
	await _key(KEY_ENTER)
	await _key(KEY_ENTER)
	ok(b.state == "items" and b.cures and b._packed()[b.cards.pick] == "bandages", "the bandage")
	await _shot("d_cure_3")
	await _key(KEY_ENTER)
	ok(b.state == "target" and b.choices.size() == 1 and b.choices[0].cut_t > 0, "for the one who bleeds")
	await _shot("d_cure_4")
	var who: Dictionary = b.patient
	await _key(KEY_ENTER)
	await process_frame
	for i in 200:
		if who.cut_t == 0:
			break
		await process_frame
	ok(who.cut_t == 0 and "cure" in main.company.flags.lessons, "the wound is closed, and the lesson learned")
	await _asked(b)
	ok(b.state == "menu" and not false in _open(b) and b._note().is_empty(), "nothing more to learn")
	well = true


func _cure(b) -> void:
	for x in b.rules.units:
		for a in Ailments.LIST:
			x[Ailments.LIST[a].key] = false if a == "stun" else 0


# Running: it is on the menu in every fight. Only after the first one somebody asks if we are all right.
func _runs() -> void:
	main.run_talk = 0.0             # the talks after a retreat have their own test
	for alone in [true, false]:
		for place in ["forest_deep", "forest_dead"]:
			_found("forest")
			main.company.flags["lessons"] = ["skip"]
			if not alone:
				main.company.add_candidate("bertram")
			var again := [0]
			main._fight(place, ["goblin"], [], func(): pass, 0.0, func(): again[0] += 1)
			paused = false
			var b = main.screen
			_tough(b)
			await _asked(b)
			ok(b.cards.list[4].get("ok", true) and b.cards.list[4].sub.ends_with("%"), "Retreat can be chosen")
			b.rules.tries = 99
			for i in 40:
				if main.screen != b or again[0] > 0:
					break
				await _key(KEY_5)
				await _key(KEY_ENTER)
				await create_timer(0.5).timeout
			var said := []
			for i in 2400:
				if again[0] > 0:
					break
				var s = main.screen
				if s != b and s.get("script_id") != null and s.talk.talking:
					if not s.talk.pages[0] in said:
						said.append(s.talk.pages[0])
						await _shot("e_ran_%s_%d" % ["alone" if alone else "two", said.size()])
					s.talk.close(0)
				await process_frame
			ok(said.size() == ((1 if alone else 4) if place == "forest_deep" else 0), "%s: %s" % [place, said])
			ok(again[0] == 1, "and we set out again")


func _skip() -> void:
	_found("forest")
	var b = _start("forest_deep", ["hound", "imp"])
	_tough(b)
	await _asked(b)
	await _key(KEY_T)
	await _asked(b)
	ok(b.state == "menu" and not false in _open(b) and b._note().is_empty(), "T skips everything")
	ok(Lessons.due(main.company) == null, "for good")
	_found("forest")
	b = _start("forest_deep", ["hound", "imp"])
	_tough(b)
	await _asked(b)
	b._tap(Vector2(320, 100))
	await process_frame
	await _asked(b)
	ok(b.state == "read" and b.teach.now.id == "health", "a tap reads on")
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
		ok(Lessons.due(main.company) == null, "no lessons: " + s)
