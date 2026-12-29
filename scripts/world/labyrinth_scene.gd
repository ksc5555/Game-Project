extends "res://scripts/world/forest_scene.gd"
# Walking the Abyss square by square: each square is one painted screen, the map in the corner
# fills in. Rules and texts: scripts/data/labyrinth.gd.
#
#   Left / Right   west and east, past the edge of the screen      Up     through the archway
#   Down           back towards us (south)                          E      look, open, climb
#   T              light a new torch        M   the large map       I      the pack
# Every key has something to tap: the gold arrows, the map, the torch under it.

signal stepped(cell: int, side: int, at: float)
signal out                          # up the stair, with the bag
signal lifted                       # the Unbound Tome's short way up

const Guild = preload("res://scripts/data/guild.gd")
const L = preload("res://scripts/data/labyrinth.gd")
const MapS = preload("res://scripts/ui/laby_map.gd")
const Growth = preload("res://scripts/data/growth.gd")
const Dreaming = preload("res://scripts/world/dreaming.gd")
const DARK := preload("res://assets/shaders/torch_dark.gdshader")
const DIM_FULL := 0.55              # how black the corners are with a fresh torch, and without one
const DIM_NONE := 0.97
const GLOOM := 0.42                 # ... and even beside the party, once it is out
const REACH_FULL := 5.8             # how far the light goes (x 128 px)
const REACH_NONE := 2.3

var lab := true
var rooms
var map
var large
var dreaming                        # the small wrong things
var from_x := 0.0
var _dice := RandomNumberGenerator.new()
var _veil: ColorRect
var _door: Node2D                   # the arrow in the archway
var _low: Node2D                    # the arrow back towards us


######################################### Setup ##############################################

func world():
	return rooms


func arch_x() -> float:
	return 492.0 if L.letter(part) == "n" else 320.0


func open(co, part_: int, side: int, at := -1.0) -> void:
	company = co
	rooms = L.Rooms.new()
	for c in range(L.squares()[-1] + 1):      # the numbers without a room stay empty
		var r: Array = L.room(c)
		rooms.PARTS.append({"place": r[0], "name": r[1]})
	part = part_
	_furnish(side)
	super(co, part_, side, at)
	from_x = _x(leader)
	if not L.guests(company, part).is_empty():
		var n = _fighter(Cfg.CLASSES.lamplighter.file, false, true, _x(leader) - GAP * (walkers.size() + 1) * (1.0 if side < 0 else -1.0), _row, _shadows)
		n.face(side > 0)
		walkers.append({"f": n, "id": "feldor", "name": "Anurak", "phase": 0.0})
	if not danger.is_empty() and not _surprise():
		_stand_guard(side)
	for g in guards:
		g.face(side < 0)
	_make_veil()
	if L.way(part, "s") != "" and L.open_way(company, part, "s"):
		_low = _pointer(Vector2(320, 326), PI)
	elif L.way(part, "s") == "=":
		_low = _pointer(Vector2(320, 326), PI)
	if rooms.PEOPLE.has("north"):
		_door = _pointer(Vector2(arch_x(), 196), 0.0)
	map = MapS.new()
	map.company = company
	map.position = Vector2(546, 34)
	add_child(map)
	_people_in()
	dreaming = Dreaming.new()
	add_child(dreaming)
	dreaming.begin(self)


# Things to look at and whoever waits here.
func _furnish(side: int) -> void:
	var k := L.letter(part)
	var p := {}
	if not L.mark(company, part).is_empty():
		p["mark"] = {"name": L.mark(company, part)[0], "at": Vector2(214, 316), "tall": 96.0}
	if k in ["a", "n"] and L.way(part, "n") != "":
		p["north"] = {"name": "Barred" if not L.open_way(company, part, "n") else "Onward", "at": Vector2(arch_x() + 24.0, 316), "tall": 128.0}
	if k == "s":
		p["up"] = {"name": "The stair to the city", "at": Vector2(344, 316), "tall": 120.0}
	if k == "u":
		p["up"] = {"name": "The steps up", "at": Vector2(344, 316), "tall": 120.0}
	if k == "d":
		p["down"] = {"name": "The gate below", "at": Vector2(344, 316), "tall": 132.0}
	if k == "g":
		p["look_2g"] = {"name": "The round door", "at": Vector2(344, 316), "tall": 140.0}
	if k == "x":
		p["down"] = {"name": "The stairs to floor 3", "at": Vector2(344, 316), "tall": 132.0}
	if k == "v":
		p["chest"] = {"name": "The chest" if not part in L.run(company).opened else "Empty", "at": Vector2(344, 316), "tall": 84.0}
	if k == "c":
		p["rest"] = {"name": "The cold camp", "at": Vector2(424, 316), "tall": 84.0}
	if not L.look(part).is_empty() and not k in ["c", "g"]:
		var at: Vector2 = {"s": Vector2(178, 316), "n": Vector2(250, 316), "h": Vector2(344, 316), "k": Vector2(344, 316), "b": Vector2(290, 316), "e": Vector2(344, 316), "f": Vector2(160, 316)}[k]
		p["look_%d%s" % [L.depth(part), k]] = {"name": {"s": "Ropes and chalk", "n": "The heap", "h": "The statues", "k": "The statues", "b": "The grating", "e": "The broken cell", "f": "The locked cell"}[k], "at": at, "tall": 96.0}
	for id in p:
		p[id]["part"] = part
	rooms.PEOPLE = p
	var foes: Array = L.waiting(company, part)
	if not foes.is_empty():
		var x: Array = [440.0, 506.0, 572.0] if foes.size() < 4 else [416.0, 474.0, 532.0, 590.0]
		rooms.FIGHTS = {part: {"id": "lab", "foes": foes, "x": x if side < 0 else x.map(func(v): return VIEW.x - v), "block": 9999.0, "line": ""}}


