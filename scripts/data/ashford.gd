extends RefCounted
# The knights of the round table, and the end of Act 1 in Ashford. Data only, shown by story_scene.gd through missions.gd.
#
# HALL      the Knights' Hall in the castle: we bring Captain Harrow's letter ("m_hall_visit")
# CHAPTERS  scenes of the last two missions that are no choice before a fight: "m_<node>_<chapter>"
# AFTER     which chapters follow one another
# Sir Rowan's joke: he starts it for everybody and is always called away. Only Ashford's castle hears the end.

const DIR := "res://assets/sprites/characters/"
const FOLK := DIR + "city/"
const ROWAN := {"file": FOLK + "knight_rowan.png", "name": "Sir Rowan"}
const ROSAMUND := {"file": FOLK + "knight_rosamund.png", "name": "Dame Rosamund"}
const WYSTAN := {"file": FOLK + "knight_wystan.png", "name": "Sir Wystan"}
const SAINT := {"file": DIR + "story/saintess.png", "name": "The Dawnlit Staff"}
const GODWIN := {"file": FOLK + "dawn_captain.png", "name": "Captain Godwin"}
const LIVES := ["rosamund", "wystan"]      # company.flags.knight: whom we shouted at in the castle yard. That one lives, the other does not

# chapter -> what is told in one go, before the next fight
const AFTER := {"camp": ["camp", "burning"], "yard": ["yard", "lord"]}


static func at(who: Dictionary, x: float, more := {}) -> Dictionary:
	return who.merged({"x": x}).merged(more, true)


# Who still stands beside us in the last battle.
static func alive(company) -> String:
	return LIVES[clampi(int(company.flags.get("knight", 0)), 0, 1)]


static func lost(company) -> String:
	return LIVES[1 - clampi(int(company.flags.get("knight", 0)), 0, 1)]


# company may be null: then nobody has been lost yet.
static func chapter(company, id: String) -> Dictionary:
	match id:
		"visit": return _hall()
		"empty": return _empty()
		"camp": return _camp()
		"burning": return _burning()
		"yard": return _yard()
		"lord": return _lord(company)
	return {}


const CHAPTERS := ["visit", "empty", "camp", "burning", "yard", "lord"]


######################################### The Hall ###########################################

static func _hall() -> Dictionary:
	return {"place": "knights_hall",
		"cast": {"leader": {"x": -40.0}, "c0": {"x": -96.0, "back": true}, "c1": {"x": -150.0}, "c2": {"x": -204.0, "back": true}, "c3": {"x": -256.0},
			"queen": {"file": FOLK + "queen.png", "name": "The Queen", "x": 372.0, "left": true}, "maude": {"file": FOLK + "knight_maude.png", "name": "Dame Maude", "x": 432.0, "left": true},
			"hamo": {"file": FOLK + "knight_hamo.png", "name": "Sir Hamo", "x": 494.0, "left": true}, "sabine": {"file": FOLK + "knight_sabine.png", "name": "Dame Sabine", "x": 546.0, "left": true, "back": true},
			"avice": {"file": FOLK + "knight_avice.png", "name": "Dame Avice", "x": 596.0, "left": true, "back": true}},
		"steps": [["wait", 0.6], ["run", {"leader": 262.0, "c0": 206.0, "c1": 150.0, "c2": 94.0, "c3": 40.0}, 2.6],
			["say", "leader", ["We have a letter from Captain Harrow, for the knights of the round table."]],
			["say", "queen", ["Then give it to me. This is my table, and they are my knights.", "...He needs more soldiers at the river. He always needs more soldiers. I have no soldiers left. I only have these."]],
			["say", "maude", ["I'm sixty-one, I have a hammer, and I have been sitting on this chair for three weeks. Send ME!"]],
			["say", "queen", ["You will go when I say so, Maude, and not one day earlier."]],
			["say", "hamo", ["Have you eaten? You look as if you haven't eaten. There's pie. There was pie."]],
			["say", "leader", ["There are five empty chairs at this table."]],
			["say", "queen", ["Two of them belong to the Dawnlit Staff and to Captain Godwin. They are on the frontier already.", "The other three belong to Sir Rowan, Dame Rosamund and Sir Wystan. They are guarding Ashford, beyond the river. It's the last town out there that still stands."]],
			["say", "sabine", ["Rowan has sat at this table for forty years. In all that time, nobody has ever heard the end of his joke."]],
			["say", "avice", ["He always gets called away. I think that he plans it."]],
			["say", "queen", ["If your road takes you to Ashford, tell them that their chairs are waiting. And tell Rowan that I expect him home for supper."]],
			["say", "leader", ["We'll tell him."]], ["dark", 0.8]]}


