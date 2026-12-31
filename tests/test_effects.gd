extends SceneTree
# Plays the effect of every skill, every plain attack and every monster's move in a real battle, and
# checks that each one ends, that its pieces are gone afterwards and that everybody stands where they stood.
#   godot --headless --path . --script tests/test_effects.gd
# PART=0..2  only a third of them (run three side by side)     ONLY="Hook,imp"  only these
# OUT=folder/  photographs them (needs a window; SLOW=0.3 = more pictures)      SHOW=1  plays them on the screen
const Skills = preload("res://scripts/data/skills.gd")
const Cfg = preload("res://scripts/core/cfg.gd")
const L = preload("res://scripts/battle/effect_list.gd")
const Effects = preload("res://scripts/battle/effects.gd")
const PLACES := ["burned_fields", "forest_deep", "long_field"]

var main
var bad := 0
var checks := 0


func _init() -> void:
	_go.call_deferred()


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		bad += 1
		print("FAIL ", what)


# [name, class of the hero, what they do, monsters, who acts first ("" = the hero)]
func _list() -> Array:
	var out: Array = []
	for cls in Skills.SKILLS:
		if Cfg.CLASSES.has(cls):
			out.append([cls, cls, "attack", ["goblin", "hound", "orc"], ""])
		for s in Skills.SKILLS[cls]:
			out.append([s.name, cls, "skill", ["goblin", "hound", "orc"], ""])
	for id in Skills.FOES:
		out.append([id, "oathsworn", "attack", [id, "goblin"] if id in ["drummer"] else [id], id])
		if Skills.FOES[id].has("heavy"):
			out.append([id + " heavy", "oathsworn", "attack", [id], id])
	for id in Skills.FOES:
		for m in Skills.FOES[id].get("moves", {}):
			out.append([m, "oathsworn", "attack", [id, "goblin"] if m == "banner" else [id], id])
	out.append(["weeps", "oathsworn", "attack", ["weeper"], "weeper"])
	out.append(["murmurs", "oathsworn", "attack", ["unremembered"], "unremembered"])
	out.append(["borrows", "oathsworn", "attack", ["hollow"], "hollow"])
	for id in Skills.ITEMS:
		out.append([id, "oathsworn", "item", ["goblin"], ""])
	return out


func _go() -> void:
	await process_frame
	var shots := OS.get_environment("OUT")
	var show := OS.has_environment("SHOW")
	if shots == "" and not show:
		Engine.time_scale = 12.0
	elif shots != "" and OS.has_environment("SLOW"):
		Engine.time_scale = float(OS.get_environment("SLOW"))
	for id in Skills.FOES:
		check(L.ATTACKS.has(id), "a look for the attack of " + id)
	for m in Skills.FOE_MOVES:
		check(L.MOVES.has(m), "a look for " + m)
		check(Skills.FOES.values().any(func(f): return f.get("moves", {}).has(m)), "somebody does " + m)
	for cls in Cfg.CLASSES:
		check(L.ATTACKS.has(cls), "a look for the attack of " + cls)
	for cls in Skills.SKILLS:
		for s in Skills.SKILLS[cls]:
			check(Effects.has(s.name), "a look for " + s.name)
	for group in [L.ATTACKS, L.MOVES, L.SKILLS]:
		for n in group:
			for part in ["own", "swing", "hit", "area"]:
				for p in group[n].get(part, []):
					check(p[0] == "blood" or Effects._known(p[0]) or Effects._known(p[0] + "_front") and Effects._known(p[0] + "_back"), "%s: no piece %s" % [n, p[0]])
	for k in L.PIECES:
		check(ResourceLoader.exists(Effects.DIR + k + ".png"), "picture of " + k)
	main = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(main)
	await process_frame
	main.menu.hide()
	paused = false
	for c in main.get_children():
		if c.get_script() == main.CreateS:
			c.queue_free()
	var list := _list()
	for i in list.size():
		if OS.has_environment("PART") and i % 3 != int(OS.get_environment("PART")):
			continue
		if OS.has_environment("ONLY") and not list[i][0] in OS.get_environment("ONLY").split(","):
			continue
		await _one(i, list[i], shots, show)
	print("ALL PASSED (%d checks)" % checks if bad == 0 else "%d FAILED" % bad)
	quit()


