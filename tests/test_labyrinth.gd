extends SceneTree
# The Abyss's map and rules without a picture, and its fights with every class.
#   godot --headless --path . --script tests/test_labyrinth.gd
const L = preload("res://scripts/data/labyrinth.gd")
const Cfg = preload("res://scripts/core/cfg.gd")
const CompanyS = preload("res://scripts/data/company.gd")
const Rules = preload("res://scripts/battle/rules.gd")
const Skills = preload("res://scripts/data/skills.gd")
const Growth = preload("res://scripts/data/growth.gd")
var bad := 0
var health := [0.0, 0]
var n := 0

func ok(v: bool, what: String) -> void:
	n += 1
	if not v:
		bad += 1
		print("FAIL ", what)

func _init() -> void:
	var cells: Array = range(L.total()).filter(func(c): return L.letter(c) != " ")
	for plan in L.PLANS:
		ok(plan.size() == L.H * 2 - 1, "rows")
		for row in plan:
			ok(row.length() == L.W * 2 - 1, "row width '%s'" % row)
	for c in cells:
		ok(L.ROOMS.has(L.letter(c)) and Cfg.BATTLE_SCENES.has(L.room(c)[0]), "room %d" % c)
		ok(ResourceLoader.exists(Cfg.BATTLE_LAYER_DIR + L.room(c)[0] + "/mid.png"), "picture of %d" % c)
		for d in L.DIRS:
			if L.way(c, d) != "":
				var to: int = c + L.DIRS[d]
				ok(L.letter(to) != " " and L.way(to, L.BACK[d]) == L.way(c, d), "way %d %s" % [c, d])
				ok(d != "n" or L.letter(c) in ["a", "n"], "square %d has a way north but no archway" % c)
				ok(L.way(c, d) != "=" or (c if d == "n" else to) in L.BARS, "bar at %d" % c)
		ok(L.letter(c) != "v" or L.CHESTS.has(c), "a niche without a chest: %d" % c)
		ok((L.letter(c) in ["t", "d"]) == L.DOWN.has(c) and (L.letter(c) == "u") == (c in L.DOWN.values()), "steps at %d" % c)
	for bars in [[], L.BARS]:                       # everything can be reached without the shortcuts
		var co = CompanyS.found({"name": "T", "cls": "oathsworn", "sex": "m"})
		co.flags["lab_bars"] = bars
		for gate in [false, true]:                  # and floor 2 only once the gate is open
			co.flags["lab_gate"] = gate
			var been := {L.START: 0}
			var line: Array = [L.START]
			for c in line:
				var next: Array = L.DIRS.keys().filter(func(d): return L.open_way(co, c, d)).map(func(d): return c + L.DIRS[d]) + [L.steps(co, c, true), L.steps(co, c, false)]
				for t in next:
					if t >= 0 and not been.has(t):
						been[t] = been[c] + 1
						line.append(t)
			var want: Array = cells.filter(func(c): return gate or L.storey(c) < 2)
			ok(been.size() == want.size(), "reached %d of %d" % [been.size(), want.size()])
			if gate:
				print("rooms %d, bars %s: mother after %d squares, prison after %d" % [cells.size(), "lifted" if bars.size() > 0 else "down", been[L.NEST], been[L.PRISON]])
	for c in L.FOES:
		ok(c in cells and L.FOES[c].size() <= 4 and L.FOES[c].all(func(f): return Skills.FOES.has(f) and L.MEET.has(L.FOES[c][0])), "foes at %d" % c)
	for c in L.FOES:                                # nothing human-shaped upstairs, hardly a rat below
		ok(L.storey(c) == 2 or not L.FOES[c].any(func(f): return f in ["face", "weeper", "hollow", "unremembered"]), "floor 1 has something human at %d" % c)
	ok(L.FOES.keys().filter(func(c): return L.storey(c) == 2 and "rat" in L.FOES[c]).size() <= 1, "too many rats on floor 2")
	for c in L.CHESTS:
		ok(L.letter(c) == "v", "chest at %d" % c)
	for c in L.ADVENTURERS:
		ok(c in cells and not L.FOES.has(c) and ResourceLoader.exists(L.ADVENTURERS[c].file) and (c == L.ULRIC or not L.letter(c) in ["v", "c", "u", "t", "d", "s"]), "adventurer at %d" % c)      # Ulric waits at the stair
	for c in L.MARKS:
		ok(c in cells and not L.FOES.has(c) and not L.ADVENTURERS.has(c), "mark at %d" % c)
	var co = CompanyS.found({"name": "T", "cls": "oathsworn", "sex": "m"})
	var torches: int = co.party.supplies.torches
	L.begin(co)
	ok(int(co.party.supplies.torches) == torches - 1 and L.run(co).torch == L.TORCH, "a torch is lit")
	var rng := RandomNumberGenerator.new()
	for i in L.TORCH:
		L.step(co, L.START, rng)
	var mind: int = co.party.leader().mind
	ok(L.run(co).torch == 0, "the torch burns down")
	L.step(co, L.START, rng)
	ok(co.party.leader().mind < mind, "the dark frightens")
	co.save("user://lab_test.json")
	var back = CompanyS.load_saved("user://lab_test.json")
	ok(L.START in L.seen(back) and L.run(back).cell == L.START and L.run(back).on, "the map survives a save")
	L.run(co).bag = 9
	var gold: int = co.gold
	L.leave(co, false)
	ok(co.gold == gold, "a lost bag pays nothing")
	_locks()
	# The rescue opens the gate; the bosses stay dead and others move in.
	ok(L.boss(co, L.NEST) == "mother" and L.steps(co, L.GATE, true) == -1, "the gate is shut")
	co.flags.merge({"lab_mother": true, "lab_gate": true}, true)
	L.begin(co)
	L.run(co).cell = L.NEST
	ok(L.boss(co, L.NEST) == "" and L.waiting(co, L.NEST) == L.AFTER[L.NEST] and L.steps(co, L.GATE, true) == 101 and L.steps(co, 101, false) == L.GATE, "the gate is open")
	for c in [104, 97, 82, 72]:
		ok(not L.mark(co, c).is_empty() and L.storey(c) == 2 and not L.FOES.has(c), "Mulu's marks lead through floor 2: %d" % c)
	co.flags["lab_mulu"] = true
	ok(L.mark(co, 72).is_empty(), "no marks once she is found")
	ok(co.add_candidate("mulu") and co.party.find("mulu").cls == "runesmith", "Mulu can join")
	# The fights of every storey, by parties below, at and above its level. Everyone starts fresh and
	# plainly dressed; the self-player tests a whole descent.
	var games_each := 34
	for lv in 3:
		var place: int = L.LEVEL[lv]
		var more: float = Skills.MAP_EASE * (float(OS.get_environment("DW_MORE")) if OS.has_environment("DW_MORE") else 1.0)
		for size in [3, 5]:
			for level in [maxi(1, place - 3), place, place + 1]:
				var common := [0, 0]
				var chief := [0, 0]
				health = [0.0, 0]
				for c in L.FOES:
					if L.storey(c) != lv:
						continue
					var b: bool = L.boss(CompanyS.found({"name": "T", "cls": "monk", "sex": "m"}), c) != ""
					for k in ((games_each * 3 if lv == 2 else games_each) if b else 4):     # the last boss: enough fights that luck does not decide
						var won: bool = _fight(L.FOES[c], size, level, more * L.strength(c), (c * 5 + k) % Cfg.CLASSES.size())
						var t: Array = chief if b else common
						t[0] += int(won)
						t[1] += 1
				print("storey %d (level %d), party of %d at level %d: fights won %d%%, boss %s, health left %d%%" % [lv, place, size, level, 100 * common[0] / common[1], "-" if chief[1] == 0 else "%d%%" % (100 * chief[0] / chief[1]), 100.0 * health[0] / maxi(1, health[1])])
				if level >= place:
					ok(common[0] >= common[1] * 0.75, "too hard: storey %d with %d" % [lv, size])
				elif lv == 2:
					ok(chief[0] <= chief[1] * 0.5, "floor 2 must need training")
	print("ALL PASSED (%d checks)" % n if bad == 0 else "%d FAILED" % bad)
	quit(0 if bad == 0 else 1)


