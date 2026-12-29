extends SceneTree
# What demons do to us lasts one turn longer than what we do to them. And food and water in a fight fill the bars.

const CompanyS = preload("res://scripts/data/company.gd")
const CharS = preload("res://scripts/data/character_data.gd")
const Rules = preload("res://scripts/battle/rules.gd")
const Skills = preload("res://scripts/data/skills.gd")

var wrong := 0
var checks := 0


func ok(right: bool, what: String) -> void:
	checks += 1
	if not right:
		wrong += 1
		print("FAIL ", what)


func _init() -> void:
	var co = CompanyS.found({"name": "T", "cls": "oathsworn", "sex": "m", "gift": ""})
	co.party.members.append(CharS.make("t1", "T", "archer", "m"))
	var r = Rules.new()
	r.begin(co.party, ["orc", "goblin"], [], 1.0)
	r.round_no = 9
	var orc: Dictionary = r.living(true)[0]
	var us: Dictionary = r.living(false)[0]
	for u in [orc, us]:
		u.merge({"hp": 99999, "max_hp": 99999, "resist": 0.0, "crit": 0.0, "eva": -999.0}, true)
	# ---- the same thing, done to us and done to them
	for t in [["weak_t", {"weak": 1.0}, 2], ["cut_t", {"cut": 3}, 1], ["cut_t", {"bleed": 1.0}, 2], ["burn_t", {"burn": 1.0}, 2], ["bare_t", {"bare": 5}, 2]]:
		orc[t[0]] = 0
		us[t[0]] = 0
		r._blow(us, orc, t[1].merged({"sure": true}))
		r._blow(orc, us, t[1].merged({"sure": true}))
		ok(orc[t[0]] == t[2], "%s on them: %d turns, not %d" % [t[1], t[2], orc[t[0]]])
		ok(us[t[0]] == t[2] + 1, "%s on us: %d turns, not %d" % [t[1], t[2] + 1, us[t[0]]])
	r._blow(orc, us, {"dream": 3, "sure": true})
	ok(us.dream_t == 4, "a bad dream: four turns")
	for i in 60:                         # the chance stops at 95 percent
		r._blow(orc, us, {"stun": 99.0})
	ok(us.stun and typeof(us.stun) == TYPE_BOOL, "a stun is still one lost turn")
	# ---- food and water
	co.party.needs.hunger = 3.0
	co.party.needs.thirst = 3.0
	co.party.supplies.merge({"rations": 2, "water": 2}, true)
	for i in ["rations", "water"]:
		us.item = i
		r.act(us, "item", us)
	ok(is_equal_approx(co.party.needs.hunger, 2.0) and is_equal_approx(co.party.needs.thirst, 1.0), "a ration a quarter of the bar, water half of it: %s" % co.party.needs)
	ok(co.party.supplies.rations == 1 and co.party.supplies.water == 1, "one of each is gone")
	print("%d checks, %d wrong: %s" % [checks, wrong, "ALL PASSED" if wrong == 0 else "FAILED"])
	quit(0 if wrong == 0 else 1)
