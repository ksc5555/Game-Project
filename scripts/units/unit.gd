extends Node2D
# Base for everything that walks: player, party, garrison, builders, demons.
# Animated sheets (anim:<name>) play walk/idle/attack/block/hurt/death rows.
# Still-frame units fake motion in code (walk bob, attack lunge, topple on death).

const Cfg = preload("res://scripts/core/cfg.gd")
const FLASH = preload("res://assets/shaders/flash.gdshader")

var main
var hp := 10.0
var max_hp := 10.0
var speed := 40.0
var facing := 1
var dead := false
var targetable := true
var elevated := false           # standing on a tower: melee can't reach
var free_on_death := true
var moving := false
var stun_t := 0.0
var slow_t := 0.0
var base_tint := Color.WHITE
var sprite: Sprite2D
var sprite_h := 40.0
var _flash := 0.0
var _lunge := 0.0
var _walk_t := 0.0
# Animated sheets (Cfg.ANIM_CELL px cells; rows per Cfg.ANIMS: walk, attack, block, idle, hurt, death)
var animated := false
var _anim_t := 0.0
var _idle_t := 0.0
var _atk_anim := -1.0
var _hit_anim := 0.0
var blocking := false
var _block_p := 0.0             # 0 = guard down, 1 = fully raised (see Cfg.BLOCK_RAISE)
var _block_hit := 0.0           # time left on the blocked-blow jolt frame


########################################### Sprites ############################################

func init_sprite(tex_name: String) -> void:
	if tex_name.begins_with("anim:"):
		init_anim(tex_name.substr(5))
		return
	sprite = Sprite2D.new()
	var tex: Texture2D = load("res://assets/sprites/characters/stills/%s.png" % tex_name)
	sprite.texture = tex
	sprite.centered = false
	sprite_h = float(tex.get_height())
	# Origin at the feet, so position.y = 0 means "standing on the ground".
	sprite.offset = Vector2(-tex.get_width() / 2.0, -sprite_h)
	var mat := ShaderMaterial.new()
	mat.shader = FLASH
	sprite.material = mat
	add_child(sprite)


func init_anim(sheet: String) -> void:
	animated = true
	anim = Cfg.anim_def(sheet)
	sprite = Sprite2D.new()
	sprite.texture = load(anim.file)
	sprite.centered = false
	sprite.hframes = anim.cols
	sprite.vframes = anim.rows
	var cell: int = anim.get("cell", Cfg.ANIM_CELL)
	var feet: int = anim.get("feet", Cfg.ANIM_FEET)
	# Origin at the feet, so position.y = 0 means "standing on the ground".
	sprite.offset = Vector2(-cell / 2.0, -(feet + 1))
	sprite_h = float(anim.get("height", 48))
	var mat := ShaderMaterial.new()
	mat.shader = FLASH
	sprite.material = mat
	add_child(sprite)


var anim: Dictionary
var _atk_len := 0.5
var _death_tw: Tween
const HURT_TIME := 0.2


# Play the attack row once, stretched or squeezed to last `secs` seconds.
########################################## Animation ###########################################

func play_attack(secs: float = 0.5) -> void:
	if animated:
		_atk_anim = 0.0
		_atk_len = secs
	else:
		lunge()


# Seconds into an attack of length `secs` at which the impact frame (Cfg.ATTACK_IMPACT) starts.
func impact_delay(secs: float) -> float:
	if not animated:
		return secs * 0.4
	var d: Array = anim.attack[1]
	var total := 0.0
	var pre := 0.0
	for i in d.size():
		total += float(d[i])
		if i < Cfg.ATTACK_IMPACT:
			pre += float(d[i])
	return secs * pre / maxf(1.0, total)


func _cell(row: int, col: int) -> int:
	return row * int(anim.cols) + col


func _anim_frame(dt: float) -> int:
	if _atk_anim >= 0.0:
		_atk_anim += dt
		if _atk_anim < _atk_len:
			var d: Array = anim.attack[1]
			var total := 0.0
			for v in d:
				total += float(v)
			var t := _atk_anim / _atk_len * total
			var acc := 0.0
			for i in d.size():
				acc += float(d[i])
				if t < acc:
					return _cell(anim.attack[0], i)
			return _cell(anim.attack[0], d.size() - 1)
		_atk_anim = -1.0
	var brow: int = anim.get("block", -1)
	if brow >= 0:
		# Guard rises through frames 0-1-2, holds 2, jolts to 3 on a blocked blow, lowers 2-1-0.
		if blocking:
			_block_p = minf(1.0, _block_p + dt / Cfg.BLOCK_RAISE)
		else:
			_block_p = maxf(0.0, _block_p - dt / Cfg.BLOCK_LOWER)
		_block_hit = maxf(0.0, _block_hit - dt)
		if _block_p > 0.0:
			if blocking and _block_p >= 1.0 and _block_hit > 0.0:
				return _cell(brow, 3)
			return _cell(brow, clampi(int(ceilf(_block_p * 2.0)), 0, 2))
	if _hit_anim > 0.0:
		if anim.has("hurt"):
			var h: Array = anim.hurt
			var hi := int((HURT_TIME - _hit_anim) / float(h[2]))
			return _cell(h[0], clampi(hi, 0, int(h[1]) - 1))
		if brow >= 0:
			return _cell(brow, 3)
	if moving:
		_idle_t = 0.0
		_anim_t += dt
		var w: Array = anim.walk
		return _cell(w[0], int(_anim_t / float(w[2])) % int(w[1]))
	_anim_t = 0.0
	if anim.has("idle"):
		_idle_t += dt
		var i: Array = anim.idle
		return _cell(i[0], int(_idle_t / float(i[2])) % int(i[1]))
	return _cell(anim.walk[0], 0)


