extends SceneTree
# The title screen: Start leads to a new hero, or to the saved companies; play, delete, back; it goes away in a game.
#   godot --headless --path . --script tests/test_title.gd
const CompanyS = preload("res://scripts/data/company.gd")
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

func key(k: int) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = true
	Input.parse_input_event(e)
	await process_frame
	await process_frame

func _of(script) -> Array:
	return main.get_children().filter(func(x): return x.get_script() == script and not x.is_queued_for_deletion())

func _go() -> void:
	CompanyS.base = "user://test_title.json"
	for i in [1, 2, 3]:
		CompanyS.delete_slot(i)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	ok(_of(main.TitleS).size() == 1 and _of(main.CreateS).is_empty(), "first the title")
	await key(KEY_ENTER)
	ok(_of(main.TitleS).is_empty() and _of(main.CreateS).size() == 1 and CompanyS.slot == 1, "no saves: a new hero")
	await key(KEY_ESCAPE)
	ok(_of(main.TitleS).size() == 1 and _of(main.CreateS).is_empty() and not paused, "and back to the title")
	await key(KEY_DOWN)
	await key(KEY_ENTER)
	var o = get_first_node_in_group("settings")
	ok(o.is_open, "the settings")
	await key(KEY_ESCAPE)
	ok(not o.is_open and _of(main.TitleS).size() == 1, "closed again")
	for i in [1, 2]:
		CompanyS.slot = i
		var co = CompanyS.found({"name": "Wren", "cls": "archer", "sex": "f"})
		co.flags.stage = "act1"
		co.flags.queen = true
		co.save()
	_of(main.TitleS)[0].queue_free()
	main._title()
	await process_frame
	await key(KEY_ENTER)
	var t = _of(main.TitleS)[0]
	ok(t.page == "slots" and t.cos[0] != null and t.cos[1] != null and t.cos[2] == null, "two companies and an empty place")
	await key(KEY_ESCAPE)
	ok(t.page == "title", "Esc goes back")
	t.turn("slots")
	await key(KEY_UP)
	await key(KEY_ENTER)
	ok(t.page == "title", "the arrows reach Back")
	t.turn("slots")
	await key(KEY_RIGHT)
	await key(KEY_DOWN)
	ok(t.on_ == "drop" and t.pick == 1, "and Delete")
	await key(KEY_RIGHT)
	ok(t.on_ == "play" and t.pick == 2, "an empty place has no Delete")
	await key(KEY_LEFT)
	await key(KEY_DOWN)
	await key(KEY_ENTER)
	ok(main.menu.is_open and 2 in CompanyS.used_slots(), "deleting asks first")
	main.menu.choose(0)
	await process_frame
	ok(2 in CompanyS.used_slots() and _of(main.TitleS).size() == 1, "no: it is kept")
	await key(KEY_X)
	main.menu.choose(1)
	await process_frame
	await process_frame
	ok(CompanyS.used_slots() == [1], "yes: it is gone, and only that one")
	t = _of(main.TitleS)[0]
	t.turn("slots")
	await key(KEY_ENTER)
	await process_frame
	ok(main.screen != null and main.company.party.leader().name == "Wren" and _of(main.TitleS).is_empty(), "play: the game goes on, the title is gone")
	CompanyS.delete_slot(1)
	print("ALL PASSED (%d checks)" % n if bad == 0 else "%d of %d FAILED" % [bad, n])
	quit(1 if bad > 0 else 0)
