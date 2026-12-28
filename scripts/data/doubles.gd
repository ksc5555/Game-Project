extends RefCounted
# Nobody we meet is of our own class AND sex. Whoever would be is somebody else instead: the other sex, and a name of
# their own (company.sex_of). Everything said about them is changed on its way to the screen by tell(): dialogue.gd,
# quests.gd, map_scene.gd, battle.gd and main.gd call it. Write new lines for the first person of the pair; a line that
# says he or she about them also goes into LINES.

const Cfg = preload("res://scripts/core/cfg.gd")

const NAMES := {"mulu": "Mesfin", "tomas": "Hirut", "maren": "Oisin", "oona": "Bayani", "sela": "Kaito"}
# id: [as it is written, as it is said about the other one]
const LINES := {
	"mulu": [
		["Mulu, daughter of Tesfaye", "Mesfin, son of Tesfaye"], ["She has written it eleven times", "He has written it eleven times"],
		["it is her own name", "it is his own name"],
		["Her name is Mulu. I cannot go back for her, and I cannot go home without her.", "His name is Mesfin. I cannot go back for him, and I cannot go home without him."],
		["look for her", "look for him"], ["We will find her", "We will find him"],
		["She is in the cells on the second floor, if she is still alive", "He is in the cells on the second floor, if he is still alive"],
		["She marks her way with chalk", "He marks his way with chalk"], ["bringing her back", "bringing him back"],
		["I saw her. I saw Mulu! She came up from below, and she walked", "I saw him. I saw Mesfin! He came up from below, and he walked"],
		["She screamed at me. She asked me why I ran away and left her,", "He screamed at me. He asked me why I ran away and left him,"],
		["I have never seen her cry before. Then she said that she is done with my crew, and she walked on.", "I have never seen him cry before. Then he said that he is done with my crew, and he walked on."],
		["She was alone down there", "He was alone down there"], ["I heard her shout", "I heard him shout"], ["I told her that", "I told him that"],
	],
	"tomas": [["He wants to hold the bridge", "She wants to hold the bridge"], ["He is at the guild.", "She is at the guild."]],
}


static func _first(id: String) -> Dictionary:
	for d in Cfg.CANDIDATES:
		if d.id == id:
			return d
	return {}


# Is this one the other of the pair in this company's world?
static func other(company, id: String) -> bool:
	return NAMES.has(id) and company.sex_of(id) != _first(id).sex


static func name_of(company, id: String) -> String:
	return NAMES[id] if other(company, id) else _first(id).name


# x = a text, or anything with texts in it. Comes back as it is for most heroes.
static func tell(company, x):
	if company == null:
		return x
	var out = x
	for id in NAMES:
		if other(company, id):
			out = _put(out, LINES.get(id, []) + [[_first(id).name, NAMES[id]]])
	return out


static func _put(x, pairs: Array):
	match typeof(x):
		TYPE_STRING:
			for p in pairs:
				x = x.replace(p[0], p[1])
			return x
		TYPE_ARRAY:
			return x.map(func(y): return _put(y, pairs))
		TYPE_DICTIONARY:
			var d := {}
			for k in x:
				d[k] = _put(x[k], pairs)
			return d
	return x
