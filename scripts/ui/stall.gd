extends RefCounted
# What a shop and the smithy are made of: goods with price tags, people seen from close by, a counter, a purse.
# Painted by Race Sprites/_tier1_tools/stall.py at half size and shown twice as large.
# Used by scripts/ui/shop.gd and scripts/ui/gear_screen.gd.

const UI = preload("res://scripts/ui/ui_theme.gd")
const DARK := Color(0.086, 0.067, 0.059)
const LIT := Color(0.15, 0.106, 0.078)

const LEAVE := Rect2(552, 9, 64, 18)
const INK := Color("2a1a19")
const PALE := Color("553a30")
const RED := Color("9a1a12")


static func twice(on: Node2D, t: Texture2D, at: Vector2, tint := Color.WHITE) -> void:
	on.draw_texture_rect(t, Rect2(at.round(), t.get_size() * 2.0), false, tint)


# Words on wood and cloth. What stands on the paper goes to an ink layer (UI.ink_layer).
static func say(on: Node2D, text: String, at: Vector2, size: int, col: Color, w := -1.0, align := 0) -> void:
	on.draw_string(UI.hand(), at.round() + Vector2(1, 1), text, align as HorizontalAlignment, w, size + 3, Color(0.04, 0.02, 0.02, 0.8))
	on.draw_string(UI.hand(), at.round(), text, align as HorizontalAlignment, w, size + 3, col)


# Somebody, three times as large as painted, like people in the streets seen from half as far away.
static var _people := {}               # kept, or the picture is gone before it is drawn: [texture, the painted part]

static func person(on: Node2D, file: String, x: float, foot: float, left := false, shadow := true) -> void:
	if not _people.has(file):
		var pic: Texture2D = load(file)
		_people[file] = [pic, pic.get_image().get_used_rect()]
	var t: Texture2D = _people[file][0]
	var u: Rect2i = _people[file][1]
	var s := Vector2(u.size) * 3.0
	if shadow:
		on.draw_set_transform(Vector2(x, foot - 1), 0.0, Vector2(1.0, 0.16))
		for i in 6:                     # a soft pool, as in the streets
			on.draw_circle(Vector2.ZERO, s.x * 0.46 * (1.0 - i * 0.14), Color(0.03, 0.01, 0.01, 0.17))
		on.draw_set_transform(Vector2.ZERO)
	var r := Rect2(Vector2(x - s.x / 2.0, foot - s.y).round(), s)
	if left:                            # drawn the other way round
		on.draw_set_transform(Vector2(r.position.x * 2.0 + s.x, 0), 0.0, Vector2(-1, 1))
	on.draw_texture_rect_region(t, r, Rect2(u))
	on.draw_set_transform(Vector2.ZERO)


# Somebody behind a counter, seen from close by: placed by the top of their head, the counter hides the rest.
static func behind(on: Node2D, file: String, x: float, top: float, big: float) -> void:
	person(on, file, -999.0, 0.0, false, false)      # only to load the picture
	var u: Rect2i = _people[file][1]
	var s := Vector2(u.size) * big
	on.draw_texture_rect_region(_people[file][0], Rect2(Vector2(x - s.x / 2.0, top).round(), s), Rect2(u))


# The dark frame of every page.
static func box(on: Node2D, r: Rect2, edge: Color, lit := false) -> void:
	on.draw_rect(r, edge)
	on.draw_rect(r.grow(-1), LIT if lit else DARK)


# What somebody says: a dark box with a small point towards them.
static func speech(on: Node2D, lines: Array, at: Vector2, w: float, cols := [], point := 14.0) -> void:
	var r := Rect2(at, Vector2(w, lines.size() * 17.0 + 13.0))
	box(on, r, UI.BRONZE)
	for k in 5:
		on.draw_rect(Rect2(at + Vector2(-2 - k * 2, point + k), Vector2(2, 10 - k * 2)), UI.BRONZE if k > 3 else DARK)
	for k in lines.size():
		say(on, lines[k], at + Vector2(10, 20 + k * 17), 12, cols[k] if k < cols.size() else UI.PARCHMENT)


