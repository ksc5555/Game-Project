extends Node2D
# A row of cards to choose from: what to do in battle, which skill, whom to hit, what to take
# from the pack. The owner fills `list`, moves `pick`, and asks at(point) which card was tapped.
#
# A card: {icon: Texture2D, title, sub, sub_col, text, ok, part (0..1, a health bar), key}
# Everything but title may be missing. key = what is written in the corner ("Esc" on the last one).

const Sound = preload("res://scripts/core/sound.gd")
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


func rect(i: int) -> Rect2:
	var w := minf(max_card, floorf((width - GAP * (list.size() - 1)) / maxi(1, list.size())))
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
			UI.draw_text(self, text[k], p + Vector2(6, y + k * 10), 8, UI.DIM if not ok else (UI.PARCHMENT if on else UI.DIM.lightened(0.12)))
		if c.has("mark"):                    # does this weapon suit that body?
			UI.draw_text(self, UI.cap(c.mark), p + Vector2(r.size.x - 6.0 - UI.text_w(UI.cap(c.mark), 8), y), 8, Color(0.62, 0.78, 0.45) if c.mark == "strong" else Color(0.86, 0.45, 0.36))
		var key: String = c.get("key", str(i + 1))
		UI.draw_text(self, key, p + Vector2(r.size.x - 5.0 - UI.text_w(key, 8), 54.0 if c.has("part") and c.get("text", "").length() < 12 else 11.0), 8, UI.GOLD if on else UI.BRONZE)