######################################## The Portal ##########################################

static func _empty() -> Dictionary:
	return {"place": "broken_gate_shut", "cast": {"saint": at(SAINT, 330.0)},
		"steps": [["wait", 0.6], ["say", "leader", ["A portal. It's as big as a cathedral!", "And there's nothing in it. It has burnt out."]],
			["say", "saint", ["So the stones in the camp only fed this one. It was open, and now it's empty."]],
			["wait", 0.6], ["say", "leader", ["Then what came through here?"]], ["wait", 0.6],
			["say", "saint", ["Look at the ground. One footprint is as long as my staff."]],
			["say", "leader", ["They lead west. What lies that way?"]], ["say", "saint", ["Ashford. The last town beyond the river, with three of our knights in it, and hundreds of people.", "Bandage your wounds and drink something. Then we go after it. Quickly!"]], ["dark", 0.8]]}


######################################### Ashford ############################################

# One hour by the fire, on the last hill before the town.
static func _camp() -> Dictionary:
	return {"place": "night_camp_woods",
		"cast": {"saint": at(SAINT, 340.0, {"left": true}), "godwin": at(GODWIN, 402.0, {"left": true, "back": true})},
		"steps": [["wait", 0.8], ["say", "saint", ["We stop here. One hour."]], ["say", "leader", ["Ashford is burning! We can see it from here!"]],
			["say", "saint", ["And you can hardly lift your arms. If we go down there like this, we only make the fire bigger. Sit. Eat. One hour."]],
			["wait", 0.6], ["say", "godwin", ["Rowan is down there. He taught me how to hold a shield. I was nine, and it was bigger than I was."]],
			["say", "godwin", ["He has a joke about an old knight who comes home from the war. His wife opens the door, and she says..."]], ["wait", 0.7],
			["say", "leader", ["What does she say?"]], ["say", "godwin", ["I don't know. In thirty years, he has never got to the end."]],
			["say", "leader", ["Then we'll go down there and ask him."]], ["wait", 0.5], ["say", "saint", ["...The hour is over."]], ["dark", 1.0]]}


# We only see the two knights fight here. Then there is time for two things out of three (company.flags.left_out: the one we leave).
static func _burning() -> Dictionary:
	return {"place": "ashford_fire",
		"cast": {"leader": {"x": -40.0}, "c0": {"x": -96.0, "back": true}, "c1": {"x": -150.0}, "c2": {"x": -204.0, "back": true}, "c3": {"x": -256.0},
			"rosamund": at(ROSAMUND, 372.0), "wystan": at(WYSTAN, 438.0), "man": {"file": FOLK + "man_c.png", "name": "Townsman", "x": 330.0, "left": true, "back": true},
			"orc": {"file": DIR + "demons/war_orc.png", "name": "War orc", "x": 510.0, "foe": true}, "gob": {"file": DIR + "demons/war_goblin_b.png", "name": "War goblin", "x": 566.0, "foe": true, "back": true},
			"twin": {"file": DIR + "demons/raid_captain_b.png", "name": "Orc twinblade", "x": 760.0, "foe": true}},
		"steps": [["strike", "orc", "wystan"], ["say", "wystan", ["Is that all you've got? My grandmother hits harder!"]], ["strike", "wystan", "orc"], ["fall", "orc"],
			["say", "rosamund", ["Behind you, you fool!"]], ["strike", "rosamund", "gob"], ["fall", "gob"],
			["run", {"man": -160.0}, 1.6], ["run", {"leader": 262.0, "c0": 206.0, "c1": 150.0, "c2": 94.0, "c3": 40.0}, 2.0], ["face", "rosamund", "left"],
			["say", "rosamund", ["Friends? Thank the Mother! The town is lost, but the people aren't. They're all in the castle, and Rowan is holding the door."]],
			["face", "wystan", "left"], ["say", "wystan", ["Alone. He sent us out to find help. He said that he only needed somebody to talk to."]],
			["say", "rosamund", ["The drums are calling every demon in the valley to the castle. Our archers are locked up in the mill. And our healer is trapped under her own roof."]],
			["ask", "leader", ["There isn't time for all three. What do we have to leave?"], ["Leave the drums. Free the archers and the healer.", "Leave the archers. Silence the drums and save the healer.", "Leave the healer. Silence the drums and free the archers."], "left_out"],
			["reply", "left_out", [["rosamund", "Then he'll hear us coming, whoever he is. Come on!"], ["rosamund", "They would say the same. They would hate it, but they would say it."], ["rosamund", "...She'd tell us to go. I'll remember that she didn't have to."]]],
			["say", "wystan", ["Rosamund and I will open the way to the castle gate. You take the street."]],
			["run", {"rosamund": 720.0, "wystan": 780.0}, 1.4], ["run", {"twin": 500.0}, 0.9], ["say", "leader", ["Here they come!"]], ["dark", 0.5]]}


