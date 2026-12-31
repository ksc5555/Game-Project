extends Node2D
# One fighter standing in a battle scene: the sprite lit by the scene, the shadow it throws on
# the ground, and the small motions done in code (breathing, stepping in, being knocked back).
# The node's position is the spot on the ground between the feet.

const Sound = preload("res://scripts/core/sound.gd")
const Cfg = preload("res://scripts/core/cfg.gd")
const LIGHT := preload("res://assets/shaders/scene_light.gdshader")
const SHADOW := preload("res://assets/shaders/soft_shadow.gdshader")
const OUTLINE := preload("res://assets/shaders/outline.gdshader")

const FLOATING := "res://assets/sprites/characters/floating/"      # what floats beside them (the Arcanist's orb): <name>.png, and <name>_body.png without it

static var _used := {}          # file -> the part of the picture that is drawn on (slow to work out)

var file := ""                  # the picture, also names the portrait
var foe := false
var back := false
var fallen := false
var home := Vector2.ZERO
var sprite: Sprite2D
var contact: Sprite2D
var orb: Sprite2D               # floats over the open hand; null for almost everyone
var shadow: Node2D              # lives in the scene's shadow group, follows the feet
var mat: ShaderMaterial
var height := 60.0              # px on screen, feet to top
var sprite_h: float:            # read by the speech bubble
	get: return height
var _aura: Array = []           # the Aura around them: one loop behind, one in front (aura)

var _side := 0.0
var _hover := 0.0
var _off := Vector2.ZERO        # where the standing picture hangs, and which part of it is drawn on (pose)
var _body := Vector2.ZERO
var turned := false             # a mirrored battle (battle_scene.gd): set before setup()
var left: bool:                 # the way they face when nothing else turns them
	get:
		return foe != turned
var _t := 0.0


######################################### Setup ##############################################

# Out of reach of the blow that is being aimed: darker for as long as that lasts. (The light shader takes no modulate.)
const DIM := 0.42
func dim(on: bool) -> void:
	var full: float = mat.get_shader_parameter("brightness") if not has_meta("bright") else get_meta("bright")
	set_meta("bright", full)
	create_tween().tween_property(mat, "shader_parameter/brightness", full * (DIM if on else 1.0), 0.15)


