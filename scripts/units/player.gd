extends "res://scripts/units/unit.gd"
# The leader. A/D move, Shift sprint, Space attack (hold to keep swinging), S block.
# The class picked at character creation decides the kit (sprite) and how Space attacks:
# melee classes hit what is in front, the ranger shoots, the mage throws fire, the
# priest smites (or heals a wounded ally when no demon is in reach).

var atk_t := 0.0
var respawn_t := 0.0
var hurt_t := 0.0
var hit_t := -1.0
var injuries: Array = []
var cls := "warrior"
var hero_name := ""
var stats: Dictionary = {}
# Stamina and mana (Cfg.STAMINA / Cfg.MANA): spent by attacking, sprinting and blocking.
var stamina := 100.0
var max_stamina := 100.0
var mana := 0.0
var max_mana := 0.0             # 0 = this class has no mana bar
var _stam_wait := 0.0           # seconds until stamina starts refilling
var _mana_wait := 0.0
var guard_broken := 0.0         # seconds the guard can't be raised after it broke
var winded := 0.0               # brief flash on the bars when you try to act with too little


####################################### Setup and Class ########################################

func setup(main_, hero: Dictionary) -> void:
	main = main_
	free_on_death = false
	add_to_group("allies")
	set_hero(hero)


# Apply (or re-apply) the look and class from character creation.
func set_hero(hero: Dictionary) -> void:
	cls = str(hero.get("cls", "warrior"))
	stats = Cfg.PLAYER.duplicate()
	stats.merge(Cfg.CLASSES[cls], true)
	max_hp = float(stats.hp)
	hp = max_hp
	max_stamina = float(Cfg.STAMINA.max)
	stamina = max_stamina
	max_mana = float(Cfg.MANA.max) if Cfg.ATTACK_MANA.has(cls) else 0.0
	mana = max_mana
	if sprite != null:
		sprite.queue_free()
		sprite = null
	hero_name = str(hero.get("name", Cfg.DEFAULT_NAMES.get(str(hero.get("sex", "m")), "Aldric")))
	init_sprite("anim:" + Cfg.human_key(cls, str(hero.get("sex", "m")), str(hero.get("preset", "light")), true))
	queue_redraw()


##################################### Movement and Attacks #####################################

func _process(dt: float) -> void:
	if dead:
		respawn_t -= dt
		if respawn_t <= 0.0 and not main.game_over:
			revive(main.respawn_x())
		return
	tick_visual(dt)
	if main.game_over or main.dialogue.talking or main.prologue.stage == "create":
		moving = false
		blocking = false
		return
	var d := stats
	atk_t = maxf(0.0, atk_t - dt)
	hurt_t = maxf(0.0, hurt_t - dt)
	if hurt_t <= 0.0 and hp < max_hp:
		hp = minf(max_hp, hp + float(d.regen) * dt)
		queue_redraw()

	_tick_resources(dt)
	guard_broken = maxf(0.0, guard_broken - dt)
	blocking = Input.is_action_pressed("block") and guard_broken <= 0.0
	var dir := 0.0 if blocking else Input.get_axis("move_left", "move_right")
	moving = absf(dir) > 0.1
	if moving:
		facing = 1 if dir > 0.0 else -1
		var sprinting: bool = Input.is_action_pressed("sprint") and stamina > 0.0
		if sprinting:
			_spend_stamina(float(Cfg.STAMINA.sprint) * dt)
		var sp: float = (d.sprint if sprinting else d.walk) * (0.75 if "leg" in injuries else 1.0)
		position.x = clampf(position.x + dir * sp * dt, Cfg.WORLD_LEFT + 10.0, Cfg.WORLD_RIGHT - 10.0)

	if Input.is_action_pressed("attack") and atk_t <= 0.0 and not blocking and _pay_attack():
		atk_t = d.atk_cd
		play_attack(d.atk_cd)
		hit_t = impact_delay(float(d.atk_cd))      # the blow lands on the attack's impact frame
	if hit_t >= 0.0:
		hit_t -= dt
		if hit_t < 0.0:
			_strike(d)


####################################### Stamina and Mana #######################################

func _tick_resources(dt: float) -> void:
	winded = maxf(0.0, winded - dt)
	_stam_wait -= dt
	if _stam_wait <= 0.0:
		stamina = minf(max_stamina, stamina + float(Cfg.STAMINA.regen) * dt)
	if max_mana > 0.0:
		_mana_wait -= dt
		if _mana_wait <= 0.0:
			mana = minf(max_mana, mana + float(Cfg.MANA.regen) * dt)


