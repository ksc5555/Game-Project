extends Node
# Loads the pictures of all effects while the title is shown, a few at a time, so that no blow has to wait for them.

const DIR := "res://assets/sprites/vfx/skills/"
static var _kept: Array = []        # as long as they are here they stay loaded
var _left: Array = []


func _ready() -> void:
	if _kept.is_empty():
		for f in ResourceLoader.list_directory(DIR):
			if f.ends_with(".png"):
				_left.append(DIR + f)


func _process(_dt: float) -> void:
	if _left.is_empty():
		queue_free()
		return
	_kept.append(load(_left.pop_back()))