func _people_in() -> void:
	if not L.waiting(company, part).is_empty():
		return
	if (part == L.GATE and company.flags.get("lab_gate", false)) or (part == L.DEEP_GATE and company.flags.get("lab_two", false)):
		_stand("mage", "The Unbound Tome", L.MAGE_FILE)
	if L.stands(company, part):
		_stand("adv", L.ADVENTURERS[part].name, L.ADVENTURERS[part].file)


func _stand(id: String, name_: String, file: String) -> void:
	var f = _fighter(file, false, true, 480.0, _row, _shadows)
	f.face(true)
	people[id] = f
	rooms.PEOPLE[id] = {"name": name_, "part": part}
	_cue(id)


# The torch: light around the leader, black at the corners. The lower it burns, the closer the dark.
func _make_veil() -> void:
	_veil = ColorRect.new()
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.material = ShaderMaterial.new()
	_veil.material.shader = DARK
	stage.add_child(_veil)
	stage.move_child(_veil, _name.get_index())      # under the names and arrows added after it
	for a in _arrows:
		a.node.z_index = 1
	_name.z_index = 1
	hint.z_index = 1
	_shine()


var _lift := 0.0                    # a lantern held up high: 0 to 1

var _left := -1.0                   # how much of the torch is left as we see it: it follows softly

func _shine() -> void:
	var now := L.left(company)
	_left = now if _left < 0.0 else move_toward(_left, now, get_process_delta_time() * 0.8)
	var left := _left
	var full := get_viewport().get_visible_rect().size if is_inside_tree() else VIEW
	_veil.size = full                   # exactly the screen: no edge inside it, nothing over the next room
	_veil.position = -stage.position
	var m: ShaderMaterial = _veil.material
	m.set_shader_parameter("area", full)
	m.set_shader_parameter("amount", lerpf(DIM_NONE, DIM_FULL, left) * (1.0 - 0.75 * _lift))
	m.set_shader_parameter("gloom", GLOOM * (1.0 - left) * (1.0 - _lift))
	m.set_shader_parameter("reach", 128.0 * lerpf(REACH_NONE, REACH_FULL, left) * (1.0 + 0.012 * sin(_t * 9.0) + 0.008 * sin(_t * 23.0)))
	m.set_shader_parameter("torch", Vector2(_x(leader) + ground.position.x + (ART.x - VIEW.x) / 2.0, 250.0) + stage.position)


func _pointer(at: Vector2, turned_: float) -> Node2D:
	var n := UI.arrow()
	n.position = at
	n.rotation = turned_
	n.z_index = 1
	stage.add_child(n)
	return n


# Without a torch the dark gnaws at everyone, by the second.
var _dark_t := 0.0
var _dark_n := 0
func _fear(dt: float) -> void:
	if leaving or talk.talking or large != null or L.glow(company) != "dark":
		return
	_dark_t += dt
	if _dark_t < L.DARK_EVERY:
		return
	_dark_t = 0.0
	for c in company.party.living():
		c.lose_mind(L.DARK_MIND)
	if _dark_n % 5 == 0:
		needs.say(["The dark is getting to us. Light a torch!" if int(company.party.supplies.torches) > 0 else "The dark is getting to us, and we have no torch left."])
	_dark_n += 1


func _ways() -> Array:
	var w: Array = []
	if L.open_way(company, part, "w"):
		w.append(-1)
	if L.open_way(company, part, "e"):
		w.append(1)
	return w


func _way_name(dir: int) -> String:
	return rooms.PARTS[part + dir].name if part + dir in L.seen(company) else ""


