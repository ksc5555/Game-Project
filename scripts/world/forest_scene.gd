extends "res://scripts/world/village_scene.gd"
# The walk through the forest to the portal (GDD 6.8): the village's walking, arrows and
# talking, but with things to look at instead of people, and the companions walking behind
# the leader. Demons run in from the trees ahead and have to be fought. Ends when the leader gets close
# enough to the portal to overhear the two beside it. Texts and places: scripts/data/forest.gd.

signal done                         # close enough to overhear the talk at the portal
signal fight(foes: Array)           # walked into the demons on the road

const Forest = preload("res://scripts/data/forest.gd")
const Skills = preload("res://scripts/data/skills.gd")
const Prologue = preload("res://scripts/data/prologue.gd")
const GAP := 44.0                   # px between people walking in a line

# Something to look at. Stands among the trees, not on the path.
class Spot extends Node2D:
	var height := 60.0
	var sprite_h: float:
		get: return height
	func face(_left: bool) -> void:
		pass

var walkers: Array = []             # [{f, id, phase}] the companions, nearest first
var guards: Array = []              # demons on this screen
var danger := {}                    # the fight waiting here, if any


######################################### Setup ##############################################

func world():
	return Forest


# at: where the leader stands (after a fight); below 0 = at the edge they came in by.
func open(co, part_: int, side: int, at := -1.0) -> void:
	super(co, part_, side)
	if at >= 0.0:
		leader.position.x = at + (ART.x - VIEW.x) / 2.0
		_pan = _pan_goal()
	var i := 0
	for m in company.party.living():
		if m.is_leader:
			continue
		i += 1
		var x := _x(leader) - GAP * i * (1.0 if side < 0 else -1.0)
		var f = _fighter(m.look(), false, true, x, _row, _shadows)
		f.face(side > 0)
		walkers.append({"f": f, "id": m.id, "name": m.name, "phase": 0.0})
	if company.flags.get("niamh_here", false):
		var n = _fighter(Prologue.NIAMH, false, true, _x(leader) - GAP * (i + 1) * (1.0 if side < 0 else -1.0), _row, _shadows)
		n.face(side > 0)
		walkers.append({"f": n, "id": "niamh", "name": "Niamh", "phase": 0.0})
	if not company.flags.has("beaten"):
		company.flags["beaten"] = []
	if world().FIGHTS.has(part) and not world().FIGHTS[part].id in company.flags.beaten:
		danger = world().FIGHTS[part]       # not to be seen yet: they come when the leader gets this far
	if world() == Forest and part == world().PARTS.size() - 1:
		_guard("raid_captain", 446.0, false, false)
		_guard("nameless_knight", 556.0, false, true)


func _guard(file: String, x: float, far: bool, to_left: bool):
	var d = _fighter(Cfg.BATTLE_FOE_DIR + file + ".png", true, far, x, _row, _shadows)
	d.face(to_left)
	guards.append(d)
	return d


# Out of the trees ahead: the demons run in, one behind the other, and only then does it come to blows.
func _ambush() -> void:
	_forget_goal()
	leaving = true
	leader.step(0.0)
	leader.face(false)
	shake = 3.0
	await get_tree().create_timer(0.45, false).timeout
	var looks: Array = Skills.looks(danger.foes, world().PARTS[part].place)
	for k in danger.foes.size():
		var def: Dictionary = Skills.FOES[danger.foes[k]]
		var d = _guard(looks[k], VIEW.x + 70.0 + 54.0 * k, def.row == "back", true)
		var to: float = d.position.x - (VIEW.x + 70.0 + 54.0 * k) + danger.x[k]
		var tw := create_tween()
		tw.tween_property(d, "position:x", to, 0.9 + 0.12 * k).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_method(d.step, 0.0, 11.0, 0.9 + 0.12 * k)
		tw.tween_callback(func(): d.home = d.position)
	await get_tree().create_timer(1.3, false).timeout
	shake = 2.0
	talk.open(leader, company.party.leader().name, [danger.line], [], func(_i): fight.emit(danger.foes))


func _add(id: String):
	var d: Dictionary = world().PEOPLE[id]
	var s := Spot.new()
	s.height = d.tall
	s.position = d.at
	layers[mid_index].node.add_child(s)
	people[id] = s
	_cue(id)
	return s


func _ways() -> Array:
	var w: Array = []
	if part > 0:
		w.append(-1)
	if part < world().PARTS.size() - 1:
		w.append(1)
	return w


func _camp_place() -> String:
	return world().PARTS[part].place


func _may_camp() -> bool:
	return danger.is_empty()            # not with demons on the road ahead


func _hint() -> String:
	return "%s      Arrows  walk      E  look      I  pack      Q  quests" % world().PARTS[part].name


######################################### Walking ############################################

func _process(dt: float) -> void:
	super(dt)
	if leader == null:
		return
	# Each one follows the one in front.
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


func _walk_to(x: float) -> void:
	if leaving:
		return
	if not danger.is_empty() and x > danger.block:
		_ambush()
		return
	if world() == Forest and part == world().PARTS.size() - 1 and x > Forest.HIDE_X:
		_forget_goal()
		leaving = true
		done.emit()
		return
	super(x)


func _edge(dir: int) -> void:
	if dir in _ways() and not leaving:
		leaving = true
		walking_on = true
		go.emit(dir)


######################################### Looking ############################################

func name_of(id: String) -> String:
	return world().PEOPLE[id].name


func speak(id: String) -> void:
	var d: Dictionary = world().PEOPLE[id]
	leader.face(_x(people[id]) < _x(leader))
	if not met(id):
		company.flags.met.append(id)
	talk.read(leader, name_of(id), d.look + Village.own_words(d, company.party.leader().cls), [], func(_i):
		for w in walkers:
			if d.by.has(w.id):
				talk.open(w.f, w.name, [d.by[w.id]], [], Callable())
				return)
