extends SceneTree
# Stress: what each stage does, what causes it and what eases it, people who run away from a fight and come
# back, and the short talks after a retreat (retreats.gd).

const Cfg = preload("res://scripts/core/cfg.gd")
const CompanyS = preload("res://scripts/data/company.gd")
const Rules = preload("res://scripts/battle/rules.gd")
const Skills = preload("res://scripts/data/skills.gd")
const Retreats = preload("res://scripts/data/retreats.gd")
const PartyS = preload("res://scripts/data/party_state.gd")
const StoryS = preload("res://scripts/world/story_scene.gd")
var main
var bad := 0
var n := 0


func ok(good: bool, what: String) -> void:
	n += 1
	if not good:
		bad += 1
		print("FAIL ", what)


func _co(friends := ["bertram", "isolde", "anselm"]):
	var co = CompanyS.found({"name": "Wren", "cls": "archer", "sex": "f", "gift": ""})
	for f in friends:
		co.add_candidate(f)
	return co


func _rules(co, foes: Array, mortal := true):
	var r = Rules.new()
	r.begin(co.party, foes, [])
	r.mortal = mortal
	return r


func _init() -> void:
	_stages()
	_causes()
	_running()
	_texts()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await _scenes()
	print("ALL PASSED (%d checks)" % n if bad == 0 else "%d of %d FAILED" % [bad, n])
	quit(1 if bad > 0 else 0)


func _stages() -> void:
	var r = _rules(_co(), ["orc", "orc"])
	var u: Dictionary = r.units.filter(func(x): return x.cls == "archer")[0]
	var orc: Dictionary = r.living(true)[0]
	orc.eva = 0.0
	u.acc = 80.0
	var dmg: Array = []
	var hits: Array = []
	for gone in [0.0, 0.45, 0.8]:
		u.mind = int(u.max_mind * (1.0 - gone))
		dmg.append(r.preview(u, orc, {}).dmg)
		hits.append(r.chance(u, orc))
	ok(dmg[0] > dmg[1] and dmg[1] > dmg[2], "the more stress, the less damage: %s" % [dmg])
	ok(hits == [80.0, 75.0, 70.0], "and the less they hit: %s" % [hits])
	ok(PartyS.stress_stage(0.39) == 0 and PartyS.stress_stage(0.4) == 1 and PartyS.stress_stage(0.7) == 2, "where the stages begin")


func _causes() -> void:
	var r = _rules(_co(), ["ogre", "goblin"])
	var ours: Array = r.living(false)
	var ogre: Dictionary = r.living(true).filter(func(x): return x.id == "ogre")[0]
	var gob: Dictionary = r.living(true).filter(func(x): return x.id == "goblin")[0]
	for u in ours:
		u.mind = 10
	gob.hp = 1
	r._blow(ours[0], gob, {"sure": true, "power": 9.0})
	ok(gob.hp == 0 and ours[0].mind == 10 + Cfg.MIND_GAIN.kill and ours[1].mind == 10, "a kill calms whoever did it")
	ogre.hp = 1
	r._blow(ours[1], ogre, {"sure": true, "power": 9.0})
	ok(ogre.hp == 0 and ours[2].mind == 10 + Cfg.MIND_GAIN.big, "a big one falls, and everybody breathes again")
	for soft in [false, true]:
		var q = _rules(_co(), ["goblin"])
		q.gentle = soft
		var x: Dictionary = q.living(false)[1]
		x.resist = 0.0
		x.cut = 1
		x.cut_t = 1
		var had: int = x.mind
		q.start_turn(x)
		ok((x.mind < had) != soft, "bleeding is frightening, but not in the prologue")
	# Panic spreads.
	var p = _rules(_co(), ["goblin"], false)
	var who: Dictionary = p.living(false)[0]
	var other: Dictionary = p.living(false)[1]
	other.resist = 0.0
	var spread := false
	for i in 200:
		who.mind = 0
		other.mind = other.max_mind
		if p.start_turn(who).word == "panics":
			spread = spread or other.mind < other.max_mind
	ok(spread, "panic spreads")
	_who_is_steadier()


