extends RefCounted
# The small sign at the right edge: which quest we follow, and what to do now. In the streets
# (village_scene.gd), on the war map (map_scene.gd) and in the Abyss (laby_map.gd). What it says comes from
# scripts/data/advice.gd. It has no frame: its shade fades out to the left and below, so that it cuts nothing off.

const UI = preload("res://scripts/ui/ui_theme.gd")
const W := 156.0
const LINE := 10.0
const SOFT := 22.0                  # how wide the shade fades out


static func lines(words: String) -> Array:
	return UI.wrap(words, 8, W - 22.0)


# Only what is still to do. A quest that has just ended says so, until the next one begins.
static func shown(todo: Array) -> Array:
	var left: Array = todo.filter(func(t): return t[1] != "done")
	return left if not left.is_empty() else todo


# todo = [[words, "done" (a tick) | "first" (gold) | "now"]] (Advice.sign_)
static func size(todo: Array) -> Vector2:
	return Vector2(W, 16.0 + LINE * shown(todo).reduce(func(n, t): return n + lines(t[0]).size(), 0))


static func draw(on: CanvasItem, at: Vector2, title: String, todo: Array) -> void:
	var r := Rect2(at, size(todo))
	var full := Color(0.04, 0.03, 0.03, 0.74)
	var none := Color(full, 0.0)
	var x := r.position.x
	var y1 := r.end.y - 4.0
	var y2 := r.end.y + 8.0
	on.draw_rect(Rect2(x, r.position.y, r.size.x + 4.0, y1 - r.position.y), full)
	on.draw_polygon(PackedVector2Array([Vector2(x - SOFT, r.position.y), Vector2(x, r.position.y), Vector2(x, y1), Vector2(x - SOFT, y1)]), PackedColorArray([none, full, full, none]))
	on.draw_polygon(PackedVector2Array([Vector2(x, y1), Vector2(r.end.x + 4.0, y1), Vector2(r.end.x + 4.0, y2), Vector2(x, y2)]), PackedColorArray([full, full, none, none]))
	on.draw_polygon(PackedVector2Array([Vector2(x - SOFT, y1), Vector2(x, y1), Vector2(x, y2)]), PackedColorArray([none, full, none]))
	UI.draw_text(on, title, r.position + Vector2(4, 10), 8, UI.GOLD)
	var y := 21.0
	for t in shown(todo):
		var p := r.position + Vector2(8, y - 3.0)
		if t[1] == "done":
			on.draw_polyline(PackedVector2Array([p + Vector2(-3, 0), p + Vector2(-1, 2), p + Vector2(3, -3)]), UI.DIM, 1.0)
		else:
			on.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -3), p + Vector2(3, 0), p + Vector2(0, 3), p + Vector2(-3, 0)]), UI.GOLD)
		for l in lines(t[0]):
			UI.draw_text(on, l, r.position + Vector2(15, y), 8, {"done": UI.DIM, "first": UI.GOLD}.get(t[1], UI.PARCHMENT))
			y += LINE
