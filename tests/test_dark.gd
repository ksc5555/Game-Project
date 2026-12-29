extends SceneTree
# Monsters that come out of the dark, room in the rows for whoever joins, and Shi Yue's beads.

const CompanyS = preload("res://scripts/data/company.gd")
const Rules = preload("res://scripts/battle/rules.gd")
const Skills = preload("res://scripts/data/skills.gd")
const L = preload("res://scripts/data/labyrinth.gd")
var n := 0
var bad := 0


func ok(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
		print("FAIL ", what)


# How many came in twelve rounds in which nobody is hurt.
func _night(dark: bool, who: Array, foes := ["rat", "dreg"]) -> Array:
	var co = CompanyS.found({"name": "T", "cls": "archer", "sex": "m"})
	var r = Rules.new()
	r.begin(co.party, foes, [])
	r.snuffed = dark
	r.prowlers = who
	while r.round_no < 13:
		var before: int = r.came.size()
		var u: Dictionary = r.next()
		if r.came.size() > before:
			ok(r.round_no >= 2, "nobody comes in the first round")
			ok(not r.order.any(func(x): return is_same(r.joined[-1], x)) and not is_same(r.joined[-1], u), "whoever comes acts from the next round on")
	ok(r.joined.size() == r.came.size(), "the battle hears of each of them")
	ok(r.living(true).size() == foes.size() + r.came.size() and r.living(true).size() <= Rules.PACK, "there is room for them")
	return r.came


func _init() -> void:
	seed(5)
	var all := 0
	for i in 60:
		all += _night(true, ["dreg", "face"]).size()
		ok(_night(true, ["dreg"]).size() <= Rules.PROWL_MOST, "never more than two")
		ok(_night(false, ["dreg"]).is_empty(), "the torch keeps them away")
		ok(_night(true, []).is_empty(), "only in the Abyss, and never beside a boss")
		ok(_night(true, ["dreg"], ["rat", "rat", "rat", "rat"]).is_empty(), "four are enough")
	ok(all > 80, "in the dark they do come: %d in 60 long fights" % all)
	ok(L.PROWLERS.size() == L.WANDERERS.size(), "a list for each floor")
	for f in L.PROWLERS:
		for id in f:
			ok(Skills.FOES.has(id), id)

	# ---- room in the rows
	for t in [[["isolde", "anselm", "jun", "bertram"], "feldor", "front"], [["isolde", "bertram"], "feldor", "back"], [["bertram", "yue", "isolde"], "tomas", "back"], [["bertram", "isolde"], "tomas", "front"]]:
		var co = CompanyS.found({"name": "T", "cls": "oathsworn", "sex": "m"})
		for id in t[0]:
			ok(co.add_candidate(id), id)
		var r = Rules.new()
		r.begin(co.party, ["orc"], [t[1]])
		var us: Array = r.living(false)
		ok(us.size() == t[0].size() + 2, "everybody is there")
		ok(us.filter(func(u): return u.id == t[1])[0].row == t[2], "%s stands in the %s" % [t[1], t[2]])
		ok(us.filter(func(u): return u.row == "back").size() <= 3 and us.filter(func(u): return u.row == "front").size() <= 3, "three in a row at most")
		var rows: Array = us.map(func(u): return u.row)
		ok(rows.rfind("front") < rows.find("back") or not "back" in rows, "the front row stands in front")
	var co = CompanyS.found({"name": "T", "cls": "archer", "sex": "m"})
	for id in ["isolde", "anselm", "jun"]:
		co.add_candidate(id)
	ok(co.party.in_row("back").size() == 3 and co.party.in_row("front").size() == 1, "the fourth one finds room in front")
	co.party.toggle_row(co.party.in_row("front")[0])
	ok(co.party.in_row("back").size() == 4, "but the player may still put four in the back")
	# ---- stress: each square, and by the second without a torch
	for f in 3:
		ok(L.SQUARE_MIND.bright[f] < L.SQUARE_MIND.low[f] and L.SQUARE_MIND.low[f] < L.SQUARE_MIND.dark[f], "the less light, the more stress")
	await process_frame
	var main = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(main)
	await process_frame
	main.menu.hide()
	paused = false
	var c = CompanyS.found({"name": "T", "cls": "archer", "sex": "m"})
	c.flags.merge({"stage": "act1", "queen": true, "lessons": ["skip"]}, true)
	main.company = c
	L.begin(c)
	main._below(L.START, -1)
	await process_frame
	var v = main.screen
	if v.talk.talking:
		v.talk.close()
	var who = c.party.leader()
	who.mind = who.max_mind()
	L.run(c).torch = 0
	for k in 100:                       # ten seconds
		v._fear(0.1)
	ok(who.max_mind() - who.mind == int(10.0 / L.DARK_EVERY) * L.DARK_MIND, "ten seconds in the dark: %d" % (who.max_mind() - who.mind))
	# ---- the room sinks into the dark, square by square
	var last := [-1.0, 9999.0]
	for k in range(L.TORCH, -1, -1):
		L.run(c).torch = k
		v._left = -1.0
		v._shine()
		var see := [float(v._veil.material.get_shader_parameter("amount")), L.left(c)]
		ok(see[0] > last[0] and see[1] < last[1], "darker with %d squares left" % k)
		last = see
	L.run(c).torch = 9
	var before: int = who.mind
	for k in 100:
		v._fear(0.1)
	ok(who.mind == before, "by torchlight the seconds cost nothing")
	print("%d checks, %d wrong: %s" % [n, bad, "ALL PASSED" if bad == 0 else "FAILED"])
	quit(1 if bad else 0)