# The end of the joke, through a closed door. Then the one who came through the portal walks out.
static func _yard() -> Dictionary:
	return {"place": "ashford_yard",
		"cast": {"leader": {"x": 250.0}, "c0": {"x": 200.0, "back": true}, "c1": {"x": 156.0}, "c2": {"x": 110.0, "back": true}, "c3": {"x": 68.0},
			"rosamund": at(ROSAMUND, 372.0), "wystan": at(WYSTAN, 424.0), "saint": at(SAINT, 304.0, {"back": true}), "rowan": at(ROWAN, 356.0, {"hidden": true, "back": true}),
			"lord": {"file": DIR + "demons/vorgath.png", "name": "???", "veiled": true, "x": 400.0, "foe": true, "hidden": true}},
		"steps": [["wait", 0.6], ["say", "rosamund", ["The gate is shut. Listen! That's Rowan. He's still talking!"]], ["wait", 0.5],
			["say", "rowan", ["...so the old knight comes home. Forty years he has been at war. He knocks on his own door, and his wife opens it, and she looks at him..."]],
			["say", "wystan", ["He's telling THE JOKE. He's telling it to a demon!"]],
			["say", "rowan", ["...and she says: You're late. Supper's cold."]], ["wait", 1.0], ["say", "rowan", ["No? Nothing? My lads always laugh at that one."]],
			["wait", 0.7], ["sound", "ground_slam"], ["shake", 9.0], ["wait", 1.8],
			["say", "rosamund", ["...Rowan?"]], ["wait", 0.8], ["sound", "door"], ["shake", 3.0], ["show", "lord", 1.2], ["walk", "lord", 520.0, 1.4], ["face", "lord", "left"], ["shake", 3.0],
			["say", "lord", ["He talked, and he talked. But he did not step aside. I will remember that one."]],
			["say", "wystan", ["I'LL KILL YOU!"]], ["run", {"wystan": 452.0, "rosamund": 412.0}, 0.6],
			["think", "leader", ["He's lifting that hammer, and they both stand under it. I can only shout one name!"]],
			["ask", "leader", ["Who?"], ["Rosamund, get down!", "Wystan, get down!"], "knight"],
			["blow", "lord", {"rosamund": 1, "wystan": 0}], ["wait", 1.0], ["say", "saint", ["No... NO!"]], ["dark", 0.6]]}


