extends "res://scripts/units/unit.gd"
# Walks left. Attacks any defender in reach, then any villager caught in the open,
# otherwise the first standing structure in its way (wall, towers, then the keep).

var kind := "thrall"
var def: Dictionary
var atk_t := 0.0
var jitter := 0.0
var staged := false        # part of the army seen massing at the portal: stands still
var camp: Dictionary = {}  # a camp demon (Cfg.CAMP_DEMONS entry): scenery with a job, never fights
var camp_t := 0.0
var camp_goal := 0.0
# A swing in progress: the blow lands on the attack's impact frame, not when the swing starts.
var _blow_t := -1.0
var _blow_target = null
var _blow_struct := false


func setup(main_, kind_: String) -> void:
	main = main_
	kind = kind_
	def = Cfg.DEMONS[kind]
	max_hp = def.hp
	hp = max_hp
	speed = float(def.speed) * randf_range(0.9, 1.1)
	jitter = randf_range(0.0, 7.0)
	facing = -1
	init_sprite(def.sprite)
	add_to_group("demons")


func _process(dt: float) -> void:
	if dead:
		return
	tick_visual(dt)
	if main.game_over:
		moving = false
		return
	if _blow_t >= 0.0:
		_blow_t -= dt
		if _blow_t < 0.0:
			_land_blow()
	if not camp.is_empty():
		_camp_life(dt)
		return
	if staged:
		moving = false
		facing = -1
		return
	atk_t = maxf(0.0, atk_t - dt)
	if stun_t > 0.0:
		stun_t -= dt
		moving = false
		return

	var u = main.nearest_ally(position.x, def.reach)
	if u == null:
		u = main.nearest_villager(position.x, def.reach)     # anyone caught in the open
	if u != null:
		moving = false
		facing = 1 if u.position.x > position.x else -1
		if atk_t <= 0.0:
			atk_t = def.atk_cd
			_swing(u, false)
		return

	facing = -1
	var s = main.blocking_structure(position.x, 4.0 + jitter)
	if s != null:
		moving = false
		if atk_t <= 0.0:
			atk_t = def.atk_cd
			_swing(s, true)
		return

	moving = true
	# Rush through the woods from the far-off portal; normal pace close to the wall.
	var rush: float = Cfg.RUSH_MULT if position.x > main.buildings["wall"].position.x + Cfg.RUSH_DIST else 1.0
	position.x -= speed * speed_mult() * rush * dt


########################################## Camp Life ###########################################

# Make this demon part of the camp at the portal (call right after setup).
func make_camp(entry: Dictionary, portal_x: float) -> void:
	camp = entry
	remove_from_group("demons")       # scenery: the squad and the raids ignore it
	targetable = false
	position.x = portal_x + float(entry.x)
	camp_goal = position.x
	facing = int(entry.get("face", 1))
	camp_t = randf_range(0.0, 3.0)


func _camp_life(dt: float) -> void:
	camp_t -= dt
	var home: float = main.portal.position.x + float(camp.x)
	match str(camp.act):
		"fire", "rest":
			# stand about; now and then shift weight and look the other way
			moving = false
			if camp_t <= 0.0:
				camp_t = randf_range(3.0, 7.0)
				if str(camp.act) == "rest" and randf() < 0.5:
					facing = -facing
		"drill":
			# hack at the weapon rack in bursts
			moving = false
			facing = -1
			if camp_t <= 0.0:
				play_attack(float(def.atk_cd))
				camp_t = float(def.atk_cd) + (randf_range(1.5, 3.0) if randf() < 0.3 else 0.25)
		"patrol":
			var a := home
			var b: float = main.portal.position.x + float(camp.get("to", camp.x))
			if camp_t > 0.0:
				moving = false
				return
			var dx := camp_goal - position.x
			if absf(dx) < 2.0:
				camp_goal = b if absf(camp_goal - a) < 2.0 else a
				camp_t = randf_range(1.5, 4.0)
				moving = false
				return
			facing = 1 if dx > 0.0 else -1
			moving = true
			position.x += signf(dx) * minf(absf(dx), speed * 0.6 * dt)


############################################ Blows #############################################

func _swing(target, structure: bool) -> void:
	var secs := float(def.atk_cd) * 0.9
	play_attack(secs)
	_blow_target = target
	_blow_struct = structure
	_blow_t = impact_delay(secs)


# The weapon connects: damage, then the attacker's impact feel (hit-stop, shake, dust).
func _land_blow() -> void:
	var t = _blow_target
	_blow_target = null
	if dead or t == null or not is_instance_valid(t):
		return
	if _blow_struct:
		if not t.standing():
			return
		t.take_damage(float(def.dmg) * float(def.struct_mult))
	else:
		if t.dead or absf(t.position.x - position.x) > float(def.reach) + 10.0:
			return                       # stepped out of reach during the wind-up: a whiff
		var blocked: bool = t.blocking
		t.take_damage(def.dmg)
		if not blocked:
			main.add_fx("hit", t.position + Vector2(-facing * 4.0, -22), {})   # impact spark, no blood
	var imp: Dictionary = Cfg.IMPACT.get(anim.get("motion", ""), {})
	if not imp.is_empty():
		main.impact(float(imp.stop), float(imp.shake))
		if imp.dust:
			main.add_fx("dust", Vector2(position.x + facing * 16.0, 0.0), {})


func _bar_color() -> Color:
	return Color(0.9, 0.3, 0.25)
