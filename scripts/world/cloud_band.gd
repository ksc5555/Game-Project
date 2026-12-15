extends Node2D
# Clouds of the backdrop: individual cloud sprites scattered at seeded random heights,
# depths and drift speeds, so the sky never shows one strip repeating at the same height.
# Lit by the backdrop (parallax shader, "cloud" light) like the old strip was.

const DIR := "res://assets/sprites/backgrounds/"
const CLOUDS := ["cloud_1", "cloud_2", "cloud_3", "cloud_4"]
const SPAN := 2800.0            # clouds repeat every SPAN pixels of layer space (> screen + margins)
const COUNT := 14
const TOP := -305.0             # highest a cloud's top may float (world y; the screen top is ~-328)
const PEAKS := -175.0           # mountain tops: a cloud's underside always stays above them

var cam: Camera2D
var clouds: Array = []          # [texture, x, y, parallax, drift px/s, flipped]
var _t := 0.0


############################################ Setup #############################################

func _ready() -> void:
	var tex: Array = []
	for n in CLOUDS:
		tex.append(load(DIR + n + ".png"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 113
	for i in COUNT:
		var far := rng.randf()                       # 0 = near, 1 = far away
		clouds.append([
			tex[rng.randi() % tex.size()],
			(i + rng.randf_range(-0.35, 0.35)) * SPAN / COUNT,
			0.0,                                     # height set below, once the cloud's size is known
			lerpf(0.9, 0.98, far),                   # far clouds barely move with the camera
			-lerpf(4.0, 1.2, far),                   # and drift more slowly
			rng.randf() < 0.5,
		])
		var c: Array = clouds[-1]
		var lowest: float = PEAKS - float((c[0] as Texture2D).get_height())
		c[2] = roundf(lerpf(lowest, TOP, rng.randf()))


########################################### Drawing ############################################

func _process(dt: float) -> void:
	_t += dt
	queue_redraw()


func _draw() -> void:
	if cam == null:
		return
	var cx := cam.position.x
	for c in clouds:
		var tx: Texture2D = c[0]
		var w := float(tx.get_width())
		# position in layer space, wrapped so the band repeats around the camera
		var sx: float = float(c[1]) + cx * float(c[3]) + _t * float(c[4])
		# wrap well outside the screen on both sides, so a cloud never pops in or out in view
		sx = cx - 700.0 + fposmod(sx - (cx - 700.0), SPAN)
		if sx - w / 2.0 > cx + 700.0:
			continue
		var pos := Vector2(roundf(sx - w / 2.0), float(c[2]))
		if c[5]:
			draw_set_transform(pos + Vector2(w, 0), 0.0, Vector2(-1, 1))
			draw_texture(tx, Vector2.ZERO)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_texture(tx, pos)
