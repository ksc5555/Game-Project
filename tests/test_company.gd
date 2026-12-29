extends SceneTree
# godot --headless --path . --script tests/test_company.gd
# Checks the shared character and party rules against the GDD (Rev 146): races and classes,
# magic pools, injuries, needs and rations, the roster limits, and a save / load round trip.
# Prints every failed check and "ALL PASSED" or "FAILED n" at the end.

const Cfg = preload("res://scripts/core/cfg.gd")
const CharS = preload("res://scripts/data/character_data.gd")
const Camp = preload("res://scripts/data/camp.gd")
const Gear = preload("res://scripts/data/gear.gd")
const CompanyS = preload("res://scripts/data/company.gd")

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL  ", what)


############################################ Tests ############################################

# Nobody in the capital looks like somebody else there, whoever the hero is.
func _no_twins() -> void:
	const City = preload("res://scripts/data/city.gd")
	var places: Array = City.PARTS.map(func(p): return p.place)
	for cls in Cfg.CLASSES.keys().filter(func(c): return not c in ["lamplighter", "beadkeeper", "forgepriest"]):      # (no hero can be one)
		for sex in ["m", "f"]:
			var co = CompanyS.found({"name": "Edda", "cls": cls, "sex": sex})
			var seen: Array = [co.party.leader().look()]
			for id in City.PEOPLE:
				var d: Dictionary = City.PEOPLE[id]
				if d.has("deed") and not d.deed in co.flags.get("deeds", []):      # only there after what we did; somebody else stays away then
					continue
				if not d.has("x") or d.has("home") and Cfg.CANDIDATES.any(func(c): return c.id == id and c.cls == cls):
					continue
				var file: String = City.person(co, id).file if d.has("file") else ""
				if file == "":
					for c in Cfg.CANDIDATES:
						if c.id == id:
							file = Cfg.look(c.cls, co.sex_of(id))
				ok(not file in seen and ResourceLoader.exists(file), "%s %s: %s looks like somebody else: %s" % [cls, sex, id, file])
				seen.append(file)
			for p in places:
				for c in City.CROWD.get(p, []):
					if City.is_out(co, c[0]):
						continue
					var file: String = (City.DIR if "/" in c[0] else City.FOLK) + c[0] + ".png"
					ok(not file in seen and ResourceLoader.exists(file), "twice in the capital: " + file)
					seen.append(file)
	var me = CompanyS.found({"name": "Edda", "cls": "archer", "sex": "f"})
	ok(City.person(me, "maren").name == "Oisin" and "Oisin" in City.person(me, "maren").first[0], "Aisling is Oisin then")
	me = CompanyS.found({"name": "Edda", "cls": "monk", "sex": "f"})
	me.add_candidate("yue")
	ok(me.party.find("yue").sex == "f" and me.party.find("yue").cls == "beadkeeper", "Shi Yue stays Shi Yue: nobody else looks like her")


