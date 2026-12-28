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
	"alchemist_f": [42, 40, 22, 19], "alchemist_m": [43, 39, 20, 20], "arbalister_f": [42, 41, 25, 19], "arbalister_m": [49, 40, 18, 20],
	"arcanist_f": [40, 37, 22, 21], "arcanist_m": [42, 33, 23, 20], "archer_f": [48, 39, 15, 13], "archer_m": [43, 34, 24, 18],
	"dawnpriest_f": [45, 41, 22, 18], "dawnpriest_m": [50, 37, 17, 21], "druid_f": [40, 36, 24, 20], "druid_m": [40, 32, 27, 21],
	"monk_f": [53, 31, 28, 25], "monk_m": [53, 30, 31, 29],
	"ninja_f": [51, 42, 27, 28], "ninja_m": [51, 42, 27, 28], "oathsworn_f": [42, 38, 17, 19], "oathsworn_m": [43, 37, 17, 20],
	"runesmith_f": [38, 50, 21, 23], "runesmith_m": [38, 48, 22, 24], "shieldbearer_f": [42, 51, 21, 21], "shieldbearer_m": [43, 46, 21, 24],
	"slinger_f": [50, 38, 35, 27], "slinger_m": [48, 38, 37, 27], "stalker_f": [63, 71, 22, 17], "stalker_m": [63, 71, 22, 17],
	"talisman_f": [48, 43, 21, 21], "talisman_m": [44, 41, 25, 22], "tidecaller_f": [48, 54, 28, 19], "tidecaller_m": [48, 56, 26, 20],
	"beadkeeper_f": [46, 37, 28, 22],
	"lamplighter_m": [45, 43, 31, 20],
	"tidespear_f": [63, 39, 22, 16], "tidespear_m": [56, 40, 24, 16],
}

var sleepers: Array = []
var over := false


func sleep(party) -> void:
	setup("tavern_room", [], [])
	var room: Node2D = layers[mid_index].node
	var bed := 0
	for m in party.living():
		var who := "%s_%s" % ["runesmith" if m.cls == "forgepriest" else m.cls, m.sex]      # no pictures of a Forge Priest for now
		var h: Array = HEADS[who]
		var s := Sprite2D.new()
		s.texture = load("res://assets/sprites/characters/sleep/%s.png" % who)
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
