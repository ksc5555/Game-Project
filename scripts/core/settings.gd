extends RefCounted
# What the player has set, apart from the volumes (sound.gd): kept in user://settings.cfg, the same for every company.

const FILE := "user://settings.cfg"
const TEXT := {"Slow": 0.6, "Normal": 1.0, "Fast": 2.0, "At once": 9999.0}      # how fast words are typed
const BATTLE := {"Normal": 1.0, "Fast": 1.5, "Very fast": 2.25}                 # how fast battles move
const SPEED := {"Smooth": 60, "Cool and quiet": 30}                              # pictures a second while something moves (pace.gd)
const MIDDLE := 5                   # brightness 1 to 9; in the middle nothing is laid over the picture

static var _all := {"brightness": MIDDLE, "full": true, "pins": true, "text": "Normal", "battle": "Normal", "speed": "Smooth"}
static var _read := false


static func value(what: String) -> Variant:
	if not _read:
		_read = true
		var c := ConfigFile.new()
		if c.load(FILE) == OK:
			for k in _all:
				var v: Variant = c.get_value("game", k, _all[k])
				if typeof(v) == typeof(_all[k]):
					_all[k] = v
		_all.brightness = clampi(_all.brightness, 1, 9)
		_all.text = _all.text if TEXT.has(_all.text) else "Normal"
		_all.speed = _all.speed if SPEED.has(_all.speed) else "Smooth"
		_all.battle = _all.battle if BATTLE.has(_all.battle) else "Normal"
	return _all[what]


static func put(what: String, to: Variant) -> void:
	value(what)
	_all[what] = to
	var c := ConfigFile.new()
	c.load(FILE)                    # the volumes stand in the same file
	for k in _all:
		c.set_value("game", k, _all[k])
	c.save(FILE)


static func text_speed() -> float:
	return TEXT[value("text")]


# A battle has begun (or its speed was changed in the menu). The menus and the city keep their pace.
static var _battles := 0

static func battle(on: bool) -> void:
	_battles = maxi(0, _battles + (1 if on else -1))
	pace()


static var _ours := false           # tests set the pace themselves; ours is only taken back if we set it

static func pace() -> void:
	var v: float = BATTLE[value("battle")] if _battles > 0 else 1.0
	if v != 1.0 or _ours:
		Engine.time_scale = v
	_ours = v != 1.0
