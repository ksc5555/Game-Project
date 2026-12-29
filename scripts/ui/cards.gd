extends Node2D
# A row of cards to choose from: what to do in battle, which skill, whom to hit, what to take
# from the pack. The owner fills `list`, moves `pick`, and asks at(point) which card was tapped.
#
# A card: {icon: Texture2D, title, sub, sub_col, text, ok, part (0..1, a health bar)}
# rows = two short lines in place of text: whom it touches, and what it does.
# For the first fights: veil = blurred, not explained yet; shade = darker, not now; new = while this one is lit the others are shaded.
# Everything but title may be missing. gold = its words stand in gold (a lesson speaks of them).

const UI = preload("res://scripts/ui/ui_theme.gd")
const H := 62.0
const GAP := 4.0

var list: Array = []
var pick := 0
var width := 470.0                  # the whole row
var max_card := 154.0
var _t := 0.0
var _drawn := -1


func show_cards(cards: Array, pick_ := 0) -> void:
	list = cards
	pick = pick_
	queue_redraw()


func _process(dt: float) -> void:
	_t += dt
	var beat := int(_t * 12.0) * 100 + pick        # the glow of the picked card moves in small steps
	if visible and not list.is_empty() and beat != _drawn:
		_drawn = beat
		queue_redraw()


# How wide each card is when there are n.
func wide(n: int) -> float:
	return minf(max_card, floorf((width - GAP * (n - 1)) / maxi(1, n)))


func rect(i: int) -> Rect2:
	var w := wide(list.size())
	return Rect2(Vector2((w + GAP) * i, 0), Vector2(w, H))


# The card under a point (in this node's own pixels), or -1.
func at(p: Vector2) -> int:
	for i in list.size():
		if rect(i).grow(2).has_point(p):
			return i
	return -1


func _draw() -> void:
	for i in list.size():
		var c: Dictionary = list[i]
		var on := i == pick
		var ok: bool = c.get("ok", true)
		var r := rect(i)
		if on:
			r.position.y -= 3.0
			draw_rect(r.grow(2), Color(UI.GOLD, 0.08 + 0.05 * sin(_t * 4.0)))
		if c.get("veil", false):
			_blurred(r, c)
			continue
		UI.draw_panel(self, r, UI.GOLD if on else UI.EDGE, Color(0.13, 0.1, 0.08, 0.98) if on else Color(0.075, 0.062, 0.06, 0.9))
		var p := r.position
		var dim := Color(1, 1, 1, 1.0 if ok else 0.35)
		var left := 6.0
		if c.get("icon") != null:
			var tex: Texture2D = c.icon
			draw_texture(tex, (p + Vector2(4, 4)).round(), dim)
			left = 8.0 + tex.get_width()
		var room := r.size.x - left - 4.0
		var title_col := UI.DIM if not ok else (UI.GOLD if on else UI.PARCHMENT)
		var lines := UI.wrap(c.title, 9, room - (0.0 if c.has("sub") else 10.0))
		for k in mini(lines.size(), 2):
			UI.draw_text(self, lines[k], p + Vector2(left, 13 + k * 10), 9, title_col)
		if c.has("sub"):
			UI.draw_text(self, UI.cap(c.sub), p + Vector2(left, 13 + 10 * mini(lines.size(), 2)), 8, c.get("sub_col", UI.DIM) if ok else UI.DIM)
		var y := 44.0
		if c.has("part"):
			UI.draw_bar(self, p + Vector2(6, 39), Vector2(r.size.x - 12, 4), c.part, UI.HP_COL)
			y = 54.0
		var text := UI.wrap(c.get("text", ""), 8, r.size.x - 10.0)
		for k in mini(text.size(), 1 if c.has("part") else 2):
			UI.draw_text(self, text[k], p + Vector2(6, y + k * 10), 8, UI.GOLD if c.get("gold", false) else (UI.DIM if not ok else (UI.PARCHMENT if on else UI.DIM.lightened(0.12))))
		if c.has("rows"):
			UI.draw_text(self, c.rows[0], p + Vector2(6, 44), 8, UI.DIM.lightened(0.12) if ok else UI.DIM)
			UI.draw_text(self, UI.cap(c.rows[1]), p + Vector2(6, 55), 8, UI.DIM if not ok else (UI.GOLD if on else UI.PARCHMENT))
		if c.get("gold", false) and c.has("chance"):      # the lesson speaks of the chance to hit
			var box := Rect2(p + Vector2(3, y - 9.5), Vector2(UI.text_w(c.chance, 8) + 6.0, 13))
			draw_rect(box, Color(UI.GOLD, 0.16))
			draw_rect(box, Color(UI.GOLD, 0.7 + 0.3 * sin(_t * 4.0)), false, 1.0)
		if not on and (c.get("shade", false) or (pick >= 0 and pick < list.size() and list[pick].get("new", false))):
			draw_rect(r, Color(0.03, 0.025, 0.025, 0.6))
		if c.has("mark"):
			_tag(r, c.mark, c.get("mark_gold", false))


# Does this weapon suit that body? A small tag on the upper edge of the card, where no words are.
func _tag(r: Rect2, mark: String, gold := false) -> void:      # gold = a lesson speaks of it
	var col := Color(0.62, 0.78, 0.45) if mark == "strong" else Color(0.86, 0.45, 0.36)
	var w := UI.text_w(UI.cap(mark), 8) + 8.0
	var t := Rect2(r.end.x - w - 4.0, r.position.y - 7.0, w, 12)
	draw_rect(t, Color(0.075, 0.062, 0.06))
	draw_rect(t, col.darkened(0.3), false, 1.0)
	if gold:
		draw_rect(t.grow(2), Color(UI.GOLD, 0.7 + 0.3 * sin(_t * 4.0)), false, 1.0)
	UI.draw_text(self, UI.cap(mark), t.position + Vector2(4, 9), 8, col)


# A card nobody has explained yet: only a dark smudge of its picture and its name.
func _blurred(r: Rect2, c: Dictionary) -> void:
	UI.draw_panel(self, r, UI.EDGE.darkened(0.6), Color(0.045, 0.038, 0.037, 0.95))
	for x in range(-2, 3):
		for y in range(-2, 3):
			var by := Vector2(x, y) * 1.5
			var thin := 0.035 / (1.0 + 0.25 * by.length())
			if c.get("icon") != null:
				draw_texture(c.icon, r.position + Vector2(4, 4) + by, Color(1, 1, 1, thin))
			draw_string(UI.body(), r.position + Vector2(34, 15) + by, c.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 9 + UI.GROW, Color(UI.PARCHMENT, thin))
