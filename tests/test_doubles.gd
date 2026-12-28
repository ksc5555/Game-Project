extends SceneTree
# Whoever we are, nobody we meet is of our class and sex, and the other one of the pair has a name of their own:
# no line that reaches the screen names the first one, or says she about a man.

const Cfg = preload("res://scripts/core/cfg.gd")
const CompanyS = preload("res://scripts/data/company.gd")
const D = preload("res://scripts/data/doubles.gd")
const Guild = preload("res://scripts/data/guild.gd")
const Laby = preload("res://scripts/data/labyrinth.gd")
const Quests = preload("res://scripts/data/quests.gd")
const M = preload("res://scripts/data/missions.gd")
var n := 0
var bad := 0


func ok(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
		print("FAIL ", what)


func _init() -> void:
	for cls in Cfg.CLASSES:
		for sex in ["m", "f"]:
			var co = CompanyS.found({"name": "Edda", "cls": cls, "sex": sex})
			for d in Cfg.CANDIDATES:
				if d.at == "village" or d.cls in ["lamplighter", "beadkeeper"]:      # (the villager is the hero then; the other two nobody can be)
					continue
				ok(d.cls != cls or co.sex_of(d.id) != sex, "%s %s meets %s" % [cls, sex, d.name])
				ok((D.name_of(co, d.id) == d.name) == (co.sex_of(d.id) == d.sex), "%s has a name of their own" % d.name)
				ok(co.add_candidate(d.id, true), "joins")
				var c = co.party.reserve[-1]
				ok(c.name == D.name_of(co, d.id) and not (c.cls == cls and c.sex == sex), "in the company too")
	var she = CompanyS.found({"name": "Edda", "cls": "runesmith", "sex": "f"})
	she.flags.merge({"stage": "act1", "ulric": true}, true)
	var said := str(D.tell(she, [Guild.SCENES.q_ulric_asks, Guild.SCENES.q_ulric_mulu, Guild.SCENES.q_ulric_alone, Laby.MARKS, Laby.ADVENTURERS[Laby.ULRIC], Laby.MULU, Laby.MULU_ASK, Laby.MISSING, Quests.all(she)]))
	ok("Mesfin, son of Tesfaye" in said and not "Mulu" in said, "a woman runesmith looks for Mesfin")
	var plain := said.replace("rat has her nest", "").replace("past her on tiptoe", "").replace("while she was asleep", "").replace("round her on", "").replace("When she rears", "")
	for w in [" she ", " She ", "She ", " her ", " her.", " her,", "Her ", " her?", " herself"]:
		ok(not w in plain, "no '%s' left: %s" % [w, plain.substr(maxi(0, plain.find(w) - 50), 100)])
	var he = CompanyS.found({"name": "Edda", "cls": "runesmith", "sex": "m"})
	ok("Mulu" in str(D.tell(he, Laby.MULU)) and he.sex_of("mulu") == "f", "a man still finds Mulu")
	var wall = CompanyS.found({"name": "Edda", "cls": "shieldbearer", "sex": "m"})
	var t := str(D.tell(wall, [Guild.QUESTS.tomas, M.TALES.mine, Quests.LOG.tomas]))
	ok("Hirut Haile" in t and not "Tekle" in t and not "He is" in t and not "He wants" in t, "a man with a shield meets Hirut")
	# an old save, from when she met herself
	she.add_candidate("mulu")
	var save: Dictionary = she.to_dict()
	for m in save.party.members:
		if m.id == "mulu":
			m.merge({"name": "Mulu", "sex": "f"}, true)
	var m = CompanyS.from_dict(save).party.find("mulu")
	ok(m.name == "Mesfin" and m.sex == "m", "an old save is put right")
	print("ALL PASSED (%d checks)" % n if bad == 0 else "FAILED: %d" % bad)
	quit(0 if bad == 0 else 1)
