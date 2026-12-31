extends SceneTree
# Levels, points, places, hunts and what the east drops.
#   godot --headless --path . --script tests/test_growth.gd
const Cfg = preload("res://scripts/core/cfg.gd")
const CompanyS = preload("res://scripts/data/company.gd")
const Growth = preload("res://scripts/data/growth.gd")
const Gear = preload("res://scripts/data/gear.gd")
const Skills = preload("res://scripts/data/skills.gd")
const M = preload("res://scripts/data/missions.gd")
var bad := 0
var n := 0

func ok(v: bool, what: String) -> void:
	n += 1
	if not v:
		bad += 1
		print("FAIL ", what)

func _init() -> void:
	ok(Growth.NEED.size() == Growth.MAX - 1, "a need for every level")
	for cls in Cfg.CLASSES:
		var co = CompanyS.found({"name": "T", "cls": cls, "sex": "f"})
		var c = co.party.leader()
		var before := [c.max_hp(), c.power(), c.max_stamina()]
		ok(c.level == 1 and c.points == 0, "starts at 1 " + cls)
		ok(not Growth.gain(c, Growth.NEED[0] - 1) and Growth.gain(c, 1) and c.level == 2 and c.xp == 0 and c.points == Growth.POINTS, "second level " + cls)
		ok(c.max_hp() == before[0] + int(Growth.each(c, 0)) and c.hp == c.max_hp() and c.power() > before[1] and c.max_stamina() > before[2], "a level helps " + cls)
		ok(c.max_magic() == c.magic and c.stamina == c.max_stamina(), "full stays full " + cls)
		var end: int = c.attrs.end
		c.points = 1
		ok(Growth.spend(c, "end") and not Growth.spend(c, "end") and c.attrs.end == end + 1 and c.hp == c.max_hp(), "one point, once " + cls)
		ok(Growth.gain(c, 99999) and c.level == Growth.MAX and c.xp == 0 and c.points == (Growth.MAX - 2) * Growth.POINTS, "the last level " + cls)
		ok(not Growth.gain(c, 500), "nothing after the last " + cls)
		Growth.auto(c)
		ok(c.points == 0 and c.attrs.values().max() <= Cfg.ATTR_MOST, "all spent " + cls)
		co.save("user://growth_test.json")
		var back = CompanyS.load_saved("user://growth_test.json").party.leader()
		ok(back.level == c.level and back.points == 0 and back.attrs == c.attrs and back.max_hp() == c.max_hp(), "saved " + cls)
	# the rules hold to level 50, though the game stops earlier: roles stay different and nobody can have everything
	var far := {}
	for cls in Cfg.CLASSES:
		var c = CompanyS.CharS.make("x", "X", cls, "m")
		while c.level < 50:
			Growth._raise(c)
		ok(c.points == 58, "points at level 50 " + cls)
		Growth.auto(c)
		ok(c.points == 0 and c.attrs.values().max() <= Growth.MOST_LATE and c.attrs.values().min() < Growth.MOST_LATE, "something left to want " + cls)
		far[cls] = c
	ok(far.shieldbearer.max_hp() > far.archer.max_hp() * 1.4 and far.archer.power() > far.shieldbearer.power(), "a wall is a wall, a bow is a bow")
	# the dead learn nothing, newcomers are one level behind, weak foes teach little
	var co = CompanyS.found({"name": "T", "cls": "monk", "sex": "m"})
	co.add_candidate("anselm")
	co.party.members[1].die()
	Growth.learn(co, ["ogre", "orc"], 5)
	ok(co.party.members[0].level > 1 and co.party.members[1].level == 1 and co.party.members[1].xp == 0, "the dead learn nothing")
	Growth.gain(co.party.leader(), 300)
	co.add_candidate("jun")
	ok(co.party.members[2].level == 1 and co.party.members[2].points == 0 and co.party.leader().level > 1, "newcomers start at level 1")
	ok(Growth.worth(["orc"], 5, 5) > Growth.worth(["orc"], 1, 1) and Growth.worth(["goblin"], 1, 6) <= 1, "strong places teach more")
	# places: no road leads to a weaker place in the east, and the War clan takes over
	for id in M.NODES:
		for a in M.NODES[id].get("after", []):
			ok(M.level(a) <= M.level(id), "level of " + id)
	ok(M.NODES.keys().all(func(k): return k in [M.BOSS, M.LAST] or M.level(k) < M.level(M.BOSS)), "the captain is the strongest")
	const WEAK := ["goblin", "hound", "thrall", "imp"]
	for id in M.NODES:
		for r in M.roamers(id):
			ok(r.all(func(f): return Skills.FOES.has(f) and Growth.XP.has(f)), "roamers " + id)
			ok(M.level(id) < 5 or r.filter(func(f): return f in WEAK).size() <= 1, "too many weak ones at " + id)
		if M.level(id) >= 5:
			for w in M.TALES[id].ways:
				ok(w.foes.filter(func(f): return f in WEAK).size() <= w.foes.size() / 2, "weak line-up at " + id)
	ok(not M.hunting(co, "camp") and not M.hunting(co, "city"), "no hunt before a place is won")
	co.flags["map_won"] = ["meadow", "camp"]
	ok(M.hunting(co, "camp") and not M.hunting(co, "meadow"), "hunts where demons are")
	ok(not "coin" in Gear.stock(co), "traders wait for the bridge")
	co.flags["map_won"] = ["meadow", "camp", "bridge"]
	ok("coin" in Gear.stock(co), "and then they come")
	# drops
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for lvl in [1, 3, 5]:
		var ranks := [0, 0, 0, 0]
		var none := 0
		for i in 2000:
			var id: String = Gear.drop(co, "map", rng, lvl)
			ok(id != Gear.BOSS_PRIZE, "the horn is only his")
			if id == "":
				none += 1
			else:
				ranks[Gear.ITEMS[id].rank] += 1
		print("level %d: something in %d%% of the fights; plain %d, fine %d, rare %d, relic %d" % ([lvl, (2000 - none) / 20] + ranks))
	# How long the act takes: every mission once, then hunts in the east until the captain's level
	var c = CompanyS.found({"name": "T", "cls": "monk", "sex": "m"})
	for id in ["camp", "chapel", "mine", "field", "fort", "depot", "forest", "village", "deadwood"]:
		Growth.learn(c, M.TALES[id].ways[0].foes, M.level(id))
	var after: int = c.party.leader().level
	var hunts := 0
	while c.party.leader().level < M.level(M.BOSS):
		Growth.learn(c, M.roamers("deadwood")[hunts % M.roamers("deadwood").size()], M.level("deadwood"))
		hunts += 1
	print("level %d after every mission; %d hunts more to level %d" % [after, hunts, M.level(M.BOSS)])
	ok(after >= 4 and after < M.level(M.BOSS) and hunts >= 4 and hunts <= 14, "the length of the grind")
	# Speed: from the class's own, at most five points more, and only by choice
	for cls in Cfg.CLASSES:
		var h = CompanyS.found({"name": "T", "cls": cls, "sex": "m"}).party.leader()
		var own := int(Cfg.CLASSES[cls].spd)
		ok(h.speed() == own, cls + ": starts at the speed of the class")
		h.points = 9
		for i in 9:
			Growth.spend(h, "spd")
		ok(h.speed() == own + Cfg.SPEED_MOST and h.points == 9 - Cfg.SPEED_MOST, cls + ": five points of speed at most")
		var old: Dictionary = h.to_dict()
		ok(h.from_dict(old).speed() == h.speed(), cls + ": saved")
		old.attrs.erase("spd")
		ok(h.from_dict(old).speed() == own, cls + ": an older save gets the speed of the class")
		h.attrs.spd = own
		Growth.auto(h)
		ok(h.speed() == own and h.points == 0, cls + ": never chosen for anybody")
	print("ALL PASSED (%d checks)" % n if bad == 0 else "%d FAILED" % bad)
	quit(0 if bad == 0 else 1)
