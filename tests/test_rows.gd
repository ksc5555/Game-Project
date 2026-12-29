extends SceneTree
# Every demon stands where its row is: nobody of the back row in front of, or between, those of the front row.
const Skills = preload("res://scripts/data/skills.gd")
const Scene = preload("res://scripts/battle/battle_scene.gd")
const Cfg = preload("res://scripts/core/cfg.gd")
var n := 0
var bad := 0


func ok(what: bool, words: String) -> void:
	n += 1
	if not what:
		bad += 1
		print("FAIL " + words)


func _init() -> void: _go.call_deferred()


func apart(b) -> bool:                  # everybody of the front row is nearer than everybody of the back row, and nobody shares a spot
	var them: Array = b.rules.living(true)
	for x in them:
		for y in them:
			if not is_same(x, y) and absf(b.node_of(x).home.x - b.node_of(y).home.x) < 25.0:
				return false
			if x.row == "front" and y.row == "back" and b.node_of(x).home.x >= b.node_of(y).home.x:
				return false
	return true


func _go() -> void:
	for f in 5:                          # every mix of up to four
		for k in 5 - f:
			for turn in 2:
				var backs: Array = range(f).map(func(_i): return false) + range(k).map(func(_i): return true)
				if turn == 1:
					backs.reverse()
				for huge in [false, true]:
					var xs: Array = Scene.foe_spots(backs, huge)
					var fr: Array = range(xs.size()).filter(func(i): return not backs[i]).map(func(i): return xs[i])
					var ba: Array = range(xs.size()).filter(func(i): return backs[i]).map(func(i): return xs[i])
					ok(fr.is_empty() or ba.is_empty() or fr.max() < ba.min(), "%s %s" % [backs, xs])
					ok(xs.all(func(x): return xs.count(x) == 1), "one spot each: %s" % [xs])
	# every group written down anywhere in the game
	var groups := {}
	var find := RegEx.create_from_string("\\[(\"[a-z_]+\"(, )?)+\\]")
	for dir in ["res://scripts/data", "res://scripts/core", "res://scripts/world", "res://scripts/battle"]:
		for file in DirAccess.get_files_at(dir):
			if file.ends_with(".gd"):
				for hit in find.search_all(FileAccess.get_file_as_string(dir + "/" + file)):
					var ids: Array = JSON.parse_string(hit.get_string())
					if ids.size() > 1 and ids.size() <= 4 and ids.all(func(i): return Skills.FOES.has(i)):
						groups[ids] = true
	ok(groups.size() > 40, "found the groups")
	for ids in groups:
		var backs: Array = ids.map(func(i): return Skills.FOES[i].row == "back")
		var xs: Array = Scene.foe_spots(backs, Skills.FOES[ids[0]].file in Cfg.HUGE)
		for i in ids.size():
			for j in ids.size():
				ok(backs[i] or not backs[j] or xs[i] < xs[j], "%s: %s stands before %s" % [ids, ids[i], ids[j]])
	for id in Skills.FOES:              # whoever stands at the back must be able to strike from there
		ok(Skills.FOES[id].row == "front" or Skills.FOES[id].reach, id + " strikes from the back row")
	# on the war map: who stands there, and who runs in after the choice
	var M = load("res://scripts/data/missions.gd")
	for node in M.TALES:
		if not M.TALES[node].get("standing", false):
			continue
		var co = load("res://scripts/data/company.gd").found({"name": "T", "cls": "oathsworn", "sex": "m", "gift": ""})
		co.add_candidate("anselm")
		var cast := {}
		var more: Array = M._stand(co, node, M.TALES[node], M.picture(node, true), cast)
		for w in more.size():
			var them: Array = cast.keys().filter(func(c): return c.begins_with("foe") or more[w].has(c)).map(func(c): return [more[w].get(c, cast[c].x), cast[c].back])
			for x in them:
				for y in them:
					ok(x[1] or not y[1] or x[0] < y[0], "%s, way %d: the front row stands in front" % [node, w])
			ok(them.all(func(x): return them.filter(func(y): return y[0] == x[0]).size() == 1), node + ": one place each")
	for q in [["rat", "snuffer"], ["snuffer", "dreg", "rat"], ["snuffer", "snuffer"], ["orc", "cleaver", "drummer"], ["mother", "rat", "rat"], ["ironclad", "cleaver", "drummer", "orc"]]:
		for kill in [0, 1]:
			var co = load("res://scripts/data/company.gd").found({"name": "T", "cls": "oathsworn", "sex": "m", "gift": ""})
			co.add_candidate("anselm")
			co.add_candidate("yue")
			var b = load("res://scripts/battle/battle.gd").new()
			root.add_child(b)
			b.fight(co, "captains_camp", q)
			ok(apart(b), "from the start: %s" % [q])
			for i in kill:
				b.rules.living(true)[0].hp = 0
			for id in ["snuffer", "rat"]:        # somebody comes out of the dark
				if b.rules.living(true).size() < 4:
					var u: Dictionary = b.rules._foe(id) if b.rules.has_method("_foe") else {}
					if u.is_empty():
						continue
					b.rules.units.append(u)
					b._join(u)
					ok(b.node_of(u) != null and apart(b), "%s joins %s (%d dead): %s" % [id, q, kill, b.rules.living(true).map(func(x): return [x.id, b.node_of(x).home.x if b.node_of(x) != null else -1])])
			var y = b.rules.living(false).filter(func(x): return x.id == "yue")[0]
			b.actor = y
			b.state = "target"
			b.choices = b.rules.targets(y, "attack")
			for x in b.rules.living(true):
				var free: bool = b.choices.any(func(c): return is_same(c, x))
				ok(b._out_of_reach(x) == not free and (b._why_not(x) == "") == free, "%s: reach %s" % [x.id, free])
			b.state = "wait"
			paused = false
			b.queue_free()
			await process_frame
	print("%d checks, %d wrong: %s" % [n, bad, "ALL PASSED" if bad == 0 else "FAILED"])
	quit(0 if bad == 0 else 1)