func tick_visual(dt: float) -> void:
	_flash = maxf(0.0, _flash - dt)
	_lunge = maxf(0.0, _lunge - dt)
	slow_t = maxf(0.0, slow_t - dt)
	(sprite.material as ShaderMaterial).set_shader_parameter("flash", 1.0 if _flash > 0.0 else 0.0)
	if moving:
		_walk_t += dt * 13.0
	else:
		_walk_t = 0.0
	_hit_anim = maxf(0.0, _hit_anim - dt)
	if animated:
		sprite.frame = _anim_frame(dt)
		sprite.position = Vector2(facing * _attack_shift(), 0.0)
	else:
		sprite.position = Vector2(facing * 3.0 * (_lunge / 0.12), -absf(sin(_walk_t)) * 1.5)
	sprite.flip_h = facing < 0      # all source sprites face right
	sprite.modulate = base_tint.lerp(Color(0.55, 0.75, 1.0), 0.6) if slow_t > 0.0 else base_tint


# Body motion under the attack frames: ease back during the wind-up, snap forward on the
# impact frame, then settle home over the follow-through. Whole pixels so the art stays crisp.
func _attack_shift() -> float:
	if _atk_anim < 0.0 or not Cfg.ATTACK_MOTION.has(anim.get("motion", "")):
		return 0.0
	var m: Array = Cfg.ATTACK_MOTION[anim.motion]
	var d: Array = anim.attack[1]
	var total := 0.0
	var pre := 0.0
	for i in d.size():
		total += float(d[i])
		if i < Cfg.ATTACK_IMPACT:
			pre += float(d[i])
	var t := clampf(_atk_anim / _atk_len, 0.0, 1.0) * total
	var x := 0.0
	if t < pre:
		var k := t / pre
		x = -float(m[0]) * smoothstep(0.0, 0.6, k)
		x = lerpf(x, float(m[1]), smoothstep(0.75, 1.0, k))     # the lunge starts just before the blow
	else:
		var k := (t - pre) / maxf(1.0, total - pre)
		x = float(m[1]) * pow(1.0 - k, 2.0)
	return roundf(x)


########################################### Movement ###########################################

func speed_mult() -> float:
	return 0.5 if slow_t > 0.0 else 1.0


func lunge() -> void:
	_lunge = 0.12


################################## Damage, Healing and Death ###################################

func take_damage(amount: float, silent: bool = false) -> void:
	if dead:
		return
	if blocking:
		amount *= 1.0 - Cfg.BLOCK_REDUCTION
		silent = true          # a blocked blow: the shield/guard takes it, no hit tint or recoil
		_block_hit = Cfg.BLOCK_HIT
	hp -= amount
	if not silent:
		_flash = 0.1
		if animated and _atk_anim < 0.0:
			_hit_anim = HURT_TIME
	queue_redraw()
	if hp <= 0.0:
		die()


func heal(amount: float) -> void:
	if dead or hp >= max_hp:
		return
	hp = minf(max_hp, hp + amount)
	queue_redraw()
	main.add_fx("heal", position + Vector2(0, -sprite_h * 0.6), {})


func knockback(dx: float) -> void:
	position.x = clampf(position.x + dx, Cfg.WORLD_LEFT, Cfg.SPAWN_X)


func die() -> void:
	if dead:
		return
	dead = true
	hp = 0.0
	moving = false
	queue_redraw()
	_on_death()
	var tw := create_tween()
	_death_tw = tw
	if animated and anim.has("death"):
		# Play the death row once, hold the last frame on the ground, then fade.
		var d: Array = anim.death
		_atk_anim = -1.0
		_hit_anim = 0.0
		sprite.material.set_shader_parameter("flash", 0.0)
		sprite.flip_h = facing < 0
		var n := int(d[1])
		tw.tween_method(func(i: int): sprite.frame = _cell(d[0], i), 0, n - 1, float(d[2]) * n)
		tw.tween_interval(Cfg.DEATH_LINGER)
		tw.tween_property(self, "modulate:a", 0.0, 0.6)
	else:
		tw.tween_property(sprite, "rotation", -facing * PI / 2.0, 0.25)
		tw.parallel().tween_property(self, "modulate:a", 0.0, 0.5)
	if free_on_death:
		tw.tween_callback(queue_free)
	else:
		tw.tween_callback(func(): visible = false)


func revive(at_x: float) -> void:
	if _death_tw and _death_tw.is_valid():
		_death_tw.kill()
	dead = false
	hp = max_hp
	visible = true
	modulate.a = 1.0
	sprite.rotation = 0.0
	position = Vector2(at_x, 0.0)
	queue_redraw()


func _on_death() -> void:
	pass


########################################## Health Bar ##########################################

func _draw() -> void:
	if dead or hp >= max_hp:
		return
	var w := 14.0
	var y := -sprite_h - 5.0
	draw_rect(Rect2(-w / 2.0 - 1.0, y - 1.0, w + 2.0, 4.0), Color(0, 0, 0, 0.7))
	draw_rect(Rect2(-w / 2.0, y, w * clampf(hp / max_hp, 0.0, 1.0), 2.0), _bar_color())


func _bar_color() -> Color:
	return Color(0.45, 0.85, 0.4)