func _fight(list: Array, size: int, level: int, ease_: float, who: int) -> bool:
	var co = CompanyS.found({"name": "T", "cls": Cfg.CLASSES.keys()[who], "sex": "m"})
	for m in ["anselm", "isolde", "jun", "tomas"].slice(0, size - 1):
		co.add_candidate(m)
	for c in co.party.members:
		Growth.catch_up(c, level)
		Growth.auto(c)
		c.restore()
		if level >= 5:                              # what the smithy sells by then
			c.gear["weapon"] = 1 if level < 8 else 2
			c.gear["armour"] = {"light": "lining", "medium": "brigandine", "heavy": "plate"}[c.armour]
			c.gear["t1"] = "ox_heart"
			c.restore()
	var ru = Rules.new()
	ru.begin(co.party, list, [], ease_)
	ru.lit = true
	var guard := 0
	while ru.result() == "" and guard < 900:
		guard += 1
		var u: Dictionary = ru.next()
		var st: Dictionary = ru.start_turn(u)
		if u.hp > 0 and not st.lose:
			if u.foe:
				ru.act(u, "attack", ru.choose_foe(u))
			else:
				var w: Array = ru.choose_hero(u)
				ru.act(u, w[0], w[1])
		ru.end_turn(u)
	ok(guard < 900, "a fight without end")
	if ru.result() == "won":
		for u in ru.units.filter(func(x): return not x.foe):
			health[0] += float(maxi(u.hp, 0)) / u.max_hp
			health[1] += 1
	return ru.result() == "won"


