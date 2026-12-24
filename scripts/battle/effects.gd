extends Node2D
# What a skill looks like: strips of frames (drawn by Race Sprites/_tier1_tools/effects.py) that
# fly, burst and fade on the ground between the fighters, and light up whoever stands near them.
# Fine things (embers, smoke, drops, dust, motes) are Godot particles, listed in BITS.
# battle.gd asks play(); the blow lands when the effect says so. Lives beside the fighters.

const L := preload("res://scripts/battle/effect_list.gd")      # what everything else looks like
const DIR := "res://assets/sprites/vfx/skills/"
const LOOK := preload("res://assets/shaders/effect.gdshader")
const K := 1.5                      # the same pixel size as the fighters
# strip -> frames, the point of a frame that is placed, frames per second
const STRIPS := {
	"flask": [4, Vector2(6, 6), 14.0], "flask_bang": [12, Vector2(68, 82), 15.0],
	"flask_back": [18, Vector2(42, 75), 14.0], "flask_back2": [18, Vector2(42, 75), 13.0],
	"flask_front": [18, Vector2(42, 75), 14.0], "flask_front2": [18, Vector2(42, 75), 13.0],
	"verse": [8, Vector2(40, 11), 14.0], "song_back": [18, Vector2(36, 78), 13.0], "song_front": [18, Vector2(36, 78), 13.0],
	"slabs_back": [16, Vector2(98, 71), 13.0], "slabs_front": [16, Vector2(98, 71), 13.0], "dust_roll": [14, Vector2(92, 47), 14.0],
	"tide_back": [16, Vector2(84, 87), 14.0], "tide_front": [16, Vector2(75, 29), 13.0],
	"charm": [8, Vector2(9, 9), 16.0], "charm_fire": [18, Vector2(28, 49), 15.0],
}
# Skills with an effect of their own -> the function that plays it, and the colour of its light.
const Sound = preload("res://scripts/core/sound.gd")
const SKILLS := {
	"Fire flask": ["_flask", Color(1.0, 0.55, 0.25)],
	"Binding Song": ["_song", Color(0.95, 0.75, 0.38)],
	"Hammerfall": ["_hammer", Color(1.0, 0.55, 0.28)],
	"Dance of the Wave": ["_wave", Color(0.5, 0.74, 0.8)],
	"Burning charms": ["_charms", Color(1.0, 0.6, 0.28)],
}

# the monsters of the Labyrinth do not bleed red
const VIOLET := ["dreg", "gnaw_", "snuffer", "lamp_moth", "borrowed_face", "hollow_face", "weeper", "unremembered"]
const SOFT := 0.5                   # how strongly effects light people up

