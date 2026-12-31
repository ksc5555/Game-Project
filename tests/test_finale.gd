extends SceneTree
# The last battle of Act 1: what only Captain Godwin and Vorgath can do.

const Rules = preload("res://scripts/battle/rules.gd")
const Skills = preload("res://scripts/data/skills.gd")
const Company = preload("res://scripts/data/company.gd")
var fails := 0
var checks := 0


func ok(good: bool, what: String) -> void:
	checks += 1
	if not good:
		fails += 1
		print("FAIL ", what)


func _begin(foes: Array):
	var r = Rules.new()
	r.begin(Company.found({"name": "Edda", "cls": "dawnpriest", "sex": "f"}).party, foes, ["godwin", "saintess"])
	for u in r.units:
		u.acc = 300.0
		u.crit = 0.0
		u.pool = 99
		u.shown_t = 99              # in the light nobody misses them: no luck in this test
	return r


func _who(r, id: String) -> Dictionary:
	return r.units.filter(func(u): return u.id == id)[0]


func _init() -> void:
	# ---- Shield of the Dawn ----
	var r = _begin(["vorgath"])
	var g := _who(r, "godwin")
	var s := _who(r, "saintess")
	var v := _who(r, "vorgath")
	var me: Dictionary = r.living(false).filter(func(u): return u.who != null)[0]
	ok(r.skills(g).size() == 3, "three skills of his own")
	g.use = 0
	ok(r.can_skill(g) and not r.targets(g, "skill").any(func(x): return is_same(x, g)), "he covers somebody else")
	r.act(g, "skill", me)
	v.raised = true
	v.mark = me
	v.blow = 2.2
	var had := [me.hp, g.hp, v.hp]
	r.act(v, "attack", r.choose_foe(v))
	ok(me.hp == had[0] and g.hp < had[1] and v.hp < had[2], "Trophy hunter hits Godwin, and he hits back")
	had = [s.hp, g.hp]
	r.act(v, "attack", s)
	ok(s.hp < had[0] and g.hp == had[1], "only one friend is covered")
	r.start_turn(g)
	ok(g.covers.is_empty() and g.counter == 0.0, "it ends with his next turn")
	# ---- Break the Iron ----
	g.use = 1
	ok(r.body(v) == "armour", "all iron")
	r.act(g, "skill", v)
	ok(v.bare == 7 and r.body(v) == "flesh", "the armour is broken")
	# ---- On Your Feet! ----
	g.use = 2
	ok(not r.can_skill(g), "nobody is on the ground")
	s.hp = 0
	ok(r.can_skill(g) and r.targets(g, "skill").size() == 1, "now somebody is")
	r.act(g, "skill", s)
	ok(s.hp == preload("res://scripts/battle/tells.gd").heals(g, r.skill(g)), "she gets up with what the card says: %d" % s.hp)
	s.hp = 0
	ok(not r.can_skill(g), "once in a fight")
	# ---- Iron Skin, Rise Again, Rage ----
	r = _begin(["vorgath"])
	v = _who(r, "vorgath")
	s = _who(r, "saintess")
	var alone: int = r._damage(s, v, {"power": 3.0}, 1.0)
	v.hp = int(v.max_hp * 0.8)
	v.plan = "rise_again"
	r.act(v, "attack", s)
	ok(r.living(true).size() == 3 and r.iron(v), "two orcs, and iron skin")
	ok(absi(r._damage(s, v, {"power": 3.0}, 1.0) * 2 - alone) <= 1, "half the harm")
	ok(not r.iron(r.living(true)[1]), "not the orcs")
	for o in r.living(true).slice(1):
		o.hp = 0
	ok(not r.iron(v), "it ends when they are dead")
	v.plan = "rage"
	r.act(v, "attack", s)
	r.order = []
	r.next()
	ok(r.order.filter(func(u): return is_same(u, v)).size() >= 1 and v.rage, "he strikes twice in a round")
	print("ALL PASSED (%d checks)" % checks if fails == 0 else "FAILED: %d" % fails)
	quit(0 if fails == 0 else 1)
