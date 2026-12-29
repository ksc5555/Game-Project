extends RefCounted
# Shared look for every screen: dark panels in thin bronze filigree frames, a gothic title
# font, parchment text, slim framed bars. All art lives in assets/sprites/ui (drawn as pixel
# art, 9-sliced so any size works); colours and sizes are here so menus, the HUD and the
# character screen stay alike.

const UI_DIR := "res://assets/sprites/ui/"
const TITLE_FONT := preload("res://assets/fonts/unclaimed_gothic.ttf")
const FONT := preload("res://assets/fonts/unclaimed_hand.ttf")      # Almendra Bold with our figures, free under the OFL (unclaimed_hand_OFL.txt)
const GROW := 1                 # added to every size asked for

static func _font(top := 0, bottom := 0) -> FontVariation:
	var f: FontFile = FONT
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_ONE_QUARTER      # or the gaps between letters go uneven
	var v := FontVariation.new()
	v.base_font = f
	v.set_spacing(TextServer.SPACING_SPACE, 1)
	v.set_spacing(TextServer.SPACING_TOP, top)
	v.set_spacing(TextServer.SPACING_BOTTOM, bottom)
	return v


# The font of everything but the large titles.
static var _body: FontVariation

static func body() -> FontVariation:
	if _body == null:
		_body = _font(3, 2)
	return _body


# What is written on paper: the quest book and the board.
static var _hand: FontVariation

static func hand() -> Font:
	if _hand == null:
		_hand = _font()
	return _hand


# A layer for words that soak into the paper (ink.gdshader). list = [[words, at, size, colour, width, align]], filled anew
# whenever the page below is painted.
static func ink_layer(over: Node2D, list: Array) -> Node2D:
	var n := Node2D.new()
	n.material = ShaderMaterial.new()
	n.material.shader = preload("res://scripts/ui/ink.gdshader")
	n.draw.connect(func():
		for l in list:
			n.draw_string(hand(), l[1], l[0], l[5], l[4], l[2], l[3]))
	over.add_child(n)
	return n


########################################### Colours ############################################
const PARCHMENT := Color(0.86, 0.78, 0.64)     # body text
const GOLD := Color(0.88, 0.74, 0.5)           # titles, selected rows, numbers
const DIM := Color(0.6, 0.55, 0.48)            # footers, hints, disabled
const BRONZE := Color(0.5, 0.37, 0.26)
const EDGE := Color(0.29, 0.225, 0.175)        # frames: seen, but behind everything else
const TRAY := Color(0.05, 0.04, 0.04)          # the dark the bottom panels lie on
const HP_COL := Color(0.62, 0.13, 0.11)
const MANA_COL := Color(0.18, 0.32, 0.58)
const STAM_COL := Color(0.3, 0.5, 0.22)
const FAITH_COL := Color(0.78, 0.58, 0.2)       # candle gold
const QI_COL := Color(0.17, 0.47, 0.42)         # deep jade, as quiet as the others
const POOLS := {"Stamina": STAM_COL, "Mana": MANA_COL, "Faith": FAITH_COL, "Qi": QI_COL}      # what a class draws on -> its bar


######################################### Style Boxes ##########################################
# A 9-slice texture box: `margin` px of each edge stay crisp, the middle stretches.
static func box(file: String, margin: int, pad: float) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(UI_DIR + file)
	sb.set_texture_margin_all(margin)
	sb.set_content_margin_all(pad)
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	return sb


static func panel_box(pad: float = 12.0) -> StyleBoxTexture:
	return box("frame.png", 8, pad)


