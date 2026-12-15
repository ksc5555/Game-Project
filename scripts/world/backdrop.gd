extends Node2D
# Backdrop: a sky that follows the time of day (stepped gradient, stars, the sun
# by day and the moon by night) behind parallax layers: clouds, mountains, hills, a far tree line and the near trees.
# Lives on its own CanvasLayer behind the world, so it sets its own colours.

const Cfg = preload("res://scripts/core/cfg.gd")
const SkyS = preload("res://scripts/world/sky.gd")
const LayerS = preload("res://scripts/world/parallax_layer.gd")
const TreeBandS = preload("res://scripts/world/tree_band.gd")
const CloudBandS = preload("res://scripts/world/cloud_band.gd")
const SHADER = preload("res://assets/shaders/parallax.gdshader")
const DIR := "res://assets/sprites/backgrounds/"

# file, parallax, bottom y, drift (px/s), how much it fades into the fog
const LAYERS := [
	["mountains", 0.94, -22.0, 0.0, 0.5],
	["hills", 0.8, 12.0, 0.0, 0.32],     # untouched forested countryside: base tucked behind the ground
]
const SKY_TOP := -320.0
const HORIZON := -24.0
const BANDS := 32               # sky gradient steps (more = smoother)

var main
var cam: Camera2D
var state: Dictionary
var layers: Array = []
var stars: Array = []
var _t := 0.0


############################################ Layers ############################################

func _ready() -> void:
	for l in LAYERS:
		var n = LayerS.new()
		n.tex = load(DIR + str(l[0]) + ".png")
		n.parallax = l[1]
		n.bottom = l[2]
		n.drift = l[3]
		var m := ShaderMaterial.new()
		m.shader = SHADER
		n.material = m
		n.set_meta("fog", l[4])
		n.set_meta("cloud", l[0] == "clouds")
		add_child(n)
		layers.append(n)
	# Clouds: single clouds at random heights (in front of the sky, behind the mountains).
	var cl = CloudBandS.new()
	var cm := ShaderMaterial.new()
	cm.shader = SHADER
	cl.material = cm
	cl.set_meta("fog", 0.0)
	cl.set_meta("cloud", true)
	add_child(cl)
	move_child(cl, 0)
	layers.push_front(cl)
	# Far tree line: a dense, dark, slow band of silhouettes between the hills and the town.
	var far = TreeBandS.new()
	far.parallax = Cfg.FAR_TREES_PARALLAX
	far.bottom = 18.0
	far.band_seed = 57
	far.gap = Vector2(26.0, 70.0)
	far.tint = Cfg.FAR_TREES_TINT
	var fm := ShaderMaterial.new()
	fm.shader = SHADER
	far.material = fm
	far.set_meta("fog", 0.3)
	far.set_meta("cloud", false)
	add_child(far)
	layers.append(far)
	# Individual trees just behind the town (whole sprites, never cut off).
	var band = TreeBandS.new()
	band.parallax = Cfg.NEAR_TREES_PARALLAX
	var bm := ShaderMaterial.new()
	bm.shader = SHADER
	band.material = bm
	band.set_meta("fog", 0.08)
	band.set_meta("cloud", false)
	add_child(band)
	layers.append(band)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 80:
		stars.append([rng.randf_range(-320, 320), rng.randf_range(SKY_TOP + 4, -70), rng.randf_range(0, TAU), rng.randf_range(1.5, 4.0), rng.randf() < 0.15])


######################################### Time of Day ##########################################

func _process(dt: float) -> void:
	_t += dt
	state = SkyS.state(main.is_day, main.phase_t) if main != null else SkyS.KEYS.day
	for n in layers:
		n.cam = cam
		var m: ShaderMaterial = n.material
		if n.get_meta("cloud"):
			m.set_shader_parameter("light", state.cloud)
			m.set_shader_parameter("fog_amt", 0.0)
		else:
			m.set_shader_parameter("light", state.light)
			m.set_shader_parameter("fog", state.fog)
			m.set_shader_parameter("fog_amt", float(n.get_meta("fog")) * (1.0 if main == null or main.is_day else 1.2))
	queue_redraw()


############################################# Sky ##############################################

func _sky_at(y: float) -> Color:
	var k := clampf((y - SKY_TOP) / (HORIZON - SKY_TOP), 0.0, 1.0)
	if k < 0.55:
		return (state.top as Color).lerp(state.mid, k / 0.55)
	return (state.mid as Color).lerp(state.horizon, (k - 0.55) / 0.45)


func _draw() -> void:
	if cam == null or state.is_empty():
		return
	var cx := roundf(cam.position.x)
	var left := cx - 340.0
	# Sky in flat steps (pixel-art banding), solid horizon colour below the last step.
	var step := (HORIZON - SKY_TOP) / float(BANDS)
	draw_rect(Rect2(left, SKY_TOP - 200, 680, 200), state.top)
	for b in BANDS:
		var y := SKY_TOP + b * step
		draw_rect(Rect2(left, roundf(y), 680, ceilf(step) + 1), _sky_at(y + step * 0.5))
	draw_rect(Rect2(left, HORIZON, 680, 80), state.horizon)
	# Stars
	var sa: float = state.stars
	if sa > 0.01:
		for s in stars:
			var a := sa * (0.55 + 0.45 * sin(_t * s[3] + s[2]))
			var p := Vector2(roundf(cx + s[0]), roundf(s[1]))
			var c := Color(1.0, 0.97, 0.9, a)
			draw_rect(Rect2(p, Vector2.ONE), c)
			if s[4]:
				draw_rect(Rect2(p + Vector2(-1, 0), Vector2(3, 1)), Color(c, a * 0.6))
				draw_rect(Rect2(p + Vector2(0, -1), Vector2(1, 3)), Color(c, a * 0.6))
	# Sun or moon on an arc from the left horizon to the right horizon
	var arc: float = state.arc
	var pos := Vector2(roundf(cx - 280.0 + arc * 560.0), roundf(HORIZON - 4.0 - sin(PI * arc) * 200.0))
	var body: Color = state.sun
	if state.body == "sun":
		draw_circle(pos, 15.0, Color(body, 0.16))
		draw_circle(pos, 11.0, Color(body, 0.32))
		draw_circle(pos, 8.0, body)
		draw_circle(pos, 5.0, body.lightened(0.45))
	else:
		draw_circle(pos, 11.0, Color(body, 0.1))
		draw_circle(pos, 7.0, body)
		draw_circle(pos + Vector2(3, -2), 6.0, _sky_at(pos.y))   # crescent: the sky eats one side
