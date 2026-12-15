extends Node2D
# Foreground silhouettes in front of the play line, in two depths that slide past faster
# than the world (parallax), so the view has layers in front of you as well as behind:
#   mid   1x size, a little faster than the world, very dark
#   near  2x size, much faster, near-black
# Every silhouette stands on the bottom edge of the SCREEN (worked out each frame from the
# camera and window size), with its transparent padding trimmed, so nothing ever floats,
# whatever the window shape. Trees sink only a few px below the edge, so you always see
# the trunk rising out of the bottom and never just a canopy that reads as a bush.
# Thick in the woods outside the walls, sparse in the village so the houses stay in view.

const Cfg = preload("res://scripts/core/cfg.gd")

var main
var cam: Camera2D
# [texture, world x, flipped, sink px below the screen edge, depth (0 mid, 1 near)]
var items: Array = []
var _built := false
var _trim := {}             # texture -> its used rect (opaque pixels only)


########################################## Placement ###########################################

func _place() -> void:
	_built = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var trunks := _load(Cfg.FG_TRUNKS)
	var bushes := _load(Cfg.FG_BUSHES)
	var east: float = main.buildings["wall"].position.x + 200.0
	var west: float = main.buildings["wall_w"].position.x - 160.0
	# --- woods: clusters of trunks with bushes at their feet, open stretches between ---
	for zone in [[east, Cfg.WORLD_RIGHT + 200.0], [Cfg.WORLD_LEFT - 300.0, west]]:
		for depth in [0, 1]:
			var x: float = zone[0] + (90.0 if depth == 0 else 0.0)
			while x < zone[1]:
				var to_camp := absf(x - Cfg.PORTAL_X)
				if to_camp < 230.0:                       # keep the camp itself in view
					x += 60.0
					continue
				for k in rng.randi_range(1, 3 if depth == 1 else 4):
					_add(trunks, rng, x, rng.randf_range(0.0, Cfg.FG_TREE_SINK), depth)
					if rng.randf() < 0.7:
						_add(bushes, rng, x + rng.randf_range(-26, 26), rng.randf_range(0.0, Cfg.FG_BUSH_SINK), depth)
					x += rng.randf_range(24.0, 60.0)
				# the woods thicken as you near the camp
				var near := clampf(1.0 - (to_camp - 230.0) / 1100.0, 0.0, 1.0)
				var gap: Array = Cfg.FG_WOODS_GAP[depth]
				x += rng.randf_range(lerpf(gap[0], gap[0] * 0.35, near), lerpf(gap[1], gap[1] * 0.35, near))
	# --- village: bush clumps on both depths, now and then a lone trunk ---
	var vb: Array = Cfg.VILLAGE_BOUNDS
	for depth in [0, 1]:
		var vx: float = float(vb[0]) + (150.0 if depth == 0 else 0.0)
		while vx < main.buildings["wall"].position.x:
			for k in rng.randi_range(1, 3):
				_add(bushes, rng, vx + k * rng.randf_range(16.0, 28.0), rng.randf_range(0.0, Cfg.FG_BUSH_SINK), depth)
			if rng.randf() < Cfg.FG_VILLAGE_TRUNK_CHANCE:
				_add(trunks, rng, vx + rng.randf_range(60.0, 140.0), rng.randf_range(0.0, Cfg.FG_TREE_SINK), depth)
			var gap: Array = Cfg.FG_VILLAGE_GAP[depth]
			vx += rng.randf_range(gap[0], gap[1])


func _load(names: Array) -> Array:
	var out: Array = []
	for n in names:
		var t: Texture2D = load(Cfg.FOLIAGE_DIR + n + ".png")
		_trim[t] = t.get_image().get_used_rect()
		out.append(t)
	return out


func _add(pool: Array, rng: RandomNumberGenerator, x: float, sink: float, depth: int) -> void:
	items.append([pool[rng.randi() % pool.size()], x, rng.randf() < 0.5, sink, depth])


########################################### Drawing ############################################

func _process(_dt: float) -> void:
	if not _built and main != null and not main.buildings.is_empty():
		_place()
	queue_redraw()


func _draw() -> void:
	if cam == null:
		return
	var vp := get_viewport_rect().size
	var centre := cam.get_screen_center_position()
	var bottom := centre.y + vp.y / 2.0          # world y of the screen's bottom edge
	var cx := centre.x
	for depth in [0, 1]:
		var scale: float = Cfg.FG_DEPTHS[depth].scale
		var speed: float = Cfg.FG_DEPTHS[depth].speed
		var shade: Color = Cfg.FG_DEPTHS[depth].shade
		for it in items:
			if int(it[4]) != depth:
				continue
			var tx: Texture2D = it[0]
			var used: Rect2i = _trim[tx]
			var size := Vector2(used.size) * scale
			var wx: float = cx + (float(it[1]) - cx) * (1.0 + speed)
			if wx + size.x < cx - vp.x / 2.0 - 20.0 or wx - size.x > cx + vp.x / 2.0 + 20.0:
				continue
			var rect := Rect2(Vector2(roundf(wx - size.x / 2.0), roundf(bottom + float(it[3]) * scale - size.y)), size)
			if it[2]:
				rect.position.x += size.x
				rect.size.x = -size.x
			draw_texture_rect_region(tx, rect, Rect2(used), shade)
