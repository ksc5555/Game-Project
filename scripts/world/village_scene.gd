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
const OrderS = preload("res://scripts/ui/order.gd")
const Gear = preload("res://scripts/data/gear.gd")
const Guide = preload("res://scripts/ui/guide.gd")
const PackS = preload("res://scripts/ui/pack.gd")
const QuestLogS = preload("res://scripts/ui/quest_log.gd")
const LevelS = preload("res://scripts/ui/level_up.gd")
const CUE := preload("res://assets/sprites/ui/bubble_cue.png")
const DOOR_REACH := 120.0            # how far from a door Up still means that door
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
const GAP := 44.0                   # px between people walking in a line
var walkers: Array = []             # [{f, id, name, phase}] the companions, nearest first


######################################### Setup ##############################################

# Which places and people: the forest replaces this with its own.
func world():
	return Village


func open(co, part_: int, side: int) -> void:
	company = co
	part = part_ if part_ >= 0 and part_ < world().PARTS.size() else 0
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
	if world() == Village:
		_line_up(side)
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


######################################### Companions #########################################

# Everybody who walks with us, one behind the other, at the edge we came in by.
func _line_up(side: int) -> void:
	for m in company.party.living():
		if not m.is_leader:
			_walker(m, _x(leader) - GAP * (walkers.size() + 1) * (1.0 if side < 0 else -1.0))
			walkers[-1].f.face(side > 0)


func _walker(m, x: float) -> void:
	walkers.append({"f": _fighter(m.look(), false, true, x, _row, _shadows), "id": m.id, "name": m.name, "phase": 0.0})


# Somebody joined, or stays behind: they fall in at once, straight from where they stand, or go back to their place.
func _gather() -> void:
	for w in walkers.filter(func(x): return _candidate(x.id) != {} and not company.party.members.any(func(m): return m.id == x.id) and x.id != "feldor"):
		walkers.erase(w)
		w.f.shadow.queue_free()
		w.f.queue_free()
		if world() == Village and Village.PEOPLE.has(w.id) and Village.PEOPLE[w.id].part == part:
			_add(w.id)
	for m in company.party.living():
		if m.is_leader or walkers.any(func(w): return w.id == m.id):
			continue
		if people.has(m.id):
			walkers.append({"f": people[m.id], "id": m.id, "name": m.name, "phase": 0.0})
			for s in people[m.id].get_children().filter(func(n): return n.has_method("stroll")):      # no more strolling about
				s.queue_free()
			people.erase(m.id)
			_cues[m.id].queue_free()
			_cues.erase(m.id)
		else:
			_walker(m, _x(leader) - GAP * (walkers.size() + 1))


# Each one follows the one in front.
func _trail(dt: float) -> void:
	var ahead: float = _x(leader)
	for w in walkers:
		if w.has("ahead"):             # somebody who has stepped to the front (labyrinth_scene.gd)
			continue
		var f = w.f
		var gap := ahead - _x(f)
		if absf(gap) > GAP + 1.0:
			f.position.x += signf(gap) * minf(absf(gap) - GAP, Cfg.VILLAGE_WALK * 1.15 * dt)
			f.face(gap < 0.0)
			w.phase += dt * 11.0
		else:
			w.phase = 0.0
		if not w.has("silent"):
			f.step(w.phase)
		ahead = _x(f)


# People who only come after a place on the war map has been won ("after").
func _is_here(id: String) -> bool:
	if world() == Village and id == Village.role(company.party.leader().cls):      # that is you
		return false
	if company.party.members.any(func(m): return m.id == id):      # they walk with us
		return false
	if world().PEOPLE[id].has("deed") and not world().PEOPLE[id].deed in company.flags.get("deeds", []):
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
	return Cfg.look(c.cls, company.sex_of(id))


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
# A small sign at the right says which quest we follow and what to do now, and "Next" stands over the way there: an arrow at the
# edge, a door, or somebody in this street. The city has its own next(): scripts/data/advice.gd.

var _next := {}                     # {part, id, words}
var _next_t := 0.0
var _sign := {}                     # what it says (Advice.sign_)
var _line: Node2D                   # the sign at the right
var _flag: Node2D                   # "Next", over the way there
const Tracker = preload("res://scripts/ui/tracker.gd")
const Advice = preload("res://scripts/data/advice.gd")
const LINE := Rect2(640.0 - Tracker.W - 4.0, 29, Tracker.W, 17)      # its place and width; it grows with the words


# {part, id, words, flag}: where the story goes on (flag = the word over it, if not "Next"). {} = nothing to show.
func next() -> Dictionary:
	if world() != Village:
		return {}
	if not met(Village.ELDER):
		return {"part": Village.PEOPLE[Village.ELDER].part, "id": Village.ELDER, "words": "Speak with the elder"}
	return {"part": world().PARTS.size(), "id": "", "words": "Find companions, then leave by the gate"}


func _line_rect() -> Rect2:
	return Rect2(LINE.position, Tracker.size(_sign.get("todo", [])))


# From here to there: "" and a direction, or the id of what to go to.
func _toward(to: Dictionary) -> Array:
	return [to.id, 0] if to.part == part else ["", signi(to.part - part)]


