extends CanvasLayer
# The look of a battle (no rules yet): a painted backdrop in layers that slide at different
# speeds, fighters lit by the scene, shadows on the ground, drifting mist, dust in the light,
# and a camera that leans in when a blow lands. Light and layers per place: Cfg.BATTLE_SCENES.
#
#   Space / Enter / click   the next fighter strikes (a test of the motion)
#   Left / Right            the next place of the act
#   Esc                     leave

signal left
signal go(step: int)             # another place (look test only)

const Cfg = preload("res://scripts/core/cfg.gd")
const FighterS = preload("res://scripts/battle/fighter.gd")
const UI = preload("res://scripts/ui/ui_theme.gd")
const MIST := preload("res://assets/shaders/mist.gdshader")

const VIEW := Vector2(640, 360)
const ART := Vector2(688, 384)      # size of the painted layers
const PIVOT_Y := 310.0              # screen height the camera leans in towards (the path)

var scene: Dictionary
var stage: Node2D                   # everything, centred when the window is wider than 16:9
var layers: Array = []              # [{node, depth, size}]
var ground: Node2D                  # fighters and shadows stand in here, in picture pixels
var heroes: Array = []
var foes: Array = []
var turn := 0
var busy := false
var hint: Label
var mid_index := 0                   # which of the layers holds the buildings or trees
var fire: Sprite2D                  # a campfire in the picture, where there is one
var lean := 0.0                     # 0..1 how far the camera has moved in
var lean_to := 0.0                  # -1 towards the party, 1 towards the enemy
var shake := 0.0
var _under: Control                 # the dark at the foot of the scene
var _deep := 0.0                    # how much the floor sinks into it: all of it on a taller screen (16:10) or while the scene is moved up
var lift := 0.0                      # px the whole scene is moved up, to make room for a panel below
var _t := 0.0
var _hush := 0.0
var _dust: Array = []
var _dust_node: Node2D


######################################### Setup ##############################################

# hero_list: [{file, back}] front row first. foe_list: file names in the demons folder, front first.
const Sound = preload("res://scripts/core/sound.gd")

var turned := false                 # mirrored: we stand on the right and they on the left. Set before setup()
var foe_backs: Array = []            # true = stands in the back row; one for each of foe_list


# Where the demons stand: the front row from the nearest spot on, the back row behind all of them.
static func foe_spots(backs: Array, huge: bool) -> Array:
	var xs: Array = Cfg.BATTLE_FOE_X_HUGE if huge else Cfg.BATTLE_FOE_X
	var f := 0
	var b := mini(maxi(backs.count(false), 2), maxi(0, xs.size() - backs.count(true)))
	var out: Array = []
	for back in backs:
		var i := b if back else f
		out.append(xs[mini(i, xs.size() - 1)] + (Cfg.BATTLE_ROW_GAP if back and i < xs.size() - 1 else 0.0))
		if back:
			b += 1
		else:
			f += 1
	return out


# Six on our side (or everybody, where the place has its own line): whoever is painted wider gets more room.
static var _wide := {}               # file -> how wide its painted part is
static func six_spots(list: Array, ends: Array = Cfg.BATTLE_HERO_SIX) -> Array:
	if list.size() == 1:
		return [ends[0]]
	var w: Array = list.map(func(h):
		if not _wide.has(h.file):
			_wide[h.file] = clampf(load(h.file).get_image().get_used_rect().size.x, 30.0, 46.0)      # (a long spear needs no more room)
		return _wide[h.file])
	var at := [0.0]
	for i in range(1, list.size()):
		at.append(at[-1] + (w[i - 1] + w[i]) / 2.0 + (w[i] * Cfg.BATTLE_SIX_ROW if list[i].back != list[i - 1].back else 0.0))
	return at.map(func(x): return lerpf(ends[0], ends[1], x / at[-1]))


