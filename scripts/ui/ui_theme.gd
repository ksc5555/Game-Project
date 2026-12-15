extends RefCounted
# Shared look for every screen: dark panels in thin bronze filigree frames, a gothic title
# font, parchment text, slim framed bars. All art lives in assets/sprites/ui (drawn as pixel
# art, 9-sliced so any size works); colours and sizes are here so menus, the HUD and the
# character screen stay alike.

const UI_DIR := "res://assets/sprites/ui/"
const TITLE_FONT := preload("res://assets/fonts/demonwar_gothic.ttf")

########################################### Colours ############################################
const PARCHMENT := Color(0.86, 0.78, 0.64)     # body text
const GOLD := Color(0.93, 0.78, 0.52)          # titles, selected rows, numbers
const DIM := Color(0.6, 0.55, 0.48)            # footers, hints, disabled
const BRONZE := Color(0.59, 0.42, 0.27)
const HP_COL := Color(0.62, 0.13, 0.11)
const MANA_COL := Color(0.18, 0.32, 0.58)
const STAM_COL := Color(0.3, 0.5, 0.22)
const BAR_BACK := Color(0.07, 0.06, 0.06, 0.95)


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


static func thin_box(pad: float = 4.0) -> StyleBoxTexture:
	return box("frame_thin.png", 4, pad)


static func button_box(hi: bool) -> StyleBoxTexture:
	var sb := box("button_hi.png" if hi else "button.png", 5, 4.0)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	return sb


static func banner_box() -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(UI_DIR + "banner.png")
	sb.texture_margin_left = 16
	sb.texture_margin_right = 16
	sb.texture_margin_top = 3
	sb.texture_margin_bottom = 3
	sb.content_margin_left = 28.0
	sb.content_margin_right = 28.0
	sb.content_margin_top = 3.0
	sb.content_margin_bottom = 3.0
	return sb


############################################ Labels ############################################
static func label(text: String, size: int, col: Color, title: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	if title:
		l.add_theme_font_override("font", TITLE_FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 3)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.02, 0.95))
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
