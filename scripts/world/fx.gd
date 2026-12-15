extends Node2D
# Short-lived effects. Kinds listed in Cfg.VFX play a pixel-art strip from
# assets/sprites/vfx; "text" and "burst" (building dust) are drawn in code.

const Cfg = preload("res://scripts/core/cfg.gd")

var kind := "burst"
var t := 0.0
var life := 0.3
var radius := 10.0
var color := Color.WHITE
var text := ""
var dir := 1
var sprite: Sprite2D
var fps := 12.0


############################################ Setup #############################################

func _ready() -> void:
	if Cfg.VFX.has(kind):
		var v: Dictionary = Cfg.VFX[kind]
		sprite = Sprite2D.new()
		sprite.texture = load(Cfg.VFX_DIR + kind + ".png")
		sprite.centered = false
		sprite.hframes = int(v.frames)
		var w := float(sprite.texture.get_width()) / float(v.frames)
		var px := float(v.pivot[0])
		sprite.flip_h = dir < 0
		sprite.offset = Vector2(-(w - 1.0 - px) if dir < 0 else -px, -float(v.pivot[1]))
		fps = float(v.fps)
		life = float(v.frames) / fps
		add_child(sprite)


########################################### Playback ###########################################

func _process(dt: float) -> void:
	t += dt
	if sprite != null:
		sprite.frame = mini(int(t * fps), sprite.hframes - 1)
	elif kind == "text":
		position.y -= 16.0 * dt
	if t >= life:
		queue_free()
	if sprite == null:
		queue_redraw()


func _draw() -> void:
	if sprite != null:
		return
	var k := clampf(t / life, 0.0, 1.0)
	var a := 1.0 - k
	match kind:
		"burst":
			draw_arc(Vector2.ZERO, radius * (0.3 + 0.7 * k), 0.0, TAU, 20, Color(color.r, color.g, color.b, a), 1.5)
			draw_circle(Vector2.ZERO, radius * 0.5 * (1.0 - k), Color(color.r, color.g, color.b, a * 0.5))
		"text":
			draw_string(ThemeDB.fallback_font, Vector2(-40, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 80, 6, Color(color.r, color.g, color.b, a))
