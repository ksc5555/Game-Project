extends SceneTree
# Equipment: slots, limits, numbers, smithy, finds and saving.
#   godot --headless --path . --script tests/test_gear.gd
const Cfg = preload("res://scripts/core/cfg.gd")
const CompanyS = preload("res://scripts/data/company.gd")
const Gear = preload("res://scripts/data/gear.gd")
const L = preload("res://scripts/data/labyrinth.gd")
const Rules = preload("res://scripts/battle/rules.gd")
const Skills = preload("res://scripts/data/skills.gd")
var bad := 0
var n := 0

func ok(v: bool, what: String) -> void:
	n += 1
	if not v:
		bad += 1
		print("FAIL ", what)

func _init() -> void:
	for id in Gear.ITEMS:
		var it: Dictionary = Gear.ITEMS[id]
		ok(ResourceLoader.exists("res://assets/sprites/ui/icons/g_%s.png" % id) and ResourceLoader.exists("res://assets/sprites/ui/icons/g_%s_s.png" % id), "icon " + id)
		ok(not Gear.effects(id).is_empty() and it.name.length() <= 24, "words " + id)
		ok((it.slot == "armour") == it.has("weight") and it.has("weight") == it.has("soak"), "slot " + id)
		ok(it.price > 0 or not id in Gear.STOCK, "price " + id)
	for cls in Cfg.CLASSES:
		ok(Gear.WEAPONS.has(cls) and ResourceLoader.exists("res://assets/sprites/ui/icons/%s.png" % Gear.WEAPONS[cls][1]), "weapon " + cls)
		var co = CompanyS.found({"name": "T", "cls": cls, "sex": "m"})
		var c = co.party.leader()
		var plain: Dictionary = Gear.sheet(c)
		for id in Gear.ITEMS:
			co.stash = [id]
			var slot: String = "armour" if Gear.ITEMS[id].slot == "armour" else "t1"
			var may: bool = slot == "t1" or Gear.WEIGHTS.find(Gear.ITEMS[id].weight) <= Gear.WEIGHTS.find(Cfg.CLASSES[cls].armour)
			var before: Dictionary = Gear.sheet(c, slot, id)
			ok(Gear.wear(co, c, slot, id) == may, "%s and %s" % [cls, id])
			if may:
				ok(Gear.sheet(c) == before and co.stash.is_empty(), "the preview was right: " + id)
				ok(c.hp == c.max_hp() and c.mind == c.max_mind(), "full stays full: " + id)
				ok(Gear.wear(co, c, slot, "") and co.stash == [id], "off again: " + id)
			ok(Gear.sheet(c) == plain and c.hp == c.max_hp(), "back as before: " + id)
	var co = CompanyS.found({"name": "T", "cls": "oathsworn", "sex": "m"})
	var c = co.party.leader()
	c.hp = 10
	co.stash = ["ox_heart"]
	for i in 20:
		Gear.wear(co, c, "t1", "ox_heart")
		Gear.wear(co, c, "t1", "")
	ok(c.hp <= 11, "changing clothes does not heal: %d" % c.hp)
	Gear.wear(co, c, "t1", "ox_heart")
	ok(c.attr("end") == int(c.attrs.end) + 1 and c.max_hp() == Cfg.HP_BASE + c.attr("end") * Cfg.HP_PER_END + int(Cfg.CLASSES[c.cls].hp) + int(Gear.ITEMS.ox_heart.hp), "Endurance raises Health")
	var hit: float = c.power()
	co.gold = 200
	co.iron = 4
	ok(Gear.improve(co, c) and Gear.improve(co, c) and not Gear.improve(co, c), "two levels, then no iron")
	ok(co.gold == 140 and co.iron == 0 and is_equal_approx(c.power(), hit + 2.0 * Gear.PER_LEVEL * (1.0 + Cfg.MIGHT * c.skill())), "the smith is paid and the blade bites")
	ok(Gear.buy(co, "mail") and co.gold == 140 - Gear.price("mail") and not Gear.buy(co, "ring"), "bought; relics are never sold")
	Gear.wear(co, c, "armour", "mail")
	co.save("user://gear_test.json")
	var back = CompanyS.load_saved("user://gear_test.json")
	ok(back.party.leader().gear == c.gear and back.iron == 0 and Gear.sheet(back.party.leader()) == Gear.sheet(c), "saved and loaded")
	Gear.strip(co, c)
	ok(co.stash.size() == 2 and c.gear.weapon == 2, "what they wore stays with the company")
	ok(Gear.sell(co, "mail") and co.gold == 140 - Gear.price("mail") + Gear.worth("mail"), "sold for half")
	# --- the Abyss: found things count only once they are carried out
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var made := {}
	for i in 400:
		L.begin(co)
		L.open_chest(co, 37, rng)
		for id in L.run(co).gear:
			made[id] = made.get(id, 0) + 1
		var had: int = co.stash.size()
		var found: int = L.run(co).gear.size()
		L.leave(co, i % 2 == 0)
		ok(co.stash.size() == had + (found if i % 2 == 0 else 0), "only what is carried out")
	ok(made.size() >= 18, "chests hold many things: %d" % made.size())
	var ranks := [0, 0, 0, 0]
	for id in made:
		ranks[Gear.ITEMS[id].rank] += made[id]
	print("400 chests: plain %d, fine %d, rare %d, relic %d" % ranks)
	co.stash = ["lantern"]
	Gear.wear(co, c, "t2", "lantern")
	L.begin(co)
	co.party.supplies.torches = 1
	L.light(co)
	ok(L.run(co).torch == L.TORCH + 6, "the lantern helps the torch")
	# --- how much it helps: one map fight with and without
	for dressed in [false, true]:
		var left := 0.0
		for i in 60:
			var c2 = CompanyS.found({"name": "T", "cls": Cfg.CLASSES.keys()[i % 17], "sex": "m"})
			for m in ["bertram", "anselm", "jun"]:
				c2.add_candidate(m)
			if dressed:
				for m in c2.party.members:
					c2.stash = [{"light": "quilted", "medium": "leather", "heavy": "mail"}[m.armour], "string"]
					Gear.wear(c2, m, "armour", c2.stash[0])
					Gear.wear(c2, m, "t1", "string")
					m.gear.weapon = 1
			var ru = Rules.new()
			ru.begin(c2.party, ["orc", "goblin", "goblin"], [], Skills.MAP_EASE)
			var guard := 0
			while ru.result() == "" and guard < 600:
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
			for u in ru.units:
				if not u.foe:
					left += float(maxi(0, u.hp)) / u.max_hp / 4.0
		print("health left after an orc and two goblins, %s: %d%%" % ["dressed" if dressed else "plain", 100.0 * left / 60.0])
	print("ALL PASSED (%d checks)" % n if bad == 0 else "%d FAILED" % bad)
	quit(0 if bad == 0 else 1)
