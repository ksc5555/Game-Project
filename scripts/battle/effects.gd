extends Node2D
# What a skill looks like: strips of frames (drawn by Race Sprites/_tier1_tools/effects.py) that
# fly, burst and fade on the ground between the fighters, and light up whoever stands near them.
# Fine things (embers, smoke, drops, dust, motes) are Godot particles, listed in BITS.
# battle.gd asks play(); the blow lands when the effect says so. Lives beside the fighters.

const UI = preload("res://scripts/ui/ui_theme.gd")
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
	"Pinning shot": ["_pin", Color(0.7, 0.72, 0.76)],
	"Iron body": ["_iron", Color(0.66, 0.7, 0.76)],
	"Burning charms": ["_charms", Color(1.0, 0.6, 0.28)],
	"Open Palm": ["_open_palm", Color(0.95, 0.75, 0.38)],
	"Lead the Flock": ["_flock", Color(0.95, 0.75, 0.38)],
	"Count the Breath": ["_breath", Color(0.95, 0.75, 0.38)],
}

# the monsters of the Abyss do not bleed red
const VIOLET := ["dreg", "swallower", "gnaw_", "snuffer", "lamp_moth", "borrowed_face", "hollow_face", "weeper", "unremembered"]
const THIN := 3                     # anything narrower than about twice this is a weapon, not a body
const BARE := ["gnaw_", "horned_hound", "lamp_moth", "thrall", "imp", "war_goblin"]      # nothing big held out: all of it is body
# big things held in front of the body, as parts of the drawing: from the left, from the top, wide, tall
const HELD := {"shieldbearer": [0.55, 0.25, 0.45, 0.67], "oathsworn": [0.53, 0.24, 0.28, 0.52], "war_cleaver": [0.45, 0.62, 0.55, 0.28],
	"war_drummer": [0.47, 0.48, 0.53, 0.5], "nameless_knight": [0.52, 0.68, 0.48, 0.32],
	"horned_hound": [0.6, 0.0, 0.4, 0.52], "gnaw_": [0.62, 0.0, 0.38, 0.6]}      # these two: the head, which hangs low
# what is light, water, smoke or leaves, not a thing: it lets the scene through
const AIRY := ["names", "fist_air", "moth_dust", "faces", "split_", "rise_", "ring_", "shell_", "burst_", "cloud_", "comet_", "charm_fire", "sealfire", "flask_bang", "flask_back", "flask_front", "tide_", "dawnray", "splash", "ripples", "rain", "hush", "ripple", "verse", "song_", "lamp", "greenbloom", "draught", "smash_", "crack_"]
# where the mouth is, in the drawing (from the left, from the top)
const MOUTHS := {"imp": Vector2(72, 77), "imp_b": Vector2(78, 84), "horned_hound": Vector2(82, 73), "horned_hound_b": Vector2(82, 81), "horned_hound_c": Vector2(83, 65),
	"war_orc": Vector2(68, 57), "war_orc_b": Vector2(65, 54), "war_ironclad": Vector2(64, 54), "raid_captain_b": Vector2(72, 42), "raid_captain": Vector2(68, 42), "vorgath": Vector2(98, 39)}
var _trunks := {}
const SOFT := 0.5                   # how strongly effects light people up

# particles: colours from birth to death, speed, direction and spread (degrees), pull downwards,
# seconds, size in pixels, glowing, all at once (or a steady stream)
const BITS := {
	"embers": {"cols": [Color(0.86, 0.68, 0.46), Color(0.68, 0.38, 0.24), Color(0.34, 0.14, 0.1, 0.0)], "speed": [30, 95], "dir": -90, "spread": 42, "pull": -18, "secs": 0.95, "size": [0.6, 1.5], "glow": true, "burst": 0.75},
	"motes": {"cols": [Color(0.86, 0.77, 0.56), Color(0.7, 0.56, 0.34), Color(0.42, 0.3, 0.16, 0.0)], "speed": [6, 26], "dir": -90, "spread": 70, "pull": -14, "secs": 1.0, "size": [0.6, 1.3], "glow": true, "burst": 0.1},
	"grit": {"cols": [Color(0.5, 0.45, 0.4), Color(0.34, 0.3, 0.27), Color(0.22, 0.19, 0.18, 0.0)], "speed": [60, 190], "dir": -90, "spread": 58, "pull": 420, "secs": 0.75, "size": [0.8, 2.4], "burst": 0.95},
	"drops": {"cols": [Color(0.72, 0.84, 0.84), Color(0.42, 0.58, 0.63), Color(0.26, 0.4, 0.47, 0.0)], "speed": [50, 165], "dir": -80, "spread": 48, "pull": 380, "secs": 0.75, "size": [0.6, 1.8], "burst": 0.8},
	"spray": {"cols": [Color(0.62, 0.74, 0.75, 0.0), Color(0.62, 0.74, 0.75, 0.3), Color(0.55, 0.66, 0.68, 0.0)], "speed": [8, 34], "dir": -90, "spread": 60, "pull": 10, "secs": 0.8, "size": [2.0, 4.5], "burst": 0.3},
	"cinders": {"cols": [Color(0.72, 0.36, 0.18, 0.0), Color(0.66, 0.3, 0.15, 0.85), Color(0.28, 0.14, 0.12, 0.0)], "speed": [6, 17], "dir": -90, "spread": 24, "pull": -16, "secs": 1.1, "size": [0.95, 1.05], "burst": 0.7},
	"blood": {"cols": [Color(0.6, 0.13, 0.11), Color(0.45, 0.09, 0.08), Color(0.3, 0.06, 0.06, 0.0)], "speed": [2, 8], "dir": 90, "spread": 20, "pull": 130, "secs": 0.7, "size": [0.8, 1.2], "burst": 1.0},
	"dark": {"cols": [Color(0.55, 0.2, 0.13), Color(0.38, 0.12, 0.09), Color(0.24, 0.07, 0.06, 0.0)], "speed": [2, 8], "dir": 90, "spread": 20, "pull": 130, "secs": 0.7, "size": [0.8, 1.2], "burst": 1.0},
}

