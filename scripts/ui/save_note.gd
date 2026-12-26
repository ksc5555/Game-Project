extends CanvasLayer
# A small "Saved" at the top after every save, so everybody knows it is safe to quit.

const UI = preload("res://scripts/ui/ui_theme.gd")
const STAY := 0.9                   # seconds it stays before it fades
const FADE := 0.7

var note: Label
var _tween: Tween


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	note = UI.label("", 8, UI.DIM)
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.position = Vector2(290, 30)
	note.size = Vector2(140, 12)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.modulate.a = 0.0
	add_child(note)


func show_it(good: bool) -> void:
	note.text = "Saved" if good else "Could not save!"
	note.add_theme_color_override("font_color", UI.DIM if good else Color(0.85, 0.3, 0.25))
	note.modulate.a = 1.0
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_interval(STAY if good else 4.0)
	_tween.tween_property(note, "modulate:a", 0.0, FADE)
