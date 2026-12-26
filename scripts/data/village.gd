extends RefCounted
# Who lives in the hometown before the raid, where they stand, and what they say.
# Only humans live here; the leader may be a wanderer of another people (GDD 6.8).
# A leader with the class of a villager who can come along IS that villager (role): the guard, the hunter,
# the apprentice or the acolyte. That villager is then not in the village, and the leader says their lines.
#
# PARTS    the four screens, left to right, joined by the arrows
# PEOPLE   id -> name, part, x on screen, faces left?, picture, first talk, later talk
#          "as" = the first line (or all of them) for a leader who has that role
#          recruits have no picture or talk here: both come from Cfg.CANDIDATES (same id)

const Cfg = preload("res://scripts/core/cfg.gd")
const DIR := "res://assets/sprites/characters/"

const PARTS := [
	{"place": "village_left", "name": "The longhouse"},
	{"place": "village_peace", "name": "The chapel green"},
	{"place": "village_houses", "name": "The houses"},
	{"place": "village_right", "name": "The forge"},
]
const LAST := "To the forest"         # what lies past the last screen
const GATE := Vector2(560, 252)       # the open gate on the last screen, in picture pixels
const ELDER := "elder"              # must be spoken to before anyone leaves
const NIAMH := "niamh"              # walks in at the gate once the elder has been heard; offers to fight when the leader returns with the news