func _one(i: int, l: Array, shots: String, show: bool) -> void:
	var hero_cls: String = l[1] if Cfg.CLASSES.has(l[1]) else "oathsworn"
	var co = main.CompanyS.found({"name": "Aldric", "cls": hero_cls, "sex": "m" if i % 2 == 0 else "f"})
	for id in ["anselm", "isolde", "jun", "bertram"]:
		if co.party.members.size() < 4:
			co.add_candidate(id)
	main.company = co
	var b = main.FightS.new()
	main._show(b)
	b.fight(co, PLACES[i % 3], l[3], [] if hero_cls == l[1] else [l[1]])
	var tries := 0
	while (b.cards == null or not b.cards.visible) and tries < 900:
		tries += 1
		if b.rules != null:                 # whoever is faster than we are must not knock anybody down first
			for x in b.rules.units:
				x.hp = maxi(x.hp, x.max_hp)
				x.stun = false
		await process_frame
	b.cards.visible = false
	var u: Dictionary
	for x in b.rules.units:
		x.acc = 200
		x.eva = 0
		x.hp = 300 if x.foe else 150
		x.max_hp = 300
		if (l[4] == "" and x.cls == l[1] and not x.foe) or (l[4] != "" and x.foe and x.id == l[4]):
			if u.is_empty():
				u = x
	check(not u.is_empty(), l[0] + ": nobody to do it")
	if u.is_empty():
		return
	if l[2] == "skill":
		for q in Skills.SKILLS[l[1]].size():
			if Skills.SKILLS[l[1]][q].name == l[0]:
				u.use = q
	if l[2] == "item":
		co.party.supplies[l[0]] = 1
		u.item = l[0]
	if l[0].ends_with(" heavy"):
		u.raised = true
	if Skills.FOE_MOVES.has(l[0]):
		u.plan = l[0]
		u.mark = b.rules.living(false)[1]
	b.rules.round_no = b.rules.MURMUR if l[0] in ["weeps", "murmurs"] else 1
	if l[0] == "borrows":
		b.rules.last_used = Skills.SKILLS.oathsworn[1]
		check(not b.rules.borrowed(u).is_empty(), "borrows: nothing to borrow")
	var ally: bool = l[2] == "item" or l[2] == "skill" and Skills.SKILLS[l[1]][u.use].kind in ["heal", "edge", "ward", "lead", "cover", "raise"]
	var self_: bool = l[2] == "skill" and Skills.SKILLS[l[1]][u.use].get("self", false)
	var them: Array = b.rules.living(u.foe if ally else not u.foe)
	var target = u if self_ else (them[1] if ally else them[0])
	await create_timer(0.3).timeout
	print(l[0])
	var done := [false]
	var before: int = b.node_of(u).get_parent().get_child_count()
	var run := func():
		await b._show_act(u, l[2], target)
		done[0] = true
	run.call()
	var n := 0
	var t := 0.0
	while not done[0] and t < 9.0:
		if shots != "":
			RenderingServer.force_draw(false)
			root.get_texture().get_image().save_jpg("%s/%03d_%02d_%s.jpg" % [shots, i, n, l[0].replace(" ", "-")], 0.92)
			n += 1
			for q in (2 if OS.has_environment("SLOW") else 4):
				await process_frame
				t += root.get_process_delta_time()
		else:
			await process_frame
			t += root.get_process_delta_time()
	check(done[0], l[0] + ": it never ends")
	check(show or shots != "" or t < 5.0, "%s: too long (%.1f s)" % [l[0], t])
	await create_timer(2.2 if shots == "" and not show else 0.5).timeout
	if l[0] in ["brood", "rise_again"]:
		check(b.rules.living(true).size() == 3 and b.rules.living(true).all(func(x): return b.node_of(x) != null), l[0] + ": two more stand there")
	if shots != "" or show:
		return
	for x in b.rules.units:
		var f = b.node_of(x)
		if x.hp > 0:
			check(f.position.distance_to(f.home) < 1.0, l[0] + ": %s is not back in place" % x.name)
			check(f.modulate.a > 0.99 and f.shadow.modulate.a > 0.99, l[0] + ": %s cannot be seen" % x.name)
			check(absf(f.rotation) < 0.01, l[0] + ": %s stands crooked" % x.name)
			check(f.sprite.flip_h == f.foe, l[0] + ": %s looks the wrong way" % x.name)
	check(b.node_of(u).get_parent().get_child_count() <= before + (2 if l[0] in ["brood", "rise_again"] else 0), l[0] + ": pieces are left behind")
	for y in b.layers:
		check(y.node.modulate.is_equal_approx(Color.WHITE), l[0] + ": the backdrop stays dark")
