extends "res://scripts/battle/battle_scene.gd"
# The hometown on its last quiet morning (GDD 6.8): one screen of the village, drawn like a
# battle backdrop, with people to walk up to and talk to. Arrows at the edges lead to the
# next screen. Who stands where and what they say: scripts/data/village.gd.
#
#   Left / Right, or tap an arrow   walk; past the edge is the next screen
#   E / Enter, or tap someone       talk (tap walks there first)
#   1-9, or tap an answer           answer
# Who has been met is kept in company.flags.met, so it survives changing screens.

signal set_out                      # left by the east gate

const Village = preload("res://scripts/data/village.gd")
const Greetings = preload("res://scripts/data/greetings.gd")
const DialogueS = preload("res://scripts/ui/dialogue.gd")
const NeedsS = preload("res://scripts/ui/needs_bar.gd")
const CampS = preload("res://scripts/world/camp_scene.gd")
const GearS = preload("res://scripts/ui/gear_screen.gd")
const Gear = preload("res://scripts/data/gear.gd")
const Guide = preload("res://scripts/ui/guide.gd")
const PackS = preload("res://scripts/ui/pack.gd")
const QuestLogS = preload("res://scripts/ui/quest_log.gd")
const LevelS = preload("res://scripts/ui/level_up.gd")
const CUE := preload("res://assets/sprites/ui/bubble_cue.png")
const EDGE := 26.0                  # how close to the screen edge the leader can walk

var company
var part := 0
var leader
var people := {}                    # id -> fighter node
var talk                            # the speech bubble
var needs                           # the strip at the top; tapping it opens the pack
var pack
var gate_menu := false
var goal_x := -1.0                  # where a tap sent the leader (-1 = nowhere)
var goal_id := ""                   # who to talk to on arrival
var goal_go := 0                    # -1 / 1: change screen on arrival
var leaving := false
var walking_on := false             # leaving along the road, so the next screen slides in
var arriving := false               # Niamh is walking in
var quiet := false                  # no fade from black: the screen slides in instead
var _phase := 0.0
var _pan := 0.0                     # -1 left edge .. 1 right edge, follows the leader softly
var _cues := {}
var _name: Label
var _arrows: Array = []             # [{node, dir, rect}]
var _row: Node2D
var _shadows: Node


######################################### Setup ##############################################

# Which places and people: the forest replaces this with its own.
func world():
	return Village


func open(co, part_: int, side: int) -> void:
	company = co
	part = part_
	if not company.flags.has("met"):
		company.flags["met"] = []
	setup(world().PARTS[part].place, [], [])
	_shadows = ground.get_child(1)
	_row = ground.get_child(2)
	for id in world().PEOPLE:
		if world().PEOPLE[id].part == part and (id != Village.NIAMH or met(id)) and _is_here(id):
			_add(id)
	leader = _fighter(company.party.leader().look(), false, false, 60.0 if side < 0 else VIEW.x - 60.0, _row, _shadows)
	leader.face(side > 0)
	_pan = _pan_goal()
	for dir in _ways():
		_arrow(dir)
	_name = UI.label("", 9, UI.GOLD)
	_name.size = Vector2(160, 12)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage.add_child(_name)
	needs = NeedsS.new()
	needs.party = company.party
	add_child(needs)
	talk = DialogueS.new()
	add_child(talk)
	var fade := UI.veil(self, Color.BLACK)
	fade.visible = not quiet
	create_tween().tween_property(fade, "color:a", 0.0, 0.35)
	if world() == Village and part == Village.PEOPLE[Village.NIAMH].part and met(Village.ELDER) and not met(Village.NIAMH):
		_niamh_arrives()


# People who only come after a place on the war map has been won ("after").
func _is_here(id: String) -> bool:
	if world() == Village and id == Village.role(company.party.leader().cls):      # that is you
		return false
	var a: String = world().PEOPLE[id].get("after", "")
	return a == "" or a in company.flags.get("map_won", [])


# Which ways lead on from here.
func _ways() -> Array:
	return [-1, 1] if part > 0 else [1]


func _add(id: String):
	var d: Dictionary = Village.PEOPLE[id]
	var f = _fighter(d.file if d.has("file") else _recruit_file(id), false, true, d.x, _row, _shadows)
	f.face(d.left)
	people[id] = f
	_cue(id)
	return f


