extends SceneTree
# The search for Mulu on the real screens: the Gnaw-mother only frees the way down, the Unremembered
# frees Mulu. Also with a full party, and with an old save in which she is already safe.
#   godot --headless --path . --script tests/test_mulu.gd      OUT=folder/ takes pictures (needs a window)

const CompanyS = preload("res://scripts/data/company.gd")
const Growth = preload("res://scripts/data/growth.gd")
const L = preload("res://scripts/data/labyrinth.gd")

var bad := 0
var n := 0
var main
var said: Array = []
var out := OS.get_environment("OUT")


func ok(v: bool, what: String) -> void:
	n += 1
	if not v:
		bad += 1
		print("FAIL ", what)


func _init() -> void:
	_go()


func _until(what: Callable, pick := 0) -> bool:
	var t := Time.get_ticks_msec()
	while not what.call() and Time.get_ticks_msec() - t < 25000:
		var s = main.screen
		if s.get("talk") != null and s.talk.talking:
			if said.is_empty() or said[-1] != s.talk.pages[-1]:
				said.append_array(s.talk.pages)
				if out != "":
					s.talk.typed = 999.0
					await create_timer(0.5).timeout
					RenderingServer.force_draw(false)
					root.get_texture().get_image().save_png(out + "mulu_%02d.png" % said.size())
			s.talk.auto_answer(pick)
		await process_frame
	return what.call()


func _boss(cell: int, pick := 0) -> void:
	said.clear()
	main._below(cell, -1)
	main._lab_fight(cell, -1, 300.0, L.FOES[cell])
	await process_frame
	var id: int = main.screen.get_instance_id()
	for u in main.screen.rules.living(false):
		u.max_hp = 9000
		u.hp = 9000
		u.atk = 400
		u.resist = 1.0
	main.screen.auto = true
	ok(await _until(func(): return main.screen.get_instance_id() != id), "boss in %d is beaten" % cell)
	var quiet := [0.0]
	await _until(func():
		quiet[0] = 0.0 if main.screen.talk.talking or main.screen.leaving else quiet[0] + 1.0
		return quiet[0] > 90.0, pick)


func _start(ids: Array, flags := {}) -> void:
	main.company = CompanyS.found({"name": "Aldric", "cls": "oathsworn", "sex": "m"})
	for id in ids:
		main.company.add_candidate(id)
	for c in main.company.party.members:
		Growth.catch_up(c, 8)
		c.restore()
	main.company.flags.merge(flags, true)
	main.company.party.supplies.torches = 5
	L.begin(main.company)


func _go() -> void:
	await process_frame
	Engine.time_scale = 3.0 if out != "" else 8.0
	main = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(main)
	await process_frame
	main.menu.hide()
	paused = false
	for c in main.get_children():
		if c.get_script() == main.CreateS:
			c.queue_free()
	_start(["anselm", "isolde", "jun"])
	var co = main.company
	ok(L.steps(co, L.GATE, true) == -1, "the way down is shut")
	await _boss(L.NEST)
	ok(co.flags.get("lab_gate", false) and not co.flags.get("lab_mulu", false) and co.party.find("mulu") == null, "the Gnaw-mother only opens the way")
	ok(L.NEST_EMPTY[0] in said and not L.MULU[0] in said, "and Mulu is not there")
	await _boss(L.PRISON)
	ok(co.flags.get("lab_two", false) and co.flags.get("lab_mulu", false) and co.party.find("mulu") in co.party.members, "Mulu comes out of the last cell")
	ok(L.MULU[0] in said and L.MULU_JOINS[0] in said, "and says so: %s" % [said])
	ok(co.party.find("mulu") != null and co.party.find("mulu").level >= co.party.leader().level - 1, "as strong as the others")
	_start(["anselm", "isolde", "jun", "bertram"], {"lab_mother": true, "lab_gate": true})
	await _boss(L.PRISON)
	ok(L.MULU_WAITS in said and main.company.party.find("mulu") == null and main.company.flags.get("lab_mulu", false), "a full party: she waits in the tavern")
	_start(["anselm", "mulu"], {"lab_mother": true, "lab_gate": true, "lab_mulu": true})
	await _boss(L.PRISON)
	ok(not L.MULU[0] in said and main.company.party.members.filter(func(c): return c.id == "mulu").size() == 1, "old save: only one Mulu")
	print("ALL PASSED (%d checks)" % n if bad == 0 else "FAILED: %d" % bad)
	quit()