# A Shieldbearer is not shaken by a friend's panic, a Monk only half by a heavy blow, and the Bent halo works in a fight.
func _who_is_steadier() -> void:
	var p = _rules(_co(), ["goblin"], false)
	var who: Dictionary = p.living(false)[0]
	var rock: Dictionary = p.living(false)[1]
	rock.cls = "shieldbearer"
	rock.mind = rock.max_mind
	var panics := 0
	for i in 200:
		who.mind = 0
		panics += 1 if p.start_turn(who).word == "panics" else 0
	ok(panics > 0 and rock.mind == rock.max_mind, "panic does not reach a Shieldbearer")
	var lost := {}
	for cls in ["oathsworn", "monk"]:
		var q = _rules(_co(), ["ogre"], false)
		var x: Dictionary = q.living(false)[1]
		x.cls = cls
		x.resist = 0.0
		lost[cls] = 0
		for i in 100:                       # one lucky blow says nothing: a hundred of them
			x.mind = x.max_mind
			x.max_hp = 100
			x.hp = 100
			q._blow(q.living(true)[0], x, {"sure": true, "power": 60.0 / maxf(1.0, q.preview(q.living(true)[0], x, {}).dmg)})
			lost[cls] += x.max_mind - x.mind
	ok(lost.monk > 0 and lost.monk < lost.oathsworn, "a heavy blow shakes a Monk less: %s" % [lost])
	var co = _co()
	var c = co.party.find("bertram")
	var bare: float = c.fear()
	c.gear["t1"] = "halo"
	ok(is_equal_approx(c.fear(), bare * 0.7), "the Bent halo takes a third of the fear")
	var h = _rules(co, ["goblin"])
	var u: Dictionary = h.units.filter(func(y): return y.id == "bertram")[0]
	u.resist = 0.0
	var had: int = u.mind
	h._dread(u, 20)
	ok(had - u.mind == roundi(20 * Cfg.DREAD * 0.7), "in a fight, too")


func _running() -> void:
	var fled := 0
	for i in 40:
		var co = _co()
		var r = _rules(co, ["orc", "orc"])
		var count: int = r.units.size()
		for k in 30:
			for u in r.living(false):
				u.mind = 0
				r.start_turn(u)
		ok(r.ran.size() <= 1 and r.units.size() == count - r.ran.size(), "one in a fight at most")
		ok(r.units.any(func(u): return r._leads(u)), "the leader never runs")
		if r.ran.is_empty():
			continue
		fled += 1
		r.finish()
		var c = r.ran[0].who
		ok(not c in co.party.living() and c in co.party.members and not c in co.party.in_row("front") + co.party.in_row("back"), "away, but still one of us")
		co.party.battle_done()
		ok(c.away == Cfg.AWAY, "they miss the next fight")
		var again = CompanyS.from_dict(JSON.parse_string(JSON.stringify(co.to_dict())))
		ok(again.party.find(c.id).away == c.away, "saved")
		co.party.battle_done()
		ok(c.away == c.READY and not c in co.party.living(), "now they have found us")
		co.party.rest_at_hub()
		ok(c.away == 0 and c in co.party.living() and PartyS.stress_stage(PartyS.stress_of(c)) < 2, "back, and calmer")
	ok(fled > 10, "it does happen: %d of 40" % fled)
	for way in ["prologue", "knight"]:
		var r = _rules(_co(), ["knight" if way == "knight" else "orc"], way == "knight")
		r.doomed = r.doomed or way == "knight"
		for k in 60:
			for u in r.living(false):
				u.mind = 0
				u.hp = u.max_hp
				r.start_turn(u)
		ok(r.ran.is_empty(), "nobody runs: " + way)


func _texts() -> void:
	for c in Cfg.CANDIDATES:
		ok(Retreats.BACK.has(c.id), "words for %s" % c.id)
	for below in [false, true]:
		var co = _co()
		var had: Array = []
		var may: int = Retreats.TALKS.filter(func(t): return t.get("where", "") in ["", "lab" if below else "map"]).size()
		for i in may:
			had.append(Retreats.pick(co, below))
		ok(had.all(func(k): return had.count(k) == 1), "no talk comes twice before all have been: %s" % [had])
		ok(Retreats.pick(co, below) in had, "and then they come round again")