func setup(place: String, hero_list: Array, foe_list: Array) -> void:
	layer = 2
	Sound.place(place)
	scene = Cfg.BATTLE_SCENES[place] if Cfg.BATTLE_SCENES.has(place) else Cfg.BATTLE_SCENES[place.trim_suffix("_shut")]
	place = place.trim_suffix("_shut")
	UI.veil(self, Color.BLACK)
	stage = Node2D.new()
	add_child(stage)
	var dir: String = Cfg.BATTLE_LAYER_DIR + scene.get("layers", place) + "/"
	if ResourceLoader.exists(dir + "far.png"):      # rooms have no sky behind them
		_layer(dir + "far.png", 0.12)
	var mid := _layer(dir + "mid.png", 0.5)
	mid_index = layers.size() - 1
	for d in scene.get("props", []):
		var s := Sprite2D.new()
		s.texture = load(d.file)
		s.offset = Vector2(0, -s.texture.get_size().y / 2.0)
		s.position = d.at
		mid.add_child(s)
	if scene.has("fire"):               # the painted fire burns: its moving pixels over the painting
		fire = Sprite2D.new()
		fire.texture = load(dir + "fire.png")
		fire.hframes = 8
		fire.centered = false
		fire.position = scene.fire
		mid.add_child(fire)
	_haze()
	_mist("mist_a", 235.0, 0.021, 0.42)
	ground = _layer(dir + "ground.png", 1.0)
	_floor()
	# mist lying on the floor: over the seam and the paving, under shadows and feet, moving with the floor
	_mist("mist_b", 286.0, 0.012, FLOOR_MIST, ground.get_child(0))
	var shadows := CanvasGroup.new()
	var sc: Color = scene.shade_color
	shadows.self_modulate = Color(sc.r, sc.g, sc.b, scene.shadow_amount)
	ground.add_child(shadows)
	var row := Node2D.new()
	row.y_sort_enabled = true
	ground.add_child(row)
	var six: bool = hero_list.size() > Cfg.PARTY_MAX and not scene.has("ours")
	var spots: Array = six_spots(hero_list) if six else Cfg.BATTLE_HERO_X
	if scene.has("ours"):               # seen from further away: more room for everybody
		spots = six_spots(hero_list, [scene.ours[0], maxf(scene.ours[1], scene.ours[0] - Cfg.BATTLE_AWAY * (hero_list.size() - 1))])
	if scene.has("rows"):               # the Dawnlit Staff behind those in front, and before those in the back
		var order: Array = range(hero_list.size())
		var place_of := func(i): return 2 if hero_list[i].back else 1 if _is_saint(hero_list[i]) else 0
		order.sort_custom(func(a, b): return place_of.call(a) < place_of.call(b) if place_of.call(a) != place_of.call(b) else a < b)
		var sorted: Array = order.map(func(i): return spots[i])
		spots = six_spots(order.map(func(i): return hero_list[i]), [spots[0], spots[-1]]) if spots.size() > 1 else spots
		for k in order.size():
			sorted[order[k]] = spots[k]
		spots = sorted
	for i in mini(hero_list.size(), spots.size()):
		heroes.append(_fighter(hero_list[i].file, false, hero_list[i].back, spots[i], row, shadows))
		if scene.has("rows"):
			_in_row(heroes[i], 1 if _is_saint(hero_list[i]) else hero_list.slice(0, i).filter(func(h): return h.back == hero_list[i].back and not _is_saint(h)).size())
		if six and hero_list.slice(0, i).filter(func(h): return h.back == hero_list[i].back).size() % 2 == 1:
			heroes[i].place(heroes[i].home - Vector2(0, Cfg.BATTLE_SIX_STEP))
	if foe_backs.size() != foe_list.size():      # nobody said who belongs where
		foe_backs = range(foe_list.size()).map(func(i): return i >= 2)
	var stand := foe_spots(foe_backs, foe_list[0] in Cfg.HUGE) if not foe_list.is_empty() else []
	if scene.has("theirs"):
		stand = scene.theirs
	if six and not stand.is_empty() and stand.max() <= Cfg.BATTLE_FOE_X[2] + Cfg.BATTLE_ROW_GAP:
		stand = stand.map(func(x): return x + Cfg.BATTLE_SIX_FOES)
	for i in mini(foe_list.size(), Cfg.BATTLE_FOE_X.size()):
		foes.append(_fighter(foe_list[i] if foe_list[i].begins_with("res://") else Cfg.BATTLE_FOE_DIR + foe_list[i] + ".png", true, foe_backs[i], stand[i], row, shadows))
	_mist("mist_b", 296.0, -0.021, 0.14 if scene.has("feet") else 0.30)      # less in the streets: feet must show
	_make_dust()
	if scene.front != "":
		var front := _layer(Cfg.BATTLE_LAYER_DIR + "shared/%s.png" % scene.front, 1.9)
		front.get_child(0).texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var foot := UI.label(_hint(), 8, UI.PARCHMENT)
	foot.position = Vector2(0, 346)
	foot.ready.connect(func(): foot.size = Vector2(640, 12))      # only now does it know its own font
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.modulate.a = 0.85
	var under := Control.new()          # the ground goes dark behind the words
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	under.position = Vector2(-400, 322)      # its true place and size: else it is taken for out of sight while the scene is moved up
	under.size = Vector2(1440, 440)
	under.draw.connect(func():
		if foot.text != "":
			UI.shade(under, Rect2(360, 12, 720, 27), 0.0, 0.85)
		if _deep > 0.0:
			UI.shade(under, Rect2(0, 0, 1440, 38), 0.0, _deep)
			under.draw_rect(Rect2(0, 38, 1440, 402), Color(UI.TRAY, _deep)))
	foot.draw.connect(under.queue_redraw)
	_under = under
	stage.add_child(under)
	stage.add_child(foot)
	hint = foot
	_camera()


