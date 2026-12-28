extends SceneTree
# Every class is itself: tanks have the most health, each trait is its own and does what the card says,
# and the stat pages say truly which attribute does nothing for whom.

const Cfg = preload("res://scripts/core/cfg.gd")
const CompanyS = preload("res://scripts/data/company.gd")
const Growth = preload("res://scripts/data/growth.gd")
const Rules = preload("res://scripts/battle/rules.gd")
const Ails = preload("res://scripts/battle/ailments.gd")
const TANKS := ["shieldbearer", "tidespear", "monk", "oathsworn"]
var checks := 0
var fails := 0


func ok(yes: bool, what: String) -> void:
	checks += 1
	if not yes:
		fails += 1
		print("  FAIL: " + what)


func _co(cls: String):
	return CompanyS.found({"name": "T", "cls": cls, "sex": "m", "gift": ""})


func _fight(co, foes := ["orc"]) -> Rules:
	var r := Rules.new()
	r.begin(co.party, foes, [])
	return r


func _init() -> void:
	_health()
	_words()
	_stats()
	_traits()
	print("ALL PASSED (%d checks)" % checks if fails == 0 else "FAILED %d of %d" % [fails, checks])
	quit(1 if fails > 0 else 0)


func _health() -> void:
	for lv in [1, 5, 10]:
		var hp := {}
		for cls in Cfg.CLASSES:
			var c = _co(cls).party.leader()
			c.level = lv
			hp[cls] = c.max_hp()
		for cls in Cfg.CLASSES:
			ok(cls in TANKS or TANKS.all(func(t): return hp[t] > hp[cls]), "level %d: %s has less health than every tank" % [lv, cls])
			ok(cls == "shieldbearer" or hp.shieldbearer > hp[cls], "level %d: nobody has more health than the Shieldbearer (%s)" % [lv, cls])


func _words() -> void:
	var seen := {}
	for cls in Cfg.CLASSES:
		var t: Array = Cfg.CLASSES[cls].trait
		ok(not seen.has(t[0]) and not seen.has(t[1]), cls + " has a trait of its own")
		seen[t[0]] = true
		seen[t[1]] = true
		ok(not Cfg.CLASSES[cls].has("weak"), cls + ": no weak spot on the card")
		ok(not "You" in Cfg.CLASSES[cls].fight and not "you" in Cfg.CLASSES[cls].fight, cls + ": the card does not say you")


# useless() against the fight itself: one more point changes nothing at all.
func _stats() -> void:
	for cls in Cfg.CLASSES:
		for k in ["str", "end", "dex", "int", "wil", "lck", "spd"]:
			var co = _co(cls)
			var c = co.party.leader()
			var u1: Dictionary = _fight(co)._hero(c, "front")
			c.attrs[k] += 1
			var u2: Dictionary = _fight(co)._hero(c, "front")
			c.attrs[k] -= 1
			var keys := ["max_hp", "max_pool", "max_mind", "atk", "def", "acc", "eva", "spd", "crit", "skill", "firm", "resist"]
			var heals: bool = Rules.Skills.SKILLS.get(cls, []).any(func(s): return s.kind in ["heal", "healall"] or s.has("mends"))
			var same: bool = keys.all(func(q): return is_equal_approx(float(u1[q]), float(u2[q]))) and not (heals and u1.mends != u2.mends)
			ok(Growth.useless(c, k) == same, "%s, %s: the page says %s" % [cls, k, "no benefit" if Growth.useless(c, k) else "it helps"])


func _traits() -> void:
	var r := _fight(_co("tidespear"))
	var me: Dictionary = r.units.filter(func(u): return not u.foe)[0]
	var orc: Dictionary = r.units.filter(func(u): return u.foe)[0]
	ok(is_equal_approx(r._trait(orc, me), Rules.SHELL), "the shell")
	var by := func(cls: String) -> Array:
		var q := _fight(_co(cls))
		return [q, q.units.filter(func(u): return not u.foe)[0], q.units.filter(func(u): return u.foe)[0]]
	var b: Array = by.call("arbalister")
	ok(b[0]._trait(b[1], b[2]) == Rules.FIRST_BOLT, "the first bolt")
	b[2].hp -= 1
	ok(b[0]._trait(b[1], b[2]) == 1.0, "only the first")
	b = by.call("runesmith")
	ok(b[0]._trait(b[1], b[2]) == 1.0, "no last blow yet")
	b[2].hp = 1
	ok(b[0]._trait(b[1], b[2]) == Rules.LAST_BLOW, "the last blow")
	ok(b[1].pool_name == "Stamina", "the Runesmith fights with Stamina")
	b = by.call("monk")
	b[1].hp = 5
	ok(b[0]._trait(b[1], b[2]) == Rules.OX_BLOOD, "ox blood")
	b = by.call("slinger")
	b[2].row = "back"
	ok(b[0]._trait(b[1], b[2]) == Rules.LONG_THROW, "the long throw")
	b = by.call("shieldbearer")
	b[0]._blow(b[2], b[1], {"sure": true, "stun": 5.0, "power": 0.1})
	ok(not b[1].stun, "nothing stuns a Shieldbearer")
	b = by.call("talisman")
	var hp: int = b[1].hp
	b[0]._blow(b[2], b[1], {"sure": true})
	ok(b[1].hp == hp, "a charm tears first")
	b[0]._blow(b[2], b[1], {"sure": true})
	ok(b[1].hp < hp, "but only one")
	b = by.call("ninja")
	ok(b[1].eva >= Rules.QUICK_FEET, "quick feet")
	b = by.call("arcanist")
	for i in 60:
		b[2].hp = b[2].max_hp
		b[0]._blow(b[1], b[2], {"sure": true, "stun": 5.0, "power": 0.1})
	ok(b[2].stun and b[2].weak_t > 0, "a song echoes")
	var co = _co("stalker")
	co.add_candidate("bertram")
	var q := _fight(co)
	var foe: Dictionary = q.units.filter(func(u): return u.foe)[0]
	for u in q.living(false):
		u.row = "front"
	var picked := 0
	for i in 600:
		picked += 1 if q.choose_foe(foe).cls == "stalker" else 0
	ok(picked > 60 and picked < 210, "the Stalker is hard to see (%d of 600)" % picked)
	var gecko: Dictionary = q.living(false).filter(func(u): return u.cls == "stalker")[0]
	ok(is_equal_approx(q._trait(foe, gecko), Rules.OATH), "the oath protects the others")
	ok(is_equal_approx(q._trait(foe, q.living(false).filter(func(u): return u.cls == "oathsworn")[0]), 1.0), "but not the Oathsworn")
	for id in Ails.LIST:
		ok(id in Ails.RISES.values(), id + ": its sign rises beside the number")
		ok(ResourceLoader.exists("res://assets/sprites/ui/icons/ail_%s.png" % id), id + " has a sign")
	foe.shown_t = 3
	ok("lit" in Ails.of(foe) and "cannot dodge" in Ails.tell(foe, "lit", false), "lit up has its own sign and words")
