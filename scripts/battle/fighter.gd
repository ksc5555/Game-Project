extends Node2D
# One fighter standing in a battle scene: the sprite lit by the scene, the shadow it throws on
# the ground, and the small motions done in code (breathing, stepping in, being knocked back).
# The node's position is the spot on the ground between the feet.

const Sound = preload("res://scripts/core/sound.gd")
const Cfg = preload("res://scripts/core/cfg.gd")
const LIGHT := preload("res://assets/shaders/scene_light.gdshader")
const SHADOW := preload("res://assets/shaders/cast_shadow.gdshader")

static var _used := {}          # file -> the part of the picture that is drawn on (slow to work out)

var file := ""                  # the picture, also names the portrait
var foe := false
var back := false
var fallen := false
var home := Vector2.ZERO
var sprite: Sprite2D
var contact: Sprite2D
var shadow: Node2D              # lives in the scene's shadow group, follows the feet
var mat: ShaderMaterial
var height := 60.0              # px on screen, feet to top
var sprite_h: float:            # read by the speech bubble
	get: return height
var _side := 0.0
var _hover := 0.0
var _t := 0.0


######################################### Setup ##############################################

# file: a single still picture. sc: the scene's entry in Cfg.BATTLE_SCENES.
func setup(file_: String, foe_: bool, back_: bool, sc: Dictionary, shadows: Node) -> void:
	file = file_
	foe = foe_
	back = back_
	_t = randf() * 2.0
	var tex: Texture2D = load(file)
	if not _used.has(file):
		_used[file] = tex.get_image().get_used_rect()
	var used: Rect2i = _used[file]
	var size := tex.get_size()
	var body := Vector2(float(used.position.y) / size.y, float(used.end.y) / size.y)
	var k: float = Cfg.BATTLE_SPRITE_SCALE * float(Cfg.DRAWN_AT.get(file.get_file().get_basename(), 1.0))      # the height of their race
	_hover = float(Cfg.HOVERS.get(file.get_file().get_basename(), 0.0))
	height = used.size.y * k + _hover
	var off := Vector2(-size.x / 2.0, -used.end.y)
	mat = ShaderMaterial.new()
	mat.shader = LIGHT
	for part in ["tint", "rim_color", "ink", "shade_color"]:
		var c: Color = sc[part]
		mat.set_shader_parameter(part, Vector3(c.r, c.g, c.b))
	for part in ["tint_amount", "brightness", "rim_amount", "shade_amount"]:
		mat.set_shader_parameter(part, sc[part])
	mat.set_shader_parameter("light_side", float(sc.light_side) * (-1.0 if foe else 1.0))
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
	# Contact: a dark line right under the shoes and hems, so nobody seems to float.
	var cm := ShaderMaterial.new()
	cm.shader = SHADOW
	cm.set_shader_parameter("body", body)
	cm.set_shader_parameter("low", 0.07)
	contact = _picture(tex, off, cm)
	contact.scale = Vector2.ONE * k
	contact.position = Vector2(0, 2)
	contact.self_modulate = Color(0.05, 0.04, 0.05, 0.8)
	contact.visible = _hover == 0.0
	add_child(contact)
	sprite = _picture(tex, off, mat)
	sprite.scale = Vector2.ONE * k
	add_child(sprite)
	# Shadow: the same picture turned upside down at the feet, squashed and leaning away from the light.
	shadow = Node2D.new()
	var sm := ShaderMaterial.new()
	sm.shader = SHADOW
	sm.set_shader_parameter("body", body)
	var s := _picture(tex, off, sm)
	s.transform = Transform2D(Vector2(k, 0), Vector2(-float(sc.shadow_lean) * float(sc.shadow_length) * k, -float(sc.shadow_length) * k), Vector2(0, -3))
	s.self_modulate = Color.WHITE     # the shadow group gives the colour
	shadow.add_child(s)
	var blob := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 20:
		pts.append(Vector2(cos(i * TAU / 20.0) * used.size.x * k * 0.3, sin(i * TAU / 20.0) * 3.0 - 1.0))
	blob.polygon = pts
	blob.color = Color.WHITE
	shadow.add_child(blob)
	shadows.add_child(shadow)


func _picture(tex: Texture2D, off: Vector2, m: ShaderMaterial) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.offset = off
	s.flip_h = foe
	s.material = m
	return s


# Look the other way (people in the village turn to whoever speaks to them).
func face(to_left: bool) -> void:
	sprite.flip_h = to_left
	contact.flip_h = to_left
	(shadow.get_child(0) as Sprite2D).flip_h = to_left
	mat.set_shader_parameter("light_side", _side * (-1.0 if to_left else 1.0))


