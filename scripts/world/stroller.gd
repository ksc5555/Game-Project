extends Node
# Lets somebody of the crowd stroll to and fro: child of a fighter (scripts/battle/fighter.gd).
# No footsteps are heard: too many people walk here.
const PACE := 22.0                  # px a second
const STAY := Vector2(1.5, 5.0)     # seconds they stand still at either end

var from := 0.0
var to := 0.0
var pace := PACE
var _goal := 0.0
var _wait := 0.0
var _phase := 0.0


# Around where they stand now, `reach` px to either side.
func stroll(reach: float, pace_ := 1.0) -> void:
	var f = get_parent()
	from = f.position.x - reach
	to = f.position.x + reach
	pace = PACE * pace_
	_goal = to if randf() < 0.5 else from
	f.position.x += randf_range(-reach, reach) * 0.8


func _process(dt: float) -> void:
	var f = get_parent()
	if _wait > 0.0:
		_wait -= dt
		return
	var way := signf(_goal - f.position.x)
	f.face(way < 0.0)
	f.position.x = move_toward(f.position.x, _goal, pace * dt)
	_phase += dt * pace * 0.36
	f.bob(_phase)
	if is_equal_approx(f.position.x, _goal):
		f.bob(0.0)
		_goal = from if _goal == to else to
		_wait = randf_range(STAY.x, STAY.y)
