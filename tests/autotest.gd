extends Node
# Headless run of the start of the game. Run with:
#   DW_AUTOTEST=1 godot --headless --path .
# Skips character creation (DW_HERO=cls,kit,sex,preset picks the leader; default
# warrior,sword,m,light), takes the first companions offered, swaps a row on the company
# screen, checks the save, and prints "RESULT: OK" or "RESULT: FAIL <why>".
# DW_SHOTS=/some/dir saves a screenshot of the company screen (run with a window).

const Cfg = preload("res://scripts/core/cfg.gd")
const CompanyS = preload("res://scripts/data/company.gd")

var main
var t := 0.0
var step := 0


######################################### Playthrough ##########################################

func _ready() -> void:
	main = get_parent()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Cfg.SAVE_PATH))


func _process(dt: float) -> void:
	t += dt
	match step:
		0:
			# Character creation is up: answer it directly (after a screenshot of it, with DW_SHOTS).
			if OS.has_environment("DW_SHOTS"):
				if t < 1.0:
					return
				if step == 0 and not has_meta("shot"):
					set_meta("shot", true)
					get_viewport().get_texture().get_image().save_png(OS.get_environment("DW_SHOTS").path_join("create.png"))
			for n in main.get_children():
				if n.has_signal("done"):
					var p := (OS.get_environment("DW_HERO") if OS.has_environment("DW_HERO") else "warrior,sword,m,light").split(",")
					n.done.emit({"name": "Tester", "race": "human", "cls": p[0], "kit": p[1], "sex": p[2], "preset": p[3], "gift": ""})
					n.queue_free()
					get_tree().paused = false
					step = 1
		1:
			if main.menu.is_open:
				main.menu.auto_pick()
				step = 2
		2:
			if main.screen != null and t > 1.0:
				main.screen.swap_row()
				step = 3
				t = 0.0
		3:
			if t > 0.5:
				if OS.has_environment("DW_SHOTS"):
					get_viewport().get_texture().get_image().save_png(OS.get_environment("DW_SHOTS").path_join("company.png"))
				_finish()
				step = 4


func _finish() -> void:
	var co = CompanyS.load_saved()
	var why := ""
	if co == null:
		why = "no save"
	elif co.party.members.size() != 1 + Cfg.COMPANIONS_MAX:
		why = "party size %d" % co.party.members.size()
	elif co.party.leader() == null or co.party.leader().name != "Tester":
		why = "leader missing"
	else:
		var first = main.screen.company.party.members[0]
		if co.party.row_of(co.party.find(first.id)) == first.default_row():
			why = "row swap not saved"
	print("RESULT: ", "OK" if why == "" else "FAIL " + why)
	get_tree().quit(0 if why == "" else 1)