# One thing, standing at a point, its price below. tag: 0 plain, 1 red (needed), 2 pale (too dear). mark: a small arrow, or nothing.
static func goods(on: Node2D, at_: Vector2, icon: String, price: String, chosen: bool, tag := 0, tag_y := 3.0, mark := Color.TRANSPARENT, whose: Texture2D = null) -> void:
	var foot := at_.y
	var at := Vector2(at_.x - 28.0, foot - 54.0)
	var t := UI.icon(icon)
	for k in 3:                         # its shadow on the board
		on.draw_rect(Rect2(at.x + 6 + k * 4, foot - 2 + k * 2, 44 - k * 8, 2), Color(0.03, 0.01, 0.01, 0.55))
	if chosen:                          # an edge of light all round
		for d in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2)]:
			_flat(on, t, at + d)
	twice(on, t, at, Color(0.93, 0.86, 0.81) if tag != 2 else Color(0.55, 0.49, 0.47))
	if mark.a > 0.0:
		UI.draw_arrow_up(on, at + Vector2(60, 12), mark)
	if whose != null:                   # the face of whoever it belongs to
		var f := Rect2(at + Vector2(-5, 0), Vector2(32, 32))
		on.draw_rect(f.grow(1), INK)
		on.draw_rect(f, Color(0.2, 0.15, 0.13))
		on.draw_texture_rect(whose, f, false, Color.WHITE if chosen else Color(0.75, 0.7, 0.68))
	var g := Rect2(at_.x - 30.0, foot + tag_y, 60, 17)
	box(on, g, UI.GOLD if chosen else [UI.BRONZE.darkened(0.45), UI.BAD_COL.darkened(0.3), UI.BRONZE.darkened(0.6)][tag], chosen)
	UI.draw_text(on, price, g.position + Vector2(0, 12), 9, UI.GOLD if chosen and tag != 2 else [UI.PARCHMENT, UI.BAD_COL.lightened(0.25), UI.DIM][tag], 60, 1)


# The same picture in one colour.
static var _shapes := {}

static func _flat(on: Node2D, t: Texture2D, at: Vector2) -> void:
	if not _shapes.has(t):
		var i := t.get_image()
		if i.is_compressed():
			i.decompress()
		for y in i.get_height():
			for x in i.get_width():
				i.set_pixel(x, y, Color(UI.GOLD, 1.0 if i.get_pixel(x, y).a > 0.5 else 0.0))
		_shapes[t] = ImageTexture.create_from_image(i)
	twice(on, _shapes[t], at)


static func tab(on: Node2D, r: Rect2, text: String, chosen: bool) -> void:
	UI.draw_button(on, r, text, chosen)
	if chosen:
		on.draw_rect(Rect2(r.position + Vector2(0, r.size.y + 1), Vector2(r.size.x, 2)), UI.GOLD)


# The dark strip behind the tabs, the purse and the way out.
static func top(on: Node2D) -> void:
	on.draw_rect(Rect2(0, 0, 640, 36), Color(0.05, 0.038, 0.036, 0.92))
	UI.shade(on, Rect2(0, 36, 640, 10), 0.8, 0.0)


# Gold (and iron) at the top, and the way out.
static func purse(on: Node2D, gold: int, iron := -1) -> void:
	on.draw_texture(UI.icon("coin", true), Vector2(494 if iron < 0 else 446, 10))
	UI.draw_text(on, str(gold), Vector2(514 if iron < 0 else 465, 23), 11, UI.PARCHMENT)
	if iron >= 0:
		on.draw_texture(UI.icon("iron", true), Vector2(500, 10))
		UI.draw_text(on, str(iron), Vector2(519, 23), 11, UI.PARCHMENT)
	UI.draw_button(on, LEAVE, "Leave")


# "becomes": a small arrow between two numbers.
static func becomes(on: Node2D, at: Vector2) -> void:
	on.draw_rect(Rect2(at + Vector2(-4, 0), Vector2(10, 2)), UI.BRONZE)
	for k in 3:
		on.draw_rect(Rect2(at + Vector2(6 + k * 2, k * 2 - 4), Vector2(2, 10 - k * 4)), UI.BRONZE)
