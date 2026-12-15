extends "res://scripts/units/unit.gd"
# Village life: strolls between spots in the village and stops to idle. Shelters in the
# tavern during the attack, or flees west if warned in time. Demons hunt villagers caught in
# the open (on the way to shelter or fleeing); inside the tavern they are safe until it falls.

const Cfg2 = preload("res://scripts/core/cfg.gd")

var goal_x := 0.0
var wait_t := 0.0
var rng := RandomNumberGenerator.new()
var fixed := false          # the elder waits in one spot
var escaped := false


############################################ Setup #############################################

func setup(main_, sprite: String, at_x: float, seed_: int) -> void:
	main = main_
	targetable = false
	free_on_death = false          # stays in main.villagers so the aftermath can count the dead
	max_hp = Cfg2.VILLAGER_HP
	hp = max_hp
	add_to_group("villagers")
	rng.seed = seed_
	speed = rng.randf_range(14.0, 22.0)
	init_sprite("anim:" + sprite)
	position.x = at_x
	goal_x = at_x
	wait_t = rng.randf_range(0.0, 3.0)
	facing = 1 if rng.randf() < 0.5 else -1


######################################### Village Life #########################################

func _process(dt: float) -> void:
	if dead:
		return
	tick_visual(dt)
	if main.game_over:
		moving = false
		return
	if main.villagers_flee:
		# pack up and leave by the west road
		speed = maxf(speed, 30.0)
		var out_x: float = main.buildings["wall_w"].position.x - 80.0
		if _step(out_x, dt):
			escaped = true
			visible = false
		return
	if fixed:
		moving = false
		return
	if main.villagers_hide:
		var kx: float = main.keep.position.x
		_step(kx, dt)
		visible = absf(position.x - kx) > 4.0
		return
	visible = true
	if wait_t > 0.0:
		wait_t -= dt
		moving = false
		return
	if _step(goal_x, dt):
		# Arrived: idle a while, then pick another spot in the village.
		wait_t = rng.randf_range(2.0, 7.0)
		var b: Array = Cfg2.VILLAGE_BOUNDS
		goal_x = clampf(position.x + rng.randf_range(-160.0, 160.0), float(b[0]), float(b[1]))


# Out in the open (not hidden in the tavern, not gone): demons can reach this villager.
func exposed() -> bool:
	return not dead and not escaped and visible


func take_damage(amount: float, silent: bool = false) -> void:
	speed = maxf(speed, 34.0)            # wounded: run for it
	super.take_damage(amount, silent)


func _on_death() -> void:
	main.on_villager_killed(self)


func _step(gx: float, dt: float) -> bool:
	var dx := gx - position.x
	if absf(dx) <= 1.5:
		moving = false
		return true
	position.x += signf(dx) * minf(absf(dx), speed * dt)
	facing = 1 if dx > 0.0 else -1
	moving = true
	return false
