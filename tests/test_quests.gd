extends SceneTree
# The quest page: every quest follows what really happened, step by step, from the village to the end.
#   godot --headless --path . --script tests/test_quests.gd

const CompanyS = preload("res://scripts/data/company.gd")
const Q = preload("res://scripts/data/quests.gd")
const LogS = preload("res://scripts/ui/quest_log.gd")
const Cfg = preload("res://scripts/core/cfg.gd")
var M = Q.M
var bad := 0
var n := 0


func ok(v: bool, what: String) -> void:
	n += 1
	if not v:
		bad += 1
		print("FAIL ", what)


func _init() -> void:
	_go()


func one(co, name: String) -> Dictionary:
	for q in Q.all(co):
		if q.name == name:
			return q
	return {}


func check(co, when: String) -> void:
	for q in Q.all(co):
		ok(q.group in Q.GROUPS and q.name != "" and q.about != "", when + ": " + q.name)
		ok(q.got <= q.need and (q.group == "done") == Q.now(q).is_empty(), when + ": done or not, " + q.name)
		ok(q.steps.filter(func(s): return not s[1]).size() <= (1 if q.group != "bounty" else 9), when + ": only the next step, " + q.name)
		for s in q.steps:
			ok(s[2] == "" or M.NODES.has(s[2]), when + ": the place exists, " + s[0])


