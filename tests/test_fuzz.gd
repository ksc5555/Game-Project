extends SceneTree
# Every class, man and woman, against every kind of demon and monster, using every skill, item and
# command at random. Nothing may break: numbers stay in range and every fight ends.
#   DW_RUNS=2 (fights per class, sex and enemy)  DW_SEED=1

const Cfg = preload("res://scripts/core/cfg.gd")
const CompanyS = preload("res://scripts/data/company.gd")
const Rules = preload("res://scripts/battle/rules.gd")
const Skills = preload("res://scripts/data/skills.gd")
const Growth = preload("res://scripts/data/growth.gd")
var bad := 0
var used := {}
var foes_met := {}
var fights := 0
var blows := 0


func _fail(why: String) -> void:
	bad += 1
	if bad < 25:
		print("FAIL ", why)


func _init() -> void:
	var runs := int(OS.get_environment("DW_RUNS")) if OS.has_environment("DW_RUNS") else 2
	seed(int(OS.get_environment("DW_SEED")) if OS.has_environment("DW_SEED") else 1)
	var foes: Array = Skills.FOES.keys()
	var all: Array = Cfg.CLASSES.keys()
	for cls in all:
		for sx in Cfg.SEXES:
			for foe in foes:
				for i in runs:
					_fight(cls, sx, foe, all, foes)
	for cls in all:
		for s in Skills.SKILLS[cls]:
			if not used.has(cls + s.name):
				_fail("never used: %s, %s" % [cls, s.name])
	for g in Skills.GUESTS:
		if not used.has("guest " + g):
			_fail("guest never fought: " + g)
	print("fights %d, moves %d, skills used %d, kinds of enemy %d of %d" % [fights, blows, used.size(), foes_met.size(), foes.size()])
	print("ALL PASSED" if bad == 0 else "FAILED: %d" % bad)
	quit(0 if bad == 0 else 1)


func _fight(cls: String, sx: String, foe: String, all: Array, foes: Array) -> void:
	fights += 1
	var co = CompanyS.found({"name": "T", "cls": cls, "sex": sx, "gift": ""})
	for k in randi() % 5:
		co.party.add(CompanyS.CharS.make("f%d" % k, "F%d" % k, all[randi() % all.size()], ["m", "f"][randi() % 2]))
	for c in co.party.members:
		Growth.catch_up(c, 1 + randi() % 10)
		Growth.auto(c)
		c.restore()
	for n in co.party.needs:
		co.party.needs[n] = randf() * 8.0
	for s in co.party.supplies:
		co.party.supplies[s] = randi() % 6
	var them: Array = [foe]
	for k in (0 if foe.begins_with("knight") else randi() % 4):      # the black knight always comes alone
		them.append(foes[randi() % foes.size()])
	if not foe.begins_with("knight"):
		them = them.filter(func(f): return not f.begins_with("knight"))
	var guests: Array = [Skills.GUESTS.keys()[randi() % Skills.GUESTS.size()]] if randi() % 3 == 0 else []
	var r = Rules.new()
	r.begin(co.party, them, guests, 0.4 + randf())
	r.mortal = randi() % 2 == 0
	var turns := 0
	var who := "%s %s against %s" % [cls, sx, them]
	while r.result() == "" and turns < 1500:
		turns += 1
		var u: Dictionary = r.next()
		if u.is_empty():
			_fail("nobody's turn: " + who)
			return
		if r.start_turn(u).lose or u.hp <= 0:
			continue
		if u.foe:
			foes_met[u.id] = true
			r.act(u, "attack", r.choose_foe(u))
		else:
			_move(r, u, who)
		r.end_turn(u)
		blows += 1
		for x in r.units:
			if x.hp > x.max_hp or x.pool > x.max_pool or x.pool < 0 or x.mind < 0 or x.mind > x.max_mind or is_nan(float(x.atk)):
				_fail("numbers out of range, %s: hp %s/%s pool %s/%s mind %s/%s" % [who, x.hp, x.max_hp, x.pool, x.max_pool, x.mind, x.max_mind])
				return
	if r.result() == "":
		_fail("the fight never ends: " + who)
	r.finish(randi() % 4 == 0)
	for c in co.party.members:
		if c.hp > c.max_hp() or c.hp < 0:
			_fail("health after the fight, %s: %d of %d" % [who, c.hp, c.max_hp()])
	# Saved and loaded again, everything is the same.
	var d: Dictionary = co.to_dict()
	var again: Dictionary = CompanyS.from_dict(JSON.parse_string(JSON.stringify(d))).to_dict()
	if JSON.stringify(JSON.parse_string(JSON.stringify(d))) != JSON.stringify(JSON.parse_string(JSON.stringify(again))):
		_fail("saving changes something: " + who)


# One random legal move.
func _move(r, u: Dictionary, who: String) -> void:
	var roll := randi() % 10
	if u.who == null:
		used["guest " + u.id] = true
	if roll < 6:
		u.use = randi() % r.skills(u).size()
		if r.can_skill(u):
			var t: Array = r.targets(u, "skill")
			var s: Dictionary = r.skill(u)
			if not t.is_empty() or s.kind in ["guard", "healall", "wardall", "edgeall", "all", "calm"]:
				if u.who != null:
					used[u.cls + s.name] = true
				r.act(u, "skill", null if t.is_empty() else t[randi() % t.size()])
				return
	elif roll < 7:
		for it in ["medicine", "water", "rations"]:
			if Skills.ITEMS.has(it) and int(r.party.supplies.get(it, 0)) > 0:
				u.item = it
				var t: Array = r.targets(u, "item")
				if not t.is_empty():
					r.act(u, "item", t[randi() % t.size()])
					return
	elif roll < 8:
		r.act(u, "defend")
		return
	var l: Array = r.targets(u, "attack")
	if l.is_empty():
		_fail("nothing to attack: " + who)
		return
	r.act(u, "attack", l[randi() % l.size()])
