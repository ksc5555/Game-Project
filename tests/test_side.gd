extends SceneTree
# We fight on the side we saw the monsters on: places, faces and blows of a mirrored battle, and rooms entered from both sides.
const Skills = preload("res://scripts/data/skills.gd")
var n := 0
var bad := 0


func ok(what: bool, words: String) -> void:
	n += 1
	if not what:
		bad += 1
		print("FAIL " + words)


func _init() -> void: _go.call_deferred()


func check(b, turned: bool, where: String) -> void:
	var w := -1.0 if turned else 1.0
	var us: Array = b.rules.units.filter(func(u): return not u.foe)
	var them: Array = b.rules.living(true)
	for u in us:
		ok(b.node_of(u).sprite.flip_h == turned, where + ": we look at them")
		for t in them:
			ok((b.node_of(t).home.x - b.node_of(u).home.x) * w > 40.0, "%s: %s stands on the wrong side of %s" % [where, t.name, u.name])
	for t in them:
		ok(b.node_of(t).sprite.flip_h != turned, "%s: %s looks at us" % [where, t.name])
		for o in them:
			if t.row == "front" and o.row == "back":
				ok((b.node_of(o).home.x - b.node_of(t).home.x) * w > 0.0, where + ": the back row stands behind")
	for a in them:
		ok(b.effects._way(b.node_of(a)) == -w and b.effects._way(b.node_of(us[0])) == w, where + ": blows go the right way")


func _go() -> void:
	await process_frame
	var main = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(main)
	await process_frame
	main.menu.hide()
	var co = main.CompanyS.found({"name": "Aldric", "cls": "oathsworn", "sex": "m"})
	for id in ["anselm", "jun", "isolde", "bertram"]:
		co.add_candidate(id)
	main.company = co
	co.flags.merge({"stage": "act1", "queen": true, "ulric": true, "lessons": ["skip"]}, true)
	for turned in [false, true]:         # any battle
		for foes in [["dreg", "rat", "snuffer", "moth"], ["mother", "rat"], ["rat"]]:
			main._fight("laby_hall" if main.Cfg.BATTLE_SCENES.has("laby_hall") else main.Laby.room(45)[0], foes, [], func(): pass, 0.0, Callable(), 1.0, false, turned)
			var b = main.screen
			await process_frame
			check(b, turned, "%s, turned %s" % [foes, turned])
			if foes.size() == 1:            # more of them come running
				for id in ["dreg", "moth"]:
					var before: int = b.rules.units.size()
					b.rules.units.append(b.rules.units[-1].duplicate(true))
					var u: Dictionary = b.rules.units[-1]
					u.id = id
					u.row = Skills.FOES[id].row
					u.name = Skills.FOES[id].name
					b.nodes[before] = null
					b._join(u)
					await create_timer(0.7).timeout
				check(b, turned, "joined, turned %s" % turned)
	main.Laby.begin(co)                  # rooms of the Abyss, entered from the left and from the right
	var seen := {}
	for cell in main.Laby.squares():
		if main.Laby.waiting(co, cell).is_empty():
			continue
		for side in [-1, 1]:
			main._below(cell, side)
			var v = main.screen
			await process_frame
			if v.get("guards") == null or v.guards.is_empty():
				continue
			var left: bool = v.guards[0].home.x < v.leader.home.x
			ok(left == (side > 0) and v.from_left() == left, "square %d from side %d: they stand ahead of us" % [cell, side])
			seen[left] = int(seen.get(left, 0)) + 1
			if int(seen[left]) <= 4:
				v.fight.emit(v.danger.foes)
				await process_frame
				ok(main.screen.turned == left, "square %d: the fight is seen from the same side" % cell)
				check(main.screen, left, "square %d" % cell)
	ok(seen.size() == 2, "rooms from both sides were tried")
	print("%d checks, %d wrong: %s" % [n, bad, "ALL PASSED" if bad == 0 else "FAILED"])
	quit(bad)