func met(id: String) -> bool:
	return id in ["north", "up", "down", "chest"] or _key(id) in company.flags.met


# What is remembered about having looked at something: marks and people have one for each square.
func _key(id: String) -> String:
	return "lab_%s%s" % [id, str(part) if id in ["mark", "adv", "mage"] else ""]


func _may_camp() -> bool:
	return false                        # no fire that big down here; the cold camp is for resting


func _hint() -> String:
	return rooms.PARTS[part].name


######################################### Walking ############################################

func _process(dt: float) -> void:
	super(dt)
	if leader == null or _veil == null:
		return
	_shine()
	_fear(dt)
	if _calm > 0.5 and not leaving:      # one lesson a room, and not while somebody talks
		_teach()
	if _low != null:
		_low.position.y = 326.0 + 2.0 * sin(_t * 3.0)
		_low.visible = not talk.talking
	if _door != null:                   # moves with the wall it is in
		_door.position = Vector2(arch_x() + layers[mid_index].node.position.x + (ART.x - VIEW.x) / 2.0, 196.0 - 2.0 * sin(_t * 3.0))
		_door.visible = not talk.talking


# The lessons of the Abyss, one in each new room: the doors, the torch, the bag, the cold camp.
var _taught := false
func _teach() -> void:
	if _taught:
		return
	var small := Rect2(map.position, Vector2(L.W * map.size, L.H * map.size))
	for l in [["doors", small], ["abyss", Rect2(map.position + Vector2(35, L.H * map.size + 1), Vector2(54, 18))], ["lab_bag", Rect2()]] + ([["lab_rest", Rect2()]] if L.letter(part) == "c" else []):
		if l[0] == "abyss" and int(company.party.supplies.torches) <= 0:
			continue
		if Guide.tell(self, company, l[0], l[1]):
			_taught = true
			return
	_taught = true


func _walk_to(x: float) -> void:
	if leaving:
		return
	if not danger.is_empty() and (absf(x - from_x) > 60.0 if guards.is_empty() else guards.any(func(g): return absf(_x(g) - x) < NEAR)):
		_meet()
		return
	super(x)


# Is it an ambush, or the slime with the arm? Then nobody stands here yet.
func _surprise() -> bool:
	return not L.run(company).get("wander", []).is_empty() or danger.foes[0] == "swallower"


# Whoever waits in this room, in the same looks as in the fight. (Someone who comes alone meets one fewer: main.gd _for_party.)
const NEAR := 88.0                  # px: so close, and the fight begins
const WIDE := [486.0, 572.0, 612.0, 628.0]      # beside a boss as wide as two
func _stand_guard(side: int) -> void:
	var foes: Array = danger.foes.slice(0, danger.foes.size() - 1) if company.party.living().size() == 1 and danger.foes.size() > 1 else danger.foes
	var looks: Array = Skills.looks(foes, rooms.PARTS[part].place)
	var wide: bool = looks[0] in Cfg.HUGE
	var order: Array = range(foes.size()).filter(func(k): return Skills.FOES[foes[k]].row != "back")
	order += range(foes.size()).filter(func(k): return not k in order)      # the back row stands furthest from the door
	var xs: Array = danger.x.slice(0, foes.size())
	xs.sort()
	if side >= 0:
		xs.reverse()
	for k in foes.size():
		var x: float = xs[order.find(k)]
		if wide:
			x = WIDE[order.find(k)] if side < 0 else VIEW.x - WIDE[order.find(k)]
		_guard(looks[k], x, Skills.FOES[foes[k]].row == "back", true)


# Do they stand to the left of us? Then the fight is seen from that side, too (main.gd).
func from_left() -> bool:
	if guards.is_empty():               # the slime with the arm
		return from_x >= VIEW.x / 2.0
	return guards.reduce(func(sum, g): return sum + _x(g), 0.0) / guards.size() < _x(leader)


func _meet() -> void:
	_forget_goal()
	leaving = true
	leader.step(0.0)
	if danger.foes[0] == "swallower":
		_wave()
	elif _surprise():
		_rush_in()
	else:                               # they have seen us
		Sound.voice(guards[0].file, _x(guards[0]))
		shake = 2.0
		await get_tree().create_timer(0.35, false).timeout
		fight.emit(danger.foes)


