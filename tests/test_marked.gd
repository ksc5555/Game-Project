extends SceneTree
# The imp's Blood spit: it marks one of us for two turns, most demons go for that one, and water washes it off.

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
	for c in ["shieldbearer", "archer"]:
		co.party.members.append(CharS.make("t_" + c, "T", c, "m"))
	var r = Rules.new()
	r.begin(co.party, ["orc", "imp"], [], 1.0)
	r.rng.seed = 5
	r.round_no = 9
	var imp: Dictionary = r.living(true).filter(func(u): return u.id == "imp")[0]
	var orc: Dictionary = r.living(true).filter(func(u): return u.id == "orc")[0]
	var us: Array = r.living(false)
	for u in us:
		u.max_hp = 99999
		u.hp = 99999
		u.resist = 0.0
	var marks := 0
	var fires := 0
	for i in 1000:
		us[1].hunted_t = 0
		r._after(imp, us[1], {}, false, {})
		marks += 1 if us[1].hunted_t == Rules.LASTS + Rules.LONGER else 0
		fires += us[1].burn_t
	ok(marks > 200 and marks < 300 and fires == 0, "a quarter of the spits mark, none burns: %d, %d" % [marks, fires])
	us[0].hunted_t = 2
	while us[1].hunted_t == 0:
		r._after(imp, us[1], {}, false, {})
	ok(us[0].hunted_t == 0, "only one at a time")
	var plain := 0
	var hunted := 0
	for i in 1000:
		us[1].hunted_t = 0
		plain += 1 if is_same(r.choose_foe(imp), us[1]) else 0
		us[1].hunted_t = 2
		hunted += 1 if is_same(r.choose_foe(imp), us[1]) else 0
	ok(hunted > 740 and hunted < 960 and plain < 500, "they go for the marked one: %d, and %d without the mark" % [hunted, plain])
	var back: Dictionary = us.filter(func(u): return u.row == "back")[0]
	us[1].hunted_t = 0
	back.hunted_t = 2
	ok(range(200).all(func(_i): return not is_same(r.choose_foe(orc), back)), "but the orc still cannot reach the back row")
	for turn in 2:
		ok(back.hunted_t > 0, "marked in turn %d" % (turn + 1))
		r.end_turn(back)
	ok(back.hunted_t == 0, "and then it is over")
	# ---- whoever takes the blows for the others still takes them, marked or not
	var tank: Dictionary = us.filter(func(u): return u.cls == "shieldbearer")[0]
	back.hunted_t = 2
	tank.guard = true
	var before: int = back.hp
	var had: int = tank.hp
	for i in 60:
		r.act(imp, "attack", back)
	ok(back.hp == before and tank.hp < had, "the tank takes every blow meant for the marked one")
	tank.guard = false
	back.hunted_t = 2
	r._cure(back, Skills.ITEMS.water.ends)
	ok(back.hunted_t == 0, "water washes it off")
	print("%d checks, %d wrong: %s" % [checks, wrong, "ALL PASSED" if wrong == 0 else "FAILED"])
	quit(0 if wrong == 0 else 1)