var battle                          # the battle scene, for its shake
var blunt := false                  # a shield, a fist, or a hammer that was no critical hit: dirt and splinters, no blood
var wound := 0.0                    # how far above the middle of the body a stab goes in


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
		_dim(l.dim, 0.9 + rest + l.get("omen", 0.0) * 1.6)
	if l.has("omen"):
		await _omen(who, l, col)
	if l.has("runes"):
		await _wake(who, l.runes, col)
	for p in l.get("own", []):
		_put(p, who, w, Vector2.ZERO, [], l.move in ["strike", "leap"])
	if l.has("own"):
		_light(who, col, 0.6, 1.0)
	if l.get("hero", false):                  # the field goes dark, and the sun on her staff is the only light
		_pool(_hand(who), col, 190.0, 1.5 + rest, 0.8)
		_pool(Vector2(_middle(who), who.position.y), col, 260.0, 1.3 + rest, 0.45, 0.16)
	var cut: bool = who.cuts() and l.move in ["strike", "leap"]      # one hard cut from standing to the blow
	match "cut" if cut else l.move:
		"cut":
			if who.foe:
				who.create_tween().tween_method(who._flare, 0.0, 1.0, 0.3)
			await _wait(0.35)
		"strike":
			await _walk(who, aim, l.get("far", 0.0))
		"leap":
			await _leap(who, aim)
		"blink":
			await _blink(who, Vector2(clampf(aim.position.x + 46.0 * w, 24.0, 616.0), aim.position.y + 2.0), true)
		"drop":
			await _drop(who, Vector2(clampf(aim.position.x + 46.0 * w, 24.0, 616.0), aim.position.y + 2.0))
		"cast":
			await _cast(who, col, 0.3)
		_:
			await _wait(0.0 if l.has("runes") else 0.3)      # the stone is heard when it moves
	await _wait(l.get("wait", 0.0))
	if l.move in ["strike", "leap"] and not l.has("swing"):      # bare weight: air before the blow
		Sound.piece("boulder", aim.position.x)
	if l.has("fly"):
		await _throw(l, who, at)
	if l.has("memories") and not at.is_empty():
		_memories(aim, who, l.memories)
	if cut:                                   # a whole row: it lands in front of the first of them
		who.cut_to(at.reduce(func(p, q): return q if absf(q.position.x - who.home.x) < absf(p.position.x - who.home.x) else p) if at.size() > 1 else aim)
	elif l.has("body"):
		await _wind_up(l.body, who, w)
	for f in at:
		for p in l.get("swing", []):
			if p[0].begins_with("stab") and not l.has("fly"):      # along the weapon: at the height it is held, but never over their head
				_stab(p, who, f, w)
			else:
				_put(p, f, w)
	if l.has("body") and not cut:
		_let_go(l.body, who, w)
	if l.has("through"):
		_through(l.through, who, at, w)
	if l.has("area") and not at.is_empty():
		var mid := Vector2(_centre(at), 0)
		mid.y = at.map(func(f): return f.position.y).max()
		if l.get("sky", false):               # the whole field catches the light
			_pool(mid - Vector2(0, 80), col, 620.0, 2.2, 0.55, 0.7)
			_pool(mid, col, 560.0, 2.0, 0.5, 0.14)
		for p in l.area:
			_put(p, null, w, mid, at)
	await _wait(l.get("lag", 0.07 if l.has("swing") or l.has("body") else 0.0))
	_loose(who, "rune_break" if l.has("cracks") else "rune_burst")
	var reached: Array = []
	for x in land.call():
		var f = battle.node_of(x.on)
		if x.get("miss", false) or f in reached:
			continue
		reached.append(f)
		if f == who and not who in at and x.has("dmg"):      # they answered the blow
			_put(L.HIT, who, -w)
			continue
		wound = _wound(who, f) if not l.has("fly") and l.get("swing", [[""]])[0][0].begins_with("stab") else 0.0
		blunt = l.get("hit", []).any(func(p): return p[0].begins_with("crack"))
		if blunt and x.get("crit", false) and l.get("body", "") == "smash":      # only a hammer that lands perfectly draws blood
			blunt = false
			if not l.hit.any(func(p): return p[0] == "blood"):
				_put(["blood", "chest", 0.0], f, w)
		var late: float = absf(f.position.x - aim.position.x) / THROUGH if l.has("through") else 0.0      # the ones behind are reached later
		for p in l.get("hit", []):
			_put([p[0], p[1], p[2] + late], f, w)
		blunt = false
		wound = 0.0
		_light(f, col, 0.6, 0.8)
		if l.has("pull"):
			_drag(f, l.pull * w)
		if x.get("crit", false):
			_put(["burst_steel", "chest", 0.04], f, w)
	battle.shake = maxf(battle.shake, l.get("shake", 0.0))
	await _wait(maxf(rest, 0.6) if cut else rest)
	match "cut" if cut else l.move:
		"cut":
			who.cut_back()
			if who.foe:
				who._flare(0.0)
		"blink", "drop":
			await _blink(who, who.home, false)
		"strike", "leap":
			await _back(who, 0.45)
			if who.foe:
				who._flare(0.0)
			who.z_index = 0
		"cast":
			await _back(who, 0.25)


