extends RefCounted
# The flight from the burned hometown to Morrowgard: three screens. Same layout as
# scripts/data/forest.gd.

const PARTS := [
	{"place": "night_forest", "name": "The night road"},
	{"place": "mountain_pass", "name": "The mountain pass"},
	{"place": "city_hill", "name": "The last hill"},
]
const LAST := "Morrowgard"

const FIGHTS := {
	1: {"id": "trek_pass", "foes": ["hound", "hound", "imp"], "x": [430.0, 500.0, 566.0], "block": 340.0,
		"line": "They sent the hounds after us. Put your backs to the rock!"},
}

const PEOPLE := {
	"night_sign": {"name": "Signpost", "part": 0, "at": Vector2(88, 325), "tall": 116.0,
		"look": ["This is the old signpost. This morning, somebody had turned it to point the wrong way.", "(But which morning was that? I'm not sure how to count the days any more.)"],
		"by": {"niamh": "Do not look back. I looked back once, and it did not help.", "bertram": "I can still see the glow. That's the chapel roof burning."}},
	"night_cart": {"name": "Woodcutter's cart", "part": 0, "at": Vector2(556, 322), "tall": 56.0,
		"look": ["There are dozens of little footprints in the mud. The children came this way."],
		"by": {"jun": "These tracks are fresh, no more than an hour old. They're staying together.", "isolde": "Edda is with them. She'll have them singing by now.", "niamh": "Then something was saved. Hold on to that."}},
	"post": {"name": "Trail post", "part": 1, "at": Vector2(176, 300), "tall": 130.0,
		"look": ["This is the border mark.", "(Past this stone, nobody knows my name.)"],
		"by": {"anselm": "I have never been past it in my life. They say the sun rises on the other side, too.", "niamh": "I have crossed nine borders like this one. The snow is always the same.", "jun": "My father used to say that the world ended here."},
		"own": {"anselm": "They say the sun rises on the other side, too."}},
	"wreck": {"name": "Broken cart", "part": 1, "at": Vector2(566, 304), "tall": 80.0,
		"look": ["Somebody else came this way before us. They weren't from our village.", "So we were not the first to run."],
		"by": {"niamh": "No. You were not the first.", "bertram": "Either nobody sent a warning, or nobody listened to it."}},
	"hands": {"name": "The stone hands", "part": 2, "at": Vector2(462, 203), "tall": 34.0,
		"look": ["That tall one is the castle. And beside it, behind the wall, two stone hands are holding a broken wheel. Who could build something like that?"],
		"by": {"anselm": "That is the Abyss. It was here before the city, and before the priests.", "niamh": "Nobody built it. My people do not even like to point at it.", "isolde": "People go down there on purpose. For money!"},
		"own": {"anselm": "I have read about it. That is the Abyss. It was here before the city, and before the priests.", "isolde": "My master told me about it. That is the Abyss. People go down there on purpose. For money!"}},
	"milestone": {"name": "Milestone", "part": 2, "at": Vector2(492, 264), "tall": 60.0,
		"look": ["(There it is, Morrowgard. I always thought the stories made it sound too big. They made it sound too small.)"],
		"by": {"isolde": "Look at all that smoke. It's the good kind. It comes from kitchens.", "anselm": "That is the great cathedral. I have dreamed of those spires.", "jun": "How do they feed that many people?", "bertram": "Now those are real walls. Ours was built to keep out wolves."}},
	"lantern": {"name": "Wayside lantern", "part": 2, "at": Vector2(55, 280), "tall": 96.0,
		"look": ["This lantern is for travellers who have died on the road. Somebody still lights it.", "Then tonight it burns for Osric."],
		"by": {"niamh": "For Osric, and for everyone who died before him.", "anselm": "May the Dawn of Purity light his way."}},
}
