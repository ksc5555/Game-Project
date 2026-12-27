extends RefCounted
# The small sign at the right edge: which quest we follow, and what to do now. In the streets
# (village_scene.gd) and on the war map (map_scene.gd). What it says comes from scripts/data/advice.gd.

const UI = preload("res://scripts/ui/ui_theme.gd")
const W := 198.0


static func lines(words: String) -> Array:
	return UI.wrap(words, 9, W - 26.0)


# todo = [[words, "done" (a tick) | "first" (gold) | "now"]] (Advice.sign_)
static func size(todo: Array) -> Vector2:
	return Vector2(W, 21.0 + 12.0 * todo.reduce(func(n, t): return n + lines(t[0]).size(), 0))


static func draw(on: CanvasItem, at: Vector2, title: String, todo: Array) -> void:
	var r := Rect2(at, size(todo))
	on.draw_rect(r, Color(0.04, 0.03, 0.03, 0.78))
	on.draw_rect(Rect2(r.position, Vector2(2, r.size.y)), UI.GOLD)
	UI.draw_text(on, title, r.position + Vector2(9, 12), 9, UI.GOLD)
	var y := 25.0
	for t in todo:
		var p := r.position + Vector2(12, y - 4.0)
		if t[1] == "done":
			on.draw_polyline(PackedVector2Array([p + Vector2(-3, 0), p + Vector2(-1, 2), p + Vector2(3, -3)]), UI.DIM, 1.0)
		else:
			on.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -3), p + Vector2(3, 0), p + Vector2(0, 3), p + Vector2(-3, 0)]), UI.GOLD)
		for l in lines(t[0]):
			UI.draw_text(on, l, r.position + Vector2(19, y), 9, {"done": UI.DIM, "first": UI.GOLD}.get(t[1], UI.PARCHMENT))
			y += 12.0