# file: a single still picture. sc: the scene's entry in Cfg.BATTLE_SCENES.
func setup(file_: String, foe_: bool, back_: bool, sc: Dictionary, shadows: Node) -> void:
	file = file_
	foe = foe_
	back = back_
	_t = randf() * 2.0
	var tex: Texture2D = load(_standing())
	if not _used.has(file):
		_used[file] = tex.get_image().get_used_rect()
	var used: Rect2i = _used[file]
	var size := tex.get_size()
	var body := Vector2(float(used.position.y) / size.y, float(used.end.y) / size.y)
	var k: float = Cfg.BATTLE_SPRITE_SCALE * float(Cfg.DRAWN_AT.get(file.get_file().get_basename(), 1.0)) * float(sc.get("people", 1.0))      # the height of their race, and how far away we stand
	_hover = float(Cfg.HOVERS.get(file.get_file().get_basename(), 0.0))
	var lies: float = Cfg.PUDDLES.get(file.get_file().get_basename(), 0)
	height = (used.size.y - lies) * k + _hover
	var off := Vector2(-size.x / 2.0, lies - used.end.y)
	_off = off
	_body = body
	mat = ShaderMaterial.new()
	mat.shader = LIGHT
	for part in ["tint", "rim_color", "ink", "shade_color"]:
		var c: Color = sc[part]
		mat.set_shader_parameter(part, Vector3(c.r, c.g, c.b))
	for part in ["tint_amount", "brightness", "rim_amount", "shade_amount"]:
		mat.set_shader_parameter(part, sc[part])
	mat.set_shader_parameter("light_side", float(sc.light_side) * (-1.0 if left else 1.0))
	_side = float(sc.light_side)
	mat.set_shader_parameter("body", body)
	mat.set_shader_parameter("mute", Cfg.HERO_MUTE if Cfg.MUTED.any(func(d): return d in file) else 0.0)
	mat.set_shader_parameter("gold", 1.0 if file.ends_with("saintess.png") else 0.0)
	var of_dreams := Cfg.OF_DREAMS.any(func(d): return file.get_file().begins_with(d))
	if of_dreams:
		mat.set_shader_parameter("mute", Cfg.DREAM_MUTE)
	elif "/demons/" in file:
		var t: Color = sc.tint
		var g := (t.r + t.g + t.b) / 3.0
		mat.set_shader_parameter("earth", Color(Cfg.FOE_ASH.r, Cfg.FOE_ASH.g, Cfg.FOE_ASH.b, Cfg.FOE_EARTH * (0.5 if t.r > 1.25 * g else 1.0)))
	var m: Color = sc.mist
	mat.set_shader_parameter("haze", Color(m.r, m.g, m.b, Cfg.BATTLE_BACK_HAZE if back else 0.0))
	# Contact: the shadow right in front of the shoes and hems, the darkest, so nobody seems to float.
	var near := Transform2D(Vector2(k, 0), Vector2(-float(sc.shadow_lean) * 0.35 * k, -0.35 * k), Vector2(0, -1.5))
	var cm := ShaderMaterial.new()
	cm.shader = SHADOW
	cm.set_shader_parameter("body", body)
	cm.set_shader_parameter("low", 0.11)
	cm.set_shader_parameter("lay", near)
	cm.set_shader_parameter("soft", 2.0)
	cm.set_shader_parameter("fade", 0.0)
	contact = _picture(tex, off, cm)
	contact.transform = near
	contact.self_modulate = Color(0.05, 0.035, 0.045, 0.62)
	contact.visible = _hover == 0.0
	add_child(contact)
	sprite = _picture(tex, off, mat)
	sprite.scale = Vector2.ONE * k
	add_child(sprite)
	if _standing() != file:
		orb = _picture(load(FLOATING + file.get_file()), off, mat)
		sprite.add_child(orb)
	# Shadow: the same picture turned upside down at the feet, squashed and leaning away from the light,
	# and a soft pool round the feet, stronger where the place is dark.
	shadow = Node2D.new()
	var sm := ShaderMaterial.new()
	sm.shader = SHADOW
	sm.set_shader_parameter("body", body)
	var s := _picture(tex, off, sm)
	s.transform = Transform2D(Vector2(k, 0), Vector2(-float(sc.shadow_lean) * float(sc.shadow_length) * k, -float(sc.shadow_length) * k), Vector2(0, -3))
	sm.set_shader_parameter("lay", s.transform)
	s.self_modulate = Color.WHITE     # the shadow group gives the colour
	shadow.add_child(s)
	var pool := lerpf(0.13, 0.21, clampf((0.92 - float(sc.brightness)) / 0.1, 0.0, 1.0))
	for i in 6:
		var ring := Polygon2D.new()
		var size_ := Vector2(used.size.x * k * 0.44, 6.0) * (1.0 - i * 0.14)
		ring.polygon = PackedVector2Array(range(28).map(func(n): return Vector2(cos(n * TAU / 28.0), sin(n * TAU / 28.0)) * size_ + Vector2(0, 1)))
		ring.color = Color(1, 1, 1, pool)
		shadow.add_child(ring)
	shadows.add_child(shadow)


func _picture(tex: Texture2D, off: Vector2, m: ShaderMaterial) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.offset = off
	s.flip_h = left
	s.material = m
	return s


# A gold line along their shape: a lesson says "click this one". It comes and goes softly.
var _line: Node2D