func _init() -> void:
	_no_twins()
	_races_and_classes()
	_names()
	_heights()
	_injuries()
	_needs()
	_roster()
	_rite()
	_save_round_trip()
	var hungry = CompanyS.found({"name": "T", "cls": "monk", "sex": "m"}).party
	ok(hungry.burden("hunger") == "" and hungry.burden("stress") == "", "nothing weighs on them at first")
	hungry.needs.hunger = 2.0
	ok(hungry.burden("hunger") == "Hungry: 15% less damage, 15% less Stamina.", "what hunger does: " + hungry.burden("hunger"))
	for n in Cfg.NEED_ORDER:
		for st in [1, 2]:
			ok(hungry.effects(n, st).size() == Cfg.NEED_EFFECTS[n][st].size() - (1 if Cfg.NEED_EFFECTS[n][st].has("mana_regen") else 0), "everything is said: %s %d" % [n, st])
	# ---- what to do and buy next ----
	var Advice = load("res://scripts/data/advice.gd")
	var co = CompanyS.found({"name": "T", "cls": "monk", "sex": "m"})
	co.flags["stage"] = "act1"
	ok(Advice.city(co).part == 4, "first the queen")
	co.flags["queen"] = true
	ok(Advice.city(co).id == "master", "then the guild")
	co.flags["met"] = ["master"]
	ok(Advice.city(co).id == "quests" and "board" in Advice.city(co).words, "take a job from the board")
	co.flags["bounties"] = [{"id": "goblins", "got": {}}]
	ok(Advice.city(co).id == "west_gate" and Advice.place(co) == "meadow", "then out of the gate")
	co.flags["bounties"] = [{"id": "goblins", "got": {"goblin": 99}}]
	ok(Advice.city(co).id == "master" and Advice.city(co).flag == "Hand in", "a finished job: to Hale")
	co.flags["bounties"] = [{"id": "goblins", "got": {}}]
	co.party.supplies.rations = 0
	co.gold = 50
	ok(Advice.need(co, "rations") == 2 and Advice.city(co).id == "nell", "without food: buy some first")
	co.gold = 0
	ok(Advice.city(co).id == "west_gate", "without gold nobody is sent shopping")
	for k in Cfg.START_SUPPLIES:
		ok(Advice.ICONS.has(k) and Advice.USES.has(k) and Advice.USES[k].length() <= 40, "%s is explained in a few words" % k)
	co.gold = 500
	var best: String = Advice.best_buy(co)
	ok(best != "" and Advice.gain(co.party.leader(), best) > 0, "the best buy helps somebody: " + best)
	co.stash.append(best)
	ok(Advice.best_buy(co) != best, "never the same one twice")
	await process_frame
	var shop = load("res://scripts/ui/shop.gd").new()
	root.add_child(shop)
	shop.open(co, "nell")
	ok(shop.goods[shop.pick][0] == "rations", "the shop starts on what is needed most")
	shop.buy()
	ok(co.gold == 495 and int(co.party.supplies.rations) == 5, "bought")
	shop.ask()
	ok(co.gold == 495, "asked first, nothing is spent yet")
	shop.get_child(-1).answer(false)
	ok(co.gold == 495, "no means no")
	shop.ask()
	shop.get_child(-1).answer(true)
	ok(co.gold == 490, "yes means yes")
	co.party.supplies.rations = 5
	co.gold = 0
	ok(not shop.buy() and int(co.party.supplies.rations) == 5, "no gold, no goods")
	shop.close()
	co.gold = 500
	co.stash.clear()
	var smith = load("res://scripts/ui/gear_screen.gd").new()
	root.add_child(smith)
	smith.open(co, true)
	var want: String = smith.list[smith.pick].id
	var worn: String = co.party.leader().gear.armour
	smith.ask()
	ok(co.gold == 500, "the smith asks too")
	smith.get_child(-1).answer(true)
	ok(want in co.stash and co.gold == 500 - Gear.price(want), "bought: it is in the bag")
	smith.get_child(-1).answer(true)
	ok(co.party.leader().gear.armour == want, "and worn at once")
	ok(worn == "" or worn in co.stash, "the old armour is in the bag: " + worn)
	smith.close()
	print("ALL PASSED (%d checks)" % checks if fails == 0 else "FAILED %d of %d" % [fails, checks])
	quit(1 if fails > 0 else 0)


