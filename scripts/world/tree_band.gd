extends Node2D
# A band of individual trees behind the town, scrolled with parallax. Every tree is
# a whole sprite placed at a seeded spot, so nothing is ever cut off at an edge.
# The same script draws the far tree line: denser, darker (tint) and slower.

const Cfg = preload("res://scripts/core/cfg.gd")

var cam: Camera2D
var parallax := 0.4
var bottom := 26.0
var tint := Color.WHITE    # multiplied over every tree (dark = distant silhouette)
var band_seed := 31
var gap := Vector2(80.0, 190.0)   # random spacing between trees
var trees: Array = []      # [x in layer space, texture, flipped]


########################################## Placement ###########################################

func _ready() -> void:
	var tex: Array = []
	for n in Cfg.BAND_TREES:
		tex.append(load(Cfg.FOLIAGE_DIR + n + ".png"))
	var rng := RandomNumberGenerator.new()
	rng.seed = band_seed
	var x := -3200.0
	while x < 3200.0:
		trees.append([x, tex[rng.randi() % tex.size()], rng.randf() < 0.5])
		x += rng.randf_range(gap.x, gap.y)


########################################### Drawing ############################################

func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	if cam == null:
		return
	var cx := cam.position.x
	var shift := cx * parallax
	for t in trees:
		var tx: Texture2D = t[1]
		var w := float(tx.get_width())
		var sx: float = t[0] + shift
		if sx + w < cx - 380.0 or sx - w > cx + 380.0:
			continue
		var pos := Vector2(roundf(sx - w / 2.0), bottom - tx.get_height())
		if t[2]:
			draw_set_transform(pos + Vector2(w, 0), 0.0, Vector2(-1, 1))
			draw_texture(tx, Vector2.ZERO, tint)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_texture(tx, pos, tint)