func outline(on: bool) -> void:
	if on == (_line != null):
		return
	if not on:
		_line.queue_free()
		_line = null
		return
	_line = Node2D.new()
	var m := ShaderMaterial.new()
	m.shader = OUTLINE
	for step in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var s := _picture(sprite.texture, sprite.offset, m)
		s.transform = sprite.transform
		s.position += step * 1.5
		_line.add_child(s)
	add_child(_line)
	move_child(_line, sprite.get_index())


# The picture they stand in: their own, or the one without the thing that floats.
func _standing() -> String:
	var alone := FLOATING + file.get_file().get_basename() + "_body.png"
	return alone if "/roster/" in file and ResourceLoader.exists(alone) else file


# Another picture of the same body, if there is one ("up": weapon raised, "down": brought down); "" = as they stand.
func pose(name_: String) -> void:
	var p := _standing() if name_ == "" else file.trim_suffix(".png") + "_%s.png" % name_
	if not ResourceLoader.exists(p):
		return
	var tex: Texture2D = load(p)
	var off := _off
	var body := _body
	if tex.get_size() != (load(_standing()) as Texture2D).get_size():      # a wider picture: its middle is the spot between the feet
		if not _used.has(p):
			_used[p] = tex.get_image().get_used_rect()
		off = Vector2(-tex.get_width() / 2.0, -_used[p].end.y)
		body = Vector2(_used[p].position.y, _used[p].end.y) / tex.get_height()
	for s in [sprite, contact, shadow.get_child(0)]:
		s.texture = tex
		s.offset = off
		s.material.set_shader_parameter("body", body)


# Two pictures and nothing in between: they stand, and then the blow has already landed. For whoever has a <name>_blow.png.
const BLOW_REACH := 122.0        # from between the feet to the weapon, in pixels of the picture

func cuts() -> bool:
	return ResourceLoader.exists(file.trim_suffix(".png") + "_blow.png")


func cut_to(target: Node2D) -> void:
	z_index = 1
	position = target.position + Vector2(BLOW_REACH * sprite.scale.x * (1.0 if sprite.flip_h else -1.0), 2.0)
	pose("blow")


func cut_back() -> void:
	pose("")
	position = home
	z_index = 0


# Aura breaks out of them, and stays. over = seconds until it is all there.
const AURA := "res://assets/sprites/vfx/skills/aura_%s_%s.png"
const AURA_CELS := 12
const AURA_RATE := 9.0

func aura(kind: String, over := 0.0) -> void:
	for layer in ["back", "front"]:
		var s := _picture(load(AURA % [kind, layer]), sprite.offset, null)
		s.hframes = AURA_CELS
		s.scale = sprite.scale
		s.flip_h = sprite.flip_h
		add_child(s)
		if layer == "back":
			move_child(s, sprite.get_index())
		_aura.append(s)
		if over > 0.0:
			s.modulate.a = 0.0
			create_tween().tween_property(s, "modulate:a", 1.0, over)


# Look the other way (people in the village turn to whoever speaks to them).
func face(to_left: bool) -> void:
	sprite.flip_h = to_left
	if orb:
		orb.flip_h = to_left
	contact.flip_h = to_left
	(shadow.get_child(0) as Sprite2D).flip_h = to_left
	for s in _aura:
		s.flip_h = to_left
	mat.set_shader_parameter("light_side", _side * (-1.0 if to_left else 1.0))


# A small bob while walking, until there are walking animations. 0 = standing.
var _foot := 0

func step(phase: float) -> void:
	var foot := int(phase / PI)
	if foot != _foot and phase > 0.0 and _hover == 0.0:
		Sound.step(position.x)
	_foot = foot
	bob(phase)


# The same without a sound (people strolling in the background).
func bob(phase: float) -> void:
	sprite.position.y = -roundf(absf(sin(phase)) * 2.0)


func place(at: Vector2) -> void:
	home = at
	position = at


