extends RefCounted
# Who lives in the hometown before the raid, where they stand, and what they say.
# Only humans live here; the leader may be a wanderer of another people (GDD 6.8).
#
# PARTS    the four screens, left to right, joined by the arrows
# PEOPLE   id -> name, part, x on screen, faces left?, picture, first talk, later talk
#          recruits have no picture or talk here: both come from Cfg.CANDIDATES (same id)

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
		"home": ["Good morning, %s. You are up before the sun. That is good.", "For three nights now, we have heard a noise from beyond the forest. It sounds like stone breaking. Even the dogs will not go near the trees.", "Please walk the forest road and find out what it is. Do not go alone. Ask who will come with you, then leave by the east gate."],
		"stranger": ["Good morning, traveller. Your name was %s, wasn't it? You have picked a strange week to rest with us.", "For three nights now, we have heard a noise from beyond the forest. It sounds like stone breaking. My people are frightened, and you have seen more of the world than they have.", "Would you walk the forest road for us and find out what it is? Ask who will come with you, then leave by the east gate."],
		"again": ["The east gate is past the forge. Just look, and then come back. I am not asking you to be brave."]},
	"farmer": {"name": "Edda", "part": 0, "x": 372.0, "left": false, "file": DIR + "village/farmer.png",
		"first": ["The bread is still warm. Go on, take some.", "The cows gave no milk today. They are all standing with their backs to the forest, as if rain were blowing from there."],
		"again": ["Mind the cabbages. They're the only thing growing well this year."]},
	"weaver": {"name": "Old Hesper", "part": 2, "x": 430.0, "left": true, "file": DIR + "village/weaver.png",
		"first": ["Come and sit with me. No? Ah, you have young legs.", "My grandmother had a rhyme: \"When the ground cracks and the crows go dumb, with horns and red eyes the demons come.\"", "We used to laugh at it. But I have not seen a single crow since Sunday."],
		"again": ["With horns and red eyes... Ah, never mind an old woman."]},
	"anselm": {"part": 1, "x": 150.0, "left": false},
	"boy": {"name": "Pip", "part": 1, "x": 566.0, "left": true, "file": DIR + "village/boy.png",
		"first": ["Halt! Who goes there? Oh, it's only you.", "I'm guarding the oak. Bertram says every guard starts with a post. When I'm big, I'll have a real sword."],
		"again": ["Nobody has got past me yet!"]},
	"girl": {"name": "Tilly", "part": 1, "x": 524.0, "left": false, "file": DIR + "village/girl.png",
		"first": ["This is Duchess. She won't lay eggs any more.", "I saw a light in the woods last night. It was red, and it went round and round. Pip says I dreamed it.", "But I didn't dream it."],
		"again": ["Duchess is shaking. Here, you can feel it."]},
	"isolde": {"part": 1, "x": 336.0, "left": true},
	"blacksmith": {"name": "Garrick", "part": 3, "x": 226.0, "left": false, "file": DIR + "village/blacksmith.png",
		"first": ["If you want a blade, you'll have to wait your turn. The watch has asked for more spearheads this week than in the last ten years.", "The east gate needs new hinges, too. One good push and it will fall to pieces. I keep telling them, but nobody listens."],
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