# An ambush: nothing was here a moment ago, and now they run at us.
func _rush_in() -> void:
	var dir: float = 1.0 if danger.x[0] > VIEW.x / 2.0 else -1.0
	shake = 3.0
	leader.face(dir < 0.0)
	var looks: Array = Skills.looks(danger.foes, rooms.PARTS[part].place)
	var order: Array = range(danger.foes.size()).filter(func(k): return Skills.FOES[danger.foes[k]].row != "back")
	order += range(danger.foes.size()).filter(func(k): return not k in order)
	for k in looks.size():
		var out: float = dir * 260.0
		var d = _guard(looks[k], _x(leader) + dir * (112.0 + 54.0 * order.find(k)) + out, Skills.FOES[danger.foes[k]].row == "back", dir > 0.0)
		var tw := create_tween()
		tw.tween_property(d, "position:x", d.position.x - out, 0.7 + 0.12 * k).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func(): d.home = d.position)
	Sound.voice(guards[0].file, VIEW.x / 2.0 + dir * 200.0)
	await get_tree().create_timer(1.15, false).timeout
	talk.open(leader, company.party.leader().name, [L.AMBUSH], [], func(_i): fight.emit(danger.foes))


# One square on, by key, by tap or by the tests.
func move(dir: String) -> void:
	if leaving or talk.talking or not L.DIRS.has(dir):
		return
	if L.way(part, dir) == "":
		var stair: String = {"n": "up", "s": "down"}.get(dir, "")      # no door that way, but stairs
		if people.has(stair):
			_forget_goal()
			goal_x = clampf(_x(people[stair]) - 24.0, EDGE + 1.0, VIEW.x - EDGE - 1.0)
			goal_id = stair
			goal_keeps = true
		return
	_forget_goal()
	goal_keeps = true
	if dir in ["w", "e"]:
		if (-1 if dir == "w" else 1) in _ways():
			goal_x = EDGE if dir == "w" else VIEW.x - EDGE
			goal_go = -1 if dir == "w" else 1
	else:
		goal_x = arch_x() if dir == "n" else 320.0
		goal_id = "north" if dir == "n" else "south"
		if absf(_x(leader) - goal_x) < 2.0:
			_arrived()


func _edge(dir: int) -> void:
	if dir in _ways() and not leaving and not danger.is_empty():      # turning round does not help
		_meet()
		return
	if dir in _ways() and not leaving and danger.is_empty():
		if _last_warning(dir):
			return
		leaving = true
		walking_on = true
		stepped.emit(part + dir, -dir, -1.0)


# Before the last cell, once a descent: a bag with medicine, and good advice.
func _last_warning(dir: int) -> bool:
	var l := L.run(company)
	if part + dir != L.PRISON or L.boss(company, L.PRISON) == "" or l.get("warned", false):
		return false
	l["warned"] = true
	_forget_goal()
	company.party.supplies.medicine = int(company.party.supplies.medicine) + 1
	company.save()
	_aloud(["A warden's bag hangs on the wall. Inside: 1 medicine.",
		"Something very big is breathing behind that round door.", "If we are tired, we should rest at the cold camp first, or go back up. We may not get another chance to choose."], "The last cell")
	return true


# Through the archway, or back towards us.
func _pass(dir: String) -> void:
	if leaving or not danger.is_empty():
		if not danger.is_empty() and not leaving:
			_meet()
		return
	if L.way(part, dir) == "=" and not L.unbarred(company, part, dir):
		if dir == "n":
			_aloud(["The door is barred from the other side. There must be another way around."], "A barred door")
		else:
			talk.read(leader, "A barred door", ["A bar holds this side door shut. If we lift it, we will have a shorter way back."], _texts(["Lift the bar.", "Leave it."]), func(i):
				if i == 0:
					L.lift_bar(company, part, dir)
					company.save()
					_pass(dir))
		return
	leaving = true
	var next: int = part + int(L.DIRS[dir])
	if dir == "n":
		Passage.into(self, leader, Vector2(arch_x(), 230.0) + stage.position, func(): stepped.emit(next, -1, 320.0))
	else:
		var to := 492.0 if L.letter(next) == "n" else 320.0
		var dark := UI.veil(self, Color(0, 0, 0, 0))
		var tw := create_tween()
		tw.tween_property(leader, "position:y", leader.position.y + 26.0, 0.5)
		tw.parallel().tween_method(leader.step, 0.0, 6.0, 0.5)
		tw.parallel().tween_property(dark, "color:a", 1.0, 0.5)
		tw.tween_callback(func(): stepped.emit(next, 1 if to > 400.0 else -1, to))


const Passage = preload("res://scripts/ui/passage.gd")


######################################### Looking ############################################

func _texts(list: Array) -> Array:
	return list.map(func(t): return {"text": t})


func _aloud(pages: Array, title := "") -> void:
	talk.read(leader, title, pages)


func aloud(text: String) -> void:
	_aloud([text])


func name_of(id: String) -> String:
	return rooms.PEOPLE[id].name if rooms.PEOPLE.has(id) else ""


