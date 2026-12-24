extends Node
# The small wrong things of the Abyss, on the square we are walking through. What and how often: scripts/data/dream.gd.

const Dream = preload("res://scripts/data/dream.gd")
const L = preload("res://scripts/data/labyrinth.gd")
const Sound = preload("res://scripts/core/sound.gd")
const UI = preload("res://scripts/ui/ui_theme.gd")
const BONE := Color(0.74, 0.7, 0.62)
const LONG_WALK := 0.8              # seconds on foot before a stop is worth an extra step
const LATE := 0.5                   # seconds until it comes

var scene                           # labyrinth_scene.gd
var nobody = null                   # whoever is one too many
var _dice := RandomNumberGenerator.new()
var _walked := 0.0
var _wait := -1.0                   # seconds until the whisper of this square
var _line: Label


func begin(scene_) -> void:
	scene = scene_
	_dice.randomize()
	var co = scene.company
	var look := Dream.extra(co, scene.part, _dice)
	if look != "":
		_join(look)
	var l: Dictionary = L.run(co)
	l["hush"] = int(l.get("hush", 0)) + 1
	if scene.danger.is_empty() and l.hush > Dream.QUIET and _dice.randf() < Dream.chance(Dream.WHISPER, co, scene.part):
		_wait = _dice.randf_range(1.2, 3.0)


# ---- one too many ----

# At the end of the line, in the dark there. It has no steps.
func _join(look: String) -> void:
	var last = scene.walkers[-1].f if not scene.walkers.is_empty() else scene.leader
	var back: float = signf(last.position.x - scene.leader.position.x)
	nobody = scene._fighter(look, false, true, 0.0, scene._row, scene._shadows)
	nobody.position.x = last.position.x + scene.GAP * (back if back != 0.0 else -1.0)
	nobody.face(back > 0.0)
	nobody.modulate = Color(0.5, 0.48, 0.5)
	scene.walkers.append({"f": nobody, "id": "", "name": "", "phase": 0.0, "silent": true})


# ---- whispers ----

func whisper() -> void:
	var w := Dream.whisper(scene.company, scene.part, _dice)
	if w.is_empty():
		return
	L.run(scene.company)["hush"] = 0
	_line = UI.label(w.text, 10, BONE)
	_line.size = Vector2(440, 16)
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.position = Vector2(100.0 + _dice.randf_range(-60, 60), _dice.randf_range(104, 150))
	_line.modulate.a = 0.0
	_line.z_index = 1
	scene.stage.add_child(_line)
	var c = scene.company.party.find(w.who)
	Sound.whisper(c.look(), c.name)
	var tw := _line.create_tween()
	tw.tween_property(_line, "modulate:a", 0.62, 0.9)
	tw.parallel().tween_property(_line, "position:y", _line.position.y - 5.0, 4.0)
	tw.tween_property(_line, "modulate:a", 0.0, 1.4)
	tw.tween_callback(_line.queue_free)
	var known: Array = scene.company.flags.get("lab_heard", [])
	if not w.kind in known:
		scene.company.flags["lab_heard"] = known + [w.kind]
		get_tree().create_timer(2.6, false).timeout.connect(_wonder.bind(w))


# The first time, they talk about it.
func _wonder(w: Dictionary) -> void:
	if not is_inside_tree() or scene.leaving or scene.talk.talking:
		return
	var them: Array = scene.walkers.filter(func(x): return x.id == w.who)
	if them.is_empty():
		return
	scene._forget_goal()
	scene.talk.open(them[0].f, them[0].name, [Dream.HEARD[w.kind][0]], [], func(_i):
		scene.talk.open(scene.leader, scene.company.party.leader().name, [Dream.HEARD[w.kind][1]], [], Callable()))


# ---- every moment ----

func _process(dt: float) -> void:
	if scene == null or scene.leader == null:
		return
	var free: bool = not scene.leaving and not scene.talk.talking
	if _wait > 0.0 and free:
		_wait -= dt
		if _wait <= 0.0:
			whisper()
	if scene._phase > 0.0:
		_walked += dt
	elif _walked > 0.0:
		if _walked > LONG_WALK and free and _dice.randf() < Dream.chance(Dream.STEP, scene.company, scene.part):
			get_tree().create_timer(LATE, false).timeout.connect(_step)
		_walked = 0.0


func _step() -> void:
	if is_inside_tree() and scene._phase == 0.0:        # only into the silence
		Sound.late_step()
