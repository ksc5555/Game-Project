extends Node2D
# arrow: flies to one target. fireball: flies to a target, hurts everything
# near it. pierce: flies flat and hits every demon it passes.
# Art: assets/sprites/vfx (arrow.png, arrow_pierce.png, fireball strip).

const Cfg = preload("res://scripts/core/cfg.gd")
const ARROW := preload("res://assets/sprites/vfx/arrow.png")
const ARROW_PIERCE := preload("res://assets/sprites/vfx/arrow_pierce.png")

var main
var kind := "arrow"
var target = null
var target_pos := Vector2.ZERO
var dmg := 1.0
var radius := 0.0
var speed := 230.0
var dir := 1
var travelled := 0.0
var hit: Array = []
var sprite: Sprite2D
var _t := 0.0
var _fps := 12.0


############################################ Setup #############################################

func _ready() -> void:
	sprite = Sprite2D.new()
	sprite.centered = false
	if kind == "fireball":
		var v: Dictionary = Cfg.VFX.fireball
		sprite.texture = load(Cfg.VFX_DIR + "fireball.png")
		sprite.hframes = int(v.frames)
		sprite.offset = -Vector2(float(v.pivot[0]), float(v.pivot[1]))   # the fire's head sits on the position
		_fps = float(v.fps)
	else:
		sprite.texture = ARROW_PIERCE if kind == "pierce" else ARROW
		sprite.offset = Vector2(-22, -3)                                   # arrow tip on the position
	add_child(sprite)
	if kind == "pierce":
		rotation = 0.0 if dir > 0 else PI


############################################ Flight ############################################

func _process(dt: float) -> void:
	_t += dt
	if kind == "fireball":
		sprite.frame = int(_t * _fps) % sprite.hframes
	if kind == "pierce":
		var step := speed * dt
		position.x += dir * step
		travelled += step
		for d in main.demons_in(position.x, 7.0):
			if not hit.has(d):
				hit.append(d)
				d.take_damage(dmg)
				main.add_fx("hit", d.position + Vector2(0, -20), {})
		if travelled > 230.0:
			queue_free()
		return
	if target != null and is_instance_valid(target) and not target.dead:
		target_pos = target.position + Vector2(0, -20)
	var to := target_pos - position
	var st := speed * dt
	if to.length() <= st:
		_impact()
		return
	position += to.normalized() * st
	rotation = to.angle()


############################################ Impact ############################################

func _impact() -> void:
	if kind == "fireball":
		main.add_fx("fire_blast", target_pos, {})
		for d in main.demons_in(target_pos.x, radius):
			d.take_damage(dmg)
	elif target != null and is_instance_valid(target) and not target.dead:
		target.take_damage(dmg)
		main.add_fx("hit", target_pos, {})
	queue_free()