############################################ Labels ############################################
static func label(text: String, size: int, col: Color, title: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	if title:
		l.add_theme_font_override("font", TITLE_FONT)
	else:
		l.add_theme_font_override("font", body())
	l.add_theme_font_size_override("font_size", size if title else size + GROW)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 3 if title else 2)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.02, 0.95 if title else 0.7))
	if not title:                   # the font leaves a lot of air between lines
		l.add_theme_constant_override("line_spacing", -3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# The ornament that sits centred on the top edge of a panel.
static func crest() -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(UI_DIR + "crest.png")
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func divider(width: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(UI_DIR + "divider.png")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.custom_minimum_size = Vector2(width, 5)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


########################################### Sheets #############################################
# One colour over the whole screen, added to `on`. It never catches the mouse.
static func veil(on: Node, col: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = col
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	on.add_child(r)
	return r


# Where a sheet of `size` starts, so that it stands in the middle of the screen.
static func centred(on: Node, size: Vector2) -> Vector2:
	return ((on.get_viewport().get_visible_rect().size - size) / 2.0).round()


# The same, and it stays there when the window changes its size (full screen on or off).
static func keep_centred(on: Node, sheet: Node, size: Vector2) -> void:
	var put := func(): sheet.position = centred(on, size)
	var view := on.get_viewport()
	put.call()
	view.size_changed.connect(put)
	on.tree_exiting.connect(func(): view.size_changed.disconnect(put), CONNECT_ONE_SHOT)


# A soft round light: two or three colours from the middle to the edge.
static func round_light(colors: Array, size := 128) -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray(colors)
	g.offsets = PackedFloat32Array([0.0, 1.0] if colors.size() == 2 else [0.0, 0.45, 1.0])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = size
	t.height = size
	return t


####################################### Small Pictures #########################################
const XP_COL := Color(0.8, 0.68, 0.46)        # experience: the pale gold of a new level
const STRESS_COL := Color(0.62, 0.3, 0.2)
const GOOD_COL := Color(0.62, 0.8, 0.42)
const BAD_COL := Color(0.9, 0.36, 0.28)

# Kept here once loaded: a picture nobody holds on to is gone before it is drawn.
static var _icons := {}

static func icon(name: String, small := false) -> Texture2D:
	var k := name + ("_s" if small else "")
	if not _icons.has(k):
		_icons[k] = load(UI_DIR + "icons/%s.png" % k)
	return _icons[k]


# Head and shoulders of whoever `file` shows (cut by Race Sprites/_tier1_tools/portraits.py), or null.
static var _faces := {}

static func portrait(file: String) -> Texture2D:
	if not _faces.has(file):
		var p := "res://assets/sprites/characters/portraits/" + file.get_file()
		_faces[file] = load(p) if file != "" and ResourceLoader.exists(p) else null
	return _faces[file]


######################################## Drawing By Hand #######################################
# For everything that draws itself in _draw(): one dark panel, one bar, one line of text.

static func draw_panel(on: CanvasItem, r: Rect2, edge := EDGE, fill := Color(0.075, 0.062, 0.06, 0.96)) -> void:
	on.draw_rect(r.grow(1), Color(0.02, 0.015, 0.015, 0.95))
	on.draw_rect(r, edge)
	on.draw_rect(r.grow(-1), fill)
	on.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), Color(1, 0.9, 0.75, 0.07))


# "Go on" with a small arrow, at the foot of a box. A tap or Enter does it.
static func draw_go_on(on: CanvasItem, at: Vector2) -> void:
	draw_text(on, "Go on", at, 9, GOLD)
	var p := at + Vector2(text_w("Go on", 9) + 5.0, -7.0)
	on.draw_colored_polygon(PackedVector2Array([p, p + Vector2(5, 3.5), p + Vector2(0, 7)]), GOLD)


static func draw_button(on: CanvasItem, r: Rect2, text: String, lit := false) -> void:
	draw_panel(on, r, GOLD if lit else EDGE, Color(0.19, 0.135, 0.095) if lit else Color(0.075, 0.062, 0.06))
	draw_text(on, text, r.position + Vector2(0, r.size.y / 2.0 + 4.0), 10, GOLD if lit else PARCHMENT, r.size.x, 1)


# The bottom of the screen: no frame, the picture just sinks into the dark. y = where it is fully dark.
static func draw_tray(on: CanvasItem, y: float, x0 := 0.0, x1 := 640.0) -> void:
	shade(on, Rect2(x0, y - 12.0, x1 - x0, 12.0), 0.0, 1.0)
	on.draw_rect(Rect2(x0, y, x1 - x0, 400.0), TRAY)


# A soft shadow from alpha a (top) to alpha b (bottom).
static func shade(on: CanvasItem, r: Rect2, a: float, b: float) -> void:
	var top := Color(TRAY, a)
	var low := Color(TRAY, b)
	on.draw_polygon(PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]), PackedColorArray([top, top, low, low]))