# Locked chests: quick and lucky hands do best, a try is a try, and two failures jam the lock.
func _locks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var by := {}
	for cls in load("res://scripts/core/cfg.gd").CLASSES:
		var one = CompanyS.found({"name": "T", "cls": cls, "sex": "m"})
		by[cls] = L.pick_chance(one.party.leader(), 0)
		ok(by[cls] >= 0.05 and by[cls] < 0.5, cls + " has some chance, but no more than half at the start")
		var best = one.party.leader()
		best.attrs.dex += 40
		best.attrs.lck += 20
		ok(L.pick_chance(best, 0) <= (0.75 if cls in ["ninja", "stalker"] else 0.6) and L.pick_chance(best, 0) > by[cls], cls + ": never above the limit, however quick")
		ok(L.pick_chance(best, 70) < L.pick_chance(best, 0) - 0.05, cls + ": the locks below stay harder for the best hands too")
		best.attrs.dex -= 40
		best.attrs.lck -= 20
		ok(L.pick_chance(one.party.leader(), 70) <= by[cls], "the locks below are no easier")
	ok(by.keys().all(func(c): return by[c] <= by.ninja) and by.stalker > by.archer and by.archer > maxf(by.slinger, by.talisman), "Ninja, Stalker, Archer, then the rest")
	var quick = CompanyS.found({"name": "T", "cls": "oathsworn", "sex": "m"}).party.leader()
	var plain: float = L.pick_chance(quick, 0)
	quick.attrs.lck += 2
	var lucky: float = L.pick_chance(quick, 0)
	quick.attrs.lck -= 2
	quick.attrs.dex += 2
	ok(L.pick_chance(quick, 0) > lucky and lucky > plain, "Dexterity helps more than Luck, and Luck helps")
	print("locks: ", by.keys().map(func(c): return "%s %d%%" % [c, roundi(by[c] * 100)]))
	var party = CompanyS.found({"name": "T", "cls": "oathsworn", "sex": "m"})
	for id in ["anselm", "isolde", "jun"]:
		party.add_candidate(id)
	var full: int = party.party.living().size()
	L.begin(party)
	var hands: Array = L.pickers(party, 0)
	ok(hands.size() == full and L.pick_chance(hands[0], 0) >= L.pick_chance(hands[-1], 0), "the best hands come first")
	L.pick_lock(party, hands[0], 0, rng)
	party.save("user://lab_test.json")
	var again = CompanyS.load_saved("user://lab_test.json")
	ok(L.pickers(again, 0).size() == full - 1 and not L.pickers(again, 0).any(func(c): return c.id == hands[0].id), "nobody tries twice, not even after quitting")
	for c in hands.slice(1, L.PICK_TRIES):
		L.pick_lock(party, c, 0, rng)
	ok(L.pickers(party, 0).is_empty() and L.pickers(party, 27).size() == full, "two failures jam this lock and no other")
	L.begin(party)
	ok(L.pickers(party, 0).size() == full, "the next descent brings a new lock")
	var n := 0
	for i in 2000:
		L.begin(party)
		while not L.pickers(party, 0).is_empty():
			if L.pick_lock(party, L.pickers(party, 0)[0], 0, rng):
				n += 1
				break
	print("a party without a thief opens %d%% of the chests" % (n / 20))
