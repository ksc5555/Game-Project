extends Node2D
# One landscape layer of the backdrop: repeated sideways (every other copy
# mirrored so the edges always match), scrolled slower than the world.

var tex: Texture2D
var cam: Camera2D
var parallax := 0.5      # 0 = moves with the world, 1 = stuck to the camera
var bottom := 0.0        # world y of the layer's bottom edge
var drift := 0.0         # pixels per second it slides on its own (clouds)
var _t := 0.0


func _process(dt: float) -> void:
	_t += dt
	queue_redraw()


func _draw() -> void:
	if cam == null or tex == null:
		return
	var cx := cam.position.x
	var half := 380.0
	var w := float(tex.get_width())
	var h := float(tex.get_height())
	var shift := cx * parallax + _t * drift
	var i := floorf((cx - half - shift) / w)
	while i * w + shift < cx + half:
		var x := roundf(i * w + shift)
		if int(i) % 2 != 0:
			draw_set_transform(Vector2(x + w, bottom - h), 0.0, Vector2(-1, 1))
			draw_texture(tex, Vector2.ZERO)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_texture(tex, Vector2(x, bottom - h))
		i += 1.0
