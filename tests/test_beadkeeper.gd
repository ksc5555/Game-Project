extends SceneTree
# Shi Yue, the Beadkeeper: nobody can pick her class, she counts blows on friends, and spends the beads again.

const Cfg = preload("res://scripts/core/cfg.gd")
const CompanyS = preload("res://scripts/data/company.gd")
const CharS = preload("res://scripts/data/character_data.gd")
const Skills = preload("res://scripts/data/skills.gd")
const Rules = preload("res://scripts/battle/rules.gd")
const Tells = preload("res://scripts/battle/tells.gd")
var n := 0
var bad := 0


func ok(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
		print("FAIL ", what)


func _init() -> void:
	seed(3)
	for r in Cfg.RACES:
		ok(not "beadkeeper" in Cfg.RACES[r].classes, "nobody can pick her class")
	var co = CompanyS.found({"name": "T", "cls": "archer", "sex": "m"})
	ok(co.add_candidate("yue"), "she joins")
	var yue = co.party.find("yue")
	ok(yue.cls == "beadkeeper" and yue.sex == "f" and ResourceLoader.exists(yue.look()), "as a beadkeeper")
	var r = Rules.new()
	r.begin(co.party, ["orc", "goblin"], [])
	var u: Dictionary = r.living(false).filter(func(x): return x.cls == "beadkeeper")[0]
	var a: Dictionary = r.living(false).filter(func(x): return x.cls == "archer")[0]
	var o: Dictionary = r.living(true)[0]
	ok(u.beads == 0, "an empty string at first")
	a.max_hp = 9999
	a.hp = 9999
	a.eva = -999.0
	u.eva = -999.0
	u.hp = u.max_hp
	r._blow(o, u, {"sure": true})
	ok(u.beads == 1, "blows on herself count too")
	u.beads = 0
	for i in 8:
		r._blow(o, a, {"sure": true})
		ok(u.beads == mini(i + 1, 5), "bead %d" % (i + 1))
	r._blow(a, o, {})
	ok(u.beads == 5, "our own blows do not count")
	var s: Array = Skills.SKILLS.beadkeeper
	ok(Rules.power(u, s[0]) > float(s[0].power) * 1.5, "full beads make the palm stronger")
	# Lead the Flock
	u.use = 1
	u.pool = u.max_pool
	ok(r.targets(u, "skill").size() == 1 and is_same(r.targets(u, "skill")[0], a), "never herself")
	r.order = [o]
	r.act(u, "skill", a)
	ok(u.beads == 3 and is_same(r.order[0], a) and r.order.size() == 2 and a.edge_t > 0, "two beads, and the friend is next, and stronger")
	u.beads = 1
	u.pool = u.max_pool
	ok(not r.can_skill(u), "one bead is not enough")
	u.beads = 3
	# Count the Breath
	u.use = 2
	a.max_hp = 100
	a.hp = 10
	a.max_mind = 100
	a.mind = 10
	var says: int = Tells.heals(u, s[2])
	r.act(u, "skill", null)
	ok(u.beads == 0 and a.hp == 10 + says and a.mind > 10, "every bead is spent: healed %d, the card said %d" % [a.hp - 10, says])
	u.pool = u.max_pool
	ok(not r.can_skill(u), "nothing left to count")
	for k in s:
		ok(Tells.facts(u, k) != "" and Tells.card(u, k).size() == 2, k.name + " is explained")
	r.living(false).filter(func(x): return x.cls == "archer")[0].hp = 0
	u.beads = 5
	u.use = 1
	ok(not r.can_skill(u), "nobody to lead when she stands alone")
	# an old save, from when she was an ox
	var was = CharS.make("yue", "Shi Yue", "monk", "m")
	was.level = 4
	was.points = 0
	var now = CharS.from_dict(was.to_dict())
	ok(now.cls == "beadkeeper" and now.sex == "f" and now.points > 0 and now.hp > 0 and now.hp <= now.max_hp(), "an old Shi Yue becomes the beadkeeper, her points given back")
	print("ALL PASSED (%d checks)" % n if bad == 0 else "FAILED: %d" % bad)
	quit(0 if bad == 0 else 1)