func _cue(id: String) -> void:
	var c := Sprite2D.new()
	c.texture = CUE
	stage.add_child(c)
	_cues[id] = c


func _candidate(id: String) -> Dictionary:
	for c in Cfg.CANDIDATES:
		if c.id == id:
			return c
	return {}


func _recruit_file(id: String) -> String:
	var c := _candidate(id)
	return Cfg.look(c.cls, c.sex)


func met(id: String) -> bool:
	return id in company.flags.met


func _hint() -> String:
	return ""


# What stands under an arrow.
func _way_name(dir: int) -> String:
	var next: int = part + dir
	return world().LAST if next >= world().PARTS.size() else world().PARTS[next].name


# A gold arrow with the name of what lies that way: at the edge of the screen, or in the
# open gate on the last one (there it belongs to the buildings and moves with them).
func _arrow(dir: int) -> void:
	var next: int = part + dir
	var last: bool = next >= world().PARTS.size()
	var gate: bool = last and world() == Village
	var n := Node2D.new()
	n.position = Village.GATE if gate else Vector2(22.0 if dir < 0 else VIEW.x - 22.0, 226.0)
	var turn_to := -PI / 2.0 if gate else (PI if dir < 0 else 0.0)
	for k in 2:                     # dark edge, then gold
		var p := Polygon2D.new()
		var g := 3.0 if k == 0 else 0.0
		p.polygon = PackedVector2Array([Vector2(11.0 + g * 1.4, 0), Vector2(-7.0 - g, -11.0 - g * 1.4), Vector2(-2.0 - g, 0), Vector2(-7.0 - g, 11.0 + g * 1.4)])
		p.color = Color(0.07, 0.05, 0.05, 0.9) if k == 0 else UI.GOLD
		p.rotation = turn_to
		p.scale = Vector2(0.75, 0.75)
		n.add_child(p)
	var l := UI.label(_way_name(dir), 8, UI.PARCHMENT)
	var w := UI.text_w(l.text, 8)
	l.position = Vector2(-w / 2.0, 15.0) if gate else Vector2(-14.0 if dir < 0 else 14.0 - w, 17.0)
	l.position = l.position.round()
	n.add_child(l)
	if gate:
		layers[mid_index].node.add_child(n)
	else:
		stage.add_child(n)
	n.modulate.a = 0.85
	_arrows.append({"node": n, "dir": dir, "at": n.position, "way": Vector2.from_angle(turn_to), "gate": gate})


######################################### Where Next #########################################
# A gold line at the top says what to do next, and "Next" stands over the way there: an arrow at the
# edge, a door, or somebody in this street. The city has its own next(): scripts/data/advice.gd.

var _next := {}                     # {part, id, words}
var _next_t := 0.0
var _line: Node2D                   # the gold line at the top
var _flag: Node2D                   # "Next", over the way there
const LINE := Rect2(346, 27, 290, 17)


# {part, id, words}: where the story goes on. {} = nothing to show.
func next() -> Dictionary:
	if world() != Village:
		return {}
	if not met(Village.ELDER):
		return {"part": Village.PEOPLE[Village.ELDER].part, "id": Village.ELDER, "words": "Speak with the elder"}
	return {"part": world().PARTS.size(), "id": "", "words": "Find companions, then leave by the gate"}


func _line_rect() -> Rect2:
	var w: float = UI.text_w("Next: " + _next.get("words", ""), 9) + 14.0
	return Rect2(LINE.end.x - w, LINE.position.y, w, LINE.size.y)


# From here to there: "" and a direction, or the id of what to go to.
func _toward(to: Dictionary) -> Array:
	return [to.id, 0] if to.part == part else ["", signi(to.part - part)]