func _spend_stamina(n: float) -> void:
	stamina = maxf(0.0, stamina - n)
	_stam_wait = float(Cfg.STAMINA.delay)


# Pay for one attack: mana for casters, stamina for everyone else. False = too tired.
func _pay_attack() -> bool:
	if Cfg.ATTACK_MANA.has(cls):
		var c: float = Cfg.ATTACK_MANA[cls]
		if mana < c:
			winded = 0.4
			return false
		mana -= c
		_mana_wait = float(Cfg.MANA.delay)
		return true
	var s: float = Cfg.ATTACK_STAMINA.get(cls, 15.0)
	if stamina < s * 0.5:            # a last swing is allowed on a nearly empty bar
		winded = 0.4
		return false
	_spend_stamina(s)
	return true


########################################### Striking ###########################################

# The nearest demon ahead of you (a little forgiveness behind) within range.
func _target_ahead(rng: float):
	var best = null
	var best_d := rng
	for e in main.demons_in(position.x, rng):
		var ahead: float = (e.position.x - position.x) * facing
		if ahead >= -6.0 and ahead < best_d:
			best = e
			best_d = ahead
	return best


func _strike(d: Dictionary) -> void:
	var mult := 0.75 if "arm" in injuries else 1.0
	var muzzle := position + Vector2(facing * 8.0, -sprite_h * 0.55)
	match str(d.kind):
		"melee":
			# the swing is in the attack animation itself; only a small spark where a blow lands
			var hits := 0
			for e in main.demons_in(position.x, d.atk_range):
				# Only what is in front of the weapon (with a little forgiveness).
				if hits < int(d.max_hits) and (e.position.x - position.x) * facing >= -6.0:
					hits += 1
					e.take_damage(float(d.dmg) * mult)
					e.knockback(facing * float(d.knock))
					main.add_fx("hit", e.position + Vector2(0, -22), {})
			if hits > 0:
				var imp: Dictionary = Cfg.IMPACT.player
				main.impact(float(imp.stop), float(imp.shake))
		"arrow":
			var t = _target_ahead(d.atk_range)
			if t != null:
				main.shoot("arrow", muzzle, t, float(d.dmg) * mult, {"speed": 260.0})
			else:
				main.shoot("pierce", muzzle, null, float(d.dmg) * mult, {"dir": facing})
		"fireball":
			var t2 = _target_ahead(d.atk_range)
			var to: Vector2 = t2.position + Vector2(0, -18) if t2 != null else position + Vector2(facing * 120.0, -18.0)
			main.shoot("fireball", muzzle, t2, float(d.dmg) * mult, {"radius": d.radius, "to": to})
		"smite":
			var t3 = _target_ahead(d.atk_range)
			if t3 != null:
				main.add_fx("smite", t3.position, {})
				t3.take_damage(float(d.dmg) * mult)
			else:
				var a = main.most_wounded_ally(position.x, 90.0)
				if a != null:
					a.heal(float(d.heal))


###################################### Damage and Wounds #######################################

func take_damage(amount: float, silent: bool = false) -> void:
	hurt_t = 4.0
	if blocking:
		# Holding a blow costs stamina; with none left the guard breaks and the blow gets through.
		_spend_stamina(float(Cfg.STAMINA.block_hit))
		if stamina <= 0.0:
			blocking = false
			guard_broken = float(Cfg.STAMINA.guard_break)
			main.add_fx("text", position + Vector2(0, -sprite_h - 10.0), {"text": "Guard broken", "color": Color(1.0, 0.6, 0.4)})
	super.take_damage(amount, silent)


func add_injury(part: String) -> void:
	if part in injuries:
		return
	injuries.append(part)
	if part == "body":
		max_hp *= 0.8
		hp = minf(hp, max_hp)
	main.add_fx("text", position + Vector2(0, -sprite_h - 10.0), {"text": part.capitalize() + " wound", "color": Color(1.0, 0.55, 0.45)})


func _on_death() -> void:
	respawn_t = Cfg.PLAYER.respawn
	main.on_player_down()


func _bar_color() -> Color:
	return Color(0.95, 0.8, 0.3)