func _races_and_classes() -> void:
	# Sixteen classes, each belonging to exactly one race (GDD 2.3), each with a full card.
	var seen := {}
	for r in Cfg.RACE_ORDER:
		for c in Cfg.RACES[r].classes:
			ok(not seen.has(c), "%s belongs to one race" % c)
			seen[c] = true
			ok(Cfg.CLASSES[c].race == r, "%s knows its race" % c)
			for f in ["text", "fight", "weapon", "trait"]:
				ok(str(Cfg.CLASSES[c][f]) != "", "%s card has %s" % [c, f])
			for sx in Cfg.SEXES:
				var ch = CharS.make("t", "T", c, sx)
				ok(ch.race == r and ch.max_hp() > 0 and ch.max_mind() > 0 and ch.power() > 0 and ch.defence() > 0, "%s works" % c)
				ok(ResourceLoader.exists(ch.look()), "%s %s has a sprite" % [c, sx])
				ok((ch.magic_pool() == "") == (ch.max_magic() == 0), "%s magic pool" % c)
	ok(seen.size() == 16 and Cfg.CLASSES.size() == 19 and not "lamplighter" in seen and not "beadkeeper" in seen and not "forgepriest" in seen, "sixteen classes to pick, the lamplighter, and the forge priest for later")
	var priest = CharS.from_dict(CharS.make("t", "T", "forgepriest", "f").to_dict())
	ok(priest.cls == "forgepriest" and priest.max_hp() > 0 and ResourceLoader.exists(priest.look()), "an old save with a forge priest still loads")
	# Lowlanders get one free point; nobody else does.
	var o = CharS.make("t", "T", "oathsworn", "m", "str")
	ok(o.attrs.str == Cfg.ATTR_BASE + Cfg.CLASS_MAIN_BONUS + Cfg.FREE_POINT, "the free point adds to Strength")
	var old: Dictionary = o.to_dict()          # a save from before the seven attributes
	old.merge({"attrs": {"str": 9.0, "vit": 9.0, "agi": 6.0, "int": 5.0, "wil": 5.0, "lck": 5.0}, "gift": "str", "level": 6.0, "points": 1.0, "hp": 999.0}, true)
	var now = CharS.from_dict(old)
	ok(now.attrs == CharS.start_attrs("oathsworn", "str") and now.points == 10 and now.hp == now.max_hp(), "an old save gets every point back")
	var a = CharS.make("t", "T", "archer", "f", "dex")
	ok(a.gift == "" and a.attrs.dex == Cfg.ATTR_BASE + Cfg.CLASS_MAIN_BONUS, "Sylvans get no free point")
	ok(a.attrs.end == Cfg.ATTR_BASE - 2, "Sylvan Endurance -2")
	# Magic (GDD 3.2): no Mana for Mountain Dwellers, only Qi for Beastfolk.
	for c in {"arcanist": "mana", "tidecaller": "mana", "dawnpriest": "faith", "druid": "faith", "forgepriest": "faith",
			"runesmith": "", "talisman": "qi", "oathsworn": "", "monk": ""}.keys():
		var want: String = {"arcanist": "mana", "tidecaller": "mana", "dawnpriest": "faith", "druid": "faith", "forgepriest": "faith",
			"runesmith": "", "talisman": "qi", "oathsworn": "", "monk": ""}[c]
		ok(CharS.make("t", "T", c, "m").magic_pool() == want, "%s uses the right pool" % c)


func _injuries() -> void:
	var c = CharS.make("t", "T", "oathsworn", "m")
	var full: int = c.max_hp()
	c.injure("body")
	ok(c.max_hp() < full and c.hp <= c.max_hp(), "body wound lowers max health and clamps health")
	var untreated: int = c.max_hp()
	ok(c.treat() == 1 and c.max_hp() > untreated and c.max_hp() < full, "offset wound is smaller")
	c.mend()
	ok(c.max_hp() == full, "cathedral mends")
	c.injure("arm")
	ok(c.has_flag("no_shield") and c.power() < CharS.make("u", "U", "oathsworn", "m").power(), "arm wound: no shield, weaker")
	ok(not c.injure("meridian"), "Lowlanders have no meridians")
	var b = CharS.make("t", "T", "talisman", "m")
	var qi: int = b.max_magic()
	ok(b.injure("meridian") and b.max_magic() < qi, "meridian wound drains Qi")
	var m = CharS.make("t", "T", "arcanist", "m")
	var mana: int = m.max_magic()
	m.injure("head")
	ok(m.max_magic() < mana, "head wound cuts Mana")
	# Mind: Sylvans lose it more slowly.
	var h = CharS.make("t", "T", "alchemist", "m")
	var e = CharS.make("t", "T", "arcanist", "m")
	var h0: int = h.mind
	var e0: int = e.mind
	h.lose_mind(20)
	e.lose_mind(20)
	ok(h0 - h.mind == 20 and e0 - e.mind < 20, "Sylvans lose Mind more slowly")


