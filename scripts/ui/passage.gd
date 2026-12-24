extends CanvasLayer
# How one walkable screen becomes the next, so the places feel joined:
#   slide()  along a street or road: the old screen is pushed out while the new one follows it,
#            with the shadow of the houses between them
#   into()   through a door: the leader steps in, the camera follows, and it gets dark
# Both screens stay alive until it is over; the old one takes no more input.

const Sound = preload("res://scripts/core/sound.gd")
const SLIDE := 0.7                  # seconds
const DOOR := 0.6
const SEAM := 150.0                 # px of shadow between two screens

var tw: Tween                       # while one screen pushes the other out
var old


static func slide(main: Node, old: CanvasLayer, new: CanvasLayer, dir: int) -> void:
	var p = load("res://scripts/ui/passage.gd").new()
	p.layer = 3
	main.add_child(p)
	var full: Vector2 = p.get_viewport().get_visible_rect().size
	var black := Color(0.03, 0.02, 0.03)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.42, 0.58, 1.0])
	g.colors = PackedColorArray([Color(black, 0.0), black, black, Color(black, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = int(SEAM)
	gt.height = 4
	var seam := TextureRect.new()
	seam.texture = gt
	seam.stretch_mode = TextureRect.STRETCH_SCALE
	seam.size = Vector2(SEAM, full.y)
	seam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(seam)
	var put := func(k: float) -> void:
		old.offset.x = roundf(-full.x * dir * k)
		new.offset.x = old.offset.x + full.x * dir
		seam.position.x = maxf(old.offset.x, new.offset.x) - SEAM / 2.0
	put.call(0.0)
	old.process_mode = Node.PROCESS_MODE_DISABLED
	var slide_: Tween = p.create_tween()
	slide_.tween_method(put, 0.0, 1.0, SLIDE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	slide_.tween_callback(old.queue_free)
	slide_.tween_callback(p.queue_free)
	p.tw = slide_
	p.old = old
	new.tree_exiting.connect(p.stop)


# The new screen is gone already (a saved game was loaded): nothing left to move.
func stop() -> void:
	tw.kill()
	if is_instance_valid(old):
		old.queue_free()
	queue_free()


# door: where it is on the screen. then: opens the next screen.
static func into(old: CanvasLayer, leader: Node2D, door: Vector2, then: Callable) -> void:
	Sound.door()
	var dark := ColorRect.new()
	dark.color = Color(0, 0, 0, 0)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	old.add_child(dark)
	var closer := func(k: float) -> void:
		old.scale = Vector2.ONE * (1.0 + 0.5 * k)
		old.offset = door * (1.0 - old.scale.x)
	var tw := old.create_tween()
	tw.tween_method(closer, 0.0, 1.0, DOOR).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(leader, "position:y", leader.position.y - 18.0, DOOR * 0.7)
	tw.parallel().tween_method(leader.step, 0.0, 5.0, DOOR * 0.7)
	tw.parallel().tween_property(dark, "color:a", 1.0, DOOR * 0.8).set_delay(DOOR * 0.2)
	tw.tween_callback(then)