# A small bob while walking, until there are walking animations. 0 = standing.
var _foot := 0

func step(phase: float) -> void:
	var foot := int(phase / PI)
	if foot != _foot and phase > 0.0 and _hover == 0.0:
		Sound.step(position.x)
	_foot = foot
	sprite.position.y = -roundf(absf(sin(phase)) * 2.0)


func place(at: Vector2) -> void:
	home = at
	position = at


func _process(dt: float) -> void:
	_t += dt
	mat.set_shader_parameter("breath", 1.0 if fmod(_t, Cfg.BATTLE_BREATH) > Cfg.BATTLE_BREATH * 0.5 else 0.0)
	shadow.position = position
	if _hover > 0.0 and not fallen:
		sprite.position.y = -roundf(_hover + 4.0 * sin(_t * 3.4))


######################################### Motion #############################################

# Step in, hold the blow for a beat, step back. `landed` is called when the blow lands.
func strike(target: Node2D, landed: Callable) -> Tween:
	var reach := 58.0 * (-1.0 if foe else 1.0)
	z_index = 1
	var tw := create_tween()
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


# Strike from afar: lean in, let something fly, step back.
func shoot(target: Node2D, col: Color, landed: Callable) -> Tween:
	var way := -1.0 if foe else 1.0
	var from := home + Vector2(20.0 * way, -height * 0.6)
	var to: Vector2 = target.position + Vector2(-8.0 * way, -target.height * 0.55)
	var bolt := Polygon2D.new()
	bolt.polygon = PackedVector2Array([Vector2(-7, -1.5), Vector2(5, -1.5), Vector2(8, 0), Vector2(5, 1.5), Vector2(-7, 1.5)])
	bolt.color = col
	bolt.rotation = (to - from).angle()
	bolt.position = from
	bolt.visible = false
	bolt.z_index = 2
	get_parent().add_child(bolt)
	var tw := create_tween()
	if foe:
		tw.tween_method(_flare, 0.0, 1.0, 0.2)
	tw.tween_property(self, "position", home + Vector2(8.0 * way, 0), 0.2).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): bolt.visible = true)
	tw.tween_property(bolt, "position", to, clampf(from.distance_to(to) / 900.0, 0.12, 0.4))
	tw.tween_callback(func():
		bolt.queue_free()
		landed.call())
	tw.tween_interval(0.3)
	tw.tween_property(self, "position", home, 0.3).set_trans(Tween.TRANS_SINE)
	if foe:
		tw.parallel().tween_method(_flare, 1.0, 0.0, 0.3)
	return tw


# Down: they topple backwards. Demons crumble away, people stay where they fell.
func fall() -> Tween:
	contact.visible = false
	fallen = true
	var tw := create_tween()
	tw.tween_interval(0.12)
	tw.tween_property(self, "rotation", (1.0 if foe else -1.0) * PI * 0.47, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(shadow, "modulate:a", 0.0, 0.4)
	if foe:
		tw.tween_property(self, "modulate:a", 0.0, 0.5)
	else:
		tw.tween_property(self, "modulate", Color(0.6, 0.6, 0.6), 0.3)
	return tw


# Helped back to their feet after a won fight.
func rise() -> Tween:
	fallen = false
	var tw := create_tween()
	tw.tween_property(self, "modulate", Color.WHITE, 0.3)
	tw.parallel().tween_property(self, "rotation", 0.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(shadow, "modulate:a", 1.0, 0.7)
	tw.tween_callback(func(): contact.visible = true)
	return tw


# red: how strongly they flash (softer when a skill lights them up already).
func struck(red := 1.0) -> void:
	if foe:                             # it cries out, now and then
		if randf() < 0.2:
			Sound.voice(file, position.x, -7.0)
	elif randf() < 0.12:                # seldom: a fight is not a choir of grunts
		Sound.cry("hurt", file, position.x, -5.0)
	var away := 16.0 * (1.0 if foe else -1.0)
	mat.set_shader_parameter("flash", red)
	var tw := create_tween()
	tw.tween_property(self, "position", home + Vector2(away, 0), 0.07)
	tw.parallel().tween_method(func(v): mat.set_shader_parameter("flash", v), red, 0.0, 0.22)
	tw.tween_property(self, "position", home, 0.35).set_trans(Tween.TRANS_SINE)


func _flare(v: float) -> void:
	mat.set_shader_parameter("flare", v)