func _show_next(dt: float, free: bool) -> void:
	_next_t -= dt
	if _next_t <= 0.0:
		_next_t = 0.4
		_next = next()
		_sign = {} if _next.is_empty() else Advice.sign_(company, _next)
		if _line == null and not _next.is_empty():
			_line = Node2D.new()
			_line.draw.connect(func():
				var r := _line_rect()
				if not _sign.is_empty():
					Tracker.draw(_line, r.position, _sign.title, _sign.todo))
			stage.add_child(_line)
			_flag = Node2D.new()
			_flag.draw.connect(func():
				var word: String = _next.get("flag", "Next")
				var w := UI.text_w(word, 9) + 12.0
				UI.draw_text(_flag, word, Vector2(-w / 2.0, 0), 9, UI.GOLD, w, 1)
				for i in 5:                 # its dark edge, then the arrow
					_flag.draw_rect(Rect2(Vector2(-5 + i, 3 + i), Vector2(11 - i * 2, 2)), Color(0.04, 0.03, 0.03, 0.8))
				for i in 4:
					_flag.draw_rect(Rect2(Vector2(-3 + i, 4 + i), Vector2(7 - i * 2, 1)), UI.GOLD))
			stage.add_child(_flag)
		if _line != null:
			_line.queue_redraw()
			_flag.queue_redraw()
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
		if move == 0.0:
			goal_keeps = false
		elif goal_keeps:                # Up or Down was pressed while still walking: that wins until the arrow is let go
			move = 0.0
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
	_tried()
	_trail(dt)
	_marks(free)
	_show_next(dt, free)
	if _calm > 0.5 and not _next.is_empty() and world() == Village:
		_teach()


# The first minutes, one thing at a time: walking, the strip at the top from left to right, the sign, and talking.
func _teach() -> void:
	if not company.flags.get("met", []).is_empty() and company.flags.has("lessons") and not "talk" in company.flags.lessons:
		company.flags.lessons.append("talk")      # they have found out by themselves
	var on := func(r: Rect2) -> Rect2: return Rect2(needs.position + r.position, r.size)
	for l in [["walk", Rect2()], ["needs", Rect2()], ["supplies", Rect2()], ["book", on.call(needs.book())], ["keys", on.call(needs.cog())], ["village", _line_rect()], ["talk", Rect2()]]:
		if Guide.tell(self, company, l[0], l[1]):
			return


# Walking and talking are learned by doing them.
var _from := -1.0
func _tried() -> void:
	var g = get_tree().get_first_node_in_group("guide")
	if g == null or g.is_queued_for_deletion() or not g.id in Guide.DO:
		return
	if _from < 0.0:
		_from = _x(leader)
	if (g.id == "walk" and absf(_x(leader) - _from) > 50.0) or (g.id == "talk" and talk.talking):
		g.close()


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


var goal_keeps := false
func _forget_goal() -> void:
	goal_keeps = false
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
	if company.party.members.size() > 1:      # not alone: off we go, nothing more to ask
		leaving = true
		set_out.emit()
		return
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
	var to_opts := func(list): return list.map(func(t): return {"text": t})
	var lines: Array = c.lines.duplicate() if first else [c.lines[-1]]
	if not _room():                         # one of us could stay in their place
		var ours: Array = company.party.members.filter(func(m): return not m.is_leader)
		talk.open(f, title, ([lines[0]] if first else []) + [Village.FULL], to_opts.call(ours.map(func(m): return "%s stays, you come." % m.name) + ["We are enough."]), func(i):
			if i < 0 or i >= ours.size():
				return
			Gear.strip(company, ours[i])
			company.party.remove(ours[i])
			_come(id, title))
		return
	talk.open(f, title, lines, to_opts.call(Village.JOIN), func(i):
		if i == 0:
			_come(id, title))


func _come(id: String, title: String) -> void:
	if not company.add_candidate(id):
		return
	company.save()
	_gather()
	talk.open(walkers.filter(func(w): return w.id == id)[0].f, title, [Village.JOINED], [], Callable())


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


# Who stands in front and who behind.
func open_order(after := Callable()) -> void:
	if talk.talking or leaving or arriving or company.party.members.size() < 2:
		return
	_forget_goal()
	var g = get_tree().get_first_node_in_group("guide")
	if g != null and g.id == "company":      # they found the key
		g.close()
	pack = OrderS.new()
	add_child(pack)
	pack.open(company)
	if after.is_valid():
		pack.closed.connect(after)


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
		elif k in [KEY_UP, KEY_W] and not talk.talking:
			_up()
		elif k == KEY_I:
			open_pack()
		elif k == KEY_G:
			open_gear()
		elif k == KEY_Q:
			open_quests()
		elif k == KEY_F and not event.is_command_or_control_pressed():
			open_order()
		elif k == KEY_L:
			open_levels()
		elif k >= KEY_1 and k <= KEY_9:
			talk.choose(k - KEY_1)
		else:
			return
	else:
		return
	get_viewport().set_input_as_handled()


# Up goes through what lies behind: the village gate, or the nearest door of a street.
func _up() -> void:
	if arriving or leaving:
		return
	for a in _arrows:
		if a.gate:
			_forget_goal()
			goal_x = Village.GATE.x - (ART.x - VIEW.x) / 2.0
			goal_go = a.dir
			goal_keeps = true
			return
	var best := ""
	for id in people:
		if world().PEOPLE.get(id, {}).get("does", "") in ["door", "gate", "laby"] and absf(_x(people[id]) - _x(leader)) < DOOR_REACH and (best == "" or absf(_x(people[id]) - _x(leader)) < absf(_x(people[best]) - _x(leader))):
			best = id
	if best != "":
		_forget_goal()
		goal_x = clampf(_x(people[best]), EDGE + 1.0, VIEW.x - EDGE - 1.0)
		goal_id = best
		goal_keeps = true


func _tap(at: Vector2) -> void:
	if talk.talking:
		talk.tap(at)
		return
	if arriving or leaving:
		return
	if needs.rise().has_point(at - needs.position):
		open_levels()
		return
	if needs.order().has_point(at - needs.position):
		open_order()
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