func _needs() -> void:
	var co = CompanyS.found({"name": "L", "cls": "oathsworn", "sex": "m"})
	co.add_candidate("jun")
	co.add_candidate("anselm")
	var p = co.party
	ok(p.ration_cost() == 3, "three people eat three rations a road")
	var r0: int = p.supplies.rations
	p.road()
	ok(p.supplies.rations == r0 - 3, "a road costs a ration each")
	ok(p.stage("hunger") == 0, "fed party stays fed")
	p.supplies.rations = 0
	p.road()
	p.road()
	ok(p.stage("hunger") == 1, "two roads without food: hungry")
	p.road()
	p.road()
	ok(p.stage("hunger") == 2, "four roads without food: starving")
	var hp0: int = p.leader().hp
	p.road()
	ok(p.leader().hp < hp0 and p.leader().hp >= 1, "starving drains health but never kills")
	ok(p.need_mult("phys_dmg") < 1.0, "hunger weakens attacks")
	p.supplies.rations = 10
	_night()
	# Beastfolk eat more.
	var co2 = CompanyS.found({"name": "B", "cls": "monk", "sex": "m"})
	ok(co2.party.ration_cost() == 2, "a beastfolk eats 1.5 rations, rounded up")
	# Medicine treats one wounded person each.
	p.leader().injure("leg")
	p.supplies.medicine = 1
	var bottles := int(p.supplies.medicine)
	p.leader().hp = 5
	ok(p.use_medicine(p.leader()) == 25 and p.leader().hp == 30 and p.leader().injuries.leg == "offset" and int(p.supplies.medicine) == bottles - 1, "medicine outside a fight heals 25 and offsets a wound")
	p.leader().hp = p.leader().max_hp()
	ok(not p.needs_medicine(p.leader()) and p.use_medicine(p.leader()) == 0 and int(p.supplies.medicine) == bottles - 1, "nobody wastes a bottle on the healthy")


# A night by the fire: food, healing, the tasks, the risk and the talks.
func _night() -> void:
	var co = CompanyS.found({"name": "N", "cls": "oathsworn", "sex": "m"})
	for id in ["anselm", "jun", "isolde"]:
		co.add_candidate(id)
	var p = co.party
	p.supplies.rations = 10
	p.supplies.camp_kits = 1
	p.needs = {"hunger": 2.0, "thirst": 2.0, "tiredness": 2.0}
	for c in p.living():
		c.hp = 1
		c.lose_mind(1000)
	p.find("jun").injure("leg")
	var jobs := {p.leader().id: "sharpen", "anselm": "tend", "jun": "watch", "isolde": "cook"}
	var lines: Array = Camp.night(co, jobs, "big", true)
	ok(p.stage("tiredness") == 0 and p.stage("hunger") == 0 and p.stage("thirst") == 0, "a camp meets basic needs")
	ok(int(p.supplies.camp_kits) == 0 and int(p.supplies.rations) == 10 - p.ration_cost(), "a camp costs a kit and a meal")
	ok(lines.size() == 3 and p.find("jun").injuries.leg == "offset", "tasks are told, wounds are bandaged")
	ok(p.living().all(func(c): return c.hp > 1 and c.mind > 0), "everyone heals and calms down")
	ok(is_equal_approx(co.flags.edge, 0.14), "an oathsworn sharpens well")
	ok(Camp.risk(jobs, p, "big", 2, false) == 0.0 and Camp.risk({}, p, "low", 0, true) == 0.0, "a hunter on watch, or walls of our own: no attack")
	ok(Camp.risk({}, p, "big", 2, false) > Camp.risk({}, p, "low", 2, false) and Camp.risk({"anselm": "watch"}, p, "big", 2, false) < Camp.risk({}, p, "big", 2, false), "fire is seen, a watch helps")
	for cls in Cfg.CLASSES:
		ok(Camp.TASKS.values().any(func(t): return cls in t.good), cls + " is good at something")
	var told := 0
	while told < 50 and not Camp.talk(co).is_empty():
		Camp.heard(co, Camp.talk(co).id)
		told += 1
	ok(told == 6, "three companions, two talks each")
	for d in Cfg.CANDIDATES:
		ok(Camp.TALKS.has(d.id), d.name + " has something to say")