# particles: colours from birth to death, speed, direction and spread (degrees), pull downwards,
# seconds, size in pixels, glowing, all at once (or a steady stream)
const BITS := {
	"embers": {"cols": [Color(1.0, 0.78, 0.42), Color(0.86, 0.4, 0.16), Color(0.4, 0.12, 0.08, 0.0)], "speed": [30, 95], "dir": -90, "spread": 42, "pull": -18, "secs": 0.95, "size": [0.6, 1.5], "glow": true, "burst": 0.75},
	"smoke": {"cols": [Color(0.24, 0.21, 0.22, 0.0), Color(0.3, 0.27, 0.28, 0.42), Color(0.36, 0.33, 0.34, 0.0)], "speed": [14, 38], "dir": -80, "spread": 24, "pull": -12, "secs": 1.3, "size": [2.0, 5.0], "burst": 0.4},
	"flames": {"cols": [Color(1.0, 0.76, 0.38, 0.9), Color(0.82, 0.36, 0.13, 0.8), Color(0.34, 0.1, 0.07, 0.0)], "speed": [22, 62], "dir": -90, "spread": 16, "pull": -30, "secs": 0.55, "size": [1.2, 3.2], "burst": 0.15},
	"motes": {"cols": [Color(1.0, 0.88, 0.55), Color(0.85, 0.62, 0.26), Color(0.5, 0.32, 0.12, 0.0)], "speed": [6, 26], "dir": -90, "spread": 70, "pull": -14, "secs": 1.0, "size": [0.6, 1.3], "glow": true, "burst": 0.1},
	"grit": {"cols": [Color(0.5, 0.45, 0.4), Color(0.34, 0.3, 0.27), Color(0.22, 0.19, 0.18, 0.0)], "speed": [60, 190], "dir": -90, "spread": 58, "pull": 420, "secs": 0.75, "size": [0.8, 2.4], "burst": 0.95},
	"dust": {"cols": [Color(0.5, 0.44, 0.38, 0.0), Color(0.5, 0.44, 0.38, 0.4), Color(0.48, 0.43, 0.38, 0.0)], "speed": [14, 60], "dir": -90, "spread": 82, "pull": -6, "secs": 1.0, "size": [2.0, 5.0], "burst": 0.85},
	"drops": {"cols": [Color(0.72, 0.84, 0.84), Color(0.42, 0.58, 0.63), Color(0.26, 0.4, 0.47, 0.0)], "speed": [50, 165], "dir": -80, "spread": 48, "pull": 380, "secs": 0.75, "size": [0.6, 1.8], "burst": 0.8},
	"spray": {"cols": [Color(0.62, 0.74, 0.75, 0.0), Color(0.62, 0.74, 0.75, 0.3), Color(0.55, 0.66, 0.68, 0.0)], "speed": [8, 34], "dir": -90, "spread": 60, "pull": 10, "secs": 0.8, "size": [2.0, 4.5], "burst": 0.3},
	"ash": {"cols": [Color(0.72, 0.62, 0.45), Color(0.3, 0.25, 0.22), Color(0.16, 0.14, 0.14, 0.0)], "speed": [10, 46], "dir": -90, "spread": 70, "pull": 26, "secs": 1.2, "size": [0.8, 1.7], "burst": 0.5},
}

var battle                          # the battle scene, for its shake


static func has(skill: String) -> bool:
	return SKILLS.has(skill) or L.SKILLS.has(skill)


# who: the fighter; at: the fighters it reaches; land: what the blow does. Finished = they stand again.
func play(skill: String, who, at: Array, land: Callable) -> void:
	if SKILLS.has(skill):
		await call(SKILLS[skill][0], who, at, land, SKILLS[skill][1])
	else:
		await look(L.SKILLS[skill], who, at, land)


# A plain attack: every class and every monster has its own.
func attack(id: String, who, at: Array, land: Callable) -> void:
	await look(L.ATTACKS.get(id, L.ATTACKS.oathsworn), who, at, land)


# What monsters do besides striking (and what comes out of the pack).
func move(id: String, who, at: Array, land: Callable) -> void:
	await look(L.MOVES[id], who, at, land)


######################################### Looks ##############################################

