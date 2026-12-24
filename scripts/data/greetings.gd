extends RefCounted
# How the five peoples greet each other, and what others say when they see one of them (Lore Book 2, Customs).
# Never words of a real language. They see which people the leader belongs to, and never who the leader is.
#
#   Sylvans            "Still in leaf."               flowers and the season somebody was born in
#   Mountain Dwellers  "Stone hold you, oath-kin."    their word is stone, and an oath is for life
#   Tideborn           "Dusk find you, river-kin."    the Dusk Tide made them; a whole village raises a child
#   Lowlanders         "Dawn find you."               the Dawn of Purity; family names from a trade or a place
#   Beastfolk          "Fist and palm."               the salute; senior or junior by sect rank
#
# FIRST  id of a person (city.gd, village.gd) -> people of the leader -> what they say the first time
# CAMP   id of a companion -> [their own people, the talk by the fire] (like Camp.TALKS)
# {sib} is Brother or Sister.

# ---- first meetings ----
const FIRST := {
	# --- the village
	"niamh": {
		"sylvan": ["You are Sylvan. ...Forgive me for staring. I had stopped believing that I would see one of us again.", "Still in leaf. That is what we say, is it not? I have had nobody to say it to."],
		"mountain_dweller": ["You are a Mountain Dweller. Then I will trust your word. They say that yours is made of stone."],
		"tideborn": ["You are far from your river, Tideborn. Then I am not the only one here who is a long way from home."],
		"beastfolk": ["That is the salute of the sects. I am sorry. I do not know how to return it."],
		"lowlander": ["You look at me without fear. In the last village, they closed their shutters."]},
	# --- the refugee quarter
	"kid_pack": {"beastfolk": ["Are your ears real? ...Sorry. My mother says that I shouldn't ask people that."]},
	"mirel": {"tideborn": ["Dusk find you, river-kin. Speak softly, please."]},
	"kid_hood": {"mountain_dweller": ["Are you in the children's queue, too? ...Oh! You're a grown-up. Sorry."]},
	"dorrim": {
		"mountain_dweller": ["Stone hold you, oath-kin. Hold your head up when you say it. Good. They have not taken that from us."],
		"tideborn": ["You are river folk. You lost your home to water, and I lost mine to stone. Sit down, there is room."]},
	# --- the squares and streets
	"yarrow": {"sylvan": ["Still in leaf, young one? Say it back to me. It has been so long since anybody did."]},
	"corvin": {"beastfolk": ["Fist and palm, Junior {sib}. Forgive me if I do not bow. It is the leg."]},
	"brunna": {"mountain_dweller": ["Stone hold you, oath-kin. Show me your hands. ...Yes. Those have held a hammer."]},
	"sly": {
		"tideborn": ["Dusk find you, river-kin! For you, I will not even pretend that these are real."],
		"mountain_dweller": ["A Mountain Dweller! Then you know real silver when you see it. So please, don't look too closely at mine."]},
	"yue": {"beastfolk": ["Fist and palm. I do not know your sect, so I will not call you junior. Not yet."]},
	"nell": {"lowlander": ["Dawn find you! You're from the villages. I can tell, because you wiped your boots."]},
	"liese": {"lowlander": ["Dawn find you! What is your family's trade? Mine baked bread, before the flour ran out."]},
	# --- those who go down into the Abyss
	"ottla": {"tideborn": ["Dusk find you, river-kin. Which village raised you? Mine had nine boats and one very bad cook."]},
	"bekele": {"mountain_dweller": ["Stone hold you, oath-kin! How many oaths have you sworn? I have four. One of them is to pay my debts, and it is the hardest."]},
	"agnes": {"lowlander": ["Dawn find you! Or not. You won't see much of it down there."]},
	"gao": {"beastfolk": ["Hah! Fist and palm, Junior {sib}! Which sect? Never mind. Around here, whoever has the fullest bag is the senior."]},
	"rolf": {"mountain_dweller": ["A Mountain Dweller! One of your people carried me home once, bad knee and all. I still owe him a beer."]},
	"ragna": {"sylvan": ["Still in leaf! Which season were you born in? Don't tell me. My crew takes bets on it."]},
	"feldor": {"tideborn": ["Dusk find you, river-kin. Nobody says that in the Abyss. It is always dusk down there."]},
	# --- the guild, the cathedral and the tavern
	"maren": {"sylvan": ["Still in leaf. ...I said that without thinking. It is good to have somebody here who knows the answer."]},
	"tomas": {"mountain_dweller": ["Stone hold you, oath-kin. You know what a gate means to us, so I'll be quick."]},
	"bishop": {
		"sylvan": ["Not many Sylvans come here now. I am glad to see one still in leaf. That is how you say it, isn't it?"],
		"beastfolk": ["You greeted the altar with fist and palm. She won't mind. In here, everybody is her child."]},
	"innkeeper": {"beastfolk": ["Junior {sib}! No, no salutes in here, you'll knock the beer over. Sit down!"]},
	"oona": {"tideborn": ["Dusk find you, river-kin. Then you can hear it, too. You can hear how quiet it is."]},
	"sela": {"beastfolk": ["Fist and palm, Senior {sib}. There. Now nobody can say that I have no manners."]},
}
const AFTER := {"niamh": 1}                 # after so many of their own pages; everybody else greets first


static func first(id: String, leader, pages: Array) -> Array:
	var hello: Array = FIRST.get(id, {}).get(leader.race, []).map(func(p): return p.replace("{sib}", "Sister" if leader.sex == "f" else "Brother"))
	var at := mini(AFTER.get(id, 0), pages.size())
	return pages.slice(0, at) + hello + pages.slice(at)


# ---- by the fire, with one of their own people ----
const CAMP := {
	"yue": ["beastfolk", {"say": ["In my sect, the youngest makes the tea, and the oldest drinks it. I have been the youngest and the oldest since the spring.", "Who made the tea in yours, {name}?"],
		"answers": [["I did. It was terrible.", "Then I will make it, Junior {sib}. ...Yes. I have decided. Junior."], ["Nobody. We drank water.", "A strict sect! I am sorry for you."]]}],
	"tomas": ["mountain_dweller", {"say": ["I have sworn seven oaths in my life, {name}. I broke one of them, the night our hall fell. I'd sworn that I would hold the gate."],
		"answers": [["You held the bridge. That has to count.", "...Forty people. Aye. Maybe it does."], ["Nobody could have held that gate.", "The oath didn't say \"if I can.\" They never do. That's what makes them oaths."]]}],
	"mulu": ["mountain_dweller", {"say": ["Stone hold you, oath-kin. I never said it properly down there. I had other things to shout."],
		"answers": [["Stone hold you, Mulu.", "Ah, that is good. Say it again tomorrow. I missed a great many days."], ["Did you ever think of giving up?", "Once. Then I remembered that I had sworn to be home for dinner. An oath is an oath."]]}],
	"feldor": ["tideborn", {"say": ["Nine aunts raised me, {name}. You know how it is. The whole village pulls you out of the egg, and then the whole village tells you to stand up straight."],
		"answers": [["I had eleven.", "Eleven! I am so sorry. How is your back?"], ["Do you miss them?", "They live in the next street now. Why do you think I work underground?"]]}],
}
const TOLD := "told_kin"


static func camp(id: String, leader, told: Array) -> Dictionary:
	if leader == null or not CAMP.has(id) or id in told or CAMP[id][0] != leader.race:
		return {}
	return CAMP[id][1]