func _show_next(dt: float, free: bool) -> void:
	_next_t -= dt
	if _next_t <= 0.0:
		_next_t = 0.4
		_next = next()
		if _line == null and not _next.is_empty():
			_line = Node2D.new()
			_line.draw.connect(func():
				var r := _line_rect()
				_line.draw_rect(r, Color(0.04, 0.03, 0.03, 0.78))
				UI.draw_text(_line, "Next: " + _next.get("words", ""), r.position + Vector2(7, 12), 9, UI.GOLD))
			stage.add_child(_line)
			_flag = Node2D.new()
			_flag.draw.connect(func():
				_flag.draw_rect(Rect2(-17, -9, 34, 12), Color(0.04, 0.03, 0.03, 0.8))
				UI.draw_text(_flag, "Next", Vector2(-17, 0), 9, UI.GOLD, 34, 1)
				for i in 4:
					_flag.draw_rect(Rect2(Vector2(-3 + i, 4 + i), Vector2(7 - i * 2, 1)), UI.GOLD))
			stage.add_child(_flag)
		if _line != null:
			_line.queue_redraw()
	if _line == null:
		return
	_line.visible = free and not _next.is_empty()
	_flag.visible = false
	if not _line.visible:
		return
	var way := _toward(_next)
	var bob := Vector2(0, 2.0 * sin(_t * 3.0))
	for a in _arrows:
		var on: bool = a.dir == way[1]
		a.node.modulate.a = 1.0 if on or way[1] == 0 else 0.5
		if on:
			_flag.visible = true
			_flag.position = (a.node.global_position - stage.position + Vector2(0, -24) + bob).round()
	if way[0] != "" and people.has(way[0]):
		_flag.visible = true
		_flag.position = (_over(way[0]) + bob).round()


# Where "Next" stands over somebody: above the name.
func _over(id: String) -> Vector2:
	var f = people[id]
	return f.get_global_transform().origin - stage.position + Vector2(0, -f.height - 42.0)


######################################### Walking ############################################

# The camera follows the leader across the screen, so near things pass faster than far ones.
func _slide() -> float:
	return _pan * Cfg.VILLAGE_PAN + 0.6 * sin(TAU * _t / 7.0)


func _pan_goal() -> float:
	return clampf((_x(leader) - VIEW.x / 2.0) / (VIEW.x / 2.0 - EDGE), -1.0, 1.0)


func _process(dt: float) -> void:
	_make_room(talk, dt)
	if needs != null:
		needs.gold = company.gold
		needs.position.x = stage.position.x
	if leader != null:
		_pan = lerpf(_pan, _pan_goal(), 1.0 - exp(-4.0 * dt))
	super(dt)
	if leader == null:
		return
	for a in _arrows:
		a.node.position = a.at + a.way * 2.0 * sin(_t * 3.0)
	var free: bool = not talk.talking and not leaving and not arriving
	_calm = _calm + dt if free else 0.0
	if _calm > 0.9 and not company.risen.is_empty():      # a new level: show it as soon as nobody is talking
		open_levels()
		return
	var move := 0.0
	if free:
		move = float(Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A))
		if move != 0.0:
			_forget_goal()
		elif goal_x >= 0.0:
			move = signf(goal_x - _x(leader))
			if absf(goal_x - _x(leader)) <= Cfg.VILLAGE_WALK * dt:
				move = 0.0
				_arrived()
	if move != 0.0:
		leader.face(move < 0.0)
		_phase += dt * 11.0
		_walk_to(_x(leader) + move * Cfg.VILLAGE_WALK * dt)
	else:
		_phase = 0.0
	leader.step(_phase)
	_marks(free)
	_show_next(dt, free)
	if _calm > 0.5 and not _next.is_empty():
		if not Guide.tell(self, company, "keys", Rect2(needs.position + needs.cog().position, needs.cog().size)):
			Guide.tell(self, company, "village" if world() == Village else "city", _line_rect())


# Where something is along the path, whichever layer it stands in.
func _x(f) -> float:
	return f.global_position.x - stage.position.x - ground.position.x - (ART.x - VIEW.x) / 2.0


func _walk_to(x: float) -> void:
	var dir := 0
	if x < EDGE:
		dir = -1
	elif x > VIEW.x - EDGE:
		dir = 1
	leader.position.x = clampf(x, EDGE, VIEW.x - EDGE) + (ART.x - VIEW.x) / 2.0
	if dir != 0:
		_edge(dir)


func _forget_goal() -> void:
	goal_x = -1.0
	goal_id = ""
	goal_go = 0


func _arrived() -> void:
	var id := goal_id
	var dir := goal_go
	_forget_goal()
	if dir != 0:
		_edge(dir)
	elif id != "":
		speak(id)