# The floor moves with the wall where they meet and with the people at their feet (floor.gdshader).
static var _seams := {}             # file -> the first painted row of the floor, 0..1; -1 = the scene is one painting
func _floor() -> void:
	var s: Sprite2D = ground.get_child(0)
	var t: Texture2D = s.texture
	if not _seams.has(t.resource_path):
		var im := t.get_image()
		if im.is_compressed():
			im.decompress()
		var top := -1.0
		for y in range(im.get_height() / 2, im.get_height()):
			var n := 0
			for i in 40:
				n += int(im.get_pixel(int((i + 0.5) / 40.0 * im.get_width()), y).a > 0.5)
			if n >= 20:
				top = float(y) / im.get_height()
				break
		_seams[t.resource_path] = top
	var seam: float = _seams[t.resource_path]
	if seam < 0.0:                      # painted in one piece: people stand on the wall's picture, so it moves with them
		layers[mid_index].depth = 1.0
		return
	var h: float = layers.back().size.y
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/shaders/floor.gdshader")
	m.set_shader_parameter("seam", seam)
	m.set_shader_parameter("feet", maxf(seam + 8.0 / h, (Cfg.BATTLE_BACK_Y + scene.get("feet", Vector2.ZERO).x) / h))
	m.set_shader_parameter("wide", layers.back().size.x)
	s.material = m


func _hint() -> String:
	return "%s      Left / Right  another place      Space  strike      Esc  leave" % scene.name


func _layer(file: String, depth: float) -> Node2D:
	var n := Node2D.new()
	var s := Sprite2D.new()
	s.texture = load(file)
	s.centered = false
	s.self_modulate = scene.get("tone", Color.WHITE)      # evening, night
	n.add_child(s)
	stage.add_child(n)
	var size: Vector2 = s.texture.get_size()
	if size.x > ART.x * 1.5:            # a close view: painted at double size, so its dots match the people's
		s.scale = Vector2.ONE * 0.5
		size *= 0.5
	layers.append({"node": n, "depth": depth, "size": size})
	return n


func _fighter(file: String, foe: bool, back: bool, x: float, row: Node, shadows: Node):
	var f = FighterS.new()
	var feet: Vector2 = scene.get("feet", Vector2.ZERO)
	f.turned = turned
	f.setup(file, foe, back, scene, shadows)
	row.add_child(f)
	f.place(Vector2((VIEW.x - x if turned else x) + (ART.x - VIEW.x) / 2.0, (Cfg.BATTLE_BACK_Y + feet.x) if back else (Cfg.BATTLE_FRONT_Y + feet.y)))
	return f


# The Dawnlit Staff always stands in the middle row.
static func _is_saint(h: Dictionary) -> bool:
	return h.file.ends_with("saintess.png")


# Seen from further away there is room for three rows on the ground: those in front stand in the first and the middle
# one by turns, those behind in the last and the middle one. nth: how many of the same row stand before them.
func _in_row(f, nth: int) -> void:
	f.place(Vector2(f.home.x, Cfg.BATTLE_FRONT_Y + scene.rows[1 if nth % 2 == 1 else (2 if f.back else 0)]))