# Plays one entry of effect_list.gd from beginning to end.
func look(l: Dictionary, who, at: Array, land: Callable) -> void:
	var col: Color = L.LIGHT[l.col]
	var w := _way(who)
	var aim = at[0] if not at.is_empty() else who
	var rest: float = l.get("rest", 0.4)
	if l.has("dim"):
		_dim(l.dim, 0.9 + rest)
	for p in l.get("own", []):
		_put(p, who, w, Vector2.ZERO, [], l.move in ["strike", "leap"])
	if l.has("own"):
		_light(who, col, 0.6, 1.0)
	match l.move:
		"strike":
			await _walk(who, aim)
		"leap":
			await _leap(who, aim)
		"blink":
			await _blink(who, Vector2(clampf(aim.position.x + 46.0 * w, 24.0, 616.0), aim.position.y + 2.0), true)
		"cast":
			await _cast(who, col, 0.3)
		_:
			await _wait(0.3)
	await _wait(l.get("wait", 0.0))
	if l.move in ["strike", "leap"] and not l.has("swing"):      # bare weight: air before the blow
		Sound.play("swing_heavy", aim.position.x)
	if l.has("fly"):
		await _throw(l, who, at)
	for f in at:
		for p in l.get("swing", []):
			_put(p, f, w)
	if l.has("area") and not at.is_empty():
		var mid := Vector2.ZERO
		for f in at:
			mid += f.position / at.size()
		mid.y = at.map(func(f): return f.position.y).max()
		for p in l.area:
			_put(p, null, w, mid, at)
	await _wait(l.get("lag", 0.07 if l.has("swing") else 0.0))
	var reached: Array = []
	for x in land.call():
		var f = battle.node_of(x.on)
		if x.get("miss", false) or f in reached:
			continue
		reached.append(f)
		if f == who and not who in at and x.has("dmg"):      # they answered the blow
			_put(L.HIT, who, -w)
			continue
		for p in l.get("hit", []):
			_put(p, f, w)
		_light(f, col, 0.6, 0.8)
		if x.get("crit", false):
			_put(["burst_steel", "chest", 0.04], f, w)
	battle.shake = maxf(battle.shake, l.get("shake", 0.0))
	await _wait(rest)
	match l.move:
		"blink":
			await _blink(who, who.home, false)
		"strike", "leap":
			await _back(who, 0.45)
			if who.foe:
				who._flare(0.0)
			who.z_index = 0
		"cast":
			await _back(who, 0.25)


# One piece on a fighter, or on a spot between them. p: [name, place, delay]. goes_along: they are about to run.
func _put(p: Array, f, w: float, spot := Vector2.ZERO, at := [], goes_along := false) -> void:
	if p[2] > 0.0:
		await _wait(p[2])
	if f != null:
		spot = f.position
		at = [f]
	var kind: String = p[0]
	if kind == "blood":
		kind = "burst_" + _blood(f)
	if not _known(kind):                       # it goes round the body: half behind, half in front
		_put([p[0] + "_back", "behind", 0.0], f, w, spot, at, goes_along)
		kind += "_front"
	var s: Sprite2D
	match p[1]:
		"chest":
			s = _strip(kind, _chest(f), 2)
		"head":
			s = _strip(kind, spot - Vector2(0, f.height * 0.92), 2)
		"hand":
			s = _strip(kind, _hand(f) + Vector2(6.0 * w, 0), 2)
		"ground":
			s = _strip(kind, spot, -1)
		"behind":
			s = _behind(_strip(kind, spot + Vector2(0, 2), 0), at)
		_:
			s = _strip(kind, spot + Vector2(0, 3), 2)
	if goes_along and (kind.begins_with("rise") or kind.begins_with("shell")):      # it stays on them while they run
		s.reparent(f)
		s.show_behind_parent = p[1] == "behind"
		s.z_index = 0 if p[1] == "behind" else 1
	if kind.begins_with("burst"):              # never twice the same
		s.flip_v = randf() < 0.5
	if w < 0.0:
		s.scale.x = -K


static func _known(kind: String) -> bool:
	return STRIPS.has(kind) or L.PIECES.has(kind)


# The colour of what comes out of them.
func _blood(f) -> String:
	if not f.foe or not "/demons/" in f.file:
		return "blood"
	return "violet" if VIOLET.any(func(n): return f.file.get_file().begins_with(n)) else "demon"


# Dizzy: dull sparks go round their head.
func daze(f) -> void:
	var s := _strip("daze", Vector2(0, -f.height - 2.0), 2, true, f)
	var tw := s.create_tween()
	tw.tween_interval(1.5)
	tw.tween_property(s, "modulate:a", 0.0, 0.3)
	tw.tween_callback(s.queue_free)


# The poison works.
func poison(f) -> void:
	_put(["rise_acid", "feet", 0.0], f, 1.0)
	_light(f, L.LIGHT.acid, 0.5, 0.7)


# An open cut bleeds on.
func bleed(f) -> void:
	_put(L.HIT, f, _way(f) * -1.0)


# What the deep has left on somebody.
func haunt(f) -> void:
	_put(["rise_violet", "feet", 0.0], f, 1.0)
	_light(f, L.LIGHT.violet, 0.5, 0.7)


