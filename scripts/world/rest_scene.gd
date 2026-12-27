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
	"alchemist_f": [42, 43, 22, 19], "alchemist_m": [43, 42, 20, 20], "arbalister_f": [42, 44, 25, 19], "arbalister_m": [49, 43, 18, 20],
	"arcanist_f": [40, 39, 22, 21], "arcanist_m": [42, 35, 23, 20], "archer_f": [48, 41, 15, 13], "archer_m": [43, 36, 24, 18],
	"dawnpriest_f": [45, 44, 22, 18], "dawnpriest_m": [50, 40, 17, 21], "druid_f": [40, 38, 24, 20], "druid_m": [40, 34, 27, 21],
	"forgepriest_f": [44, 52, 22, 21], "forgepriest_m": [47, 53, 20, 20], "monk_f": [51, 34, 28, 25], "monk_m": [51, 33, 31, 29],
	"ninja_f": [51, 43, 27, 28], "ninja_m": [51, 43, 27, 28], "oathsworn_f": [42, 41, 17, 19], "oathsworn_m": [43, 40, 17, 20],
	"runesmith_f": [46, 52, 21, 21], "runesmith_m": [48, 52, 20, 22], "shieldbearer_f": [46, 49, 21, 22], "shieldbearer_m": [47, 51, 20, 21],
	"slinger_f": [50, 40, 35, 27], "slinger_m": [48, 40, 37, 27], "stalker_f": [63, 68, 22, 17], "stalker_m": [63, 68, 22, 17],
	"talisman_f": [48, 45, 21, 21], "talisman_m": [44, 43, 25, 22], "tidecaller_f": [48, 49, 28, 19], "tidecaller_m": [48, 51, 26, 20],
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
	var veil := UI.veil(self, Color(0.03, 0.04, 0.1, 1.0))          # night, then the first light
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
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]):
		_wake()
		get_viewport().set_input_as_handled()
