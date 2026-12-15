extends "res://scripts/units/unit.gd"
# Someone you can talk to before they join you: a founding companion, a volunteer
# waiting by their building, or the elder. They idle near their spot, shuffle about a
# little, and turn to face you when you come close. Talking is handled by main.gd and
# the speech bubbles (ui/dialogue.gd); demons ignore them.

var kind := "volunteer"        # companion, volunteer, elder
var data: Dictionary = {}       # the Cfg entry they were made from
var role := ""
var sheet := ""
var display_name := ""
var home_x := 0.0
var goal_x := 0.0
var wait_t := 0.0
var rng := RandomNumberGenerator.new()
const WANDER := 22.0


############################################ Setup #############################################

func setup(main_, kind_: String, sheet_: String, at_x: float, seed_: int) -> void:
	main = main_
	kind = kind_
	sheet = sheet_
	targetable = false
	rng.seed = seed_
	speed = rng.randf_range(16.0, 22.0)
	init_sprite("anim:" + sheet)
	position.x = at_x
	home_x = at_x
	goal_x = at_x
	wait_t = rng.randf_range(0.5, 4.0)
	facing = 1 if rng.randf() < 0.5 else -1
	add_to_group("talkers")


##################################### Idling and Wandering #####################################

func _process(dt: float) -> void:
	tick_visual(dt)
	if main.game_over:
		moving = false
		return
	var p = main.player
	var near: bool = p != null and absf(p.position.x - position.x) < 44.0
	if main.villagers_hide and kind == "volunteer":
		# volunteers who were never hired shelter with everyone else
		_step(main.keep.position.x, dt)
		visible = absf(position.x - main.keep.position.x) > 4.0
		return
	visible = true
	if near or (main.dialogue.talking and main.dialogue.who == self):
		# stop and look at whoever is talking to them
		moving = false
		facing = 1 if p.position.x >= position.x else -1
		return
	if kind == "elder":
		moving = false
		return
	if wait_t > 0.0:
		wait_t -= dt
		moving = false
		return
	if _step(goal_x, dt):
		wait_t = rng.randf_range(3.0, 8.0)
		goal_x = home_x + rng.randf_range(-WANDER, WANDER)


func _step(gx: float, dt: float) -> bool:
	var dx := gx - position.x
	if absf(dx) <= 1.0:
		moving = false
		return true
	position.x += signf(dx) * minf(absf(dx), speed * dt)
	facing = 1 if dx > 0.0 else -1
	moving = true
	return false