# Every talk and every return is played to its end, with one friend, with three, and alone.
func _scenes() -> void:
	main.menu.visible = false
	var jobs: Array = []
	for friends in [[], ["isolde"], ["bertram", "isolde", "anselm"]]:
		for i in (3 if friends.is_empty() else Retreats.TALKS.size()):
			if friends.is_empty() or Retreats.TALKS[i].need <= friends.size():
				jobs.append([friends, "f_%d" % i])
	for c in Cfg.CANDIDATES:
		jobs.append([[c.id, "bertram"] if c.id != "bertram" else ["bertram"], "j_" + c.id])
	for j in jobs:
		main.company = _co(j[0])
		Retreats.place = "forest_road"
		if j[1].begins_with("j_") and main.company.party.find(j[1].substr(2)) == null:
			ok(false, "nobody called " + j[1])
			continue
		var done := [false]
		main._story(j[1], func(): done[0] = true)
		var said := 0
		for t in 4000:
			await process_frame
			if done[0]:
				break
			var s = main.screen
			if s != null and s.get_script() == StoryS and s.talk != null and s.talk.talking:
				said += 1
				s.talk.auto_answer(0)
		ok(done[0] and said > 0, "%s with %d friends: %d lines" % [j[1], j[0].size(), said])
	# A real fight: somebody runs, the others move up, and it goes on to its end.
	main.company = _co()
	main.company.flags.merge({"on_map": true, "map_at": "meadow", "stage": "act1"}, true)
	var over := [""]
	var b = main.FightS.new()
	main._show(b)
	b.ended.connect(func(r): over[0] = r)
	b.auto = true
	b.fight(main.company, "forest_road", ["goblin", "goblin"], [], 0.8, false)
	b.rules.mortal = true
	b.rules.runs = 1.0
	var since := Time.get_ticks_msec()
	while Time.get_ticks_msec() - since < 100000:      # by the clock: without a window the frames fly by
		await process_frame
		if b.rules.ran.is_empty():
			for u in b.rules.living(false):
				if not b.rules._leads(u):
					u.mind = 0
				u.hp = u.max_hp
			for u in b.rules.living(true):
				u.max_hp = 400
				u.hp = 400
		elif b.rules.living(true).any(func(u): return u.hp > 40):
			for u in b.rules.living(true):
				u.hp = 10
		elif over[0] != "":
			break
	ok(b.rules.ran.size() == 1 and over[0] == "won", "one ran, and the rest won: %s" % over[0])
	ok(b.rules.units.all(func(u): return b.node_of(u) != null), "everybody still has their place")
	for u in b.rules.units:
		ok(u.foe or b.node_of(u).file == u.who.look(), "and their own picture: " + u.name)
	ok(b.rules.ran[0].who.away == Cfg.AWAY + 1, "written down")
	# In the game: they come back on the map, then the map opens; and after a retreat a talk may come first.
	main.company = _co()
	main.company.flags.merge({"on_map": true, "map_won": ["meadow"], "map_at": "bridge", "map_from": "meadow", "stage": "act1"}, true)
	var c = main.company.party.find("bertram")
	c.away = c.READY
	main._map()
	ok(main.screen.get("script_id") == "j_bertram" and c.away == 0, "Bertram is back")
	main.run_talk = 1.0
	main._run_from(false, Callable(), "")
	ok(str(main.screen.get("script_id")).begins_with("f_"), "a talk after the retreat")
	main.run_talk = 0.0
	main._run_from(false, Callable(), "")
	ok(main.screen.get("script_id") == null, "and mostly not")
	var talks := 0
	main.run_talk = main.RUN_TALK
	for i in 60:
		main._run_from(false, Callable(), "")
		talks += 1 if str(main.screen.get("script_id")).begins_with("f_") else 0
	ok(talks > 8 and talks < 42, "about two in five: %d of 60" % talks)
