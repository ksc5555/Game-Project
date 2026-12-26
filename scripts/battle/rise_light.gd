extends Node2D
# Somebody reached a new level: a warm light opens on the ground under them and a few sparks rise.
# It hangs on the fighter, behind the body; the sparks go up in front. Gone after LONG seconds.

const LONG := 2.3
const WARM := Color(1.0, 0.76, 0.38)
const SPARKS := 16

static var _tex: GradientTexture2D
var f                               # the fighter
var t := 0.0
var sparks: Array = []              # [x, when it starts, how far it rises, long or short]
var front := Node2D.new()


static func on(fighter) -> void:
	var n = load("res://scripts/battle/rise_light.gd").new()
	n.f = fighter
	n.show_behind_parent = true
	fighter.add_child(n)


func _ready() -> void:
	if _tex == null:
		var g := Gradient.new()      # four flat steps, so it looks painted and not blurred
		g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		g.offsets = PackedFloat32Array([0.0, 0.4, 0.62, 0.82, 1.0])
		g.colors = PackedColorArray([Color(WARM, 0.6), Color(WARM, 0.4), Color(WARM, 0.24), Color(WARM, 0.1), Color(WARM, 0.0)])
		_tex = GradientTexture2D.new()
		_tex.gradient = g
		_tex.fill = GradientTexture2D.FILL_RADIAL
		_tex.fill_from = Vector2(0.5, 0.5)
		_tex.fill_to = Vector2(1.0, 0.5)
		_tex.width = 48
		_tex.height = 48
	for i in SPARKS:
		sparks.append([roundf(randf_range(-24, 24)), randf_range(0.1, 1.0), randf_range(0.5, 1.15) * f.height, i % 2 == 0])
	add_child(front)
	front.z_index = 1
	front.draw.connect(_draw_sparks)


func _process(dt: float) -> void:
	t += dt
	if t >= LONG:
		queue_free()
	queue_redraw()
	front.queue_redraw()


func _draw() -> void:
	var a := smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(LONG - 0.8, LONG, t))
	var w := 76.0 * (0.5 + 0.5 * ease(minf(t / 0.45, 1.0), 0.3))
	draw_texture_rect(_tex, Rect2(-w / 2.0, -10, w, 20), false, Color(1, 1, 1, a))
	draw_texture_rect(_tex, Rect2(-w * 0.42, -f.height, w * 0.84, f.height * 1.08), false, Color(1, 1, 1, a * 0.45))


func _draw_sparks() -> void:
	for s in sparks:
		var k: float = (t - s[1]) / 1.2
		if k > 0.0 and k < 1.0:
			var at := Vector2(s[0] + roundf(sin(k * 7.0 + s[0]) * 1.5), -roundf(ease(k, 0.6) * s[2]) - 2.0)
			front.draw_rect(Rect2(at, Vector2(1, 3 if s[3] else 2)), Color(1.0, 0.86, 0.56, minf(1.0, (1.0 - k) * 2.0)))
