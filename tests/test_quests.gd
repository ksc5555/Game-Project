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
	ok(Q.now(one(co, "Take back our home"))[2] == "meadow", "then the fields")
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
	for id in ["meadow", "chapel", "fields", "camp", "bridge", "mine", "field", "fort", "forest", "depot", "village", "deadwood", "captain"]:
		var main := one(co, "Take back our home")
		ok(main.group == "main" and M.locked(co, Q.now(main)[2]) == "" or id in ["chapel", "fields"] or not id in ["meadow", "camp", "bridge", "village", "deadwood", "captain"], id + ": the next step can be done")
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
	for i in page.quests.size() + 3:
		page.choose(i)
		var r: int = page._rows.find(page.pick) - page._top
		ok(r >= 0 and r < page.FITS, "the chosen one is on the screen")
		await process_frame
	for q in page.quests:              # everything fits on its page
		var h := 74.0 + LogS.UI.wrap(q.about, 9, 348.0).size() * 13.0 + 30.0
		for s in q.steps:
			h += LogS.UI.wrap(s[0], 9, 330.0).size() * 13.0 + 2.0
		ok(h < 290.0, "%s is too long: %d" % [q.name, h])
		ok(LogS.UI.text_w(q.name, 9) < 190.0, q.name + ": the name is too long")
	page.close()
	ok(not paused, "and goes on")
	print("ALL PASSED (%d checks)" % n if bad == 0 else "%d of %d FAILED" % [bad, n])
	quit(1 if bad > 0 else 0)