# The people of the city stand as tall as their race should (Cfg.DRAWN_AT), hats and packs aside.
func _heights() -> void:
	var tall := {"frog_a": [55, 60], "frog_b": [55, 60], "gecko": [54, 60], "adv_scout_a": [58, 63], "brunna": [55, 60], "adv_tunneller_a": [58, 64],
		"rabbit_a": [58, 64], "man_a": [60, 68], "queen": [60, 68], "guildmaster": [60, 68], "adv_duellist_b": [65, 75], "adv_boar_a": [68, 74]}
	for n in tall:
		var h: float = load("res://assets/sprites/characters/city/%s.png" % n).get_image().get_used_rect().size.y * float(Cfg.DRAWN_AT.get(n, 1.0))
		ok(h >= tall[n][0] and h <= tall[n][1], "%s is as tall as their race (%.0f)" % [n, h])


# Everyone has a default name of their own people.
func _names() -> void:
	for r in Cfg.RACE_ORDER:
		ok(Cfg.DEFAULT_NAMES.has(r) and Cfg.DEFAULT_NAMES[r].m.length() <= Cfg.NAME_MAX and Cfg.DEFAULT_NAMES[r].f.length() <= Cfg.NAME_MAX, r + " has default names")


# The cathedral's rite: sure once, dearer and riskier each time, and then ash.
func _rite() -> void:
	var co = CompanyS.found({"name": "L", "cls": "arcanist", "sex": "f"})
	co.add_candidate("bertram")
	co.gold = 200
	var b = co.party.find("bertram")
	b.injure("arm") if Cfg.INJURY_NAMES.has("arm") else null
	b.die()
	ok(co.party.living().size() == 1 and co.rite_odds(b) == 100, "the first time is sure")
	ok(co.rite(b, 99.9) and b.alive() and b.hp > 0 and b.hp < b.max_hp() and b.injuries.is_empty(), "called back, whole but weak")
	ok(co.gold == 200 - Cfg.RITE_GOLD and co.rite_cost(b) == Cfg.RITE_GOLD + Cfg.RITE_MORE and co.rite_odds(b) == Cfg.RITE_ODDS[1], "dearer and riskier now")
	co.rite(b, 0.0)
	ok(co.gold == 200 - Cfg.RITE_GOLD and b.debts == 1, "the living are not called back again")
	b.die()
	var again = CompanyS.from_dict(JSON.parse_string(JSON.stringify(co.to_dict())))
	ok(again.party.the_dead().size() == 1 and again.party.find("bertram").debts == 1, "the dead and their debts are saved")
	b.gear.t1 = Gear.ITEMS.keys()[-1]
	var purse: int = co.gold
	ok(not co.rite(b, 99.9) and co.party.find("bertram") == null and co.is_ash("bertram") and co.stash.size() == 1, "ash: gone, only their things are left")
	ok(co.gold == purse, "nothing is paid when the grave refuses")


