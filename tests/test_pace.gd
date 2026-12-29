extends SceneTree
# Pictures a second: fast while something moves, slower while the game waits, nearly none in the background.
const Settings = preload("res://scripts/core/settings.gd")
var bad := 0
var n := 0


class Shown extends Node:
	var _pan := 0.0
	var leader: Node2D
	var rules = null
	var state := "menu"


class Main extends Node:
	var screen: Node


func ok(right: bool, what: String) -> void:
	n += 1
	if not right:
		bad += 1
		print("FAIL ", what)


func _init() -> void: _go.call_deferred()


func rest(p) -> void:                    # until the last movement is over
	for i in 3:
		await process_frame
	p._fast = 0.0
	await process_frame


func _go() -> void:
	Settings.put("speed", "Smooth")
	var m := Main.new()
	var s := Shown.new()
	s.leader = Node2D.new()
	s.add_child(s.leader)
	m.screen = s
	m.add_child(s)
	var p = load("res://scripts/core/pace.gd").new()
	m.add_child(p)
	root.add_child(m)
	await rest(p)
	ok(p.wanted() == p.WAITING, "nothing moves: slower")
	s.leader.position.x += 5.0
	await process_frame
	await process_frame
	ok(p.wanted() == p.MOVING, "the leader walks")
	await rest(p)
	var tw := s.create_tween()
	tw.tween_property(s.leader, "rotation", 1.0, 30.0)
	await process_frame
	await process_frame
	ok(p.wanted() == p.MOVING, "somebody is moved")
	tw.kill()
	var ever := s.create_tween().set_loops()
	ever.tween_property(s.leader, "rotation", 1.0, 1.0)
	await rest(p)
	ok(p.wanted() == p.WAITING, "something that goes round for ever does not count")
	s.rules = RefCounted.new()
	s.state = "wait"
	await process_frame
	await process_frame
	ok(p.wanted() == p.MOVING, "a battle goes on")
	s.state = "target"
	await rest(p)
	ok(p.wanted() == p.WAITING, "the player chooses")
	var k := InputEventKey.new()
	k.pressed = true
	p._input(k)
	ok(p.wanted() == p.MOVING, "a key wakes it at once")
	p.alone = 70.0
	await rest(p)
	ok(p.wanted() == p.NOBODY, "nobody there for a minute")
	p._input(k)
	ok(p.wanted() == p.MOVING, "somebody is back")
	Settings.put("speed", "Cool and quiet")
	ok(p.wanted() == p.WAITING, "cool and quiet: never faster")
	p.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	ok(p.wanted() == p.AWAY, "another window is in front")
	p.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	Settings.put("speed", "Smooth")
	ok(p.wanted() == p.MOVING, "back again: awake at once")
	m.queue_free()
	Engine.max_fps = 0
	print("%d checks, %d wrong: %s" % [n, bad, "ALL PASSED" if bad == 0 else "FAILED"])
	quit(0 if bad == 0 else 1)