# A soft band of mist colour behind the fighters: quietens the buildings where people stand.
func _haze() -> void:
	var m: Color = scene.mist
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([Color(m, 0.0), Color(m, scene.haze), Color(m, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 150
	var r := TextureRect.new()
	r.texture = gt
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.position = Vector2(-200, 205)
	r.size = Vector2(1040, 150)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(r)


const FLOOR_MIST := 0.55
func _mist(tex: String, y: float, speed: float, amount: float, on: Node = null) -> void:
	var s := Sprite2D.new()
	s.texture = load(Cfg.BATTLE_LAYER_DIR + "shared/%s.png" % tex)
	s.centered = false
	s.position = Vector2(-80, y)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.modulate = Color(scene.mist, amount)
	var m := ShaderMaterial.new()
	m.shader = MIST
	m.set_shader_parameter("speed", speed)
	s.material = m
	if on == null:
		stage.add_child(s)
		return
	s.scale = Vector2(1.0, 0.9) / on.scale          # the castle doors' floor is painted at double size
	s.position = Vector2(-56, y) / on.scale
	on.add_child(s)


# Specks of dust (or sparks) floating in the light.
func _make_dust() -> void:
	for i in (90 if scene.get("ash", false) else 34):
		_dust.append([randf() * VIEW.x, randf() * VIEW.y if scene.get("ash", false) else 130.0 + randf() * 190.0, randf() * TAU, randf_range(45.0, 90.0)])
	_dust_node = Node2D.new()
	_dust_node.draw.connect(func():
		for d in _dust:
			if scene.get("ash", false):       # ash falls slowly instead of drifting past
				var y := fmod(d[1] + _t * d[3] * 0.22, VIEW.y)
				_dust_node.draw_rect(Rect2(fmod(d[0] + _t * 9.0 + sin(_t * 0.9 + d[2]) * 9.0 + VIEW.x, VIEW.x), y, 1.5, 1.5), Color(scene.dust, 0.65))
				continue
			var a := 0.27 + 0.35 * absf(sin(_t * 1.3 + d[2]))
			_dust_node.draw_rect(Rect2(fmod(d[0] + _t * d[3], VIEW.x), d[1] + sin(_t * 1.8 + d[2]) * 7.0, 1.5, 1.5), Color(scene.dust, a)))
	stage.add_child(_dust_node)


######################################### Camera #############################################

func _process(dt: float) -> void:
	_t += dt
	shake = maxf(0.0, shake - Cfg.SHAKE_DECAY * dt)
	_dust_node.queue_redraw()
	if fire != null:
		fire.frame = int(_t * 9.0) % 8
	_camera()


# While somebody talks the scene slides up over the dialogue box; it waits a moment before
# sinking back, so it stays put between two lines.
func _make_room(talk, dt: float) -> void:
	if talk != null and talk.talking:
		_hush = 0.35
		lift = lerpf(lift, talk.lift(), 1.0 - exp(-10.0 * dt))
	else:
		_hush -= dt
		if _hush <= 0.0:
			lift = lerpf(lift, 0.0, 1.0 - exp(-8.0 * dt)) if lift > 0.4 else 0.0


# How far the camera has slid sideways: it drifts, and leans towards whoever is struck.
func _slide() -> float:
	return lerpf(Cfg.BATTLE_SWAY * sin(TAU * _t / 7.0), Cfg.BATTLE_LEAN * lean_to, lean)


# Every layer slides and grows by its own depth: far things barely move, near things a lot.
func _camera() -> void:
	var wide := get_viewport().get_visible_rect().size if is_inside_tree() else VIEW
	stage.position = ((wide - VIEW) / 2.0 - Vector2(0, lift)).round()
	var deep := 1.0 if wide.y - VIEW.y > 8.0 else clampf(lift / 24.0, 0.0, 1.0)
	if _under != null and deep != _deep:
		_deep = deep
		_under.queue_redraw()
	var slide := _slide()
	var jolt := Vector2(sin(_t * 70.0), 0.5 * sin(_t * 93.0)) * shake
	for l in layers:
		var d: float = l.depth
		var k: float = 1.0 + Cfg.BATTLE_ZOOM * lean * d
		var pivot := Vector2(l.size.x / 2.0, 330.0 + (l.size.y - ART.y) / 2.0)
		l.node.scale = Vector2(k, k)
		l.node.position = Vector2(VIEW.x / 2.0 - (slide * 1.6 + jolt.x) * d, PIVOT_Y - jolt.y * d) - pivot * k
	var floor_: ShaderMaterial = ground.get_child(0).material if ground != null else null
	if floor_ != null:
		var d: float = layers[mid_index].depth
		var k: float = 1.0 + Cfg.BATTLE_ZOOM * lean
		floor_.set_shader_parameter("back", (slide * 1.6 + jolt.x) * (1.0 - d) / k)
		floor_.set_shader_parameter("zoom", (1.0 + Cfg.BATTLE_ZOOM * lean * d) / k)


######################################### Strike #############################################

# The next fighter in line strikes someone in the other front row.
func strike() -> void:
	if busy or heroes.is_empty() or foes.is_empty():
		return
	busy = true
	var n: int = turn / 2
	var by_hero := turn % 2 == 0
	var a = heroes[n % heroes.size()] if by_hero else foes[n % foes.size()]
	var b = foes[0] if by_hero else heroes[0]
	turn += 1
	lean_to = 1.0 if by_hero else -1.0
	var cam := create_tween()
	cam.tween_property(self, "lean", 1.0, 0.6).set_trans(Tween.TRANS_SINE)
	cam.tween_interval(0.6)
	cam.tween_property(self, "lean", 0.0, 0.9).set_trans(Tween.TRANS_SINE)
	var tw: Tween = a.strike(b, func():
		b.struck()
		shake = 4.0)
	tw.tween_callback(func(): busy = false)


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		strike()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
				strike()
			KEY_LEFT:
				go.emit(-1)
			KEY_RIGHT:
				go.emit(1)
			KEY_ESCAPE:
				left.emit()
			_:
				return
	else:
		return
	get_viewport().set_input_as_handled()
