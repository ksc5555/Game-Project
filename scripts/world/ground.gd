extends Node2D
# The tiled ground the lane is played on (demons come out of the portal, see portal.gd).
# Lives in the world, so the time-of-day world tint applies to it.

const Cfg = preload("res://scripts/core/cfg.gd")
var cam: Camera2D
var top: Texture2D = preload("res://assets/sprites/tiles/ground_top.png")
var fill: Texture2D = preload("res://assets/sprites/tiles/ground_fill.png")
var deep: Color


func _ready() -> void:
	var g := fill.get_image()
	deep = g.get_pixel(g.get_width() / 2, g.get_height() - 1).darkened(0.35)


func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	if cam == null:
		return
	var cx := cam.position.x
	var half := 380.0
	# Surface tiles (the earth starts at y = 0), fill tiles below, then solid dark.
	var t := float(Cfg.GROUND_TILE)
	var y0 := -float(Cfg.GROUND_SURFACE_ROW)
	var gx := floorf((cx - half) / t) * t
	while gx < cx + half:
		draw_texture(top, Vector2(gx, y0))
		for r in 3:
			draw_texture(fill, Vector2(gx, y0 + t * (r + 1)))
		gx += t
	draw_rect(Rect2(cx - half, y0 + t * 4, half * 2, 400), deep)
