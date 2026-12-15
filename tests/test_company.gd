extends SceneTree
# godot --headless --path . --script tests/test_company.gd
# Checks the shared character and party rules against the GDD (Rev 25): races and classes,
# magic pools, injuries, needs and rations, the roster limits, and a save / load round trip.
# Prints every failed check and "ALL PASSED" or "FAILED n" at the end.

const Cfg = preload("res://scripts/core/cfg.gd")
const CharS = preload("res://scripts/data/character_data.gd")
const CompanyS = preload("res://scripts/data/company.gd")

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL  ", what)


############################################ Tests ############################################

func _init() -> void:
	_races_and_classes()
	_injuries()
	_needs()
	_roster()
	_save_round_trip()
	print("ALL PASSED (%d checks)" % checks if fails == 0 else "FAILED %d of %d" % [fails, checks])
	quit(1 if fails > 0 else 0)


func _races_and_classes() -> void:
	# Every race x class can be made, and has its own class name (GDD 3.4).
	for r in Cfg.RACE_ORDER:
		for c in Cfg.CLASS_ORDER:
			var ch = CharS.make("t", "T", r, c, "", "m", "light")
			ok(ch.max_hp() > 0 and ch.max_mind() > 0, "%s %s has health and Mind" % [r, c])
			ok(ch.class_title() == Cfg.CLASSES[c].names[r], "%s %s title" % [r, c])
	var soldier = CharS.make("t", "T", "human", "warrior", "", "m", "light", "str")
	ok(soldier.class_title() == "Soldier", "human warrior is a Soldier")
	ok(soldier.attrs.str == Cfg.ATTR_BASE + Cfg.CLASS_MAIN_BONUS + Cfg.HUMAN_GIFT, "human gift adds to Strength")
	ok(soldier.magic_pool() == "" and soldier.max_magic() == 0, "warriors use Stamina only")
	# Magic pools (GDD 4.2): dwarves have no Mana, beastfolk use Qi for everything.
	ok(CharS.make("t", "T", "human", "mage", "", "m", "light").magic_pool() == "mana", "human mage uses Mana")
	ok(CharS.make("t", "T", "dwarf", "mage", "", "m", "light").magic_pool() == "faith", "dwarf Runesmith uses Faith")
	ok(CharS.make("t", "T", "beastfolk", "priest", "", "m", "light").magic_pool() == "qi", "beastfolk Monk uses Qi")
	ok(CharS.make("t", "T", "beastfolk", "mage", "", "m", "light").magic_pool() == "qi", "beastfolk Talisman uses Qi")
	ok(CharS.make("t", "T", "human", "priest", "", "m", "light").magic_pool() == "faith", "human Cleric uses Faith")
	# Race bonuses and signature classes.
	var elf = CharS.make("t", "T", "elf", "ranger", "", "f", "light")
	ok(elf.is_signature() and elf.attrs.agi == Cfg.ATTR_BASE + Cfg.CLASS_MAIN_BONUS + Cfg.SIGNATURE_BONUS, "elf Archer signature bonus")
	ok(elf.attrs.vit == Cfg.ATTR_BASE - 2, "elf Vitality -2")
	# Nameless adventurers show only race and class (GDD 3.6).
	var nameless = CharS.make("t", "Nobody", "human", "ranger", "", "m", "light", "", "nameless")
	ok(nameless.title() == "Human Scout", "nameless title is race and class")
	# Sprite sheets: human kits point at sheets that exist.
	for k in Cfg.KITS:
		ok(Cfg.KITS[k].sheet in Cfg.SHEET_CLASSES, "kit %s has a sheet" % k)


func _injuries() -> void:
	var c = CharS.make("t", "T", "human", "warrior", "sword", "m", "light")
	var full: int = c.max_hp()
	c.injure("body")
	ok(c.max_hp() < full and c.hp <= c.max_hp(), "body wound lowers max health and clamps health")
	var untreated: int = c.max_hp()
	ok(c.treat() == 1 and c.max_hp() > untreated and c.max_hp() < full, "offset wound is smaller")
	c.mend()
	ok(c.max_hp() == full, "cathedral mends")
	c.injure("arm")
	ok(c.has_flag("no_shield") and c.attack() < CharS.make("u", "U", "human", "warrior", "sword", "m", "light").attack(), "arm wound: no shield, weaker")
	ok(not c.injure("meridian"), "humans have no meridians")
	var b = CharS.make("t", "T", "beastfolk", "priest", "", "m", "light")
	var qi: int = b.max_magic()
	ok(b.injure("meridian") and b.max_magic() < qi, "meridian wound drains Qi")
	var m = CharS.make("t", "T", "human", "mage", "", "m", "light")
	var mana: int = m.max_magic()
	m.injure("head")
	ok(m.max_magic() < mana, "head wound cuts Mana")
	# Mind: elves lose it more slowly.
	var h = CharS.make("t", "T", "human", "mage", "", "m", "light")
	var e = CharS.make("t", "T", "elf", "mage", "", "m", "light")
	var h0: int = h.mind
	var e0: int = e.mind
	h.lose_mind(20)
	e.lose_mind(20)
	ok(h0 - h.mind == 20 and e0 - e.mind < 20, "elves lose Mind more slowly")


func _needs() -> void:
	var co = CompanyS.found({"name": "L", "cls": "warrior", "kit": "sword", "sex": "m", "preset": "light"})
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
	ok(p.camp() and p.stage("tiredness") == 0 and p.stage("hunger") == 0, "camp meets basic needs")
	ok(not p.camp(), "no camp without a camp kit")
	# Beastfolk eat more.
	var co2 = CompanyS.found({"name": "B", "race": "beastfolk", "cls": "warrior", "sex": "m", "preset": "light"})
	ok(co2.party.ration_cost() == 2, "a beastfolk eats 1.5 rations, rounded up")
	# Medicine treats one wounded person each.
	p.leader().injure("leg")
	p.supplies.medicine = 1
	ok(p.treat_wounded() == 1 and p.leader().injuries.leg == "offset", "medicine offsets a wound")


func _roster() -> void:
	var co = CompanyS.found({"name": "L", "cls": "mage", "sex": "f", "preset": "dark"})
	for d in Cfg.CANDIDATES:
		co.add_candidate(d.id)
	ok(co.party.members.size() == Cfg.PARTY_MAX, "party stops at six")
	ok(co.party.leader().is_leader and co.party.leader().sheet().begins_with("hero_"), "leader wears the hero sheet")
	ok(co.party.row_of(co.party.find("bertram")) == "front" and co.party.row_of(co.party.find("jun")) == "back", "default rows")
	var a = co.party.find("bertram")
	var b = co.party.find("maren")
	var c = co.party.find("jun")
	ok(co.party.to_reserve(a) and co.party.to_reserve(b), "two to the reserve")
	ok(not co.party.to_reserve(c), "reserve holds only two")
	ok(not co.party.remove(co.party.leader()), "the leader can never be dismissed")
	ok(co.party.from_reserve(a), "back from the reserve")


func _save_round_trip() -> void:
	var path := "user://test_save.json"
	var co = CompanyS.found({"name": "Wren", "cls": "ranger", "sex": "f", "preset": "asian", "gift": "agi"})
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
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
