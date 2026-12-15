extends RefCounted
# Time of day. Blends four keyframes (dawn, day, dusk, night) from the game's
# day / night clock and returns every colour the backdrop and the world tint need.

const Cfg = preload("res://scripts/core/cfg.gd")

const SUNRISE := 8.0     # seconds at the start of the day that blend dawn -> day
const SUNSET := 12.0     # seconds at the end of the day that blend day -> dusk
const NIGHTFALL := 6.0   # seconds at the start of the night that blend dusk -> night
const PREDAWN := 8.0     # seconds at the end of the night that blend night -> dawn

# top / mid / horizon = sky gradient. light = multiplies the landscape layers.
# fog = colour the layers fade toward (far fades most). cloud = cloud tint.
# world = tint on the town, units and ground. sun = disc colour. stars = 0..1.
const KEYS := {
	"dawn": {"top": Color("33355a"), "mid": Color("8a6f96"), "horizon": Color("f4c98a"),
		"light": Color(0.92, 0.87, 0.88), "fog": Color("c4aab0"), "cloud": Color(1.0, 0.88, 0.84),
		"world": Color(0.98, 0.96, 0.96), "sun": Color("fff0c0"), "stars": 0.2},
	"day": {"top": Color("40607f"), "mid": Color("7896ab"), "horizon": Color("d2c4a2"),
		"light": Color(1.0, 0.98, 0.94), "fog": Color("a9b7ba"), "cloud": Color(0.96, 0.96, 0.95),
		"world": Color(1.0, 1.0, 1.0), "sun": Color("fff3c8"), "stars": 0.0},
	"dusk": {"top": Color("2a1f3e"), "mid": Color("8c3b4c"), "horizon": Color("f27c3c"),
		"light": Color(0.95, 0.68, 0.58), "fog": Color("cf6a48"), "cloud": Color(1.0, 0.6, 0.48),
		"world": Color(1.0, 0.9, 0.82), "sun": Color("ff9c4c"), "stars": 0.12},
	"night": {"top": Color("0a0c1e"), "mid": Color("181c38"), "horizon": Color("2e3358"),
		"light": Color(0.52, 0.58, 0.8), "fog": Color("272b4c"), "cloud": Color(0.32, 0.37, 0.58),
		"world": Color(0.74, 0.78, 0.96), "sun": Color("dfe6ff"), "stars": 1.0},
}


static func _mix(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var t2 := smoothstep(0.0, 1.0, clampf(t, 0.0, 1.0))
	var out := {}
	for k in a:
		if a[k] is Color:
			out[k] = (a[k] as Color).lerp(b[k], t2)
		else:
			out[k] = lerpf(a[k], b[k], t2)
	return out


# Everything for this moment. "body" = "sun" or "moon"; "arc" = 0..1 across the sky.
static func state(is_day: bool, phase_t: float) -> Dictionary:
	var s: Dictionary
	if is_day:
		if phase_t < SUNRISE:
			s = _mix(KEYS.dawn, KEYS.day, phase_t / SUNRISE)
		elif phase_t > Cfg.DAY_LEN - SUNSET:
			s = _mix(KEYS.day, KEYS.dusk, (phase_t - (Cfg.DAY_LEN - SUNSET)) / SUNSET)
		else:
			s = KEYS.day.duplicate()
		s["body"] = "sun"
		s["arc"] = phase_t / Cfg.DAY_LEN
	else:
		if phase_t < NIGHTFALL:
			s = _mix(KEYS.dusk, KEYS.night, phase_t / NIGHTFALL)
		elif phase_t > Cfg.NIGHT_LEN - PREDAWN:
			s = _mix(KEYS.night, KEYS.dawn, (phase_t - (Cfg.NIGHT_LEN - PREDAWN)) / PREDAWN)
		else:
			s = KEYS.night.duplicate()
		s["body"] = "moon"
		s["arc"] = phase_t / Cfg.NIGHT_LEN
	return s
