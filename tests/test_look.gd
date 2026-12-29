extends SceneTree
# A tap on a demon, or on its face in the row of turns, shows what we know about it. DW_SHOT = a folder for pictures, with a window.

const CompanyS = preload("res://scripts/data/company.gd")
const Skills = preload("res://scripts/data/skills.gd")
const EnemyCard = preload("res://scripts/battle/enemy_card.gd")

var bad := 0
var good := 0
var b


func ok(right: bool, what: String) -> void:
	if right:
		good += 1
	else:
		bad += 1
		print("FAIL ", what)


func wait(n: int) -> void:
	for i in n:
		paused = false
		await process_frame


func tap(at: Vector2) -> void:
	b._tap(at)
	await wait(2)


func key(k: int) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = true
	b._unhandled_input(e)
	await wait(2)


func shot(n: String) -> void:
	if OS.has_environment("DW_SHOT"):
		await wait(4)
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png(OS.get_environment("DW_SHOT") + "look_" + n + ".png")


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	await process_frame
	# ---- every demon has a card that fits on the screen, whatever is upon it
	for id in Skills.FOES:
		var rows := 0
		for l in EnemyCard.lines({"id": id, "raised": false}.merged(clean()), Skills.FOES[id].get("body", "flesh")):
			rows += EnemyCard.UI.wrap(l[1], 9, EnemyCard.W - 24.0).size()
		ok(rows >= 1 and rows <= 7, "%s: %d lines" % [id, rows])
	# ---- in a battle
	var main = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(main)
	await process_frame
	main.menu.hide()
	var co = CompanyS.found({"name": "Aldric", "cls": "archer", "sex": "m"})
	main.company = co
	co.flags.merge({"stage": "act1", "queen": true, "lessons": ["skip"]}, true)
	co.add_candidate("bertram")
	main._fight("roadside_chapel", ["ironclad", "ogre", "hound"], [], func(): pass)
	b = main.screen
	for i in 2000:
		await wait(1)
		if b.state == "menu":
			break
	ok(b.state == "menu", "it is our turn")
	var foes: Array = b.rules.living(true)
	for u in foes:                        # the body
		await tap(b._top(b.node_of(u)) + b.stage.position + Vector2(0, 20))
		ok(not b.looking.is_empty() and b.state == "menu", "a tap on the %s opens a card" % u.name)
		await tap(Vector2(320, 200) if b._foe_at(Vector2(320, 200)).is_empty() else Vector2(20, 60))
		ok(b.looking.is_empty(), "and a tap elsewhere closes it")
	var list: Array = b._in_order()
	for i in list.size():                 # the faces
		await tap(b._face_rect(i, list.size()).get_center() + b.hud.position)
		ok(is_same(b.looking, list[i]) if list[i].foe else b.looking.is_empty(), "face %d" % i)
	b.looking = {}
	for u in foes:                        # the key
		await key(KEY_V)
		ok(is_same(b.looking, u), "V shows the " + u.name)
	await key(KEY_V)
	ok(b.looking.is_empty(), "after the last it closes")
	foes[1].raised = true
	foes[1].poison = 4
	foes[1].poison_t = 2
	b._look_at(foes[1])
	await wait(3)
	ok(EnemyCard.lines(foes[1], b.rules.body(foes[1])).any(func(l): return "heavy" in l[1]), "it says what the red arrow means")
	await shot("ogre")
	b._look_at(foes[0])
	await shot("ironclad")
	await key(KEY_1)
	ok(b.looking.is_empty() and b.state == "menu", "any key closes it, and does nothing else")
	await key(KEY_1)
	ok(b.state == "target", "then the keys work again")
	var u: Dictionary = b.choices[0]
	var k: int = b._in_order().find_custom(func(x): return is_same(x, u))
	if k >= 0:
		await tap(b._face_rect(k, b._in_order().size()).get_center() + b.hud.position)
		ok(is_same(b.looking, u) and b.state == "target", "while aiming, the face shows the card")
		await key(KEY_V if false else KEY_ESCAPE)
	await tap(b._top(b.node_of(u)) + b.stage.position + Vector2(0, 20))
	ok(b.state != "target", "and the body is struck, as before")
	print("ALL PASSED (%d checks)" % good if bad == 0 else "%d FAILED of %d" % [bad, good + bad])
	quit(0 if bad == 0 else 1)


func clean() -> Dictionary:
	return load("res://scripts/battle/rules.gd").new()._clean()