static func _lord(company) -> Dictionary:
	var one: Dictionary = ROSAMUND if alive(company) == "rosamund" else WYSTAN
	var other: Dictionary = WYSTAN if alive(company) == "rosamund" else ROSAMUND
	var first: String = other.name.split(" ")[1]
	return {"place": "ashford_yard",
		"cast": {"leader": {"x": 250.0}, "c0": {"x": 200.0, "back": true}, "c1": {"x": 156.0}, "c2": {"x": 110.0, "back": true}, "c3": {"x": 68.0},
			"saint": at(SAINT, 304.0, {"back": true}), "k1": at(GODWIN, -60.0), "knight": at(one, 372.0), "dead": at(other, 436.0, {"down": true}),
			"lord": {"file": DIR + "demons/vorgath.png", "name": "???", "veiled": true, "x": 520.0, "foe": true}},
		"steps": [["wait", 0.6], ["say", "saint", ["I have fought demons all my life, and I've never seen anything like you. What are you?"]],
			["unveil", "lord", "Vorgath"], ["say", "lord", ["I am VORGATH OF RUIN."]], ["wait", 0.6],
			["say", "lord", ["Baalzakar was a good dog. He kept you busy, just as I told him to. This castle is mine now. When you are dead, the kingdom is next."]],
			["say", "leader", ["I've never heard that name. But I know what you did to this town."]],
			["say", "knight", ["%s was my friend. So was Rowan. I'm not going anywhere." % first]],
			["run", {"k1": 340.0}, 1.6], ["say", "k1", ["The people are out, my lady! They went through the cellar, while Rowan kept him talking. Every one of them!"]],
			["say", "saint", ["Then he won, Godwin. Now it's our turn."]],
			["say", "lord", ["Do you see these helmets on my belt? The men who wore them were brave, too. I have room for a few more."]],
			["say", "leader", ["He's all iron! Use hammers and magic. And if he points at somebody, protect them!"]], ["dark", 0.6]]}


######################################### Tales ##############################################

# The peaceful visit, long before the end. Nobody fights here.
const PEACE := {
	"cast": {"rowan": {"file": FOLK + "knight_rowan.png", "name": "Sir Rowan", "x": 372.0, "left": true}, "rosamund": {"file": FOLK + "knight_rosamund.png", "name": "Dame Rosamund", "x": 434.0, "left": true},
		"wystan": {"file": FOLK + "knight_wystan.png", "name": "Sir Wystan", "x": 500.0, "left": true}, "girl": {"file": DIR + "village/girl.png", "name": "Little girl", "x": 330.0, "left": true, "back": true}},
	"before": [["say", "rowan", ["...so this old knight comes home from the war. Forty years, he has been away! He knocks on his own door, and his wife opens it, and she says..."]],
		["say", "rosamund", ["Rowan. We have visitors."]], ["say", "rowan", ["Later, little one. Remember where we were. She opens the door."]],
		["say", "wystan", ["Welcome to Ashford! It's the last town beyond the river, and the demons are afraid of it. Mostly of me."]],
		["say", "rosamund", ["They haven't tried yet, Wystan. That isn't the same thing."]],
		["say", "rowan", ["There are three of us and four hundred of them. So we don't need heroes here. We need walls, and somebody who listens."]]],
	"ask": "How can we help before we move on?", "ways": [
		{"text": "Help Wystan to mend the castle gate.", "foes": [], "tired": 0.5, "gain": {"rations": 3}, "say": "Show us that gate. We know what happens to a village with a bad one."},
		{"text": "Sit down, and listen to Sir Rowan.", "foes": [], "calm": 10, "say": "So. She opens the door. And then?"}],
	"after": [["say", "rosamund", ["If it ever gets bad, everybody goes into the castle, and Rowan stands at the door. That is the whole plan."]],
		["say", "leader", ["And who gets Rowan out?"]], ["say", "rowan", ["Ha! I've never thought about that."]],
		["say", "girl", ["Sir Rowan! What did she SAY?"]], ["say", "rowan", ["Where was I? The door! She opens it, she looks at him, and she says..."]], ["wait", 0.6],
		["say", "wystan", ["There's the bell for the watch. Your turn, old man!"]], ["say", "rowan", ["Next time, little one. I promise."]]]}

