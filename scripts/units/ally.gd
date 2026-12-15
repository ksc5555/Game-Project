extends "res://scripts/units/unit.gd"
# Named companions (follow the leader, use their whole kit at random, can be injured)
# and garrison troops (obey squad orders, use their one basic skill, gain experience).

var role := "soldier"
var is_party := false
var slot := 0
var skills: Array = []
var cds: Array = []
var gcd := 0.0
var post := {"x": 0.0, "y": 0.0}
var post_t := 0.0
var cname := ""
var cid := ""
var people := ""
var injuries: Array = []
var kills := 0
var xp := 0


############################################ Setup #############################################

func setup(main_, role_: String, tex: String, party: bool, slot_: int = 0) -> void:
	main = main_
	role = role_
	is_party = party
	slot = slot_
	var d: Dictionary = Cfg.UNITS[role]
	max_hp = float(d.hp) * (Cfg.PARTY_HP_MULT if party else 1.0)
	hp = max_hp
	speed = d.speed
	skills = Cfg.SKILLS[role]
	for i in skills.size():
		cds.append(randf_range(0.0, 1.0))
	free_on_death = not party
	init_sprite(tex)
	add_to_group("allies")


########################################## Behaviour ###########################################

func _process(dt: float) -> void:
	if dead:
		return
	tick_visual(dt)
	if main.game_over:
		moving = false
		return
	var rdy: float = 1.0 if is_party else main.readiness_mult()
	if "head" in injuries:
		rdy *= 0.8
	for i in cds.size():
		cds[i] = maxf(0.0, float(cds[i]) - dt * rdy)
	gcd = maxf(0.0, gcd - dt * rdy)

	var goal_x := position.x
	var goal_y := 0.0
	if is_party:
		var p = main.player
		goal_x = p.position.x - p.facing * (14.0 + slot * 13.0)
		if main.party_hold and main.prologue.stage in ["prepare", "invasion"]:
			goal_x = main.hold_x - 14.0 - slot * 13.0
		if role in ["soldier", "spear", "thief"]:
			# Step out to meet anything close, but stay near the leader.
			var e = main.nearest_demon(position.x, 60.0)
			if e != null and absf(e.position.x - p.position.x) < 110.0:
				goal_x = e.position.x - signf(e.position.x - position.x) * 16.0
	else:
		post_t -= dt
		if post_t <= 0.0:
			post_t = 0.5
			post = main.get_post(self)
		goal_x = post.x
		goal_y = post.y
		if role in ["soldier", "spear"] and not main.wall_standing() and main.order != "follow" and main.order != "fallback":
			# No wall to hide behind: soldiers become the wall.
			var e2 = main.nearest_demon(goal_x, 70.0)
			if e2 != null:
				goal_x = e2.position.x - signf(e2.position.x - position.x) * 16.0

	_walk_to(goal_x, goal_y, dt)
	_try_cast()


func _walk_to(goal_x: float, goal_y: float, dt: float) -> void:
	var dx := goal_x - position.x
	var dead_zone := 5.0 if is_party else 1.5
	if absf(dx) > dead_zone:
		if position.y < -0.5:
			# Climb down before walking anywhere.
			position.y = minf(0.0, position.y + 80.0 * dt)
			moving = false
		else:
			var sp := speed * (2.2 if absf(dx) > 45.0 else 1.0) * (0.7 if "leg" in injuries else 1.0)
			position.x += signf(dx) * minf(absf(dx), sp * dt)
			facing = 1 if dx > 0.0 else -1
			moving = true
	else:
		moving = false
		position.y = move_toward(position.y, goal_y, 80.0 * dt)
		if is_party:
			facing = main.player.facing
		elif main.order == "follow":
			facing = main.player.facing
		else:
			facing = 1
	elevated = position.y < -8.0


############################################ Skills ############################################

func _rng(s: Dictionary) -> float:
	var r: float = s.get("rng", 0.0)
	if elevated:
		r += Cfg.TOWER_RANGE_BONUS
	if role == "spear" and not moving:
		r += Cfg.SPEAR_HOLD_REACH
	return r


func _usable(s: Dictionary) -> bool:
	match s.kind:
		"heal":
			return main.most_wounded_ally(position.x, s.rng) != null
		"bless":
			return main.wounded_in(position.x, s.radius).size() >= 2
		_:
			return main.nearest_demon(position.x, _rng(s)) != null


