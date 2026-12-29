extends SceneTree
# The small wrong things of the Abyss, on the real screen: whispers only repeat what was really said, the one too many
# comes once, for one square, without a step, and nothing of it changes anybody's numbers.
#   godot --headless --path . --script tests/test_dream.gd      OUT=folder/ takes pictures (needs a window)

const CompanyS = preload("res://scripts/data/company.gd")
const Dream = preload("res://scripts/data/dream.gd")
const Camp = preload("res://scripts/data/camp.gd")
const L = preload("res://scripts/data/labyrinth.gd")
const Sound = preload("res://scripts/core/sound.gd")

var bad := 0
var n := 0
var main
var co
var out := OS.get_environment("OUT")


func ok(v: bool, what: String) -> void:
	n += 1
	if not v:
		bad += 1
		print("FAIL ", what)


func _init() -> void:
	_go.call_deferred()


func _enter(cell: int):
	main._below(cell, -1, 320.0)
	await create_timer(0.4).timeout
	return main.screen


func _picture(name_: String) -> void:
	if out != "":
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png(out + "dream_%s.png" % name_)


func _go() -> void:
	await process_frame
	if out != "":
		root.set_flag(Window.FLAG_NO_FOCUS, true)
	main = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(main)
	await process_frame
	main.menu.hide()
	paused = false
	for c in main.get_children():
		if c.get_script() == main.CreateS:
			c.queue_free()
	Sound.log_on = true
	co = CompanyS.found({"name": "Aldric", "cls": "oathsworn", "sex": "m"})
	main.company = co
	for id in ["bertram", "isolde", "jun"]:
		co.add_candidate(id)
	L.begin(co)
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	# whispers
	for i in 40:
		ok(Dream.whisper(co, 90, dice).kind == "name", "nobody has told anything yet, so there are only names")
	co.flags["told"] = {"isolde": 1, "bertram": 2}
	var said := {}
	for i in 200:
		var w := Dream.whisper(co, 90, dice)
		said[w.kind] = true
		if w.kind == "words":
			var pages: String = " ".join(Camp.TALKS[w.who].slice(0, co.flags.told[w.who]).map(func(t): return " ".join(t.say)))
			ok(w.text in pages.replace("{name}", "Aldric"), "%s really said: %s" % [w.who, w.text])
		ok(Dream.whisper(co, 40, dice).kind == "name", "far from the stair it only knows names")
	ok(said.size() == 2, "names and words on floor 2")
	ok(Dream.chance(Dream.WHISPER, co, 66) == 0.0, "near the stair it is silent")
	for c in co.party.living():
		ok(c.is_leader or Dream.spoken(co, c).all(func(t): return t.length() <= Dream.LONGEST), "short whispers")
	# on the screen, and what is said about it
	var quiet: int = range(70, 105).filter(func(c): return L.waiting(co, c).is_empty() and L.letter(c) == "a")[0]
	L.run(co)["extra"] = -1
	L.run(co).torch = 99
	var s = await _enter(quiet)
	var before: Array = co.party.members.map(func(c): return [c.hp, c.mind])
	ok(s.dreaming.nobody == null, "nobody too many here")
	s.dreaming._wait = -1.0
	Sound.heard.clear()
	s.dreaming.whisper()
	await create_timer(1.4).timeout
	ok(s.dreaming._line.modulate.a > 0.3, "it can be read")
	ok(Sound.heard.filter(func(x): return x.begins_with("note_")).size() == 3, "three notes: %s" % [Sound.heard])
	await _picture("whisper")
	await create_timer(2.0).timeout
	ok(s.talk.talking and s.talk.speaker != "Aldric", "somebody asks about it")
	await _picture("asks")
	while s.talk.talking:
		s.talk.auto_answer(0)
		await process_frame
	s.dreaming.whisper()
	await create_timer(3.2).timeout
	ok(co.flags.lab_heard.size() == 2 or not s.talk.talking, "but only once")
	s.talk.talking = false
	# one too many
	L.run(co).erase("extra")
	var found := 0
	for k in 60:
		if Dream.extra(co, quiet, dice) != "":
			found += 1
	ok(found == 1, "one too many comes once a descent: %d" % found)
	L.run(co).erase("extra_gone")
	L.run(co)["extra"] = quiet
	s = await _enter(quiet)
	ok(s.dreaming.nobody != null and s.walkers.size() == 4, "somebody else is at the end of the line")
	s.goal_x = 560.0
	await create_timer(1.6).timeout
	await _picture("extra")
	if s.dreaming.nobody != null:
		ok(s.dreaming.nobody.sprite.position.y == 0.0, "and has no steps")
	s = await _enter(quiet)
	ok(s.dreaming.nobody == null and s.walkers.size() == 3, "and then it is gone")
	Sound.heard.clear()
	s.dreaming._step()
	ok(Sound.heard == ["step_stone"], "one step too many")
	ok(co.party.members.map(func(c): return [c.hp, c.mind]) == before, "nobody is hurt by any of it")
	ok(co.party.members.size() == 4, "and nobody has really joined")
	print("ALL PASSED (%d checks)" % n if bad == 0 else "%d of %d FAILED" % [bad, n])
	quit(mini(bad, 1))