func _process(dt: float) -> void:
	shadow.position = position
	if fallen:                             # the dead do not breathe, and nothing floats beside them
		return
	_t += dt
	if _line != null:
		_line.get_child(0).material.set_shader_parameter("line", Color(1.0, 0.8, 0.36, 0.75 + 0.25 * sin(_t * 5.0)))
	for s in _aura:
		s.frame = int(_t * AURA_RATE) % AURA_CELS
	mat.set_shader_parameter("breath", 1.0 if fmod(_t, Cfg.BATTLE_BREATH) > Cfg.BATTLE_BREATH * 0.5 else 0.0)
	if _hover > 0.0:
		sprite.position.y = -roundf(_hover + 4.0 * sin(_t * 3.4))
	if orb:
		orb.position.y = roundf(1.6 * sin(_t * 1.9))


######################################### Motion #############################################

# Step in, hold the blow for a beat, step back. `landed` is called when the blow lands.
func strike(target: Node2D, landed: Callable) -> Tween:
	var reach := 58.0 * (-1.0 if foe else 1.0)
	var tw := create_tween()
	if cuts():
		tw.tween_method(_flare, 0.0, 1.0, 0.35)
		tw.tween_callback(cut_to.bind(target))
		tw.tween_callback(landed)
		tw.tween_interval(0.8)
		tw.tween_callback(cut_back)
		tw.tween_method(_flare, 1.0, 0.0, 0.3)
		return tw
	z_index = 1
	if foe:
		tw.tween_method(_flare, 0.0, 1.0, 0.25)
	tw.tween_property(self, "position", target.position - Vector2(reach, 0) + Vector2(0, 2), 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(landed)
	tw.tween_interval(0.45)
	tw.tween_property(self, "position", home, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if foe:
		tw.parallel().tween_method(_flare, 1.0, 0.0, 0.5)
	tw.tween_callback(func(): z_index = 0)
	return tw


# Down: the breath stops, and they drop. Demons crumble away, people stay where they fell.
func fall() -> Tween:
	contact.visible = false
	fallen = true
	mat.set_shader_parameter("breath", 0.0)
	var tw := create_tween()
	if orb:                                # it goes out when they fall
		create_tween().tween_property(orb, "modulate:a", 0.0, 0.3)
	tw.tween_property(self, "rotation", (1.0 if left else -1.0) * PI * 0.47, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(shadow, "modulate:a", 0.0, 0.24)
	tw.parallel().tween_property(sprite, "position:y", 0.0, 0.26)      # whoever hovered comes down
	if foe:
		tw.tween_property(self, "modulate:a", 0.0, 0.5)
	else:
		tw.tween_property(self, "modulate", Color(0.6, 0.6, 0.6), 0.3)
	return tw


# Beaten to one knee, leaning on the sword. It looks like the end.
func kneel() -> void:
	fallen = true
	mat.set_shader_parameter("breath", 0.0)
	pose("kneel")


func stand() -> void:
	fallen = false
	pose("")


# Helped back to their feet after a won fight.
func rise() -> Tween:
	fallen = false
	var tw := create_tween()
	tw.tween_property(self, "modulate", Color.WHITE, 0.3)
	tw.parallel().tween_property(self, "rotation", 0.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(shadow, "modulate:a", 1.0, 0.7)
	tw.tween_callback(func(): contact.visible = true)
	if orb:
		create_tween().tween_property(orb, "modulate:a", 1.0, 0.7)
	return tw


# red: how strongly they flash (softer when a skill lights them up already).
func struck(red := 1.0) -> void:
	var away := 16.0 * (1.0 if foe else -1.0)
	mat.set_shader_parameter("flash", red)
	var tw := create_tween()
	tw.tween_property(self, "position", home + Vector2(away, 0), 0.07)
	tw.parallel().tween_method(func(v): mat.set_shader_parameter("flash", v), red, 0.0, 0.22)
	tw.tween_property(self, "position", home, 0.35).set_trans(Tween.TRANS_SINE)


func _flare(v: float) -> void:
	mat.set_shader_parameter("flare", v)