func _try_cast() -> void:
	if gcd > 0.0:
		return
	var avail: Array = []
	var n: int = skills.size() if is_party else 1
	for i in n:
		if float(cds[i]) <= 0.0 and _usable(skills[i]):
			avail.append(i)
	if avail.is_empty():
		return
	var pick: int = avail[randi() % avail.size()]
	var s: Dictionary = skills[pick]
	_cast(s)
	var slow: float = Cfg.SHIELD_WALL_SLOW if main.shield_wall and role in Cfg.SHIELD_ROLES and not is_party else 1.0
	cds[pick] = float(s.cd) * randf_range(0.9, 1.15) * slow
	gcd = 0.7
	if pick > 0:
		main.add_fx("text", position + Vector2(0, -sprite_h - 8.0), {"text": s["name"], "color": Color(1.0, 0.9, 0.55)})


func _cast(s: Dictionary) -> void:
	var e = main.nearest_demon(position.x, _rng(s))
	if e != null:
		facing = 1 if e.position.x >= position.x else -1
	var muzzle := position + Vector2(facing * 6.0, -sprite_h * 0.55)
	play_attack(0.5)        # every skill plays the unit's attack row (swing, shot, cast or prayer)
	match s.kind:
		"melee":
			main.add_fx("hit", e.position + Vector2(0, -22), {})
			_hit(e, s.dmg)
		"bash":
			main.add_fx("hit", e.position + Vector2(0, -22), {})
			e.stun_t = s.stun
			e.knockback(facing * float(s.knock))
			_hit(e, s.dmg)
		"cleave":
			for d in main.demons_in(position.x, s.rng):
				_hit(d, s.dmg)
		"arrow":
			main.shoot("arrow", muzzle, e, s.dmg, {})
		"volley":
			var list: Array = main.demons_in(position.x, _rng(s))
			for k in int(s.count):
				main.shoot("arrow", muzzle + Vector2(0, -k * 3.0), list[k % list.size()], s.dmg, {"speed": 210.0 + k * 30.0})
		"pierce":
			main.shoot("pierce", muzzle, null, s.dmg, {"dir": facing})
		"heal":
			var a = main.most_wounded_ally(position.x, s.rng)
			if a != null:
				a.heal(s.amt)
		"bless":
			main.add_fx("bless", position, {})
			for a2 in main.wounded_in(position.x, s.radius):
				a2.heal(s.amt)
		"smite":
			main.add_fx("smite", e.position, {})
			_hit(e, s.dmg)
		"fireball":
			main.shoot("fireball", muzzle, e, s.dmg, {"radius": s.radius})
		"frost":
			main.add_fx("frost", e.position, {})
			for d2 in main.demons_in(e.position.x, s.radius):
				d2.slow_t = s.dur
				_hit(d2, s.dmg)


func _hit(e, dmg: float) -> void:
	if e == null or e.dead:
		return
	if "arm" in injuries:
		dmg *= 0.75
	if not is_party:
		dmg *= 1.0 + 0.1 * mini(xp, 5)      # veterans hit harder
	e.take_damage(dmg)
	if e.dead:
		kills += 1
		xp += 1 if not is_party else 0


###################################### Damage and Wounds #######################################

func take_damage(amount: float, silent: bool = false) -> void:
	if main.shield_wall and role in Cfg.SHIELD_ROLES and not is_party and not moving:
		amount *= 1.0 - Cfg.SHIELD_WALL_BLOCK
	var before := hp
	super.take_damage(amount, silent)
	# named companions can be injured by heavy blows
	if is_party and not dead and amount >= 8.0 and before > 0.0 and randf() < Cfg.INJURY_CHANCE:
		add_injury(["head", "body", "arm", "leg"][randi() % 4])


func add_injury(part: String) -> void:
	if part in injuries:
		return
	injuries.append(part)
	if part == "body":
		max_hp *= 0.8
		hp = minf(hp, max_hp)
	main.add_fx("text", position + Vector2(0, -sprite_h - 10.0), {"text": part.capitalize() + " wound", "color": Color(1.0, 0.55, 0.45)})


func _on_death() -> void:
	main.on_ally_died(self)