func speak(id: String) -> void:
	var first := not met(id)
	if first and not id in ["south"]:
		company.flags.met.append(_key(id))
	var l: Dictionary = L.run(company)
	match id:
		"north":
			_pass("n")
		"south":
			_pass("s")
		"up" when L.steps(company, part, false) >= 0:
			_steps(L.steps(company, part, false))
		"down" when L.steps(company, part, true) >= 0:
			if part == L.GATE and not L.DOWN[L.GATE] in L.seen(company):      # the first time
				talk.read(leader, "The gate below", ["The runes on the lock are dark, and the gate swings open without a sound.", "The monsters below are much stronger (level %d). Current level: %d." % [L.LEVEL[2], Growth.company_level(company)]], _texts(["Go down to floor 2.", "Not yet."]), func(i):
					if i == 0:
						_steps(L.steps(company, part, true)))
			else:
				_steps(L.steps(company, part, true))
		"mark":
			_aloud(L.mark(company, part)[1], L.mark(company, part)[0])
		"adv":
			var a: Dictionary = L.ADVENTURERS[part]
			if part == L.ULRIC:
				_ulric(people["adv"], a, first)
				return
			var saved: bool = a.has("saved") and company.flags.get("lab_mulu", false)
			talk.open(people["adv"], a.name, a.saved if saved else ((a.known if a.has("known") and a.id in company.flags.met else a.first) if first else a.again), [], Callable())
		"up":
			talk.read(leader, "The stair to the city", ["Should we go up with %s?" % ("%d gold in the bag%s" % [l.bag, "" if l.gear.is_empty() else " and %d item%s" % [l.gear.size(), "" if l.gear.size() == 1 else "s"]] if l.bag > 0 else "nothing to show for it")], _texts(["Climb.", "Not yet."]), func(i):
				if i == 0:
					leaving = true
					Passage.into(self, leader, Vector2(320, 200) + stage.position, func(): out.emit()))
		"down":
			if part == L.DEEP_GATE:
				_aloud(["The stairs go down into a violet light, and somebody is breathing down there, very slowly.", "We should not go any further today."], "The stairs to floor 3")
			else:
				_aloud(L.GATE_SHUT, "The gate below")
		"mage":
			var paid: bool = company.flags.get(L.PAID[part][0], false)
			var words: Array = [L.MAGE, L.MAGE_AGAIN] if part == L.GATE else [L.MAGE_DEEP, L.MAGE_DEEP_AGAIN]
			talk.open(people["mage"], "The Unbound Tome", words[1 if paid else 0], _texts(["Take us up.", "We will walk."]), func(i):
				if i == 0:
					leaving = true
					lifted.emit())
		"chest":
			_chest(l)
		"rest":
			_rest(l, first)
		_:
			_aloud(L.look(part), name_of(id))


# Up or down to the next floor.
func _steps(to: int) -> void:
	leaving = true
	Passage.into(self, leader, Vector2(320, 230) + stage.position, func(): stepped.emit(to, -1, 320.0))


func _chest(l: Dictionary) -> void:
	if part in l.opened:
		_aloud(["It's empty. We are the ones who emptied it, for once."], "The chest")
		return
	var hands: Array = L.pickers(company, part)
	if hands.is_empty():
		_aloud(["The lock is jammed. Maybe we will have more luck on our next trip down."], "The chest")
		return
	_ask_lock(hands, "The chest is locked. Quick hands and a little luck might open it." if L.tried(company, part).is_empty() else "Still locked. Somebody else can try.")
	Guide.tell(self, company, "chest")


# Who tries the lock? Everybody's chance is shown.
func _ask_lock(hands: Array, words: String) -> void:
	var list: Array = hands.map(func(c): return "%s   %d%%" % [c.name, roundi(L.pick_chance(c, part) * 100.0)])
	var left: int = mini(L.PICK_TRIES - L.tried(company, part).size(), hands.size())
	talk.read(leader, "The chest", [words + "  " + ("Tries left: %d" % left if left > 1 else "This is the last try.")], _texts(list + ["Leave it."]), func(i):
		if i < 0 or i >= hands.size():
			return
		_dice.randomize()
		var good := L.pick_lock(company, hands[i], part, _dice)
		company.save()                       # a try is a try, even after quitting
		if good:
			_open_chest(hands[i])
			return
		Sound.play("steel", -1.0, -9.0, 1.5)
		var rest: Array = L.pickers(company, part)
		if rest.is_empty():
			_aloud(["%s tries, and something snaps inside. The lock is jammed." % hands[i].name], "The chest")
		else:
			_ask_lock(rest, "%s tries, but the lock does not move." % hands[i].name))


