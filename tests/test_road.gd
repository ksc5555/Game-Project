extends SceneTree
# On the war map: whoever chooses the capital gets to the capital, from everywhere, without a scene on the way.
#   HOME=<a scratch folder> godot --headless --path . --script tests/test_road.gd

const M = preload("res://scripts/data/missions.gd")
var bad := 0


func _init() -> void:
	_go.call_deferred()


func ok(good: bool, what: String) -> void:
	if not good:
		bad += 1
		print("FAIL ", what)


func _go() -> void:
	await process_frame
	var main = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(main)
	await process_frame
	main.menu.hide()
	paused = false
	Engine.time_scale = 25.0
	for from in M.NODES.keys().filter(func(k): return k != M.START and k != M.BOSS):
		for n in 4:
			var end: Array = await _walk(main, from, M.START, n)
			ok(end[0] in ["city", "ambush"], "from %s to the capital: %s" % [from, end])
	# at the place we chose, people still wait for us
	var met := 0
	for n in 12:
		var end: Array = await _walk(main, "meadow", "camp", n)
		met += 1 if end[0] == "meeting" else 0
		ok(end[0] != "meeting" or end[1] == "camp", "a meeting only where we wanted to go: %s" % [end])
	ok(met > 0, "there are still meetings")
	print("ALL PASSED" if bad == 0 else "FAILED: %d" % bad)
	quit(0 if bad == 0 else 1)


# Where the way ends, and what stopped us: ["city" / "mission" / "meeting" / "ambush" / "", the place]
func _walk(main, from: String, to: String, n: int) -> Array:
	seed(n)
	var co = main.CompanyS.found({"name": "Edda", "cls": "monk", "sex": "m"})
	var all: Array = M.NODES.keys().filter(func(k): return k != M.START and k != M.BOSS)
	co.flags.merge({"stage": "act1", "queen": true, "lessons": ["skip"], "met": ["master"], "map_won": all, "map_seen": all, "map_at": from}, true)
	var m = main.MapS.new()
	root.add_child(m)
	var got := [""]
	m.city.connect(func(): got[0] = "city")
	m.arrived.connect(func(_i): got[0] = "mission")
	m.meet.connect(func(_i): got[0] = "meeting")
	m.ambush.connect(func(_f): got[0] = "ambush")
	m.open(co)
	m.choose(to)
	m.act()
	for t in 2000:
		await process_frame
		if got[0] != "" or not m.going:
			break
	var out := [got[0], m.at()]
	m.queue_free()
	return out
