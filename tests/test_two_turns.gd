extends SceneTree
# Buffs and debuffs last two turns, for the party and for the demons.

const CompanyS = preload("res://scripts/data/company.gd")
const CharS = preload("res://scripts/data/character_data.gd")
const Rules = preload("res://scripts/battle/rules.gd")

var wrong := 0
var checks := 0


func ok(right: bool, what: String) -> void:
	checks += 1
	if not right:
		wrong += 1
		print("FAIL ", what)


func _init() -> void:
	# ---- strength: two whole turns after the one it is given in; ----  ward: until the second turn after it begins
	for cls in ["oathsworn", "dawnpriest", "druid", "shieldbearer", "monk", "alchemist", "runesmith", "lamplighter"]:
		for n in 3:
			var r = _fight(cls)
			var u: Dictionary = r.units.filter(func(x): return x.who != null and x.who.is_leader)[0]
			u.use = n
			var s: Dictionary = r.skill(u)
			if not s.kind in ["edgeall", "edge", "wardall", "ward", "show"] and not s.has("bare"):
				continue
			var x: Dictionary = r.living(true)[0]
			x.hp = 999
			x.max_hp = 999
			x.eva = -999.0
			x.shown_t = 1 if s.has("bare") else 0      # so that the flask surely hits
			u.pool = 99
			var key: String = "shown_t" if s.kind == "show" else ("bare_t" if s.has("bare") else ("edge_t" if s.kind.begins_with("edge") else "ward_t"))
			var on: Dictionary = x if key in ["shown_t", "bare_t"] else u
			r.act(u, "skill", on)
			r.end_turn(u)
			ok(on[key] == 2, "%s, %s: two turns, not %d" % [cls, s.name, on[key]])
			for turn in 2:
				ok(on[key] > 0, "%s: still there in turn %d" % [s.name, turn + 1])
				r.start_turn(on)
				r.end_turn(on)
			ok(on[key] == 0, "%s: over after two" % s.name)
	# ---- fire: two turns, and one more when it is the Alchemist's
	for t in [["talisman", 2], ["lamplighter", 2], ["alchemist", 3]]:
		var r = _fight(t[0])
		var u: Dictionary = r.units.filter(func(x): return x.who != null and x.who.is_leader)[0]
		var x: Dictionary = r.living(true)[0]
		x.merge({"hp": 999, "max_hp": 999, "resist": 0.0}, true)
		r._after(u, x, {"burn": 1.0}, false, {})
		ok(x.burn_t == t[1] and x.burn > 0, "%s: fire burns %d turns, not %d" % [t[0], t[1], x.burn_t])
	ok(Rules.LASTS == 2 and Rules.SHOWN < Rules.EDGE, "the light does less than a rally")
	print("%d checks, %d wrong: %s" % [checks, wrong, "ALL PASSED" if wrong == 0 and checks > 20 else "FAILED"])
	quit(0 if wrong == 0 and checks > 20 else 1)


func _fight(cls: String):
	var co = CompanyS.found({"name": "T", "cls": cls, "sex": "m", "gift": ""})
	co.party.members.append(CharS.make("t1", "T", "archer", "m"))
	var r = Rules.new()
	r.begin(co.party, ["ironclad", "orc"], [], 1.0)
	return r