# At the edge of a screen: the next one, or out of the village.
func _edge(dir: int) -> void:
	var next := part + dir
	if leaving or next < 0:
		return
	if next < world().PARTS.size():
		leaving = true
		walking_on = true
		go.emit(dir)
	elif not met(Village.ELDER):
		leader.position.x -= 14.0
		talk.open(leader, company.party.leader().name, [Village.GATE_WAIT], [], Callable())
	elif not gate_menu:
		_gate()


func _gate() -> void:
	gate_menu = true
	leader.position.x -= 14.0
	var names: Array = []
	for m in company.party.members:
		if not m.is_leader:
			names.append(m.name)
	talk.open(leader, company.party.leader().name,
		["Then we take the forest road. " + ("These people are coming with me: %s." % ", ".join(names) if not names.is_empty() else "It seems I am going alone.")],
		[{"text": "Set out."}, {"text": "Not yet."}], func(i):
			gate_menu = false
			if i == 0:
				leaving = true
				set_out.emit())


######################################### Talking ############################################

func nearest() -> String:
	var best := ""
	var d := Cfg.VILLAGE_REACH
	for id in people:
		var k := absf(_x(people[id]) - _x(leader))
		if k < d:
			d = k
			best = id
	return best


# Only over whoever we are walking past: their name, and "..." if we have not met yet.
func _marks(free: bool) -> void:
	var near := nearest() if free else ""
	for id in people:
		var f = people[id]
		_cues[id].visible = id == near and not met(id)
		_cues[id].position = (f.get_global_transform().origin - stage.position + Vector2(0, -f.height - 10.0)).round()
	_name.visible = near != ""
	if near != "":
		var f = people[near]
		_name.text = name_of(near)
		_name.position = (f.get_global_transform().origin - stage.position + Vector2(-80, -f.height - (30.0 if not met(near) else 18.0))).round()


func name_of(id: String) -> String:
	if id == Village.NIAMH and met(id):
		return "Niamh"
	var d: Dictionary = Village.PEOPLE[id]
	return d.name if d.has("name") else _candidate(id).name


func speak(id: String) -> void:
	var f = people[id]
	var d: Dictionary = Village.PEOPLE[id]
	leader.face(_x(f) < _x(leader))
	f.face(_x(leader) < _x(f))
	var first := not met(id)
	var title := name_of(id)
	if first:
		company.flags.met.append(id)
		hint.text = _hint()
	if not d.has("file"):
		_recruit(id, f, title, first)
	elif id == Village.ELDER and first:
		var who = company.party.leader()
		var lines: Array = d.home.get(Village.role(who.cls), d.stranger).duplicate()
		lines[0] = lines[0] % who.name
		talk.open(f, title, lines, [], Callable())
	elif first and d.has("options"):
		talk.open(f, title, Greetings.first(id, company.party.leader(), d.first), d.options.map(func(t): return {"text": t}), func(i):
			talk.open(f, name_of(id), [d.replies[maxi(i, 0)]], [], Callable()))
	else:
		talk.open(f, title, Village.first_words(d, company.party.leader().cls) if first else d.again, [], Callable())


func _room() -> bool:
	return company.party.members.size() <= Cfg.COMPANIONS_MAX


# Someone who can come along: ask them, or tell them to stay after all.
func _recruit(id: String, f, title: String, first: bool) -> void:
	var c := _candidate(id)
	var member = company.party.find(id)
	var to_opts := func(list): return list.map(func(t): return {"text": t})
	if member != null:
		talk.open(f, title, [Village.JOINED], to_opts.call(Village.STAY), func(i):
			if i == 1:
				Gear.strip(company, member)
				company.party.remove(member))
		return
	var lines: Array = c.lines.duplicate() if first else [c.lines[-1]]
	if not _room():
		talk.open(f, title, ([lines[0]] if first else []) + [Village.FULL], [], Callable())
		return
	talk.open(f, title, lines, to_opts.call(Village.JOIN), func(i):
		if i == 0 and company.add_candidate(id):
			company.save()
			talk.open(f, title, [Village.JOINED], [], Callable()))


