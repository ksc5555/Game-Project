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
const PORTAL := preload("res://assets/shaders/portal_swirl.gdshader")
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
var swirl: ShaderMaterial           # the inside of the portal, where there is one
var fire: Sprite2D                  # a campfire in the picture, where there is one
var _glow: Sprite2D
var lean := 0.0                     # 0..1 how far the camera has moved in
var lean_to := 0.0                  # -1 towards the party, 1 towards the enemy
var shake := 0.0
var lift := 0.0                      # px the whole scene is moved up, to make room for a panel below
var _t := 0.0
var _hush := 0.0
var _dust: Array = []
var _dust_node: Node2D


######################################### Setup ##############################################

# hero_list: [{file, back}] front row first. foe_list: file names in the demons folder, front first.
const Sound = preload("res://scripts/core/sound.gd")

func setup(place: String, hero_list: Array, foe_list: Array) -> void:
	layer = 2
	Sound.place(place)
	var shut := place.ends_with("_shut")      # the same place after its portal has closed
	scene = Cfg.BATTLE_SCENES[place.trim_suffix("_shut")]
	place = place.trim_suffix("_shut")
	var fill := ColorRect.new()
	fill.color = Color.BLACK
	fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fill)
	stage = Node2D.new()
	add_child(stage)
	var dir: String = Cfg.BATTLE_LAYER_DIR + scene.get("layers", place) + "/"
	if ResourceLoader.exists(dir + "far.png"):      # rooms have no sky behind them
		_layer(dir + "far.png", 0.12)
	var bone: bool = scene.get("gate", "") == "bone"
	if scene.has("portal") and not shut and not bone:
		_portal(scene.portal)
	var mid := _layer(dir + "mid.png", 0.5)
	mid_index = layers.size() - 1
	if bone:
		_portal(scene.portal, "bone", not shut)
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
	var spots: Array = Cfg.BATTLE_HERO_X if hero_list.size() <= Cfg.PARTY_MAX else Cfg.BATTLE_HERO_X6
	for i in mini(hero_list.size(), spots.size()):
		heroes.append(_fighter(hero_list[i].file, false, hero_list[i].back, spots[i], row, shadows))
	for i in mini(foe_list.size(), Cfg.BATTLE_FOE_X.size()):
		foes.append(_fighter(foe_list[i] if foe_list[i].begins_with("res://") else Cfg.BATTLE_FOE_DIR + foe_list[i] + ".png", true, i >= 2, (Cfg.BATTLE_FOE_X_HUGE if foe_list[0] in Cfg.HUGE else Cfg.BATTLE_FOE_X)[i], row, shadows))
	_mist("mist_b", 296.0, -0.021, 0.14 if scene.has("feet") else 0.30)      # less in the streets: feet must show
	_make_dust()
	if scene.front != "":
		var front := _layer(Cfg.BATTLE_LAYER_DIR + "shared/%s.png" % scene.front, 1.9)
		front.get_child(0).texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var foot := UI.label(_hint(), 8, UI.PARCHMENT)
	foot.position = Vector2(0, 346)
	foot.size = Vector2(640, 12)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.modulate.a = 0.85
	var under := Control.new()          # the ground goes dark behind the words
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	under.draw.connect(func():
		if foot.text != "":
			UI.shade(under, Rect2(-40, 334, 720, 27), 0.0, 0.85)
		var tall := under.get_viewport_rect().size.y - VIEW.y      # a taller screen (16:10): the floor sinks into the dark
		if tall > 8.0:
			UI.shade(under, Rect2(-400, 322, 1440, 38), 0.0, 1.0)
			under.draw_rect(Rect2(-400, 360, 1440, tall), UI.TRAY))
	foot.draw.connect(under.queue_redraw)
	under.ready.connect(func(): under.get_viewport().size_changed.connect(under.queue_redraw))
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


# The demon portal: the gate, its moving inside and its light, its foot at `at` (picture pixels,
# the middle of the lowest step). Two gates: the one in the forest stands behind the trees' layer;
# the Raid Captain's ("bone") stands on the ground in front of the stones, and stays there, dead
# and dark, when its light has gone out (lit = false).
const GATES := {
	"horn": {"file": "res://assets/sprites/props/portal_gate.png", "gate": -124.0, "hole": Vector2(116, 164), "hole_at": Vector2(0, -127), "deep": 0.0, "glow": 1.0},
	"bone": {"file": "res://assets/sprites/props/portal_bone.png", "gate": -107.0, "hole": Vector2(116, 134), "hole_at": Vector2(1, -103), "deep": 1.0, "glow": 0.8},
}

func _portal(at: Vector2, kind := "horn", lit := true) -> void:
	var d: Dictionary = GATES[kind]
	var n := Node2D.new()
	stage.add_child(n)
	layers.append({"node": n, "depth": 0.42 if kind == "horn" else 0.5, "size": ART})
	if kind == "bone":                  # its weight on the ground
		var dark := Sprite2D.new()
		dark.texture = _round_light([Color(0.05, 0.02, 0.03, 0.85), Color(0.05, 0.02, 0.03, 0.5), Color(0.05, 0.02, 0.03, 0.0)])
		dark.position = at + Vector2(6, -2)
		dark.scale = Vector2(1.95, 0.24)
		n.add_child(dark)
	if lit:
		_glow = Sprite2D.new()
		_glow.texture = _round_light([Color(0.75, 0.2, 0.09, 0.5), Color(0.5, 0.1, 0.05, 0.2), Color(0.3, 0.04, 0.02, 0.0)])
		_glow.position = at + d.hole_at + Vector2(0, -5)
		_glow.scale = Vector2(4.2, 3.4) * d.glow
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_glow.material = add
		n.add_child(_glow)
		var im := Image.create(int(d.hole.x), int(d.hole.y), false, Image.FORMAT_RGBA8)      # only a canvas for the shader
		im.fill(Color.WHITE)
		var s := Sprite2D.new()
		s.texture = ImageTexture.create_from_image(im)
		s.position = at + d.hole_at
		swirl = ShaderMaterial.new()
		swirl.shader = PORTAL
		swirl.set_shader_parameter("size", d.hole)
		swirl.set_shader_parameter("deep", d.deep)
		s.material = swirl
		n.add_child(s)
	var gate := Sprite2D.new()
	gate.texture = load(d.file)
	gate.position = at + Vector2(0, d.gate)
	if not lit:
		gate.modulate = Color(0.66, 0.62, 0.66)
	n.add_child(gate)


func _round_light(colors: Array) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray(colors)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	return t


func _fighter(file: String, foe: bool, back: bool, x: float, row: Node, shadows: Node):
	var f = FighterS.new()
	var feet: Vector2 = scene.get("feet", Vector2.ZERO)
	f.setup(file, foe, back, scene, shadows)
	row.add_child(f)
	f.place(Vector2(x + (ART.x - VIEW.x) / 2.0, (Cfg.BATTLE_BACK_Y + feet.x) if back else (Cfg.BATTLE_FRONT_Y + feet.y)))
	return f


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
	if _glow != null:
		_glow.modulate.a = 0.85 + 0.15 * sin(_t * 2.1)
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
