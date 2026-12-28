extends SceneTree
# No class is the best everywhere, and none is a burden: each of them leads four kinds of parties (with a healer, with
# a tank, only damage, mixed) against three groups of demons at three levels. Whoever wins far more or far less often
# than the average has drifted away: tune that class, but leave it its own job (test_identity.gd).
# The same dice for everybody, so the result only changes when the rules do.

const Cfg = preload("res://scripts/core/cfg.gd")
const CompanyS = preload("res://scripts/data/company.gd")
const CharS = preload("res://scripts/data/character_data.gd")
const Growth = preload("res://scripts/data/growth.gd")
const Skills = preload("res://scripts/data/skills.gd")
const Rules = preload("res://scripts/battle/rules.gd")
const PARTIES := [["shieldbearer", "dawnpriest", "archer"], ["monk", "talisman", "arbalister"], ["runesmith", "stalker", "alchemist"], ["oathsworn", "druid", "tidecaller"]]
const FOES := [["orc", "goblin", "goblin", "hound"], ["ironclad", "cleaver", "drummer"], ["ogre", "goblin", "thrall", "imp"]]
const LEVELS := [2, 5, 8]
const TIMES := 3
const HARD := 1.4                    # tougher than in the game, so that not everybody simply wins
const FAR := 17.0                    # points away from the average; about 5 of them are luck


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	var rates := {}
	for cls in Cfg.CLASSES:
		if cls != "forgepriest":         # not playable for now
			rates[cls] = _rate(cls)
	var mean: float = rates.values().reduce(func(a, b): return a + b, 0.0) / rates.size()
	var fails := 0
	for cls in rates:
		var good: bool = absf(rates[cls] - mean) <= FAR
		fails += 0 if good else 1
		print("%s%-13s wins %d%%" % ["" if good else "FAIL ", cls, roundi(rates[cls])])
	print("average %d%%" % roundi(mean))
	print("ALL PASSED (%d checks)" % rates.size() if fails == 0 else "FAILED: %d" % fails)
	quit(0 if fails == 0 else 1)


func _rate(cls: String) -> float:
	var won := 0
	var n := 0
	for p in PARTIES.size():
		for lv in LEVELS:
			for foes in FOES:
				for i in TIMES:
					n += 1
					won += 1 if _fight(cls, PARTIES[p], lv, foes, hash([p, lv, foes, i])) else 0
	return 100.0 * won / n


func _fight(cls: String, friends: Array, lv: int, foes: Array, dice: int) -> bool:
	seed(dice)
	var co = CompanyS.found({"name": "T", "cls": cls, "sex": "m", "gift": ""})
	for f in friends:
		co.party.members.append(CharS.make("t%d" % co.party.members.size(), "T", f, "m"))
	for c in co.party.members:
		while c.level < lv:
			Growth.gain(c, 25)
		Growth.auto(c)
		c.mend()
		c.restore()
	var r = Rules.new()
	r.begin(co.party, foes, [], Skills.MAP_EASE * Growth.toughness(lv) * HARD)
	r.rng.seed = dice                    # (begin shakes the dice)
	while r.result() == "" and r.round_no < 40:
		var u: Dictionary = r.next()
		if r.start_turn(u).lose or u.hp <= 0:
			continue
		var a: Array = ["attack", r.choose_foe(u)] if u.foe else r.choose_hero(u)
		r.act(u, a[0], a[1])
		r.end_turn(u)
	return r.result() == "won"