func _open_chest(c_) -> void:
	Sound.play("chest")
	_dice.randomize()
	var got := L.open_chest(company, part, _dice)
	var c: Dictionary = L.CHESTS[part]
	rooms.PEOPLE["chest"].name = "Empty"
	company.save()
	_aloud(["%s opens the lock. Inside: %s." % [c_.name, ", ".join(got)]] + c.words, "The chest")


# An hour in somebody else's bedroll: once a descent.
func _rest(l: Dictionary, first: bool) -> void:
	var ask := func(_i):
		if part in l.get("rests", []).map(func(v): return int(v)):
			_aloud(["We have slept here long enough. The names on the wall are starting to look familiar."])
			return
		var cost: int = company.party.ration_cost()
		talk.read(leader, "A cold camp", ["We could sit down here for an hour."], [{"text": "Rest and eat (%d rations)." % cost, "ok": int(company.party.supplies.rations) >= cost}, {"text": "Not here."}], func(i):
			if i != 0 or int(company.party.supplies.rations) < cost:
				return
			l["rests"] = l.get("rests", []) + [part]
			company.party.supplies.rations = int(company.party.supplies.rations) - cost
			company.party.ease_need("hunger", 2.0)
			company.party.ease_need("tiredness", 1.5)
			for c in company.party.living():
				c.heal(int(ceil((c.max_hp() - c.hp) * 0.5)))
				c.stamina = c.max_stamina()
				c.magic = c.max_magic()
			company.save()
			needs.say(["Everyone eats and recovers half of their lost health."])
			var dark := UI.veil(self, Color(0, 0, 0, 0))
			var tw := create_tween()
			tw.tween_property(dark, "color:a", 1.0, 0.5)
			tw.tween_interval(0.4)
			tw.tween_property(dark, "color:a", 0.0, 0.7)
			tw.tween_callback(dark.queue_free))
	if first:
		talk.read(leader, "A cold camp", L.look(part), [], ask)
	else:
		ask.call(0)


# Ulric Stone ran, and his smith is still down there.
func _ulric(f, a: Dictionary, first: bool) -> void:
	if company.flags.get("ulric", false):
		talk.open(f, a.name, a.wait, [], Callable())
		return
	talk.open(f, a.name, a.first if first else a.again, _texts(a.ask), func(i):
		if i == 0:
			company.flags["ulric"] = true
			company.save()
		talk.open(f, a.name, a.yes if i == 0 else a.no, [], Callable()))


# The Gnaw-mother is dead: behind her heap is the way down.
func empty_nest() -> void:
	talk.open(leader, company.party.leader().name, L.NEST_EMPTY, [], Callable())


# Somebody walks to x, with their steps; the player waits.
func _go(f, x: float, secs: float) -> Tween:
	leaving = true
	var from: float = f.position.x
	f.face(x < from)
	var tw := create_tween()
	tw.tween_method(func(k: float):
		f.position.x = lerpf(from, x, k)
		f.step(k * secs * 9.0), 0.0, 1.0, secs)
	tw.tween_callback(func(): f.step(0.0))
	return tw


# Out of the room on their own feet, past whoever stands there.
func _go_out(f, dir: float, then: Callable) -> void:
	var x: float = ground.position.x * -1.0 + (VIEW.x + 60.0 if dir > 0.0 else -60.0)
	var tw := _go(f, x, clampf(absf(x - f.position.x) / 130.0, 0.8, 3.4))
	tw.tween_callback(func():
		f.visible = false
		f.shadow.visible = false
		leaving = false
		then.call())


# The Unremembered is gone. Three knocks in the dark, a cell door, and somebody steps into the light.
func rescue(thanks: Array) -> void:
	var f = _fighter(_recruit_file("mulu"), false, true, 520.0, _row, _shadows)
	f.face(true)
	f.modulate = Color(0, 0, 0, 0)
	leaving = true
	var at: float = f.position.x
	var dir := -1.0 if _x(leader) < VIEW.x / 2.0 else 1.0
	var tw := create_tween()
	tw.tween_interval(0.9)
	for i in 3:
		tw.tween_callback(func():
			Sound.play("stone", at, 2.0, 0.8)
			shake = 1.5)
		tw.tween_interval(0.6)
	tw.tween_callback(func():
		leaving = false
		talk.open(leader, company.party.leader().name, [L.KNOCK], [], func(_k):
			Sound.play("door", at, 2.0, 0.75)
			f.modulate = Color(0, 0, 0, 1)      # only a shape at first
			var out := _go(f, at - 62.0, 1.7)
			out.parallel().tween_property(f, "modulate", Color.WHITE, 1.2)
			out.tween_callback(func():
				f.modulate = Color.WHITE
				f.home = f.position
				leaving = false
				talk.open(f, "Mulu", L.MULU, [], func(_t):
					var room: bool = company.party.can_add()
					talk.open(f, "Mulu", [L.MULU_OFFER], [{"text": L.MULU_ASK[0], "ok": room}, {"text": L.MULU_ASK[1]}], func(i):
						var along: bool = room and i == 0 and company.add_candidate("mulu")
						if along:
							company.flags.met.append("mulu")
						company.save()
						talk.open(f, "Mulu", L.MULU_JOINS if along else [L.MULU_WAITS], [], func(_i):
							if along:                   # from here on she walks with the others
								walkers.append({"f": f, "id": "mulu", "name": company.Doubles.name_of(company, "mulu"), "phase": 0.0})
								_complete(thanks, company.Doubles.tell(company, "Mulu the Runesmith joins the company."))
							else:
								_go_out(f, dir, func(): _complete(thanks, company.Doubles.tell(company, "Mulu goes up to the Last Lantern.")))))))))


