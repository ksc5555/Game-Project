extends SceneTree
# The lessons outside of battles: a level-up, the gear, the quest board, a camp, the torch, a chest. Each one
# shows once, the game waits, the box stays on the screen, and nothing is left behind.
#   godot --headless --path . --script tests/test_guide.gd
var bad := 0
var n := 0
var main

func ok(good: bool, what: String) -> void:
	n += 1
	if not good:
		bad += 1
		print("FAIL ", what)

func _init() -> void:
	_go.call_deferred()

func guide():
	return get_first_node_in_group("guide")

func shot(id: String) -> void:
	for i in 200:
		await process_frame
		if guide() != null:
			break
	var g = guide()
	ok(g != null and g.id == id, id + " is explained")
	if g == null:
		return
	ok(paused and Rect2(0, 0, 640, 360).encloses(g.box()) and Rect2(0, 0, 640, 360).encloses(g.lit), id + ": the game waits, all of it is on the screen")
	ok(g.lines().size() <= 1, id + ": one line")
	g.close()
	await process_frame
	await process_frame
	ok(guide() == null and id in main.company.flags.lessons, id + " is learned")

func _go():
	await process_frame
	main = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate(); root.add_child(main)
	await create_timer(0.3).timeout
	for c in main.get_children():
		if c.get_script() == main.CreateS: c.queue_free()
	main.menu.hide(); main.menu.is_open = false; paused = false
	var co = main.CompanyS.found({"name": "Edda", "cls": "oathsworn", "sex": "f"})
	for id in ["bertram", "anselm", "isolde", "jun"]: co.add_candidate(id)
	co.gold = 60
	co.flags.merge({"stage": "act1", "queen": true, "met": ["master"], "beaten": [], "map_won": ["meadow", "camp"], "map_seen": ["meadow", "camp"], "map_at": "camp", "lessons": ["keys", "village", "city", "map", "shop"]}, true)
	co.party.supplies.torches = 5
	main.company = co
	for q in [["level", "res://scripts/ui/level_up.gd"], ["gear", "res://scripts/ui/gear_screen.gd"], ["board", "res://scripts/ui/board.gd"]]:
		if q[0] == "level": load("res://scripts/data/growth.gd").reward(co, 60)
		var p = load(q[1]).new(); root.add_child(p); p.open(co); await shot(q[0]); p.close(); await process_frame
		p = load(q[1]).new(); root.add_child(p); p.open(co); await process_frame; ok(guide() == null, q[0] + ": only once"); p.close(); await process_frame
	co.risen = {}
	main._map(); await create_timer(0.5).timeout
	await create_timer(0.8).timeout
	await process_frame                  # the old map must not open the level-up page while it is being replaced
	co.party.leader().points += 1; co.risen = {"leader": 1}
	main._map(); await process_frame; await process_frame
	ok(not paused, "a new map while somebody rose: not frozen")
	co.risen = {}
	main.screen._camp(false, true); await shot("camp"); 
	paused = false
	main._descend(); await shot("abyss")
	main.Laby.run(co)["cell"] = 27
	main._below(27, -1, 320.0); await create_timer(1.0).timeout
	ok(guide() == null, "the torch: only once")
	main.screen._chest(main.Laby.run(co)); await shot("chest")
	ok(main.screen.talk.talking, "then the question about the lock")
	print("ALL PASSED (%d checks)" % n if bad == 0 else "%d of %d FAILED" % [bad, n])
	quit(1 if bad > 0 else 0)
