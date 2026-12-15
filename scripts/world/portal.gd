extends Node2D
# The hell portal deep in the woods and the demon camp around it.
# The arch is dead-looking in the morning; as the day wears on it wakes and its red
# void glows, fully menacing at night (the raids come out of it), dying down before dawn.
# The camp (tents, bonfire, totem, weapon rack) stands around it; the demons living there
# are spawned by main.gd (Cfg.CAMP_DEMONS) and go about their business.

const Cfg = preload("res://scripts/core/cfg.gd")
const SkyS = preload("res://scripts/world/sky.gd")
const PROPS_DIR := "res://assets/sprites/props/"

var main
var frame: Sprite2D
var glow: Sprite2D
var fire_glow: Array = []        # bonfire light sprites (flicker)
var menace := 0.0
var forced := 0.0                # the prologue wakes the portal once it is discovered
var _t := 0.0


############################################ Setup #############################################

func _ready() -> void:
	# camp props first, so the arch stands in front of them
	for pr in Cfg.CAMP_PROPS:
		var tx: Texture2D = load(PROPS_DIR + str(pr[0]) + ".png")
		var sp := _sprite(tx, float(pr[1]))
		sp.flip_h = float(pr[1]) > 0.0 and str(pr[0]) == "demon_tent"
		if str(pr[0]) == "demon_fire":
			var g := _sprite(tx, float(pr[1]))
			g.material = _additive()
			fire_glow.append(g)
	var tex: Texture2D = load(PROPS_DIR + "portal.png")
	frame = _sprite(tex, 0.0)
	# The same arch drawn again additively in red = the void and runes glowing.
	glow = _sprite(tex, 0.0)
	glow.material = _additive()


func _sprite(tx: Texture2D, x: float) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = tx
	sp.centered = false
	sp.offset = Vector2(-tx.get_width() / 2.0, -tx.get_height() + 1)
	sp.position.x = x
	sp.show_behind_parent = true
	add_child(sp)
	return sp


func _additive() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


########################################## Waking Up ###########################################

# 0 = dead and dried, 1 = fully awake.
func _menace() -> float:
	if main == null:
		return 0.0
	if main.is_day:
		return smoothstep(0.45, 1.0, main.phase_t / Cfg.DAY_LEN)
	var left: float = Cfg.NIGHT_LEN - main.phase_t
	return smoothstep(0.0, SkyS.PREDAWN, left)


func _process(dt: float) -> void:
	_t += dt
	menace = maxf(_menace(), forced)
	var pulse := 0.85 + 0.15 * sin(_t * 3.0)
	glow.modulate = Color(0.8, 0.08, 0.03, menace * float(Cfg.PORTAL.glow) * pulse)
	# the bonfire flickers whatever the hour
	for g in fire_glow:
		var f := 0.18 + 0.1 * sin(_t * 9.0) + 0.06 * sin(_t * 23.0)
		g.modulate = Color(0.9, 0.35, 0.1, f)
	queue_redraw()


############################################ Ground ############################################

func _draw() -> void:
	# Scorched footing under the arch and the whole camp.
	draw_rect(Rect2(-330.0, -2.0, 600.0, 6.0), Color(0.05, 0.03, 0.03, 0.5))
	var w := float(frame.texture.get_width()) if frame != null else 120.0
	draw_rect(Rect2(-w / 2.0 - 6.0, -2.0, w + 12.0, 6.0), Color(0.05, 0.04, 0.03, 0.55))