# The last thing of every quest.
func _complete(words: Array, said: String) -> void:
	talk.read(leader, "Quest complete", [" ".join(words)], [], func(_i): needs.say([said]))


# Anurak walks in front of the others, where the light is needed and where he can be seen.
func _in_front(w: Dictionary, dir: float) -> void:
	w["ahead"] = true
	w.f.face(dir < 0.0)
	var to: float = leader.position.x + dir * 66.0
	var from: float = w.f.position.x
	var tw := create_tween()
	tw.tween_method(func(k: float):
		w.f.position.x = lerpf(from, to, k)
		w.f.step(k * 16.0), 0.0, 1.0, 1.1)
	tw.tween_callback(func(): w.f.step(0.0))


# The slime with the arm in it, and the arm says hello.
func _wave() -> void:
	var dir := 1.0 if from_x < VIEW.x / 2.0 else -1.0
	var pics := ["swallower", "swallower_b"].map(func(n): return load(Cfg.BATTLE_FOE_DIR + n + ".png"))
	var f = _fighter(Cfg.BATTLE_FOE_DIR + "swallower.png", true, false, 320.0 + dir * 150.0, _row, _shadows)
	f.modulate.a = 0.0
	Sound.play("voice_slime", -1.0, -4.0, 0.7)
	var him: Dictionary = walkers.filter(func(w): return w.id == "feldor")[0]
	_in_front(him, dir)
	var greet := func(who, times: int):
		var tw := create_tween()
		for i in times:
			tw.tween_callback(func(): who.sprite.texture = pics[i % 2])
			tw.tween_interval(0.24)
	var tw := create_tween()
	tw.tween_property(f, "modulate:a", 1.0, 0.5)
	tw.tween_callback(func(): greet.call(f, 9))
	tw.tween_interval(1.2)
	tw.tween_callback(func():
		talk.open(leader, company.party.leader().name, L.ARM_LEADER, [], func(_i):
			greet.call(f, 13)
			var hop := create_tween()          # and he waves back, with his whole body
			for i in 3:
				hop.tween_property(him.f, "position:y", him.f.position.y - 5.0, 0.12)
				hop.tween_property(him.f, "position:y", him.f.position.y, 0.12)
			talk.open(him.f, "Anurak", L.ARM_HIS, [], func(_j):
				talk.open(leader, company.party.leader().name, L.ARM_FIGHT, [], func(_k): fight.emit(danger.foes if not danger.is_empty() else L.ARM_FOES)))))