# Experience: the bar with its words above it, wherever a person is shown.
static func draw_xp(on: CanvasItem, at: Vector2, wide: float, part: float, words: String, next: String) -> void:
	draw_text(on, next, at + Vector2(0, -4), 8, PARCHMENT)
	draw_text(on, words, at + Vector2(0, -4), 8, GOLD, wide, 2)
	draw_bar(on, at, Vector2(wide, 5), part, XP_COL)


static func draw_bar(on: CanvasItem, at: Vector2, size: Vector2, part: float, col: Color) -> void:
	on.draw_rect(Rect2(at - Vector2.ONE, size + Vector2(2, 2)), Color(0.02, 0.015, 0.015))
	on.draw_rect(Rect2(at, size), Color(0.16, 0.13, 0.12))
	var w := roundf(size.x * clampf(part, 0.0, 1.0))
	if part > 0.0:
		w = maxf(1.0, w)
	on.draw_rect(Rect2(at, Vector2(w, size.y)), col)
	if size.y >= 4.0:
		on.draw_rect(Rect2(at, Vector2(w, 1)), col.lightened(0.25))
	if size.y >= 3.0 and col == FAITH_COL:
		for x in range(5, int(w), 6):   # strung like prayer beads
			on.draw_rect(Rect2(at + Vector2(x, 0), Vector2(1, size.y)), col.darkened(0.45))


# The colour of a class's power, by its name (Stamina, Mana, Faith, Qi).
static func pool_col(pool_name: String) -> Color:
	return POOLS.get(pool_name, MANA_COL)


# A gold arrow with a dark edge, pointing up: the way on.
static func arrow() -> Node2D:
	var n := Node2D.new()
	for k in 2:
		var a := Polygon2D.new()
		var g := 2.0 if k == 0 else 0.0
		a.polygon = PackedVector2Array([Vector2(0, -8.0 - g * 1.4), Vector2(8.0 + g * 1.4, 5.0 + g), Vector2(0, 1.5 + g), Vector2(-8.0 - g * 1.4, 5.0 + g)])
		a.color = Color(0.07, 0.05, 0.05, 0.9) if k == 0 else GOLD
		n.add_child(a)
	return n


# A small arrow pointing up, 7 wide and 8 high; at = the middle of its tip.
static func draw_arrow_up(on: CanvasItem, at: Vector2, col: Color) -> void:
	for i in 4:
		on.draw_rect(Rect2(at + Vector2(-i, i), Vector2(i * 2 + 1, 1)), col)
	on.draw_rect(Rect2(at + Vector2(-1, 4), Vector2(3, 4)), col)


# y = the baseline. align: 0 left, 1 centre, 2 right (needs w).
static func draw_text(on: CanvasItem, text: String, at: Vector2, size: int, col: Color, w := -1.0, align := 0) -> void:
	var f := body()
	size += GROW
	on.draw_string_outline(f, at, text, align as HorizontalAlignment, w, size, 2, Color(0.03, 0.02, 0.02, 0.7))
	on.draw_string(f, at, text, align as HorizontalAlignment, w, size, col)


# The first letter large, the rest as it is.
static func cap(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


static func text_w(text: String, size: int) -> float:
	return body().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size + GROW).x


# Words broken into lines that fit.
static func wrap(text: String, size: int, w: float, by_hand := false) -> Array:
	var out: Array = []
	var line := ""
	for word in text.split(" "):
		var longer := word if line == "" else line + " " + word
		var long: float = hand().get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x if by_hand else text_w(longer, size)
		if line != "" and long > w:
			out.append(line)
			line = word
		else:
			line = longer
	out.append(line)
	return out