func _roster() -> void:
	var co = CompanyS.found({"name": "L", "cls": "arcanist", "sex": "f"})
	for d in Cfg.CANDIDATES:
		co.add_candidate(d.id)
	ok(co.party.members.size() == Cfg.PARTY_MAX, "party stops at five")
	ok(co.party.leader().is_leader and co.party.leader().look().ends_with("arcanist_f.png"), "leader wears the class sprite")
	ok(co.party.row_of(co.party.find("bertram")) == "front" and co.party.row_of(co.party.find("jun")) == "back", "default rows")
	var a = co.party.find("bertram")
	var b = co.party.find("isolde")
	var c = co.party.find("jun")
	ok(co.party.to_reserve(a) and co.party.to_reserve(b), "two to the reserve")
	ok(not co.party.to_reserve(co.party.leader()), "the leader never waits at the guild")
	a.gear.weapon = 2
	co.party.leader().level = 6
	var saved = CompanyS.from_dict(JSON.parse_string(JSON.stringify(co.to_dict())))
	ok(saved.party.reserve.size() == 2 and saved.party.find("bertram").gear.weapon == 2, "who waits is saved with their things")
	ok(co.add_candidate("yue", true) and co.party.reserve.size() == 3 and co.party.find("yue").level == 1, "joins with a full party: waits at the guild, at level 1")
	ok(not co.party.remove(co.party.leader()), "the leader can never be dismissed")
	ok(co.call_in(a) and a.level == 1 and a.gear.weapon == 2, "back from the guild, no stronger, with their things")


func _save_round_trip() -> void:
	var path := "user://test_save.json"
	var co = CompanyS.found({"name": "Wren", "cls": "archer", "sex": "f", "gift": "dex"})
	co.add_candidate("maren")
	co.party.find("maren").injure("arm")
	co.party.road()
	co.gold = 33
	co.flags["discovery"] = "runes"
	ok(co.save(path), "saved")
	var back = CompanyS.load_saved(path)
	ok(back != null, "loaded")
	if back == null:
		return
	ok(JSON.stringify(back.to_dict()) == JSON.stringify(co.to_dict()), "save round trip is exact")
	ok(back.party.find("maren").injuries.arm == "untreated", "injury survives the save")
	ok(back.party.find("maren").max_hp() == co.party.find("maren").max_hp(), "maximums match after loading")
	# A broken save falls back to the one before it, and a broken one never becomes the backup.
	co.gold = 44
	ok(co.save(path) and CompanyS.load_saved(path).gold == 44, "saved over the old one")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("{ \"party\": half a sa")
	f.close()
	back = CompanyS.load_saved(path)
	ok(back != null and back.gold == 33, "a broken save is replaced by its backup")
	ok(co.save(path) and CompanyS._read(path + ".bak").gold == 33, "the broken file did not replace the backup")
	ok(not FileAccess.file_exists(path + ".new"), "no leftovers")
	for x in [path, path + ".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(x))
	ok(CompanyS.load_saved(path) == null, "a deleted save stays deleted")
	# Three slots that do not touch each other.
	CompanyS.base = "user://test_slots.json"     # never the real saves
	var was: int = CompanyS.slot
	for n in range(1, Cfg.SAVE_SLOTS + 1):
		CompanyS.slot = n
		co.gold = 100 + n
		ok(co.save(), "slot %d saves" % n)
	for n in range(1, Cfg.SAVE_SLOTS + 1):
		CompanyS.slot = n
		ok(CompanyS.load_saved().gold == 100 + n and "Wren, Archer" in CompanyS.load_saved().summary(), "slot %d keeps its own company" % n)
	ok(CompanyS.used_slots().size() == Cfg.SAVE_SLOTS, "all slots are found")
	CompanyS.slot = 2
	ok(co.save(), "a second save, so that there is a backup")
	CompanyS.delete_slot(2)
	ok(not 2 in CompanyS.used_slots() and CompanyS.load_saved() == null and not FileAccess.file_exists(CompanyS.slot_path(2) + ".bak"), "a deleted slot is empty, backup too")
	ok(CompanyS.used_slots().size() == Cfg.SAVE_SLOTS - 1, "the other slots are untouched")
	for n in range(1, Cfg.SAVE_SLOTS + 1):
		CompanyS.delete_slot(n)
	CompanyS.slot = was
	CompanyS.base = Cfg.SAVE_PATH