# The slime is gone. What it leaves: an arm, a ring, and a friend.
func other_arm() -> void:
	var walker: Dictionary = walkers.filter(func(w): return w.id == "feldor")[0]
	var f = walker.f
	var arm := Sprite2D.new()
	arm.texture = load(Cfg.BATTLE_FOE_DIR + "other_arm.png")
	arm.scale = Vector2.ONE * Cfg.BATTLE_SPRITE_SCALE
	var dir := 1.0 if _x(leader) < VIEW.x / 2.0 else -1.0
	arm.position = Vector2(leader.position.x + dir * 122.0, leader.position.y - 17.0)
	_in_front(walker, dir)
	_row.add_child(arm)
	var me: String = company.party.leader().name
	talk.open(f, "Anurak", L.ARM_WON, [], func(_i):
		var to := _go(f, arm.position.x - dir * 24.0, 0.9)      # he bows down for the ring
		to.tween_property(f, "rotation", dir * 0.24, 0.3)
		to.tween_interval(0.35)
		to.tween_callback(func():
			arm.texture = load(Cfg.BATTLE_FOE_DIR + "other_arm_bare.png")      # the ring is his again
			Sound.play("coins", arm.position.x)
			_glint(arm.position + Vector2(0, -4), f))
		to.tween_property(f, "rotation", 0.0, 0.35)
		to.tween_interval(0.3)
		to.tween_callback(func():
			f.face(dir > 0.0)
			leaving = false
			talk.open(leader, me, [L.ARM_KEEP], [], func(_j):
				var words: Array = Guild.thanks(company, "feldor")      # before he joins: he starts at level 1
				var room: bool = company.party.can_add()
				talk.open(f, "Anurak", L.ARM_NO, [{"text": L.ARM_ASK[0], "ok": room}, {"text": L.ARM_ASK[1]}], func(i):
					var along: bool = room and i == 0 and company.add_candidate("feldor")
					company.save()
					talk.open(f, "Anurak", L.ARM_JOINS if along else [L.ARM_WAITS], [], func(_k):
						if not along:
							walker.erase("ahead")
							walkers.erase(walker)
							_go_out(f, -dir, func(): _complete(words, "Anurak goes back to the expedition camp."))
							return
						leaving = true
						Sound.play("torch")
						f.face(dir < 0.0)
						_lantern_light(f, dir)
						var up := create_tween()        # the lantern goes up, and the whole room can be seen
						up.tween_property(self, "_lift", 1.0, 0.8).set_trans(Tween.TRANS_SINE)
						up.tween_interval(1.3)
						up.tween_callback(func():
							leaving = false
							walker.erase("ahead")
							_complete(words, "Anurak the Lamplighter joins the company."))
						up.tween_property(self, "_lift", 0.0, 2.5))))))


# The lantern held up: warm light all around him, which grows and sinks again.
func _lantern_light(f, dir: float) -> void:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1.0, 0.72, 0.38, 0.5), Color(1.0, 0.6, 0.28, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var s := Sprite2D.new()
	s.texture = tex
	s.scale = Vector2(8.0, 2.7)
	s.position = f.position + Vector2(dir * 14.0, -46.0)
	s.modulate.a = 0.0
	s.material = CanvasItemMaterial.new()
	s.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_row.add_child(s)
	var tw := create_tween()
	tw.tween_property(s, "modulate:a", 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(1.0)
	tw.tween_property(s, "modulate:a", 0.0, 2.5)
	tw.tween_callback(s.queue_free)


# The ring: a small gold light from the floor into his hand.
func _glint(at: Vector2, f) -> void:
	var g := ColorRect.new()
	g.color = UI.GOLD.lightened(0.3)
	g.size = Vector2(2, 2)
	g.position = at
	_row.add_child(g)
	var tw := create_tween()
	tw.tween_property(g, "position", Vector2(f.position.x, f.position.y - 30.0), 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(g, "modulate:a", 0.0, 0.3)
	tw.tween_callback(g.queue_free)


# What the boss says as it comes apart.
func last_words(after := Callable()) -> void:
	var me: String = company.party.leader().name
	var f = _fighter(Cfg.BATTLE_FOE_DIR + "unremembered.png", true, true, 440.0, _row, _shadows)
	f.modulate = Color(0.75, 0.75, 0.8)
	talk.open(f, "The Unremembered", [L.BOSS_WORDS[0], L.BOSS_WORDS[1] % me], [], func(_i):
		f.fall()
		talk.open(leader, company.party.leader().name, ["(It said my name...)"], [], func(_j):
			f.create_tween().tween_property(f, "modulate:a", 0.0, 0.9)
			if after.is_valid():
				after.call()))


######################################### Input ##############################################

func torch() -> void:
	if leaving or talk.talking:
		return
	if L.light(company):
		company.save()
		Sound.play("torch")
		needs.say(["We light a new torch."])
	else:
		_aloud(["That was our last torch."])


func show_map() -> void:
	if large != null:
		large.queue_free()
		large = null
		return
	large = MapS.new()
	large.company = company
	large.big = true
	large.size = 48.0
	large.z_index = 10
	large.position = Vector2(152, 56) + stage.position
	add_child(large)


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or leader == null:
		return
	if large != null:
		if (event is InputEventKey or event is InputEventMouseButton) and event.pressed and not event.is_echo():
			show_map()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and not talk.talking:
		match event.physical_keycode:
			KEY_UP, KEY_W:
				move("n")
			KEY_DOWN, KEY_S:
				move("s")
			KEY_M:
				show_map()
			KEY_T:
				torch()
			_:
				super(event)
				return
		get_viewport().set_input_as_handled()
		return
	super(event)


func _tap(at: Vector2) -> void:
	if not talk.talking and not leaving:
		var r: Rect2 = map.area()
		var p: Vector2 = at - map.position
		if r.has_point(p):
			if p.y > L.H * map.size and p.x > 34.0:
				torch()
			else:
				show_map()
			return
		if _low != null and (at - stage.position).distance_to(_low.position) < 22.0:
			move("s")
			return
	super(at)
