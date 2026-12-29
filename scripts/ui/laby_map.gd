extends Node2D
# The map of squares: small in the corner while walking, or large over everything (M). A square is
# drawn once it has been walked; a way that leads on from it shows as a stub.

const UI = preload("res://scripts/ui/ui_theme.gd")
const L = preload("res://scripts/data/labyrinth.gd")
const Tracker = preload("res://scripts/ui/tracker.gd")
const Advice = preload("res://scripts/data/advice.gd")
const Growth = preload("res://scripts/data/growth.gd")
const STONE := Color(0.36, 0.32, 0.29)
const WALL := Color(0.72, 0.64, 0.52)
const FOG := Color(0.13, 0.115, 0.11)

var company
var size := 12.0                    # px per square
var big := false
var _t := 0.0
var _beat := -1


func _process(dt: float) -> void:
	_t += dt
	var b := int(_t * 3.0)
	if b != _beat and visible:
		_beat = b
		queue_redraw()


func area() -> Rect2:
	return Rect2(Vector2(-6, -6), Vector2(L.W, L.H) * size + Vector2(12, 12 if big else 28))


func _draw() -> void:
	if company == null:
		return
	var r := area()
	if big:
		draw_rect(Rect2(-global_position, Vector2(2000, 1200)), Color(0.02, 0.015, 0.015, 0.86))
		r = r.grow_individual(10, 24, 10, 40)
	UI.draw_panel(self, r)
	var seen: Array = L.seen(company)
	var l: Dictionary = L.run(company)
	var first: int = L.FIRST + L.storey(l.cell) * L.STOREY      # only the floor we are on
	for c in range(first, first + L.STOREY):
		var at := Vector2((c - first) % L.W, (c - first) / L.W) * size
		var sq := Rect2(at, Vector2(size, size))
		if not c in seen:
			draw_rect(sq.grow(-size * 0.42), FOG)
			continue
		draw_rect(sq, STONE if c != l.cell else STONE.lightened(0.16))
		var e := {"w": [at, at + Vector2(0, size)], "e": [at + Vector2(size, 0), at + Vector2(size, size)], "n": [at, at + Vector2(size, 0)], "s": [at + Vector2(0, size), at + Vector2(size, size)]}
		for d in e:
			var k: String = L.way(c, d)
			if k == "":
				draw_line(e[d][0], e[d][1], WALL, 2.0 if big else 1.0)
			elif k == "=" and not L.unbarred(company, c, d):
				draw_line(e[d][0], e[d][1], Color(0.8, 0.45, 0.2), 4.0 if big else 2.0)
			else:
				var a: Vector2 = e[d][0]
				var b: Vector2 = e[d][1]
				draw_line(a, a.lerp(b, 0.25), WALL, 2.0 if big else 1.0)
				draw_line(a.lerp(b, 0.75), b, WALL, 2.0 if big else 1.0)
				if not c + int(L.DIRS[d]) in seen:      # a way not walked yet
					var way := Vector2(-1 if d == "w" else (1 if d == "e" else 0), -1 if d == "n" else (1 if d == "s" else 0))
					draw_circle(a.lerp(b, 0.5) + way * size * 0.2, maxf(1.0, size * 0.07), UI.GOLD)
		_mark(c, sq, l)
	var me := Vector2((l.cell - first) % L.W + 0.5, (l.cell - first) / L.W + 0.5) * size
	var q := size * (0.27 + 0.05 * (_beat % 2))
	for g in [1.5, 0.0]:
		var o: float = q + g
		draw_colored_polygon(PackedVector2Array([me + Vector2(0, -o), me + Vector2(o, 0), me + Vector2(0, o), me + Vector2(-o, 0)]), Color(0.06, 0.04, 0.04) if g > 0.0 else UI.GOLD)
	var y: float = L.H * size
	if not big:
		UI.draw_text(self, "Bag %d%s" % [l.bag, "" if l.gear.is_empty() else " +%d" % l.gear.size()], Vector2(-2, y + 15), 8, UI.GOLD if l.bag > 0 else UI.DIM)
		draw_texture(UI.icon("torch", true), Vector2(38, y + 4))
		UI.draw_bar(self, Vector2(54, y + 9), Vector2(30, 4), minf(1.0, float(l.torch) / L.TORCH), Color(0.95, 0.6, 0.22))
		var now: Dictionary = Advice.below(company)
		if not now.is_empty():
			Tracker.draw(self, Vector2(r.end.x - Tracker.W, r.end.y + 4), now.title, now.todo)
	else:
		UI.draw_text(self, L.NAMES[L.storey(l.cell)], Vector2(0, -12), 11, UI.GOLD)
		UI.draw_text(self, "%d of %d squares walked" % [seen.filter(func(c): return L.storey(c) == L.storey(l.cell)).size(), total(L.storey(l.cell))], Vector2(0, -12), 9, UI.PARCHMENT, L.W * size, 2)
		UI.draw_text(self, "Monsters here: level %d      Current level: %d      Bag: %d gold" % [L.LEVEL[L.depth(l.cell)], Growth.company_level(company), l.bag], Vector2(0, y + 20), 8, UI.DIM)
		UI.draw_text(self, "Gold dot: a way not walked yet      Copper line: barred", Vector2(0, y + 34), 8, UI.DIM)


static func total(storey: int) -> int:
	var n := 0
	for c in range(L.FIRST + storey * L.STOREY, L.FIRST + (storey + 1) * L.STOREY):
		n += 1 if L.letter(c) != " " else 0
	return n


func _mark(c: int, sq: Rect2, l: Dictionary) -> void:
	var word: String = {"s": "Up", "u": "Up", "d": "Down", "x": "Down", "c": "Camp", "v": "Chest", "n": "!", "g": "!"}.get(L.letter(c), "")
	if word == "" or c == l.cell:
		return
	var dim: bool = (word == "Chest" and c in l.opened) or (word == "!" and L.boss(company, c) == "")
	var col := UI.DIM if dim else UI.PARCHMENT
	if big:
		UI.draw_text(self, word, sq.position + Vector2(0, size / 2.0 + 3), 9, col, size, 1)
		return
	var m := sq.get_center()
	match word:
		"Up":
			draw_colored_polygon(PackedVector2Array([m + Vector2(0, -3), m + Vector2(3, 2), m + Vector2(-3, 2)]), col)
		"Down":
			draw_colored_polygon(PackedVector2Array([m + Vector2(0, 3), m + Vector2(3, -2), m + Vector2(-3, -2)]), col)
		"Chest":
			draw_rect(Rect2(m - Vector2(3, 2), Vector2(6, 4)), UI.GOLD if not dim else UI.DIM)
		_:
			draw_rect(Rect2(m - Vector2(1.5, 1.5), Vector2(3, 3)), Color(0.62, 0.45, 0.85) if word == "!" and not dim else col)
