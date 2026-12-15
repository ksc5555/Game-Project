extends Node2D
# World foliage. mode "back": forests outside the walls (sparse near the walls, thicker
# toward the portal), mixed with rocks, stumps and ferns. mode "front": grass and fern
# tufts over building, prop and portal bases, and a light scatter along the ground.

const Cfg = preload("res://scripts/core/cfg.gd")

var main
var mode := "back"
var items: Array = []      # [texture, x, flipped, tint, row]
var _built := false
var rng := RandomNumberGenerator.new()


func _texs(names: Array) -> Array:
	var out: Array = []
	for n in names:
		out.append(load(Cfg.FOLIAGE_DIR + n + ".png"))
	return out


func _pick(arr: Array) -> Texture2D:
	return arr[rng.randi() % arr.size()]


const BACK_ROW := Color(0.5, 0.55, 0.58)     # far row of trees, darker = deeper
const BLIGHT := Color(0.78, 0.66, 0.66)      # trees near the portal


func _add(tx: Texture2D, x: float, tint := Color.WHITE, row := 1) -> void:
	items.append([tx, x, rng.randf() < 0.5, tint, row])


# One stretch of forest. depth_at(x) -> 0 at the forest edge, 1 deep inside.
func _forest(from_x: float, to_x: float, edge_x: float, deep_x: float) -> void:
	var fam := {
		"pine": _texs(["pine_a", "pine_b", "pine_c", "spruce_a", "spruce_b"]),
		"oak": _texs(["oak_a", "oak_b", "oak_great", "tree_small_a", "tree_small_c", "tree_small_d"]),
		"birch": _texs(["birch_a", "birch_b", "beech_a", "tree_tall_a", "tree_tall_b", "tree_small_b"]),
	}
	var ferns := _texs(["fern_a", "fern_b", "bush_a", "bush_b", "bush_c", "bush_d"])
	var stumps := _texs(["stump_a", "stump_b"])
	var rocks := _texs(["rock_a", "rock_b"])
	var depth := func(x: float) -> float:
		return clampf((x - edge_x) / (deep_x - edge_x), 0.0, 1.0)
	# Front row: groves of one species, clearings between them.
	var x := from_x
	while x < to_x:
		var d: float = depth.call(x)
		var r := rng.randf()
		var kind := "pine"
		if r > 0.35 + 0.55 * d:
			kind = "oak" if rng.randf() < 0.6 else "birch"
		var n := rng.randi_range(2, 3 + int(5.0 * d))
		for i in n:
			if x >= to_x:
				break
			_add(_pick(fam[kind]), x)
			if rng.randf() < 0.25 + 0.55 * d:
				_add(_pick(ferns), x + rng.randf_range(-20, 20), Color.WHITE, 2)
			x += rng.randf_range(lerpf(44.0, 20.0, d), lerpf(64.0, 34.0, d))
		# clearing between groves; near the edge, stumps where timber was felled
		var gap := rng.randf_range(lerpf(90.0, 16.0, d), lerpf(170.0, 50.0, d))
		if d < 0.4 and rng.randf() < 0.6:
			_add(_pick(stumps), x + gap * 0.4, Color.WHITE, 2)
		elif rng.randf() < 0.3:
			_add(_pick(rocks), x + gap * 0.5, Color.WHITE, 2)
		x += gap
	# Back row: starts patchy, becomes an unbroken dark wall of trees deeper in.
	x = from_x + 30.0
	while x < to_x:
		var d2: float = depth.call(x)
		if rng.randf() < 0.25 + 0.75 * d2:
			var k2 := "pine" if rng.randf() < 0.5 + 0.4 * d2 else "oak"
			_add(_pick(fam[k2]), x, BACK_ROW, 0)
		x += rng.randf_range(lerpf(60.0, 18.0, d2), lerpf(110.0, 34.0, d2))


######################################## Village Trees #########################################

# Yard trees in the gaps between houses, and a darker row behind the roofs so the
# village reads as houses among trees rather than one long wall of facades.
func _village_trees() -> void:
	var yard := _texs(["oak_a", "tree_small_a", "tree_small_b", "tree_small_c", "tree_small_d", "birch_a", "tree_tall_a"])
	var behind := _texs(["oak_great", "oak_a", "tree_tall_a", "tree_tall_b", "beech_a", "spruce_a", "pine_a"])
	var spans: Array = []
	for b in main.buildings.values():
		if b.key in ["wall", "wall_w", "barricade"]:
			continue
		spans.append([b.position.x - b.half_w, b.position.x + b.half_w])
	spans.sort_custom(func(a, b): return a[0] < b[0])
	for i in range(spans.size() - 1):
		var gap: float = spans[i + 1][0] - spans[i][1]
		if gap >= 55.0 and rng.randf() < 0.75:
			_add(_pick(yard), (spans[i][1] + spans[i + 1][0]) / 2.0 + rng.randf_range(-8, 8), Color.WHITE, 1)
	var vb: Array = Cfg.VILLAGE_BOUNDS
	var x := float(vb[0])
	while x < float(main.buildings["mage_tower"].position.x):
		# only where the tree can show: over a low roof or in a yard, never hidden by a tall facade
		var tx := _pick(behind)
		var cover := 0.0
		for b in main.buildings.values():
			if absf(b.position.x - x) < b.half_w:
				cover = b.height()
		if cover < float(tx.get_height()) - 40.0:
			_add(tx, x, BACK_ROW.lerp(Color.WHITE, 0.35), 0)
		x += rng.randf_range(110.0, 220.0)