# She comes in by the east gate, slowly, and speaks first.
func _niamh_arrives() -> void:
	arriving = true
	var f = _add(Village.NIAMH)
	var to: Vector2 = f.position
	f.position = Vector2(Village.GATE.x, to.y - 14.0)      # out of the open gate
	f.modulate.a = 0.0
	f.shadow.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_interval(0.9)
	tw.tween_property(f, "position", to, 3.0)
	tw.parallel().tween_method(f.step, 0.0, 20.0, 3.0)
	tw.parallel().tween_property(f, "modulate:a", 1.0, 0.9)
	tw.parallel().tween_property(f.shadow, "modulate:a", 1.0, 0.9)
	tw.tween_callback(func():
		f.step(0.0)
		arriving = false
		speak(Village.NIAMH))


# Eat, drink, bandage, camp. Not in the middle of a talk or a walk to the next screen.
# Equipment: anywhere on foot; at the smithy it also sells.
func open_gear(smithy := false) -> void:
	if talk.talking or leaving or arriving:
		return
	_forget_goal()
	pack = GearS.new()
	add_child(pack)
	pack.open(company, smithy)
	pack.closed.connect(func(): needs.gold = company.gold)


var _calm := 0.0                    # how long nothing has been going on
func open_levels() -> void:
	company.risen = company.risen if not LevelS.waiting(company).is_empty() else {}
	if talk.talking or leaving or arriving or LevelS.waiting(company).is_empty():
		return
	_forget_goal()
	pack = LevelS.new()
	add_child(pack)
	pack.open(company)


func open_quests() -> void:
	if talk.talking or leaving or arriving:
		return
	_forget_goal()
	pack = QuestLogS.new()
	add_child(pack)
	pack.open(company)


func open_pack() -> void:
	if talk.talking or leaving or arriving:
		return
	_forget_goal()
	pack = PackS.new()
	add_child(pack)
	pack.open(company, _may_camp())
	pack.camp.connect(_camp)


# On the road of the prologue nobody comes at night: the story has its own demons.
func _camp() -> void:
	var c = CampS.new()
	add_child(c)
	c.open(company, _camp_place(), true, true)


func _camp_place() -> String:
	return "forest_edge"


func _may_camp() -> bool:
	return false


######################################### Input ##############################################

func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or leader == null:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_tap(event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.physical_keycode
		if k in [KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			if talk.talking:
				talk.advance()
			elif nearest() != "" and not arriving and not leaving:
				_forget_goal()
				speak(nearest())
		elif k == KEY_I:
			open_pack()
		elif k == KEY_G:
			open_gear()
		elif k == KEY_Q:
			open_quests()
		elif k == KEY_L:
			open_levels()
		elif k >= KEY_1 and k <= KEY_9:
			talk.choose(k - KEY_1)
		else:
			return
	else:
		return
	get_viewport().set_input_as_handled()


func _tap(at: Vector2) -> void:
	if talk.talking:
		talk.tap(at)
		return
	if arriving or leaving:
		return
	if needs.rise().has_point(at - needs.position):
		open_levels()
		return
	if needs.book().has_point(at - needs.position):
		open_quests()
		return
	if needs.rect().grow(3).has_point(at - needs.position):
		open_pack()
		return
	var p := at - stage.position
	_forget_goal()
	for a in _arrows:
		if Rect2(a.node.global_position - stage.position - Vector2(26, 28), Vector2(52, 58)).has_point(p):
			goal_x = Village.GATE.x - (ART.x - VIEW.x) / 2.0 if a.gate else (EDGE if a.dir < 0 else VIEW.x - EDGE)
			goal_go = a.dir
			return
	for id in people:
		var f = people[id]
		var feet: Vector2 = f.get_global_transform().origin - stage.position
		if Rect2(feet + Vector2(-24, -f.height - 18.0), Vector2(48, f.height + 24.0)).has_point(p):
			var side := -1.0 if _x(leader) <= _x(f) else 1.0
			goal_x = clampf(_x(f) + side * 50.0, EDGE + 1.0, VIEW.x - EDGE - 1.0)
			goal_id = id
			return
	goal_x = clampf(p.x - ground.position.x - (ART.x - VIEW.x) / 2.0, EDGE + 1.0, VIEW.x - EDGE - 1.0)
