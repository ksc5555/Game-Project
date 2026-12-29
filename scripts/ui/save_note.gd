extends CanvasLayer
# A small "Saved" with a tick after every save, so everybody knows it is safe to quit. It stands under the
# cog of the strip at the top (needs_bar.gd), because "Save the game" is in there, too.

const UI = preload("res://scripts/ui/ui_theme.gd")
const STAY := 0.9                   # seconds it stays before it fades
const FADE := 0.7
const AT := Vector2(315, 38)        # the middle of the cog, and the line the words stand on
const SOFT := 14.0                  # how wide the shade behind it fades out

var note: Node2D
var _words := ""
var _good := true
var _tween: Tween


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	note = Node2D.new()
	note.modulate.a = 0.0
	note.draw.connect(_paint)
	add_child(note)


func show_it(good: bool) -> void:
	_good = good
	_words = "Saved" if good else "Could not save!"
	note.queue_redraw()
	note.modulate.a = 1.0
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_interval(STAY if good else 4.0)
	_tween.tween_property(note, "modulate:a", 0.0, FADE)


func _paint() -> void:
	var tick := 10.0 if _good else 0.0
	var w := UI.text_w(_words, 8) + tick
	var x := roundf(AT.x - w / 2.0)
	var full := Color(0.04, 0.03, 0.03, 0.74)
	var none := Color(full, 0.0)
	var a := AT.y - 9.0
	var b := AT.y + 4.0
	note.draw_rect(Rect2(x - 2, a, w + 4, b - a), full)
	for s in [[x - 2, x - 2 - SOFT], [x + w + 2, x + w + 2 + SOFT]]:
		note.draw_polygon(PackedVector2Array([Vector2(s[0], a), Vector2(s[1], a), Vector2(s[1], b), Vector2(s[0], b)]), PackedColorArray([full, none, none, full]))
	if _good:
		var p := Vector2(x + 3, AT.y - 3)
		note.draw_polyline(PackedVector2Array([p + Vector2(-3, 0), p + Vector2(-1, 2), p + Vector2(3, -3)]), UI.GOLD, 1.0)
	UI.draw_text(note, _words, Vector2(x + tick, AT.y), 8, UI.PARCHMENT if _good else UI.BAD_COL)