const PEOPLE := {
	"elder": {"name": "Elder Osric", "part": 0, "x": 226.0, "left": true, "file": DIR + "village/elder.png",
		"home": {
			"bertram": ["Good morning, %s. You stood at the gate all night again, didn't you? Then you have heard it, too.", "For three nights now, there has been a noise from beyond the forest. It sounds like stone breaking. Even the dogs will not go near the trees.", "You have watched that road for us for years. Now please walk it, and find out what is there. Do not go alone. Ask who will come with you, then leave by the east gate."],
			"jun": ["Good morning, %s. Back from the woods with empty hands? That is not like you.", "For three nights now, we have heard a noise from beyond the forest. It sounds like stone breaking. Even the dogs will not go near the trees.", "Nobody here knows the forest as you do. Please walk the road and find out what it is. Do not go alone. Ask who will come with you, then leave by the east gate."],
			"isolde": ["Good morning, %s. Your master is still away, and there was light in the shop all night. Did you sleep at all?", "For three nights now, we have heard a noise from beyond the forest. It sounds like stone breaking. Even the dogs will not go near the trees.", "You have sharp eyes, and you are not afraid of a loud bang. Please walk the forest road and find out what it is. Do not go alone. Ask who will come with you, then leave by the east gate."],
			"anselm": ["Good morning, %s. I heard you sweeping the chapel before the sun was up. That is good.", "For three nights now, we have heard a noise from beyond the forest. It sounds like stone breaking. Even the dogs will not go near the trees.", "People are calm when you are near, and today I need somebody calm. Please walk the forest road and find out what it is. Do not go alone. Ask who will come with you, then leave by the east gate."],
		},
		"stranger": ["Good morning, traveller. Your name was %s, wasn't it? You have picked a strange week to rest with us.", "For three nights now, we have heard a noise from beyond the forest. It sounds like stone breaking. My people are frightened, and you have seen more of the world than they have.", "Would you walk the forest road for us and find out what it is? Ask who will come with you, then leave by the east gate."],
		"again": ["The east gate is past the forge. Just look, and then come back. I am not asking you to be brave."]},
	"farmer": {"name": "Edda", "part": 0, "x": 372.0, "left": false, "file": DIR + "village/farmer.png",
		"first": ["The bread is still warm. Go on, take some.", "The cows gave no milk today. They are all standing with their backs to the forest, as if rain were blowing from there."],
		"as": {"jun": "No rabbits today? Then take some bread. It's still warm.", "isolde": "The bread is still warm. Go on, take some. That syrup of yours stopped Tilly's cough."},
		"again": ["Mind the cabbages. They're the only thing growing well this year."]},
	"weaver": {"name": "Old Hesper", "part": 2, "x": 430.0, "left": true, "file": DIR + "village/weaver.png",
		"first": ["Come and sit with me. No? Ah, you have young legs.", "My grandmother had a rhyme: \"When the ground cracks and the crows go dumb, with horns and red eyes the demons come.\"", "We used to laugh at it. But I have not seen a single crow since Sunday."],
		"as": {"bertram": "There is my guard. I sleep well when it is your turn at the gate.", "anselm": "Come and sit with me. No? Ah, you still have the candles to light."},
		"again": ["With horns and red eyes... Ah, never mind an old woman."]},
	"anselm": {"part": 1, "x": 150.0, "left": false},
	"boy": {"name": "Pip", "part": 1, "x": 566.0, "left": true, "file": DIR + "village/boy.png",
		"first": ["Halt! Who goes there? Oh, it's only you.", "I'm guarding the oak. Bertram says every guard starts with a post. When I'm big, I'll have a real sword."],
		"as": {"bertram": ["Halt! Who goes there? Oh, it's only you.", "I'm guarding the oak. You said every guard starts with a post. When I'm big, I'll have a real sword, like yours."]},
		"again": ["Nobody has got past me yet!"]},
	"girl": {"name": "Tilly", "part": 1, "x": 524.0, "left": false, "file": DIR + "village/girl.png",
		"first": ["This is Duchess. She won't lay eggs any more.", "I saw a light in the woods last night. It was red, and it went round and round. Pip says I dreamed it.", "But I didn't dream it."],
		"as": {"anselm": "This is Duchess. You said a prayer for her, but she still won't lay eggs."},
		"again": ["Duchess is shaking. Here, you can feel it."]},
	"isolde": {"part": 1, "x": 336.0, "left": true},
	"blacksmith": {"name": "Garrick", "part": 3, "x": 226.0, "left": false, "file": DIR + "village/blacksmith.png",
		"first": ["If you want a blade, you'll have to wait your turn. The watch has asked for more spearheads this week than in the last ten years.", "The east gate needs new hinges, too. One good push and it will fall to pieces. I keep telling them, but nobody listens."],
		"as": {"bertram": ["If you want a new blade, you'll have to wait your turn. Your watch has asked for more spearheads this week than in the last ten years.", "And your gate needs new hinges. One good push and it will fall to pieces. We both know it, but nobody listens."],
			"jun": "Your bolts aren't ready. The watch has asked for more spearheads this week than in the last ten years."},
		"again": ["It's the hinges. Remember that I warned you."]},
	"jun": {"part": 3, "x": 330.0, "left": false},
	"bertram": {"part": 3, "x": 596.0, "left": true},
	"niamh": {"name": "A ragged stranger", "part": 3, "x": 430.0, "left": true, "file": DIR + "story/niamh_prologue.png",
		"first": ["Please, is this a village? Is it real? I have walked for so long that I no longer trust my eyes.", "My name is Niamh. I had a home in a forest, far from here. It is gone now.", "I ask only for some water and a corner to sleep in. I will be on the road again tomorrow."],
		"options": ["You can rest here. You are safe.", "What happened to your home?"],
		"replies": ["Safe... I had forgotten that word. Thank you.", "They had horns and red eyes, and there were more of them than I could count. They burned everything. Forgive me, I cannot speak of it yet."],
		"again": ["The pouch? It is only a keepsake. Please do not touch it."]},
}
const JOIN := ["Come with me.", "Not now."]
const STAY := ["Stay close to me.", "Stay here after all."]
const FULL := "You already have enough people with you. I'll keep an eye on things here."
const JOINED := "I'm right behind you."
const GATE_WAIT := "(The elder wanted to see me. I should talk to him before I go anywhere.)"


######################################### Who you are ########################################

const LIVES := {"bertram": "A guard at the gate of your village", "jun": "A hunter from the village", "isolde": "The apprentice in the village's medicine shop", "anselm": "The acolyte of the village chapel"}
const RESTS := "A traveller, resting in a small village"


# Which villager a leader of this class is ("" = a traveller).
static func role(cls: String) -> String:
	for c in Cfg.CANDIDATES:
		if c.at == "village" and c.cls == cls:
			return c.id
	return ""


# What somebody says to this leader at the first meeting.
static func first_words(d: Dictionary, cls: String) -> Array:
	var own = d.get("as", {}).get(role(cls), null)
	if own == null:
		return d.first
	return own if own is Array else [own] + d.first.slice(1)


# What this leader adds at a thing: the villager's own remark ("own" = in other words, "" = nothing).
static func own_words(d: Dictionary, cls: String) -> Array:
	var id := role(cls)
	var t: String = d.get("own", {}).get(id, d.get("by", {}).get(id, ""))
	return [] if t == "" else [t]
