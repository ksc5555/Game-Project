extends SceneTree
# godot --headless --path . --script tests/check_anims.gd
# Every sheet in Cfg.ANIMS loads, has cols x rows cells, and every row the code uses exists
# and has pixels in every frame it plays.

const Cfg = preload("res://scripts/core/cfg.gd")


############################################ Check #############################################

func _init() -> void:
	var bad := 0
	for key in Cfg.all_anim_keys():
		var a: Dictionary = Cfg.anim_def(key)
		var tex: Texture2D = load(a.file)
		if tex == null:
			print("MISSING ", key, " ", a.file)
			bad += 1
			continue
		var cell: int = a.get("cell", Cfg.ANIM_CELL)
		if tex.get_width() != int(a.cols) * cell or tex.get_height() != int(a.rows) * cell:
			print("SIZE ", key, " ", tex.get_size(), " expected ", Vector2(int(a.cols) * cell, int(a.rows) * cell))
			bad += 1
		var img := tex.get_image()
		var uses := [[a.walk[0], a.walk[1]], [a.attack[0], (a.attack[1] as Array).size()]]
		for k in ["idle", "hurt", "death"]:
			if a.has(k):
				uses.append([a[k][0], a[k][1]])
		if int(a.get("block", -1)) >= 0:
			uses.append([a.block, 4])
		for u in uses:
			if int(u[0]) >= int(a.rows):
				print("ROW ", key, " row ", u[0], " >= rows ", a.rows)
				bad += 1
				continue
			for f in int(u[1]):
				var r := Rect2i(f * cell, int(u[0]) * cell, cell, cell)
				if img.get_region(r).get_used_rect().size == Vector2i.ZERO:
					print("EMPTY ", key, " row ", u[0], " frame ", f)
					bad += 1
	print("ANIM CHECK: ", "PASS" if bad == 0 else "FAIL (%d)" % bad)
	quit()
