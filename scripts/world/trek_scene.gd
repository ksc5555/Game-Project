extends "res://scripts/world/forest_scene.gd"
# The road from the burned hometown to the capital. Works like the forest walk; past the last
# screen lies the city. Texts and places: scripts/data/trek.gd.

const Trek = preload("res://scripts/data/trek.gd")


func world():
	return Trek


func _ways() -> Array:
	return [-1, 1] if part > 0 else [1]


func _edge(dir: int) -> void:
	if dir == 1 and part == Trek.PARTS.size() - 1 and not leaving:
		leaving = true
		done.emit()
		return
	super(dir)
