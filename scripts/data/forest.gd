extends RefCounted
# The forest between the hometown and the portal (GDD 6.8): four screens, darker each time.
#
# PARTS    the screens, in walking order
# PEOPLE   the things to look at: name, part, spot in picture pixels (x, y of its foot), how
#          tall it is, what the leader thinks, and what a companion adds if they came along
#          (the first one of the list who is there speaks)

const PARTS := [
	{"place": "forest_edge", "name": "The forest edge"},
	{"place": "forest_deep", "name": "The deep forest"},
	{"place": "forest_dead", "name": "The dead forest"},
	{"place": "forest_portal", "name": "The red light"},
]
const HIDE_X := 236.0               # in the clearing: this far, and the demons' talk is overheard

# Demons that run in once the leader has come this far; beaten ones stay gone
# (company.flags.beaten). block = how far the leader gets before it starts.
const FIGHTS := {
	1: {"id": "forest_deep", "foes": ["hound", "imp"], "x": [496.0, 566.0], "block": 408.0,
		"line": "Those aren't wolves. They're demons! Draw your weapons!"},
	2: {"id": "forest_dead", "foes": ["goblin", "hound", "thrall"], "x": [420.0, 486.0, 552.0], "block": 336.0,
		"line": "There are more of them! Stay together!"},
}

const PEOPLE := {
	"signpost": {"name": "Signpost", "part": 0, "at": Vector2(88, 325), "tall": 116.0,
		"look": ["This is the old signpost. Somebody has turned it to point the wrong way."],
		"by": {"jun": "It was right three days ago. I haven't been here since the deer left.", "bertram": "It was probably children. I hope it was children."}},
	"cart": {"name": "Woodcutter's cart", "part": 0, "at": Vector2(556, 322), "tall": 56.0,
		"look": ["This is the woodcutter's cart, and it's still loaded. His axe is stuck in the stump.", "Nobody leaves a good axe out in the rain."],
		"by": {"bertram": "He never came back through the gate last night. I should have said something.", "jun": "His tracks go into the forest, but none of them come back out.", "isolde": "He buys medicine from me every week. This week he didn't come."}},
	"log": {"name": "Fallen log", "part": 1, "at": Vector2(262, 300), "tall": 74.0,
		"look": ["It is so quiet here. There are no birds, and there aren't even flies on the rotting wood."],
		"by": {"anselm": "I have prayed in silence all my life. This is a different kind of silence.", "isolde": "There are always flies. I don't like this."}},
	"camp": {"name": "Abandoned camp", "part": 1, "at": Vector2(432, 312), "tall": 100.0,
		"look": ["This looks like a hunters' camp. The fire is cold, and their supper is still in the pot.", "Somebody cut the tent open from the outside."],
		"by": {"jun": "That's old Marek's tent. He taught me how to set a snare.", "isolde": "There's no blood here. Why is there no blood?", "bertram": "They didn't even have time to reach their spears."}},
	"claws": {"name": "Claw marks", "part": 1, "at": Vector2(622, 320), "tall": 170.0,
		"look": ["There are three cuts in the bark. They are as deep as my hand, and far above my head."],
		"by": {"jun": "No bear in these woods is that tall.", "bertram": "Whatever did that, the east gate won't stop it.", "anselm": "May the Dawn of Purity protect us."}},
	"stones": {"name": "Standing stones", "part": 2, "at": Vector2(110, 325), "tall": 110.0,
		"look": ["These stones have always been here, but the red marks are new.", "The stones feel warm."],
		"by": {"anselm": "Nobody ever taught me a prayer like this one. Do not say the words aloud.", "isolde": "It isn't paint. I tried to scrape it off, but it's burning inside the stone."}},
	"deer": {"name": "Dead deer", "part": 2, "at": Vector2(560, 328), "tall": 60.0,
		"look": ["Nothing has eaten this deer. It just stopped running and lay down.", "The ash is coming from somewhere up ahead."],
		"by": {"jun": "So this is what the animals were running from.", "bertram": "I've seen enough. But we have to know what it is, don't we?"}},
	"chains": {"name": "Demon spears", "part": 3, "at": Vector2(170, 330), "tall": 100.0,
		"look": ["There are sharpened stakes, a rack of spears and a red banner. These aren't wild beasts. This is an army making camp."],
		"by": {"bertram": "They have even put up a wall of stakes. They mean to stay.", "isolde": "There is a heap of chains by that tree. Who are they for?", "jun": "And I never heard them. They've been here for three days, and I never heard a thing."}},
}