# A cut that leaves the blade and runs on through all of them, to the last one behind.
const THROUGH := 620.0               # pixels a second
func _through(kind: String, who, at: Array, w: float) -> void:
	var from: Vector2 = _chest(at[0]) - Vector2(34.0 * w, 0)
	if absf(at[0].position.x - who.position.x) > 90.0:      # sent from afar: it starts at the one who sends it
		from.x = who.position.x + 26.0 * w
	var last: float = at.map(func(f): return f.position.x * w).max() * w
	var to := Vector2(last + 60.0 * w, from.y)
	var s := _fly(kind, from, to, absf(to.x - from.x) / THROUGH)
	if w < 0.0:
		s.scale.x = -K


# One piece on a fighter, or on a spot between them. p: [name, place, delay]. goes_along: they are about to run.
func _put(p: Array, f, w: float, spot := Vector2.ZERO, at := [], goes_along := false) -> void:
	if p[0] == "blood" and blunt:
		return
	if p[2] > 0.0:
		await _wait(p[2])
	if f != null:
		spot = f.position
		at = [f]
	var kind: String = p[0]
	if kind == "blood":
		kind = "drops_" + _blood(f)
	if not _known(kind):                       # it goes round the body: half behind, half in front
		_put([p[0] + "_back", "behind", 0.0], f, w, spot, at, goes_along)
		kind += "_front"
	var s: Sprite2D
	match p[1]:
		"chest":
			s = _strip(kind, _chest(f) - Vector2(0, wound), 2)
			if kind in ["venom_drops", "thorns_front", "thorns_back"]:          # it runs down them, wherever the blow throws them
				s.reparent(f)
		"head":
			s = _strip(kind, spot - Vector2(0, f.height * 0.92), 2)
		"body":                                # in the middle of the one it is meant for
			s = _strip(kind, _chest(at[0]), 2)
		"mouth":
			s = _strip(kind, _mouth(f), 2)
		"hand":
			s = _strip(kind, _hand(f) + Vector2(6.0 * w, 0), 2)
		"ground":
			s = _strip(kind, spot, -1)
		"before":                              # stands in front of them, like a shield
			s = _strip(kind, spot + Vector2(46.0 * w, 3), 2)
		"behind":
			s = _behind(_strip(kind, spot + Vector2(0, 2), 0), at)
		_:
			s = _strip(kind, spot + Vector2(0, 3), 2)
	if f != null and p[1] in ["feet", "ground", "behind", "head"]:      # many hold things far out: aim at the body itself
		var back: float = f.home.x - f.position.x      # thrown back by the blow: they stand here again in a moment
		s.position.x = roundf(_middle(f) + (back if absf(back) < 17.0 else 0.0))
	if f != null and HOLDS.any(func(n): return kind.begins_with(n)):
		s.position.x = roundf(_feet(f).x)
		s.scale.x = K * clampf((_feet(f).y + 26.0) / (102.0 if kind.begins_with("snare") else 110.0), 0.7, 1.15)
		_hold(s, f, p[1] == "behind" or kind.ends_with("_back"))
		if w < 0.0:
			s.scale.x *= -1.0
		return
	if kind == "tremor":                      # as wide as the body
		s.scale = Vector2.ONE * K * clampf(_wide(f) / 100.0, 0.7, 1.4)
	if kind.begins_with("bind"):              # round the body, however tall it is
		s.position = _chest(at[0]).round()
		s.scale.y = K * clampf(at[0].height / 95.0, 0.6, 1.25)
		_hold(s, at[0], kind.ends_with("_back"))
	if goes_along and (kind.begins_with("rise") or kind.begins_with("shell")):      # it stays on them while they run
		s.reparent(f)
		s.show_behind_parent = p[1] == "behind"
		s.z_index = 0 if p[1] == "behind" else 1
	if kind.begins_with("burst"):              # never twice the same
		s.flip_v = randf() < 0.5
	if w < 0.0 and kind != "names":           # letters are never mirrored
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


# The poison works: its pixels on the body light up together, then fade back.
func poison(f) -> void:
	Sound.piece("rise_acid", f.position.x)
	f.mat.set_shader_parameter("burn_mask", body_mask(f.file))
	var show := func(v): f.mat.set_shader_parameter("bite", v)
	var tw: Tween = f.create_tween()
	tw.tween_method(show, 0.0, 1.0, 0.15)
	tw.tween_interval(0.25)
	tw.tween_method(show, 1.0, 0.0, 0.8)


# An open cut bleeds on.
func bleed(f) -> void:
	_put(L.HIT, f, _way(f) * -1.0)


# The fire bites: more of the same embers, and a warm light.
func burn(f) -> void:
	Sound.piece("rise_forge", f.position.x)
	_bits("cinders", Vector2(0, -f.height * 0.4), 9, 9, f.height * 0.3, f)
	_light(f, L.LIGHT.forge, 0.5, 0.6)


# What of a drawing is body: thin things (blades, staffs) fall away when it is worn down and grown back,
# and so does whatever is held out beyond the feet.
static var _masks := {}