func _throw(l: Dictionary, who, at: Array) -> void:
	var from := _hand(who)
	for n in int(l.get("times", 1)):
		for f in at:
			var s := _fly(l.fly[0], from, _chest(f), l.fly[2], l.fly[1])
			s.flip_h = who.foe and s.rotation == 0.0
			if l.get("skip", false):           # on from one to the next
				await _wait(l.fly[2])
				from = _chest(f)
				_put(["burst_dust", "chest", 0.0], f, 1.0)
		if n < int(l.get("times", 1)) - 1:
			await _wait(0.13)
	if not l.get("skip", false):
		await _wait(l.fly[2])


func _walk(who, aim) -> void:
	who.z_index = 1
	var tw: Tween = who.create_tween()
	tw.tween_property(who, "position", who.home - Vector2(5.0 * _way(who), 0), 0.12).set_trans(Tween.TRANS_SINE)
	tw.tween_property(who, "position", aim.position + Vector2(-54.0 * _way(who), 2.0), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if who.foe:
		tw.parallel().tween_method(who._flare, 0.0, 1.0, 0.25)
	await tw.finished


func _leap(who, aim) -> void:
	who.z_index = 1
	var w := _way(who)
	var spot: Vector2 = aim.position + Vector2(-54.0 * w, 2.0)
	var tw: Tween = who.create_tween()
	tw.tween_property(who, "position:x", spot.x, 0.42).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(who, "position:y", spot.y - 36.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(who, "position:y", spot.y, 0.12).set_delay(0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if who.foe:
		tw.parallel().tween_method(who._flare, 0.0, 1.0, 0.25)
	await tw.finished


# Gone in one place, there in the other. turned: they face back the way they came.
func _blink(who, spot: Vector2, turned: bool) -> void:
	for a in [0.0, 1.0]:
		var tw: Tween = who.create_tween()
		tw.tween_property(who, "modulate:a", a, 0.12)
		tw.parallel().tween_property(who.shadow, "modulate:a", a, 0.12)
		await tw.finished
		if a == 0.0:
			who.position = spot
			who.z_index = 1 if turned else 0
			who.face(who.foe != turned)


######################################### Parts ##############################################

# One strip, played once (or round and round until freed).
# on: a fighter it clings to (then pos is seen from their feet).
func _strip(kind: String, pos: Vector2, z := 2, loop := false, on = null) -> Sprite2D:
	Sound.piece(kind, pos.x if on == null else on.position.x)
	var d: Array = STRIPS[kind] if STRIPS.has(kind) else L.PIECES[kind]
	var s := Sprite2D.new()
	s.texture = load(DIR + kind + ".png")
	s.hframes = d[0]
	s.centered = false
	s.offset = -d[1]
	s.scale = Vector2.ONE * K
	s.position = pos.round()
	s.z_index = z
	var m := ShaderMaterial.new()
	m.shader = LOOK
	var c: Color = battle.scene.tint
	m.set_shader_parameter("tint", Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("tint_amount", battle.scene.tint_amount)
	m.set_shader_parameter("strength", 1.0)
	m.set_shader_parameter("ink", 1.0)
	m.set_shader_parameter("mute", 0.2)
	if kind.begins_with("flask_") or kind == "charm_fire":
		m.set_shader_parameter("tint_amount", battle.scene.tint_amount)
		m.set_shader_parameter("mute", 0.24)
	elif L.PIECES.has(kind) and kind.get_slice("_", 1) in ["gold", "forge", "demon", "violet"]:      # it glows by itself
		m.set_shader_parameter("tint_amount", battle.scene.tint_amount * 0.55)
		m.set_shader_parameter("dim", 0.92)
	elif kind in ["verse", "song_back", "song_front"]:      # written light
		m.set_shader_parameter("mute", 0.08)
		m.set_shader_parameter("tint_amount", battle.scene.tint_amount * 0.3)
		m.set_shader_parameter("dim", 0.95)
	s.material = m
	(get_parent() if on == null else on).add_child(s)
	var tw := s.create_tween()
	if loop:
		tw.set_loops()
	tw.tween_method(func(v): s.frame = mini(int(v), d[0] - 1), 0.0, float(d[0]), d[0] / d[2])
	if not loop:
		tw.tween_callback(s.queue_free)
	return s


# A cloud of small square bits. wide, tall: half the size of the box they are born in.
func _bits(kind: String, pos: Vector2, many: int, wide := 8.0, tall := 3.0, on = null, z := 3) -> CPUParticles2D:
	var b: Dictionary = BITS[kind]
	var p := CPUParticles2D.new()
	p.amount = many
	p.one_shot = true
	p.explosiveness = b.burst
	p.lifetime = b.secs
	p.lifetime_randomness = 0.45
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(wide, tall)
	p.direction = Vector2.from_angle(deg_to_rad(b.dir))
	p.spread = b.spread
	p.gravity = Vector2(0, b.pull)
	p.initial_velocity_min = b.speed[0]
	p.initial_velocity_max = b.speed[1]
	p.scale_amount_min = b.size[0] * K
	p.scale_amount_max = b.size[1] * K
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var t: Color = battle.scene.tint
	g.colors = PackedColorArray(b.cols.map(func(c): return c if b.has("glow") else Color(c.lerp(c * t * 1.7, battle.scene.tint_amount), c.a)))
	p.color_ramp = g
	if b.has("glow"):
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		p.material = m
	p.position = pos
	p.z_index = z
	(get_parent() if on == null else on).add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p


# Puts a strip behind these fighters, in front of the backdrop.
func _behind(s: Sprite2D, at: Array) -> Sprite2D:
	var top: float = at.map(func(f): return f.position.y).min() - 2.0
	s.offset.y += (s.position.y - top) / K
	s.position.y = top
	s.z_index = 0
	return s


# The backdrop (not the ground, not the fighters) goes darker for a moment, so a big skill stands out.
func _dim(to: float, secs: float) -> void:
	for l in battle.layers:
		if l.node == battle.ground:
			continue
		var tw := create_tween()
		tw.tween_property(l.node, "modulate", Color(to, to, to), 0.08)
		tw.tween_interval(secs * 0.4)
		tw.tween_property(l.node, "modulate", Color.WHITE, secs * 0.6)


# A strip that travels. arc: how high it is thrown.
func _fly(kind: String, from: Vector2, to: Vector2, secs: float, arc := 0.0) -> Sprite2D:
	var s := _strip(kind, from, 3, true)
	var tw := s.create_tween()
	var turns: bool = kind.get_slice("_", 0) in ["arrow", "bolt", "comet"]      # it points where it goes
	var there := func(v: float):
		s.position = (from.lerp(to, v) - Vector2(0, arc * 4.0 * v * (1.0 - v))).round()
		if turns:
			s.rotation = (to - from - Vector2(0, arc * 4.0 * (1.0 - 2.0 * v))).angle()
	there.call(0.0)
	tw.tween_method(there, 0.0, 1.0, secs)
	tw.tween_callback(s.queue_free)
	return s


# Light from the effect on a fighter: up quickly, slowly back.
func _light(f, col: Color, amount := 0.6, secs := 0.7) -> void:
	f.mat.set_shader_parameter("lit", Color(col, 0.0))
	var tw: Tween = f.create_tween()
	tw.tween_method(func(v): f.mat.set_shader_parameter("lit", Color(col, v)), 0.0, amount * SOFT, 0.08)
	tw.tween_method(func(v): f.mat.set_shader_parameter("lit", Color(col, v)), amount * SOFT, 0.0, secs)


# A soft pool of light on the ground and in the air.
func _pool(pos: Vector2, col: Color, wide: float, secs := 0.8, amount := 0.4, flat := 0.58) -> void:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(col, 1.0), Color(col, 0.35), Color(col, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	var s := Sprite2D.new()
	s.texture = t
	s.scale = Vector2(wide / 64.0, wide * flat / 64.0)
	s.position = pos
	s.z_index = -1
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = m
	s.modulate.a = 0.0
	get_parent().add_child(s)
	var tw := s.create_tween()
	tw.tween_property(s, "modulate:a", amount * 0.6, 0.08)
	tw.tween_property(s, "modulate:a", 0.0, secs)
	tw.tween_callback(s.queue_free)


func _way(who) -> float:
	return -1.0 if who.foe else 1.0


func _hand(who) -> Vector2:
	return who.position + Vector2(20.0 * _way(who), -who.height * 0.6)


func _chest(f) -> Vector2:
	return f.position + Vector2(0, -f.height * 0.5)


func _wait(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


# The caster gathers themselves: half a step forward, lit by what they are about to do.
func _cast(who, col: Color, secs := 0.35) -> void:
	_light(who, col, 0.45, 0.9)
	who.create_tween().tween_property(who, "position", who.home + Vector2(9.0 * _way(who), 0), secs * 0.8).set_trans(Tween.TRANS_SINE)
	await _wait(secs)


func _back(who, secs := 0.35) -> void:
	var tw: Tween = who.create_tween()
	tw.tween_property(who, "position", who.home, secs).set_trans(Tween.TRANS_SINE)
	await tw.finished


######################################### Skills #############################################

# A flask thrown high; it bursts in the middle of them, and the fire runs to both sides.
func _flask(who, at: Array, land: Callable, col: Color) -> void:
	await _cast(who, col, 0.25)
	var mid := Vector2.ZERO
	for f in at:
		mid += f.position / at.size()
	_fly("flask", _hand(who), mid + Vector2(0, -8), 0.45, 62.0)
	await _wait(0.45)
	battle.shake = 4.0
	_dim(0.55, 0.9)
	var floor_y: float = at.map(func(f): return f.position.y).max()
	_behind(_strip("flask_bang", mid + Vector2(0, 2)), at)
	_pool(Vector2(mid.x, floor_y - 34), col, 300.0, 0.7, 0.55)      # the flash in the air
	_pool(Vector2(mid.x, floor_y), col, 420.0, 1.5, 0.5, 0.16)      # fire light on the ground
	var near := at.duplicate()
	near.sort_custom(func(a, b): return absf(a.position.x - mid.x) < absf(b.position.x - mid.x))
	land.call()
	for f in near:
		_light(f, col, 0.8, 1.3)
	await _wait(0.1)
	for i in near.size():
		var kind := "2" if i % 2 == 1 else ""
		var spot: Vector2 = near[i].home
		var back := _strip("flask_back" + kind, spot + Vector2(0, -2), 0)
		back.position.y = spot.y - 1.0
		back.flip_h = i == 2
		var front := _strip("flask_front" + kind, spot + Vector2(0, 3), 2)
		front.flip_h = i >= 1
		_bits("embers", spot + Vector2(0, -16), 5, 14, 8)
		await _wait(0.08)
	await _wait(0.75)
	await _back(who)


# Three threads leave the book, find one enemy and wind round them; then they pull tight.
func _song(who, at: Array, land: Callable, col: Color) -> void:
	await _cast(who, col, 0.35)
	var f = at[0]
	_bits("motes", _hand(who), 6, 8, 6)
	var s := _fly("verse", _hand(who), _chest(f), 0.4, 14.0)
	s.flip_h = who.foe
	await _wait(0.36)
	_dim(0.6, 1.5)
	var back := _strip("song_back", f.position + Vector2(0, 4), 0)
	back.position.y = f.position.y - 1.0
	back.offset.y += 5.0 / K
	_strip("song_front", f.position + Vector2(0, 4), 2)
	_light(f, col, 0.45, 1.3)
	await _wait(0.72)                      # they pull tight
	_pool(_chest(f), col, 120.0, 0.7, 0.35)
	_pool(f.position, col, 200.0, 0.9, 0.35, 0.16)
	battle.shake = 2.5
	land.call()
	await _wait(0.6)
	await _back(who)


# Up with the hammer, and down: the ground breaks open and the rune burns in the cracks.
func _hammer(who, at: Array, land: Callable, col: Color) -> void:
	var f = at[0]
	var w := _way(who)
	who.z_index = 1
	_light(who, col, 0.5, 1.0)
	var spot: Vector2 = f.position - Vector2(50.0 * w, -2.0)
	var tw: Tween = who.create_tween()
	tw.tween_property(who, "position", who.home - Vector2(6.0 * w, 0), 0.18).set_trans(Tween.TRANS_SINE)
	tw.tween_property(who, "position:x", spot.x, 0.4).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(who, "position:y", spot.y - 34.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(who, "rotation", -0.2 * w, 0.26)
	tw.parallel().tween_property(who, "position:y", spot.y, 0.13).set_delay(0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(who, "rotation", 0.13 * w, 0.12).set_delay(0.28)
	await tw.finished
	battle.shake = 6.0
	var hit := f.position + Vector2(4.0 * w, -3) as Vector2
	_dim(0.6, 0.9)
	_behind(_strip("slabs_back", hit), [f]).flip_h = w < 0.0
	_strip("slabs_front", hit + Vector2(0, 4), 2).flip_h = w < 0.0
	_strip("dust_roll", hit + Vector2(0, 5), 3)
	_bits("grit", hit + Vector2(0, -6), 9, 22, 3)
	_pool(hit, col, 260.0, 1.0, 0.5, 0.16)
	_light(f, col, 0.7, 0.8)
	land.call()
	await _wait(0.75)
	var home: Tween = who.create_tween()
	home.tween_property(who, "position", who.home, 0.5).set_trans(Tween.TRANS_SINE)
	home.parallel().tween_property(who, "rotation", 0.0, 0.2)
	await home.finished
	who.z_index = 0


# One turning step, and a wave gets up behind it, runs through the row and breaks.
func _wave(who, at: Array, land: Callable, col: Color) -> void:
	var w := _way(who)
	await _cast(who, col, 0.3)
	var xs: Array = at.map(func(f): return f.position.x)
	var first: float = xs.min() if w > 0.0 else xs.max()
	var last: float = xs.max() if w > 0.0 else xs.min()
	var low: float = at.map(func(f): return f.position.y).max()
	_dim(0.65, 1.2)
	var tall := _behind(_strip("tide_back", Vector2(first - 80.0 * w, low + 2.0)), at)
	var front := _strip("tide_front", Vector2(first - 70.0 * w, low + 7.0), 2)
	for s in [tall, front]:
		if w < 0.0:
			s.scale.x = -K
		s.create_tween().tween_property(s, "position:x", last + (14.0 if s == tall else 34.0) * w, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_pool(Vector2((first + last) / 2.0, low), col, 420.0, 1.3, 0.22, 0.16)
	await _wait(0.34)
	land.call()
	battle.shake = 4.0
	for f in at:
		_bits("drops", f.home + Vector2(4.0 * w, -16), 9, 14, 12)
		_bits("spray", f.home + Vector2(4.0 * w, -14), 6, 16, 10)
		_light(f, col, 0.4, 0.8)
		await _wait(0.09)
	await _wait(0.55)
	await _back(who)


# One paper charm for every enemy: they fan out, stick, and the ink catches fire.
func _charms(who, at: Array, land: Callable, col: Color) -> void:
	await _cast(who, col, 0.3)
	for i in at.size():
		_fly("charm", _hand(who), _chest(at[i]), 0.42, 20.0 + 26.0 * (i % 3))
		await _wait(0.06)
	await _wait(0.3)
	for f in at:
		_strip("charm_fire", _chest(f) - f.position + Vector2(0, 2), 2, false, f)
	await _wait(0.34)
	_dim(0.6, 0.9)
	battle.shake = 3.0
	for f in at:
		_light(f, col, 0.65, 0.9)
		_pool(_chest(f), col, 110.0, 0.8, 0.35)
		_bits("embers", _chest(f) - f.position, 5, 8, 8, f)
	land.call()
	await _wait(0.65)
	await _back(who)