########################################## Placement ###########################################

func _place() -> void:
	_built = true
	rng.seed = 7 if mode == "back" else 13
	if mode == "back":
		var dead := _texs(["dead_a", "dead_b"])
		var east: float = main.buildings["wall"].position.x + 110.0
		var west: float = main.buildings["wall_w"].position.x - 110.0
		var clearing := 210.0
		# East: forest edge by the wall, deepest just before the portal clearing.
		_forest(east, Cfg.PORTAL_X - clearing, east, Cfg.PORTAL_X - 500.0)
		# Blighted clearing around the portal: dead trees only, none in front of the gate.
		var bx := Cfg.PORTAL_X - clearing
		while bx < Cfg.PORTAL_X + clearing:
			if absf(bx - Cfg.PORTAL_X) > 90.0:
				_add(_pick(dead), bx, BLIGHT)
			bx += rng.randf_range(40.0, 70.0)
		# Beyond the portal the forest closes in again.
		_forest(Cfg.PORTAL_X + clearing, Cfg.WORLD_RIGHT + 300.0, Cfg.PORTAL_X + clearing - 400.0, Cfg.PORTAL_X + clearing)
		# West woods: thicken the further you go from the west wall.
		_forest(Cfg.WORLD_LEFT - 300.0, west, west, Cfg.WORLD_LEFT + 100.0)
		_village_trees()
		# far rows first, then trees, then undergrowth
		items.sort_custom(func(a, b): return a[4] < b[4])
	else:
		var tufts := _texs(Cfg.TUFTS)
		var ferns := _texs(["fern_a", "fern_b", "bush_a", "bush_c"])
		# clumps at the corners and along building bases, bare ground between them
		for b in main.buildings.values():
			var hw: float = b.half_w
			_clump(tufts, ferns, b.position.x - hw - 2.0, 3)
			_clump(tufts, ferns, b.position.x + hw + 2.0, 3)
			var bx: float = b.position.x - hw + rng.randf_range(20.0, 60.0)
			while bx < b.position.x + hw - 20.0:
				_clump(tufts, ferns, bx, rng.randi_range(1, 3))
				bx += rng.randf_range(60.0, 140.0)
		for pr in Cfg.PROPS:
			_clump(tufts, ferns, float(pr[1]) + rng.randf_range(-14, 14), 2)
		var px := Cfg.PORTAL_X - 90.0
		while px < Cfg.PORTAL_X + 90.0:
			_clump(tufts, ferns, px, 2)
			px += rng.randf_range(30.0, 50.0)
		# along the road: rare clumps in the village, more in the woods
		var gx := Cfg.WORLD_LEFT
		var vb: Array = Cfg.VILLAGE_BOUNDS
		while gx < Cfg.WORLD_RIGHT:
			var in_village: bool = gx > float(vb[0]) - 80.0 and gx < float(main.buildings["wall"].position.x) + 80.0
			if rng.randf() < (0.35 if in_village else 0.7):
				_clump(tufts, ferns, gx, rng.randi_range(2, 5) if not in_village else rng.randi_range(1, 3))
			gx += rng.randf_range(70.0, 170.0)


# A clump: a few tufts bunched together, sometimes with a fern or bush in it.
func _clump(tufts: Array, ferns: Array, x: float, n: int) -> void:
	for k in n:
		items.append([_pick(tufts), x + rng.randf_range(-12.0, 12.0), rng.randf() < 0.5])
	if n >= 3 and rng.randf() < 0.35:
		items.append([_pick(ferns), x + rng.randf_range(-8.0, 8.0), rng.randf() < 0.5])


func _process(_dt: float) -> void:
	if not _built and main != null and not main.buildings.is_empty():
		_place()
		queue_redraw()


func _draw() -> void:
	for it in items:
		var tx: Texture2D = it[0]
		var tint: Color = it[3] if it.size() > 3 else Color.WHITE
		var w := float(tx.get_width())
		var pos := Vector2(roundf(it[1] - w / 2.0), -tx.get_height() + 2.0)
		if it[2]:
			draw_set_transform(pos + Vector2(w, 0), 0.0, Vector2(-1, 1))
			draw_texture(tx, Vector2.ZERO, tint)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_texture(tx, pos, tint)
