extends "res://scripts/battle/battle_scene.gd"
# A night at the tavern: the shared room upstairs, everyone of the party asleep in a bed. The
# moonlight turns to morning, then done(). E / Enter / tap wakes them sooner.
#   HEADS  where the head is on each hero's 112 px picture (x, y, width, height); the sleeping
#          heads in characters/sleep are cut from there by sleep_heads.py

signal done

const NIGHT := 4.2                  # seconds
const BEDS := [Vector2(131, 229), Vector2(213, 229), Vector2(296, 229), Vector2(368, 229)]   # under each pillow, picture px
const LEADER_BED := Vector2(544, 229)                                                        # the one under the window
const HEADS := {
	"alchemist_f": [44, 47, 20, 18], "alchemist_m": [43, 42, 20, 20], "arbalister_f": [43, 48, 24, 18], "arbalister_m": [50, 47, 17, 19],
	"arcanist_f": [44, 45, 22, 21], "arcanist_m": [44, 44, 23, 20], "archer_f": [46, 46, 18, 18], "archer_m": [46, 43, 21, 20],
	"dawnpriest_f": [47, 48, 19, 17], "dawnpriest_m": [51, 45, 15, 19], "druid_f": [43, 45, 24, 22], "druid_m": [42, 44, 25, 22],
	"forgepriest_f": [45, 54, 21, 19], "forgepriest_m": [48, 56, 19, 20], "monk_f": [51, 34, 28, 25], "monk_m": [51, 33, 31, 29],
	"ninja_f": [48, 45, 23, 18], "ninja_m": [48, 45, 23, 18], "oathsworn_f": [42, 41, 17, 19], "oathsworn_m": [43, 40, 17, 20],
	"runesmith_f": [48, 56, 19, 20], "runesmith_m": [51, 56, 18, 20], "shieldbearer_f": [48, 52, 19, 20], "shieldbearer_m": [50, 54, 17, 21],
	"slinger_f": [50, 40, 35, 27], "slinger_m": [48, 40, 37, 27], "stalker_f": [55, 54, 19, 18], "stalker_m": [55, 53, 19, 19],
	"talisman_f": [51, 45, 19, 22], "talisman_m": [48, 44, 23, 23], "tidecaller_f": [50, 58, 22, 17], "tidecaller_m": [42, 62, 31, 15],
	"lamplighter_m": [45, 43, 31, 20],
	"tidespear_f": [63, 41, 22, 16], "tidespear_m": [56, 42, 24, 16],
}

var sleepers: Array = []
var over := false


func sleep(party) -> void:
	setup("tavern_room", [], [])
	var room: Node2D = layers[mid_index].node
	var bed := 0
	for m in party.living():
		var h: Array = HEADS["%s_%s" % [m.cls, m.sex]]
		var s := Sprite2D.new()
		s.texture = load("res://assets/sprites/characters/sleep/%s_%s.png" % [m.cls, m.sex])
		s.scale = Vector2.ONE * Cfg.BATTLE_SPRITE_SCALE
		s.modulate = Color(0.74, 0.7, 0.72)
		s.flip_h = true
		if m.is_leader:
			s.position = LEADER_BED - Vector2(0, h[3] * Cfg.BATTLE_SPRITE_SCALE / 2.0)
			s.modulate = Color(0.66, 0.76, 0.92)
		elif bed < BEDS.size():
			s.position = BEDS[bed] - Vector2(0, h[3] * Cfg.BATTLE_SPRITE_SCALE / 2.0)
			bed += 1
		else:
			continue
		room.add_child(s)
		sleepers.append(s)
		_zzz(room, s.position + Vector2(12, -20), sleepers.size() * 0.37)
	var veil := ColorRect.new()          # night, then the first light
	veil.color = Color(0.03, 0.04, 0.1, 1.0)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	var tw := create_tween()
	tw.tween_property(veil, "color", Color(0.03, 0.04, 0.1, 0.22), 0.8)
	tw.tween_interval(NIGHT - 2.2)
	tw.tween_property(veil, "color", Color(1.0, 0.86, 0.62, 0.16), 0.8)
	tw.tween_property(veil, "color", Color(0, 0, 0, 1), 0.6)
	tw.tween_callback(_wake)


# A small z that floats up from a sleeper, again and again.
func _zzz(room: Node2D, at: Vector2, late: float) -> void:
	var l := UI.label("z", 9, UI.PARCHMENT)
	l.position = at
	l.modulate.a = 0.0
	room.add_child(l)
	var tw := l.create_tween().set_loops()
	tw.tween_interval(0.3 + late)
	tw.tween_callback(func(): l.position = at)
	tw.tween_property(l, "modulate:a", 0.8, 0.3)
	tw.parallel().tween_property(l, "position", at + Vector2(5, -12), 1.2)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.7)


func _wake() -> void:
	if not over:
		over = true
		done.emit()


func _hint() -> String:
	return "The Last Lantern, upstairs"


func _slide() -> float:
	return 0.0


func _unhandled_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_E, KEY_ENTER, KEY_SPACE]):
		_wake()
		get_viewport().set_input_as_handled()