static func body_mask(file: String) -> Texture2D:
	if not _masks.has(file):
		var img: Image = (load(file) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		var m := BitMap.new()
		m.create_from_image_alpha(img, 0.5)
		var size := m.get_size()
		var all := Rect2i(Vector2i.ZERO, size)
		m.grow_mask(-THIN, all)
		m.grow_mask(THIN, all)
		var used := img.get_used_rect()
		var from := size.x
		var to := 0
		for y in range(used.end.y - int(used.size.y * 0.16), used.end.y):
			for x in size.x:
				if m.get_bit(x, y):
					from = mini(from, x)
					to = maxi(to, x)
		var free: bool = to < from or BARE.any(func(n): return file.get_file().begins_with(n))
		for x in 0 if free else size.x:
			if x < from - 1 or x > to + 1:
				m.set_bit_rect(Rect2i(x, 0, 1, size.y), false)
		for n in HELD:
			if file.get_file().begins_with(n):
				var h: Array = HELD[n]
				m.set_bit_rect(Rect2i(used.position + Vector2i(Vector2(used.size) * Vector2(h[0], h[1])), Vector2i((Vector2(used.size) * Vector2(h[2], h[3])).ceil())).intersection(all), false)
		_masks[file] = ImageTexture.create_from_image(m.convert_to_image())
	return _masks[file]


# The fire inside the body's own pixels (scene_light.gdshader).
func _smoulder(f, to: float) -> void:
	var now = f.mat.get_shader_parameter("burn")
	var from := 0.0 if now == null else float(now)
	f.mat.set_shader_parameter("burn_mask", body_mask(f.file))
	f.mat.set_shader_parameter("burn_seed", floorf(absf(f.home.x) * 1.7))
	f.create_tween().tween_method(func(v): f.mat.set_shader_parameter("burn", v), from, to, 0.5)


# Between turns, what is upon someone: fire (1, less on its last turn, 0 = out), an open cut, poison.
func linger(f, burning: float, cut: bool, sick := false) -> void:
	var fire := burning > 0.0
	var on: bool = f.has_meta("alight")
	if fire and not on:
		var p := _bits("cinders", Vector2(0, -f.height * 0.42), 6, 11, f.height * 0.32, f)
		p.one_shot = false
		p.explosiveness = 0.0
		f.set_meta("alight", p)
	elif on and not fire:
		var p: CPUParticles2D = f.get_meta("alight")
		f.remove_meta("alight")
		p.emitting = false
		var tw := p.create_tween()
		tw.tween_interval(p.lifetime)
		tw.tween_callback(p.queue_free)
	if burning != f.get_meta("burning", 0.0):
		f.set_meta("burning", burning)
		_smoulder(f, burning)
	if sick != f.has_meta("sick"):
		if sick:
			f.set_meta("sick", true)
			f.mat.set_shader_parameter("burn_mask", body_mask(f.file))
		else:
			f.remove_meta("sick")
		f.create_tween().tween_method(func(v): f.mat.set_shader_parameter("sick", v), 0.0 if sick else 1.0, 1.0 if sick else 0.0, 0.8)
	if cut != f.has_meta("cut"):       # specks of blood that stay while the cut is open
		var c: Color = {"blood": Color(0.56, 0.11, 0.1), "demon": Color(0.5, 0.15, 0.09), "violet": Color(0.38, 0.22, 0.5)}[_blood(f)]
		if cut:
			f.set_meta("cut", true)
			f.mat.set_shader_parameter("burn_mask", body_mask(f.file))
			if not f.has_meta("alight"):
				f.mat.set_shader_parameter("burn_seed", floorf(absf(f.home.x) * 1.7))
		else:
			f.remove_meta("cut")
		f.create_tween().tween_method(func(v): f.mat.set_shader_parameter("bleed", Color(c, v)), 0.0 if cut else 1.0, 1.0 if cut else 0.0, 0.8)
	if cut and randf() < 0.45:
		_bits("blood" if _blood(f) == "blood" else "dark", Vector2(randf_range(-5, 5), -f.height * 0.5), 1, 3, 3, f)


# What the deep has left on somebody.
func haunt(f) -> void:
	_put(["cloud_ink", "feet", 0.0], f, 1.0)
	_light(f, L.LIGHT.violet, 0.5, 0.7)


func _throw(l: Dictionary, who, at: Array) -> void:
	var from := _hand(who)
	for n in int(l.get("times", 1)):
		for f in at:
			var s := _fly(l.fly[0], from, _chest(f), l.fly[2], l.fly[1])
			s.flip_h = who.left and s.rotation == 0.0
			if l.get("skip", false):           # on from one to the next
				await _wait(l.fly[2])
				from = _chest(f)
				_put(["chips", "chest", 0.0], f, 1.0)
				Sound.play("skip", f.position.x, -4.0, 0.9 + 0.12 * at.find(f))
				battle.shake = 2.0
		if n < int(l.get("times", 1)) - 1:
			await _wait(0.13)
	if not l.get("skip", false):
		await _wait(l.fly[2])


func _walk(who, aim, far := 0.0) -> void:
	who.z_index = 1
	var tw: Tween = who.create_tween()
	tw.tween_property(who, "position", who.home - Vector2(5.0 * _way(who), 0), 0.12).set_trans(Tween.TRANS_SINE)
	tw.tween_property(who, "position", aim.position + Vector2(-(54.0 + far) * _way(who), 2.0), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if who.foe:
		tw.parallel().tween_method(who._flare, 0.0, 1.0, 0.25)
	await tw.finished


func _wound(who, f) -> float:
	return _chest(f).y - clampf(who.position.y - who.height * 0.56, f.position.y - f.height * 0.8, f.position.y - f.height * 0.4)


func _stab(p: Array, who, f, w: float) -> void:
	if p[2] > 0.0:
		await _wait(p[2])
	var s := _strip(p[0], _chest(f) - Vector2(0, _wound(who, f)), 2)
	if w < 0.0:
		s.scale.x = -K


# The body before the blow: a point is drawn back, a hammer goes up over the shoulder.
func _wind_up(how: String, who, w: float) -> void:
	if how == "great":                           # a great sword goes up slowly, and stays there for a moment
		who.pose("up")
		var up: Tween = who.create_tween().set_parallel()
		up.tween_property(who, "position:x", who.position.x - 9.0 * w, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		up.tween_property(who, "rotation", -0.1 * w, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await up.finished
		await _wait(0.16)
		return
	var stab := how == "stab"
	var tw: Tween = who.create_tween().set_parallel()
	tw.tween_property(who, "position:x", who.position.x - (13.0 if stab else 5.0) * w, 0.13 if stab else 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(who, "position:y", who.position.y - (0.0 if stab else 7.0), 0.13 if stab else 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(who, "rotation", (-0.05 if stab else -0.24) * w, 0.13 if stab else 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished
	await _wait(0.03 if stab else 0.07)


# And the blow: it darts in, or comes down with everything it has. Then it takes a moment to straighten up.
func _let_go(how: String, who, w: float) -> void:
	if how == "great":
		who.pose("down")
		var fell: Tween = who.create_tween().set_parallel()
		fell.tween_property(who, "position:x", who.position.x + 20.0 * w, 0.06)
		fell.tween_property(who, "rotation", 0.1 * w, 0.06)
		fell.chain().tween_interval(0.42)
		fell.chain().tween_property(who, "rotation", 0.0, 0.25).set_trans(Tween.TRANS_SINE)
		fell.chain().tween_callback(who.pose.bind(""))
		return
	var stab := how == "stab"
	var tw: Tween = who.create_tween().set_parallel()
	tw.tween_property(who, "position:x", who.position.x + (32.0 if stab else 15.0) * w, 0.07)
	tw.tween_property(who, "position:y", who.position.y + (0.0 if stab else 7.0), 0.07)
	tw.tween_property(who, "rotation", (0.07 if stab else 0.19) * w, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_interval(0.1 if stab else 0.16)
	tw.chain().tween_property(who, "rotation", 0.0, 0.22).set_trans(Tween.TRANS_SINE)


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
			who.face(who.left != turned)


######################################### Parts ##############################################

# Pieces painted darker than the characters: lifted a little.
const DARK := ["tremor", "roots", "greenbloom", "boulder", "pebble", "stones", "dust_roll"]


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
	elif L.PIECES.has(kind) and kind.get_slice("_", 1) in ["gold", "forge"]:      # it glows by itself
		m.set_shader_parameter("tint_amount", battle.scene.tint_amount * 0.55)
		m.set_shader_parameter("dim", 0.92)
	elif kind in ["verse", "song_back", "song_front"]:      # written light
		m.set_shader_parameter("mute", 0.08)
		m.set_shader_parameter("tint_amount", battle.scene.tint_amount * 0.3)
		m.set_shader_parameter("dim", 0.95)
	if AIRY.any(func(n): return kind.begins_with(n)):
		var now: float = m.get_shader_parameter("tint_amount")
		m.set_shader_parameter("tint_amount", lerpf(now, battle.scene.tint_amount, 0.6))
		m.set_shader_parameter("mute", 0.28)
		m.set_shader_parameter("strength", 0.92)
		m.set_shader_parameter("ink", 0.45)
		m.set_shader_parameter("soft", 1.0)
		if kind.begins_with("song_"):          # thin light, not hoops of gold
			m.set_shader_parameter("dim", 0.72)
			m.set_shader_parameter("strength", 0.5)
		if kind == "cloud_ink":                 # smoke is dark: it must stay thick
			m.set_shader_parameter("ink", 0.9)
			m.set_shader_parameter("strength", 1.0)
		if kind in ["split_gold", "split_forge", "burst_gold", "burst_forge"]:      # these were the loudest
			m.set_shader_parameter("dim", 0.74)
			m.set_shader_parameter("strength", 0.72)
	if kind in ["splash", "ripples", "rain", "dawnray"]:      # thin water: a soft rim would eat it
		m.set_shader_parameter("soft", 0.0)
	if DARK.any(func(n): return kind.begins_with(n)):
		m.set_shader_parameter("lift", 1.4)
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
	var turns: bool = kind.get_slice("_", 0) in ["arrow", "bolt", "comet", "shot"]      # it points where it goes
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
	var s := Sprite2D.new()
	s.texture = UI.round_light([Color(col, 1.0), Color(col, 0.35), Color(col, 0.0)], 64)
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
	return -1.0 if who.left else 1.0


# The painted body between knees and shoulders, so that a blade held out to one side does not count.
func _trunk(f) -> Vector2:                 # from, to: measured from the feet, in the picture's own direction
	if not _trunks.has(f.file):
		var img: Image = f.sprite.texture.get_image()
		if img.is_compressed():
			img.decompress()
		var full := img.get_used_rect()
		var cols: Array = []
		for x in range(full.position.x, full.end.x):
			var n := 0
			for y in range(full.position.y + int(full.size.y * 0.3), full.position.y + int(full.size.y * 0.8)):
				n += int(img.get_pixel(x, y).a > 0.5)
			if n > full.size.y * 0.2:
				cols.append(x)
		if "raid_captain." in f.file:       # without the banner
			cols = [46, 93]
		if cols.is_empty():
			cols = [full.position.x, full.end.x]
		_trunks[f.file] = (Vector2(cols[0], cols[-1] + 1) + Vector2.ONE * f.sprite.offset.x) * f.sprite.scale.x
	return _trunks[f.file]


func _middle(f) -> float:
	var t := _trunk(f)
	return f.position.x + (t.x + t.y) * 0.5 * (-1.0 if f.sprite.flip_h else 1.0)


# The middle of a whole group: halfway between the first body and the last.
func _centre(at: Array) -> float:
	var xs: Array = at.map(func(f): return _middle(f))
	return (xs.min() + xs.max()) / 2.0


func _wide(f) -> float:
	var t := _trunk(f)
	return t.y - t.x


const HOLDS := ["roots", "snare"]      # these hold on to somebody's legs

# Goes along with the fighter from now on.
func _hold(s: Sprite2D, f, back: bool) -> void:
	s.reparent(f)
	s.show_behind_parent = back
	s.z_index = 0 if back else 1


# x: the middle between the feet, y: how wide they stand.
static var _stands := {}
func _feet(f) -> Vector2:
	if not _stands.has(f.file):
		var img: Image = f.sprite.texture.get_image()
		if img.is_compressed():
			img.decompress()
		var full := img.get_used_rect()
		var from := full.end.x
		var to := full.position.x
		for x in range(full.position.x, full.end.x):
			for y in range(full.end.y - int(full.size.y * 0.25), full.end.y):
				if img.get_pixel(x, y).a > 0.5:
					from = mini(from, x)
					to = maxi(to, x + 1)
					break
		_stands[f.file] = (Vector2(from, to) + Vector2.ONE * f.sprite.offset.x) * f.sprite.scale.x
	var t: Vector2 = _stands[f.file]
	var x: float = f.position.x + (t.x + t.y) * 0.5 * (-1.0 if f.sprite.flip_h else 1.0)
	return Vector2(x if absf(x - _middle(f)) < 10.0 else _middle(f), t.y - t.x)      # a tail or a pole on the ground is no foot


func _mouth(f) -> Vector2:
	var m: Vector2 = MOUTHS.get(f.file.get_file().get_basename(), Vector2(56, 105.0 - f.height * 0.85 / K))
	return f.position + Vector2((m.x - 56.0) * K * _way(f), (m.y - 105.0) * K)


# What they remember leaves their head as a pale stream and is drawn into the light in the other one.
func _memories(f, who, many: int) -> void:
	var from: Vector2 = f.position - Vector2(0, f.height * 0.9)
	var heart := Vector2(_middle(who), who.position.y - who.height * 0.4)
	var way := _way(f)
	for i in many:
		var s := _strip("wisp", from, 3, true)
		var strand := float(i % 3) - 1.0
		var born := i * 0.022
		s.modulate.a = 0.0
		var at := func(p: float) -> Vector2:      # up out of the head, over in a bow, and into the heart
			var rise := from + Vector2(10.0 * way, -34.0)
			var a := from.lerp(rise, p)
			var b := rise.lerp(heart + Vector2(-30.0 * way, -26.0), p)
			var c := (heart + Vector2(-30.0 * way, -26.0)).lerp(heart, p)
			var wave := sin(p * 9.0 + strand * 2.1 - born * 5.0) * (1.5 + 5.0 * sin(p * PI)) 
			return a.lerp(b, p).lerp(b.lerp(c, p), p) + Vector2(0, wave * (0.55 + 0.45 * absf(strand)))
		var there := func(v: float):
			var p := lerpf(v, v * v, 0.7)
			s.position = at.call(p)
			s.rotation = (at.call(minf(p + 0.02, 1.0)) - at.call(maxf(p - 0.02, 0.0))).angle()
			s.scale = Vector2.ONE * K * lerpf(1.0, 0.6, p) * (1.0 - 0.25 * absf(strand))
			s.modulate.a = minf(v * 6.0, 1.0) * clampf((1.0 - v) * 8.0, 0.0, 1.0) * (1.0 if strand == 0.0 else 0.7)
		var tw := s.create_tween()
		tw.tween_method(there, 0.0, 1.0, 0.95)
		if i % 12 == 0:
			tw.tween_callback(_pool.bind(heart, L.LIGHT.violet, 44.0 + i, 0.5, 0.5, 1.0))
		tw.tween_callback(s.queue_free)
		if i % 3 == 2:
			await _wait(0.066)


func _hand(who) -> Vector2:
	if "/imp" in who.file:               # it spits
		return _mouth(who)
	if "saintess" in who.file:           # the sun on her staff
		return who.position + Vector2((77 - 56) * K * _way(who), (45 - 105) * K)
	if "slinger_" in who.file:           # where the sling lets go
		return who.position + Vector2((84 - 56) * K * _way(who), (38 - 105) * K)
	if "talisman_" in who.file:          # from the fan of paper
		return who.position + Vector2(24.0 * K * _way(who), (60 - 105) * K)
	if "archer_" in who.file:            # the bow is already drawn: the shot leaves from the tip of the painted arrow
		return who.position + Vector2(who.height * 0.45 * _way(who), -who.height * 0.68)
	if "druid_" in who.file:             # from the branches at the top of the staff
		return who.position + Vector2(who.height * 0.26 * _way(who), -who.height * 0.8)
	if "arcanist_" in who.file:          # from the orb over the open hand
		return who.position + Vector2(who.height * 0.28 * _way(who), -who.height * 0.75)
	return who.position + Vector2(20.0 * _way(who), -who.height * 0.6)


func _chest(f) -> Vector2:
	return Vector2(_middle(f), f.position.y - f.height * 0.5)      # the body, not the picture: weapons and tails do not count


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
	var mid := Vector2(_centre(at), at.map(func(f): return f.position.y).max())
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
	_dim(0.6, 1.5)
	var spot := Vector2(_feet(f).x, f.position.y)
	var back := _strip("song_back", spot + Vector2(0, 4), 0)
	back.position.y = f.position.y - 1.0
	back.offset.y += 5.0 / K
	_hold(back, f, true)
	_hold(_strip("song_front", spot + Vector2(0, 4), 2), f, false)
	_light(f, col, 0.45, 1.3)
	await _wait(0.72)                      # they pull tight
	_pool(_chest(f), col, 120.0, 0.7, 0.35)
	_pool(Vector2(_middle(f), f.position.y), col, 200.0, 0.9, 0.35, 0.16)
	battle.shake = 2.5
	land.call()
	await _wait(0.7)
	await _back(who)


# Up with the hammer, and down: the ground breaks open and the rune burns in the cracks.
func _hammer(who, at: Array, land: Callable, col: Color) -> void:
	var f = at[0]
	var w := _way(who)
	await _wake(who, 5, col)
	Sound.play("swing_heavy", who.position.x)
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
	_loose(who)
	_strip("rune_fly", _chest(f), 3)
	_behind(_strip("rune_ring", hit), [f])
	_strip("crack_forge", _chest(f), 3)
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
		_strip("splash", _chest(f), 2)
		_strip("ripples", f.home, 0)
		_bits("drops", f.home + Vector2(4.0 * w, -16), 9, 14, 12)
		_bits("spray", f.home + Vector2(4.0 * w, -14), 6, 16, 10)
		_light(f, col, 0.4, 0.8)
		await _wait(0.09)
	await _wait(0.55)
	await _back(who)


# One paper charm for every enemy: they fan out, stick, and the ink catches fire.
# The hook holds: when the blow has thrown them back, they are dragged forward.
# A demon gathers itself: stones jump round its feet with every beat of the heart. Then nothing at all for a moment, and it
# breaks out. The bodies stay as they are painted: only light, smoke, sound and the shaking ground.
func _omen(who, l: Dictionary, col: Color) -> void:
	var secs: float = l.omen
	var pitch := 1.0 if l.has("growl") else 0.86 / maxf(secs, 0.7)
	Sound.play(l.get("growl", "omen"), who.position.x, 0.0, pitch)
	for p in l.get("gather", [["tremor", "feet", 0.0]]):      # a boss has its own way
		_put(p, who, _way(who))
	for k in 2:
		_pool(Vector2(_middle(who), who.position.y), col, who.height * (1.5 + 0.5 * k), secs * 0.5, 0.5 + 0.2 * k)
		_light(who, col, 0.5 + 0.3 * k, secs * 0.4)
		battle.shake = maxf(battle.shake, 0.8 + 0.8 * k)
		await _wait(secs * 0.5)
	await _wait(0.16)                      # the silence before it
	if not l.has("roar"):
		return
	Sound.play(l.roar, who.position.x)
	battle.shake = maxf(battle.shake, l.get("shake", 0.0))
	_light(who, col, 1.0, 0.7)
	_pool(Vector2(_middle(who), who.position.y), col, who.height * 3.0, 0.8, 0.8)


# Iron Skin (Vorgath): the blow glances off.
func sparks(f) -> void:
	_put(["clang", "chest", 0.0], f, _way(f))


func _drag(f, far: float) -> void:
	await _wait(0.44)
	if not is_instance_valid(f) or f.fallen:
		return
	var tw: Tween = f.create_tween()
	tw.tween_property(f, "position:x", f.home.x - far, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.12)
	tw.tween_property(f, "position:x", f.home.x, 0.3).set_trans(Tween.TRANS_SINE)
	_put(["cloud_dust", "feet", 0.0], f, 1.0)


# Down through the foot into the ground. They pull at it, and cannot get away.
func _pin(who, at: Array, land: Callable, col: Color) -> void:
	var f = at[0]
	var w := _way(who)
	_dim(0.75, 1.7)
	await _cast(who, col, 0.3)
	var foot: Vector2 = f.position + Vector2(-5.0 * w, 1.0)
	var s := _fly("bolt", _hand(who), foot, 0.15)
	s.flip_h = who.left and s.rotation == 0.0
	await _wait(0.15)
	battle.shake = 3.0
	var hurt := false
	for x in land.call():
		hurt = hurt or battle.node_of(x.on) == f and not x.get("miss", false)
	_strip("pin_dirt", foot + Vector2(0, 2), 3)
	if hurt:
		_light(f, col, 0.5, 0.7)
		_put(["blood", "feet", 0.0], f, w)
		await _wait(0.45)
		if is_instance_valid(f) and not f.fallen:
			var tw: Tween = f.create_tween()
			for n in 7:                        # they pull at it
				tw.tween_property(f, "position:x", f.home.x + (3.0 if n % 2 == 0 else 0.0) * w, 0.07)
			tw.tween_property(f, "position:x", f.home.x, 0.06)
	await _wait(0.8)
	await _back(who, 0.25)


func _iron(who, _at: Array, land: Callable, col: Color) -> void:
	_dim(0.7, 1.9)
	await _wait(0.25)
	_strip("iron_f" if "monk_f" in who.file else "iron_m", Vector2.ZERO, 1, false, who)      # his own body, turned to iron from the feet up
	await _wait(0.5)
	_put(["ring_dust", "ground", 0.0], who, _way(who))
	_light(who, col, 0.5, 0.9)
	battle.shake = 4.0
	land.call()
	await _wait(1.1)


# Up out of sight, and down again behind them.
func _drop(who, spot: Vector2) -> void:
	var tw: Tween = who.create_tween()
	tw.tween_property(who, "position:y", who.position.y - 90.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(who, "modulate:a", 0.0, 0.2)
	tw.parallel().tween_property(who.shadow, "modulate:a", 0.0, 0.1)
	await tw.finished
	who.position = spot - Vector2(0, 130)
	who.z_index = 1
	who.face(not who.left)
	await _wait(0.12)
	tw = who.create_tween()
	tw.tween_property(who, "position", spot, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(who, "modulate:a", 1.0, 0.06)
	await tw.finished
	who.shadow.modulate.a = 1.0
	battle.shake = 3.0
	_put(["cloud_dust", "feet", 0.0], who, 1.0)
	await _wait(0.12)


func _charms(who, at: Array, land: Callable, col: Color) -> void:
	_dim(0.55, 1.6)
	await _cast(who, col, 0.3)
	for i in at.size():                    # one for everybody, like cards out of the fan
		_fly("ofuda", _hand(who), _chest(at[i]), 0.36, 10.0 + 14.0 * (i % 3))
		_seal(at[i], 0.36)
		await _wait(0.1)
	await _wait(0.62)
	battle.shake = 4.0
	for f in at:
		_light(f, col, 0.65, 0.9)
		_pool(_chest(f), col, 110.0, 0.8, 0.35)
		_bits("embers", _chest(f) - f.position, 6, 8, 8, f)
	land.call()
	await _wait(0.8)
	await _back(who)


# The charm has arrived: it sticks, its ink lights up, it burns.
func _seal(f, after: float) -> void:
	await _wait(after)
	_strip("sealfire", _chest(f) - f.position, 2, false, f)


######################################### Shi Yue ############################################
# Each sound starts on the picture it belongs to: a bead, a click; the hand, the slap; the bell when the friend is called.

func _full(who) -> int:
	for u in battle.rules.units:
		if battle.node_of(u) == who:
			return u.beads
	return 0


func _palm(who) -> Vector2:
	return who.position + Vector2(36.0 * _way(who), -62.0)


# The beads run into the open hand, one step in, and the hand of light.
func _open_palm(who, at: Array, land: Callable, col: Color) -> void:
	var w := _way(who)
	var beads := _full(who)
	_dim(0.6, 2.0)
	_light(who, col, 0.5, 1.2)
	for i in beads:
		_fly("bead_gold", who.position + Vector2(-6.0 * w, -38.0), _palm(who) - Vector2(12.0 * w, 0), 0.16, 9.0)
		await _wait(0.1)
		Sound.play("bead", who.position.x, -3.0, 0.88 + 0.08 * i)
	await _walk(who, at[0])
	await _wind_up("stab", who, w)
	Sound.play("swing_heavy", who.position.x, -5.0)
	_let_go("stab", who, w)
	_put(["palm_gold", "chest", 0.0], at[0], w)
	await _wait(0.17)
	battle.shake = 3.0 + beads
	for x in land.call():
		var f = battle.node_of(x.on)
		if x.get("miss", false) or f == who:
			continue
		_put(["crack_dust", "chest", 0.0], f, w)
		_put(["ring_gold", "ground", 0.0], f, w)
		_light(f, col, 0.7, 0.9)
	await _wait(0.5)
	await _back(who, 0.45)
	who.z_index = 0


# A sheep bell, two beads go over to the friend, and circle them: a brighter bell, and they are off again.
func _flock(who, at: Array, land: Callable, col: Color) -> void:
	var w := _way(who)
	var f = at[0]
	_dim(0.65, 1.8)
	Sound.play("flock", who.position.x, -3.0, 0.84)
	_put(["ring_dust", "ground", 0.0], who, w)
	await _cast(who, col, 0.35)
	for i in 2:
		_fly("bead_gold", _palm(who), _chest(f), 0.4, 26.0)
		Sound.play("bead", who.position.x, -3.0, 0.95 + 0.12 * i)
		await _wait(0.14)
	await _wait(0.26)
	land.call()
	_put(["beads", "feet", 0.0], f, w)
	_put(["ring_gold", "ground", 0.0], f, w)
	_light(f, col, 0.8, 1.0)
	await _wait(0.85)
	await _back(who, 0.25)


# One long breath in, a bead for every heartbeat; then out, and it goes over the whole party like a wave.
func _breath(who, _at: Array, land: Callable, col: Color) -> void:
	var beads := maxi(1, _full(who))
	_dim(0.55, 2.6)
	_light(who, col, 0.5, 1.4)
	_put(["beads", "feet", 0.0], who, 1.0)
	Sound.play("breath_in", who.position.x)
	for i in beads:
		await _wait(1.0 / beads)
		Sound.play("bead", who.position.x, -5.0, 0.88 + 0.06 * i)
	await _wait(0.12)
	_put(["ring_gold", "ground", 0.0], who, 1.0)
	var near: Array = land.call().map(func(x): return battle.node_of(x.on))
	near.sort_custom(func(a, b): return absf(a.position.x - who.position.x) < absf(b.position.x - who.position.x))
	for f in near:
		_put(["rise_gold", "feet", 0.0], f, 1.0)
		_light(f, col, 0.6, 1.0)
		await _wait(0.09)
	await _wait(1.0)


######################################### Runes ##############################################
# The Mountain Dwellers: signs wake round the hammer or the shield, one after the other, each a step higher.
# They stay with the weapon until the blow lands, and then fly apart.

const SCALE := [0.75, 0.84, 1.0, 1.125, 1.26, 1.5]

func _wake(who, many: int, col: Color) -> void:
	var hammer: bool = "runesmith" in who.file
	var mid: Vector2 = Vector2(29.0 * _way(who), -52.0) if hammer else Vector2(27.0 * _way(who), -36.0)
	var signs: Array = []
	for i in many:
		var a := lerpf(-1.9, 1.35, float(i) / (many - 1))      # from the top round the far side: never over the face
		var s := _strip("rune_" + "abcdef"[i % 6], mid + Vector2(cos(a) * _way(who) * 25.0, sin(a) * (25.0 if hammer else 33.0)), 3, true, who)
		s.modulate.a = 0.0
		s.create_tween().tween_property(s, "modulate:a", 0.9, 0.12)
		signs.append(s)
		Sound.play("rune_wake", who.position.x, -2.0, SCALE[i + 6 - many])
		_light(who, col, 0.2 + 0.08 * i, 0.4)
		await _wait(0.11)
	who.set_meta("runes", signs)
	await _wait(0.16)


func _loose(who, sound := "rune_burst") -> void:
	if not who.has_meta("runes"):
		return
	Sound.play(sound, who.position.x, -6.0)      # under the stone, never instead of it
	for s in who.get_meta("runes"):
		var tw: Tween = s.create_tween()
		tw.tween_property(s, "position", s.position + Vector2(0, -10), 0.22)
		tw.parallel().tween_property(s, "modulate:a", 0.0, 0.22)
		tw.tween_callback(s.queue_free)
	who.remove_meta("runes")