func _go() -> void:
	await process_frame
	var co = CompanyS.found({"name": "T", "cls": "oathsworn", "sex": "m"})
	var f: Dictionary = co.flags
	for s in ["village", "forest", "warning", "raid", "stand", "black", "again", "trek", "city"]:
		f["stage"] = s
		check(co, s)
		ok(Q.all(co).size() == (1 if s in ["village", "forest", "trek", "city"] else 0), s + ": one quest or none")
	f["stage"] = "act1"
	check(co, "arrived")
	ok("queen" in Q.now(one(co, "Take back our home"))[0], "first the queen")
	f["queen"] = true
	ok("jobs board" in Q.now(one(co, "Take back our home"))[0], "then a job from the guild")
	f["bounties"] = [{"id": "goblins", "got": {}}]
	ok(Q.now(one(co, "Take back our home"))[2] == "meadow", "then the fields")
	f["bounties"] = []
	ok(one(co, "The Last Wall").is_empty(), "nobody knows Tekle yet")

	# ---- a contract, from the board to the pay ----
	var c := "The chapel on the road"
	ok(one(co, c).group == "open", "it hangs on the board")
	f["contract"] = "chapel"
	f["contract_won"] = false
	ok(one(co, c).group == "quest" and one(co, c).got == 1 and Q.now(one(co, c))[2] == "chapel", "taken")
	f["contract_won"] = true
	ok(one(co, c).got == 2, "won, not paid")
	f["contract"] = ""
	f["contracts_done"] = ["chapel"]
	ok(one(co, c).group == "done", "paid")

	# ---- the people who ask ----
	f["met"] = f.get("met", []) + ["tomas", "yue", "feldor"]
	ok(one(co, "The Last Wall").group == "open", "Tekle has asked")
	f["guild_on"] = ["tomas"]
	ok(one(co, "The Last Wall").group == "quest" and Q.now(one(co, "The Last Wall"))[2] == "bridge", "we said yes")
	f.erase("follow")
	ok(Q.Guild.at(co, "bridge") == "", "nothing happens at the bridge while his quest is switched off")
	f["follow"] = "The Last Wall"
	ok(Q.Guild.at(co, "bridge") == "tomas", "but it does when it is switched on")
	f.erase("follow")
	f["guild"] = ["tomas", "yue", "feldor"]
	f.met.erase("tomas")
	Q.Guild.owe(co, "camp", "Border camp", 10, 0)
	Q.Guild.owe(co, "bridge", "Old stone bridge", 5, 0)
	ok(one(co, "The crown's pay").pay == "15 gold" and Q.now(one(co, "The crown's pay"))[0] == Q.HALE, "the crown's pay waits at the guild")
	check(co, "owed")
	f.erase("owed")
	ok(one(co, "The crown's pay").is_empty(), "handed in")
	ok(one(co, "The Last Wall").group == "done" and one(co, "The Other Arm").group == "done", "done when it is done, whether they came along or not")
	check(co, "askers")

	# ---- a bounty ----
	Q.Bounties.take(co, "goblins")
	ok(one(co, "Kill 3 goblins").got == 0 and one(co, "Kill 3 goblins").need == 3, "a paper")
	Q.Bounties.count(co, ["goblin", "goblin"])
	ok(one(co, "Kill 3 goblins").got == 2, "two of three")
	Q.Bounties.count(co, ["goblin"])
	ok("Hale" in Q.now(one(co, "Kill 3 goblins"))[0], "Hale owes us")
	check(co, "bounty")

	# ---- the war map in the order it can be won, and the Abyss ----
	for id in ["meadow", "chapel", "fields", "camp", "bridge", "mine", "field", "fort", "forest", "depot", "village", "edge", "deadwood", "captain"]:
		var main := one(co, "Take back our home")
		ok(main.group == "main" and M.NODES.has(Q.now(main)[2]) or id in ["chapel", "fields"] or not id in ["meadow", "camp", "bridge", "village", "deadwood", "captain"], id + ": the next step can be done")
		f["map_won"] = M.won(co) + [id]
		check(co, id)
	ok(one(co, "Take back our home").group == "done" and one(co, "The army's march").group == "done", "Act 1 is won")
	f["mine_told"] = true
	ok(one(co, "News from the mine").group == "done", "the Unbound Tome knows")
	ok(not Q.all(co).any(func(q): return q.name == "The lost expedition"), "nobody has asked us yet")
	f["ulric"] = true
	for x in ["lab_mother", "lab_gate", "lab_mulu"]:
		ok(one(co, "The lost expedition").group == "quest", "still looking")
		f[x] = true
		check(co, x)
	ok(one(co, "The lost expedition").group == "done", "Mulu is safe")

	# ---- the same after quitting, and the page itself ----
	var again = CompanyS.from_dict(JSON.parse_string(JSON.stringify(co.to_dict())))
	ok(str(Q.all(again)) == str(Q.all(co)), "the same after loading")
	var page = LogS.new()
	root.add_child(page)
	page.open(co)
	ok(paused, "the game waits")
	for t in LogS.TABS:
		page.set_tab(t)
		for i in page.quests.size() + 3:
			page.choose(i)
			ok(page.quests.is_empty() or (page.pick >= page._top and page.pick < page._top + page.FITS), "the chosen one is on the screen")
			await process_frame
	ok(LogS.TABS.keys().reduce(func(k, t): return k + page.of(t).size(), 0) == page.all.size(), "every quest is in one list")
	for q in page.all:                  # everything fits on its page
		var h := 160.0 + LogS.UI.wrap(q.about, 12, 264.0, true).size() * 13.0
		for s in q.steps.filter(func(s): return not s[1]):
			h += LogS.UI.wrap(s[0], 13, 264.0, true).size() * 14.0
		ok(h < 262.0, "%s is too long: %d" % [q.name, h])
		ok(LogS.UI.text_w(q.name, 9) < 190.0, q.name + ": the name is too long")
	page.close()
	ok(not paused, "and goes on")

	# ---- following a quest: the signs lead to it ----
	var Advice = load("res://scripts/data/advice.gd")
	var g = CompanyS.found({"name": "T", "cls": "oathsworn", "sex": "m"})
	g.flags.merge({"stage": "act1", "queen": true, "met": ["master", "tomas", "yue", "feldor"], "map_won": ["meadow", "mine"], "ulric": true}, true)
	for b in ["goblins", "rats"]:
		Q.Bounties.take(g, b)
	ok(Advice.followed(g).group == "main", "the main quest, if nothing was chosen")
	for q in Q.all(g):
		if q.group in ["done", "open"]:      # nobody has said yes to it: it is not in the book
			continue
		g.flags["follow"] = q.name
		ok(Advice.followed(g).name == q.name and Advice.City.PEOPLE.has(Advice.city(g).get("id", "")), "a way to: %s, %s" % [q.name, Advice.city(g)])
		var now: Dictionary = Advice.sign_(g, Advice.city(g))
		ok(now.title == q.name and now.todo.back() == [q.steps.back()[0], "now"], "the sign says the step: %s" % [now])
		ok(now.todo.filter(func(t): return t[1] == "done").size() == int(q.steps.any(func(s): return s[1])), "and ticks the last one: " + q.name)
		ok(Advice.Quests.now(q)[0] in now.todo.map(func(t): return t[0]) and now.todo.size() <= 5, "the same on the war map")
	# the chosen quest is over: say so, then go on with the main quest
	g.flags["follow"] = "News from the mine"
	g.flags["mine_told"] = true
	var over: Dictionary = Advice.sign_(g)
	ok(over.title == "Take back our home" and over.todo[0] == ["News from the mine: finished", "done"] and over.todo.back()[1] == "now", "over, and what is next: %s" % [over])
	g.flags.map_won.append("camp")
	ok(Advice.sign_(g).todo[0][0].contains("border camp") and not g.flags.has("follow"), "one step later it is forgotten")
	g.flags.map_won.erase("camp")
	g.flags.erase("mine_told")
	g.flags["follow"] = "Take back our home"
	ok(Advice.below(g).is_empty(), "no road quests in the Abyss")
	g.flags["follow"] = "Abyss: kill 4 rats"
	ok(Advice.below(g).title == g.flags.follow, "but the rats")
	ok(Advice.city(g).id == "labyrinth", "down for the rats")
	g.flags["follow"] = "The chapel on the road"
	ok(Advice.followed(g).group == "main", "a job nobody has taken cannot be followed")

	# ---- the board ----
	var board = load("res://scripts/ui/board.gd").new()
	root.add_child(board)
	board.open(g)
	ok(board.papers[0].job and board.deed() == "Take it", "a job")
	board.act()
	ok(g.flags.contract == board.papers[0].id and board.deed() == "", "taken")
	ok(Advice.city(g).id == "west_gate", "and then out of the gate")
	var free_: Array = range(board.papers.size()).filter(func(i): return board.papers[i].state == "open" and not board.papers[i].job)
	board.choose(free_[0])
	board.act()
	ok(Q.Bounties.taken(g).size() == 3 and board.deed() == "Put back", "a third paper")
	ok(board.papers.any(func(q): return q.state == "shut"), "no more than four in all")
	board.act()
	ok(Q.Bounties.taken(g).size() == 2, "put back")
	g.flags["map_won"] = ["meadow", "camp", "bridge", "mine", "field", "fort"]
	g.flags["lab_gate"] = true
	board.fill()
	var seen := {}
	for i in 8:                            # one big board: every job can be reached with Down alone
		for q in board.shown():
			seen[q.id] = true
			ok(q.rect.position.y >= board.WOOD.position.y and q.rect.end.y <= board.INFO.position.y and q.rect.end.x <= 606.0, "a full board still fits: %s %s" % [q.name, q.rect])
		board._step(Vector2.DOWN)
	ok(seen.size() == board.papers.size() and board.papers.any(func(q): return not q.job and board._deep(q.id)) and board.papers.size() > 10, "all on one board: %d of %d" % [seen.size(), board.papers.size()])
	board.scroll(-1)
	ok(board._seen(board.pick), "the wheel keeps the chosen paper in sight")
	board.close()
	print("ALL PASSED (%d checks)" % n if bad == 0 else "%d of %d FAILED" % [bad, n])
	quit(1 if bad > 0 else 0)
