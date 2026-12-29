extends Node
# How many pictures a second: all of them while something moves, half while the game waits for the player, and
# hardly any while another window is in front. It keeps laptops cool and quiet. (Settings: Picture, Motion.)

const Settings = preload("res://scripts/core/settings.gd")
const MOVING := 60
const WAITING := 30
const NOBODY := 15                  # nobody has touched anything for a minute
const AWAY := 5
const LINGER := 0.8                 # seconds it stays fast after the last movement

var away := false
var alone := 0.0                    # seconds since the last key or click
var _fast := LINGER                 # seconds left
var _at := Vector2.ZERO             # where the leader and the picture were


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		away = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		away = false
		_fast = LINGER


func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch:
		_fast = LINGER
		alone = 0.0


func _process(dt: float) -> void:
	alone += dt / maxf(Engine.time_scale, 0.01)
	_fast = LINGER if busy() else _fast - dt / maxf(Engine.time_scale, 0.01)
	Engine.max_fps = wanted()


func wanted() -> int:
	if away:
		return AWAY
	if alone > 60.0 and _fast <= 0.0:
		return NOBODY
	return MOVING if _fast > 0.0 and Settings.value("speed") == "Smooth" else WAITING


# Does anything move that the eye follows? Dust, mist and torchlight do not count.
func busy() -> bool:
	if Input.is_anything_pressed():
		return true
	for t in get_tree().get_processed_tweens():
		if t.is_running() and t.get_loops_left() != -1:      # (-1 = goes round for ever, like breathing)
			return true
	var s = get_parent().get("screen")
	if not is_instance_valid(s):
		return false
	if s.get("rules") != null and s.get("state") in ["wait", "over"]:      # a battle, and nobody is choosing
		return true
	var now := Vector2(s._pan if s.get("_pan") is float else 0.0, 0.0)
	if is_instance_valid(s.get("leader")):
		now.y = s.leader.position.x
	var moved := now.distance_to(_at) > 0.05
	_at = now
	return moved