# The last mission. It starts on the road, with everybody who got out.
const FIRE := {
	"cast": {"leader": {"x": 232.0}, "c0": {"x": 180.0, "back": true}, "c1": {"x": 128.0}, "c2": {"x": 76.0, "back": true}, "c3": {"x": 26.0},
		"saint": {"file": DIR + "story/saintess.png", "name": "The Dawnlit Staff", "x": 290.0, "back": true}, "hamo": {"file": FOLK + "knight_hamo.png", "name": "Sir Hamo", "x": 372.0, "left": true}, "girl": {"file": DIR + "village/girl.png", "name": "Little girl", "x": 424.0, "left": true},
		"a": {"file": FOLK + "woman_a.png", "name": "Woman from Ashford", "x": 476.0, "left": true, "back": true}, "b": {"file": FOLK + "man_d.png", "name": "Man from Ashford", "x": 524.0, "left": true}, "d": {"file": FOLK + "guard_f.png", "name": "Soldier", "x": 760.0, "left": true}},
	"before": [["say", "hamo", ["Don't draw! It's only us. Sixty people, two goats, and me. I am taking them over the bridge."]],
		["say", "saint", ["Hamo! What happened to Ashford?"]], ["say", "hamo", ["It came out of the forest at dusk. One demon, as tall as the gate, with a whole army behind him. He knocked once."]],
		["say", "girl", ["Sir Rowan stayed at the door, so that we could run. He was telling us the joke again. But he didn't get to the end."]],
		["say", "hamo", ["Sabine has gone ahead to warn the queen. She rides faster than I do. Everything rides faster than I do.", "Maude is still holding the Dead Wood behind you, so nothing will bite you in the back."]],
		["run", {"d": 580.0}, 1.2], ["say", "d", ["Help! There are nine of us left on the road, and they're all around us! We can't hold them any longer!"]],
		["say", "hamo", ["GO! I've got the little ones!"]]],
	"ask": "Those soldiers are all that stands between the demons and these people. How do we help them?", "ways": [
		{"text": "Stand beside them, in the middle of the road.", "foes": ["cleaver", "orc", "drummer"], "say": "Make some room in that line! We're coming in!"},
		{"text": "Come out of the trees, behind the demons.", "foes": ["cleaver", "orc", "drummer"], "hurt": 0.2, "tired": 0.5, "say": "Through the trees, and quietly. They're all looking the other way."}],
	"after_cast": {"leader": {"x": 250.0}, "c0": {"x": 200.0, "back": true}, "c1": {"x": 156.0}, "c2": {"x": 110.0, "back": true}, "c3": {"x": 68.0},
		"captain": {"file": DIR + "demons/vorgath.png", "name": "Vorgath", "x": 500.0, "foe": true}, "saint": {"file": DIR + "story/saintess.png", "name": "The Dawnlit Staff", "x": 304.0, "back": true},
		"k1": {"file": FOLK + "dawn_captain.png", "name": "Captain Godwin", "x": 340.0}, "s2": {"file": FOLK + "guard_c.png", "name": "Soldier", "x": -110.0}, "s3": {"file": FOLK + "guard_f.png", "name": "Soldier", "x": -160.0, "back": true}},
	"after": [["say", "captain", ["Hah... You think that this is the end? I am only the BEGINNING."]],
		["say", "captain", ["There are five of us, little candle. Five Generals, and I was only the first one through the door. One of the others is already in your lands, and she never needed a portal."]],
		["fall", "captain"], ["wait", 0.6], ["say", "saint", ["Five of them..."]], ["say", "leader", ["Four."]], ["shake", 4.0], ["wait", 0.8],
		["say", "leader", ["Listen! The war drums have stopped, all over the town."]],
		["say", "saint", ["They're running, and their portal is burnt out. No more of them can come through. Look up! I can feel the morning."]],
		["say", "knight", ["I found Rowan. He's sitting against the cellar door. He was still holding it shut.", "I'll carry his shield home. He never liked it when somebody else touched it."]], ["wait", 0.8],
		["run", {"s2": 420.0, "s3": 464.0}, 2.6], ["face", "s2", "left"], ["face", "s3", "left"],
		["say", "s2", ["He's dead! The Dawnlit Staff has killed the giant!"]],
		["face", "saint", "left"], ["say", "saint", ["I struck him, yes. But I didn't stand here alone. They'll sing mostly about me, because they know my name. I will tell everybody who was here."]],
		["say", "leader", ["Tell them about Rowan first."]], ["say", "saint", ["I will."]],
		["say", "leader", ["Baalzakar was carrying orders from somebody called Rhazul, who is gathering her packs in the Sect Lands. That must be the General whom he meant. The Black Knight has gone there, too.", "But not tonight. Tonight, we go home."]]]}
