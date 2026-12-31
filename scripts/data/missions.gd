extends RefCounted
# Act 1 on the war map (GDD 6.2, 6.4, 6.9): the places, the roads between them and what has to
# be done at each. Shown by scripts/world/map_scene.gd, run by main.gd (_mission).
#
# NODES  level (how strong its demons are, growth.gd), at (picture px), place (the painted backdrop), kind, goal (words in the panel), foes (faces
#        in the panel), gold, dark (needs a torch), rest (a hub once it is won), paper (a contract of
#        the guild: Hale pays for it), after (the order the story suggests; nothing is locked)
# ROADS  [from, to, kind, points, known after]   safe | patrolled (ambushes) | hazardous (tiring); the last is a place that must be won before we know that road
# TALES  the scene before the fight, the ways to do it, the scene after it. Steps: see prologue.gd.
#        way: foes (none = nobody fights here), hurt (they start hurt, 0..1), loud (raises the alert),
#        gain (supplies), calm (for everybody)
# West of the river the queen's people still live and her soldiers stand; the war begins at the bridge.

const Cfg = preload("res://scripts/core/cfg.gd")
const Skills = preload("res://scripts/data/skills.gd")
const Ashford = preload("res://scripts/data/ashford.gd")
const DIR := "res://assets/sprites/characters/"
const START := "city"
const FIERCE := {"fort": 1.27, "captain": 1.2, "castle": 1.4, "mine": 1.1}       # a last stand: tougher demons, but only when the one in HELP fights beside the company
const HELP := {"captain": "saintess", "fort": "saintess", "mine": "tomas"}      # who fights beside the company there, in the story spot
const BOSS := "captain"
const LAST := "castle"             # the end of the act: burning Ashford. Nobody knows of it before the Raid Captain is dead
const LORD := "vorgath"            # who came through the real portal, and waits in the castle yard of Ashford
const DRUMS := 1.07                # Vorgath is stronger while his drums beat
const SHOT := 0.12                 # the archers of Ashford hit him first, when we have freed them
const RANK_EASE := 0.88            # the Raid Captain's guard is weaker than he is
const MINE_EASE := 1.12             # three fights in a row, by people of level 4
const REST := 0.35                  # how much of what is missing comes back between two fights
const REST_BOSS := 0.6

const NODES := {
	"city": {"name": "Morrowgard", "at": Vector2(106, 180), "place": "city_gate", "kind": "Home", "goal": "You can find beds, bread and the guild's board here. Walk back in."},
	"meadow": {"name": "Queen's fields", "level": 1, "at": Vector2(168, 252), "place": "queens_fields", "kind": "Our own people",
		"goal": "The army drills here between the haystacks. Hear how the war is going before you walk into it."},
	"chapel": {"name": "Roadside chapel", "level": 2, "at": Vector2(206, 187), "place": "roadside_chapel", "kind": "Contract", "paper": "chapel", "after": ["meadow"],
		"goal": "People went to this chapel, and nobody has come back.", "foes": ["thrall", "hound"]},
	"fields": {"name": "Burned fields", "level": 2, "at": Vector2(268, 146), "place": "burned_fields", "kind": "Contract", "paper": "fields", "after": ["meadow"],
		"goal": "The farmers want to sow again, but the hounds still hunt there.", "foes": ["hound", "imp"]},
	"camp": {"name": "Border camp", "level": 1, "at": Vector2(297, 205), "place": "border_camp", "kind": "First fight", "gold": 10, "rest": true, "after": ["meadow"],
		"goal": "The soldiers who guard the river sleep here. Demons swim across at night and attack them.", "foes": ["goblin", "hound", "imp"]},
	"bridge": {"name": "Old stone bridge", "level": 3, "at": Vector2(342, 192), "place": "stone_bridge", "kind": "Our soldiers", "gold": 5, "after": ["camp"],
		"goal": "The queen's soldiers hold this bridge. On the far side, the land belongs to the demons."},
	"field": {"name": "The Long Field", "level": 4, "at": Vector2(186, 96), "place": "long_field", "kind": "Battle with the army", "gold": 15, "after": ["camp", "mine"],
		"goal": "The main army is marching to join the Dawnlit Staff at the frontier. The demons want to stop it here, in the open.", "foes": ["cleaver", "hound", "goblin"]},
	"fort": {"name": "Frontier fort", "level": 5, "at": Vector2(336, 74), "place": "frontier_fort", "kind": "Under attack", "gold": 25, "after": ["field"],
		"goal": "The Dawnlit Staff took this fort with a few guards, and the demons want it back. Help her hold it, and they can't send help to the Raid Captain.", "foes": ["ogre", "cleaver", "ironclad", "drummer"], "rest": true},
	"mine": {"name": "Old mine", "level": 4, "at": Vector2(347, 322), "place": "old_mine", "kind": "Rescue", "gold": 30, "iron": 3, "after": ["bridge"], "dark": true,
		"goal": "Five Mountain Dwellers are trapped in there, and demons come up out of it every night. Bring a torch.", "foes": ["goblin", "imp", "hound", "ogre"]},
	"depot": {"name": "Raider depot", "level": 5, "at": Vector2(440, 206), "place": "raider_depot", "kind": "Raid", "gold": 20, "after": ["bridge"],
		"goal": "Everything they stole is stored here. If you burn it, the Raid Captain will have fewer fighters.", "foes": ["orc", "cleaver", "drummer"]},
	"forest": {"name": "Northern forest", "level": 5, "at": Vector2(442, 108), "place": "forest_road", "kind": "Rescue", "gold": 15, "after": ["bridge"],
		"goal": "A patrol of eight soldiers went in and never came out.", "foes": ["orc", "hound", "imp"]},
	"village": {"name": "Our village", "level": 6, "at": Vector2(587, 218), "place": "village_ruins", "kind": "Liberate", "gold": 0, "rest": true, "after": ["bridge"],
		"goal": "This is home, or what is left of it.", "foes": ["cleaver", "twinblade", "drummer"]},
	"edge": {"name": "Edge of the Dead Wood", "level": 7, "at": Vector2(642, 184), "place": "deadwood_edge", "kind": "Battle with the army", "gold": 20, "after": ["village"],
		"goal": "The queen's army is fighting the demons here, so nobody is watching the trees. It's our best way into the wood.", "foes": ["cleaver", "orc", "hound", "goblin"]},
	"deadwood": {"name": "The Dead Wood", "level": 7, "at": Vector2(604, 152), "place": "forest_dead", "kind": "Free the prisoners", "gold": 30, "rest": true, "after": ["edge"],
		"goal": "Nothing has grown here since the summoning stones woke up. The demons keep their prisoners between the stones.", "foes": ["ogre", "cleaver", "ironclad", "drummer"]},
	"captain": {"name": "Baalzakar", "level": 8, "at": Vector2(599, 94), "place": "captains_camp", "kind": "Our enemy", "gold": 40, "after": ["deadwood"],
		"goal": "Baalzakar burned our home. The Dawnlit Staff wants to put out his summoning stones, and she can't do it alone.", "foes": ["goblin", "orc", "drummer", "captain"]},
	"ashford": {"name": "Ashford", "level": 5, "at": Vector2(513, 123), "place": "ashford", "kind": "Our own people", "after": ["bridge"],
		"goal": "This is the last town beyond the river that still stands. Three of the queen's knights guard it."},
	"castle": {"name": "Ashford Castle", "level": 8, "at": Vector2(513, 86), "place": "ashford_fire", "kind": "Last battle of the act", "gold": 40, "after": ["captain"],
		"goal": "Ashford is burning. Something huge came through the portal, and it went straight there.", "foes": ["cleaver", "orc", "drummer", "twinblade"]},
}

const ROADS := [
	["city", "meadow", "safe", [Vector2(133, 196), Vector2(137, 230)]],
	["meadow", "chapel", "safe", [Vector2(137, 230), Vector2(133, 196), Vector2(165, 191), Vector2(198, 183)]],
	["city", "chapel", "safe", [Vector2(118, 184), Vector2(128, 190), Vector2(165, 191), Vector2(198, 183)], "meadow"],
	["chapel", "fields", "patrolled", [Vector2(222, 181), Vector2(240, 173), Vector2(241, 153), Vector2(250, 145)]],
	["chapel", "camp", "safe", [Vector2(222, 181), Vector2(240, 173), Vector2(258, 175), Vector2(284, 184)], "meadow"],
	["fields", "camp", "patrolled", [Vector2(250, 145), Vector2(241, 153), Vector2(240, 173), Vector2(258, 175), Vector2(284, 184)], "meadow"],
	["meadow", "camp", "safe", [Vector2(220, 231), Vector2(246, 210)]],
	["camp", "bridge", "safe", [Vector2(318, 194)]],
	["meadow", "field", "safe", [Vector2(137, 230), Vector2(133, 196), Vector2(165, 191), Vector2(198, 183), Vector2(184, 167), Vector2(180, 150), Vector2(185, 130), Vector2(183, 108)]],
	["city", "field", "safe", [Vector2(118, 184), Vector2(128, 190), Vector2(165, 191), Vector2(198, 183), Vector2(184, 167), Vector2(180, 150), Vector2(185, 130), Vector2(183, 108)], "meadow"],
	["chapel", "field", "safe", [Vector2(198, 183), Vector2(184, 167), Vector2(180, 150), Vector2(185, 130), Vector2(183, 108)], "meadow"],
	["field", "fort", "hazardous", [Vector2(250, 90), Vector2(300, 88)]],
	["bridge", "mine", "hazardous", [Vector2(388, 201), Vector2(413, 224), Vector2(402, 252), Vector2(378, 290)]],
	["bridge", "depot", "patrolled", [Vector2(388, 201)]],
	["bridge", "forest", "hazardous", [Vector2(384, 186), Vector2(402, 142)]],
	["depot", "village", "patrolled", [Vector2(480, 231), Vector2(538, 230)]],
	["forest", "village", "patrolled", [Vector2(500, 128), Vector2(548, 178)]],
	["village", "edge", "safe", [Vector2(610, 206), Vector2(632, 202)]],
	["edge", "deadwood", "hazardous", [Vector2(632, 168)]],
	["deadwood", "captain", "patrolled", [Vector2(603, 122)]],
	["forest", "ashford", "patrolled", [Vector2(478, 128)]],
	["ashford", "village", "patrolled", [Vector2(516, 140), Vector2(548, 178)]],
	["ashford", "castle", "safe", [], "captain"],
	["captain", "castle", "safe", [Vector2(566, 98), Vector2(556, 122)], "captain"],
]

const ALERTS := ["Low", "Raised", "High"]
const AMBUSH := [0.12, 0.3, 0.5]    # chance per patrolled road, by alert
# Who roams there, by the level of the place: on the road, at night, and when the company hunts them.
const ROAMERS := {
	1: [["hound", "goblin"], ["goblin", "goblin", "imp"], ["hound", "thrall", "imp"]],
	3: [["orc", "goblin", "imp"], ["cleaver", "hound"], ["orc", "hound", "goblin"]],
	5: [["orc", "cleaver", "drummer"], ["twinblade", "orc"], ["ogre", "orc"], ["orc", "orc", "goblin"], ["cleaver", "orc", "imp"]]}
const HARD_ROAD := 0.5              # extra tiredness on a hazardous road
const BLIND := 6                    # stress for everybody who goes into the dark without a torch

const TALES := {
	"meadow": {
		"cast": {"cap": {"file": DIR + "city/knight_captain.png", "name": "Captain Harrow", "x": 366.0, "left": true}, "farmer": {"file": DIR + "city/man_d.png", "name": "Farmer Alden", "x": 436.0, "left": true, "back": true}},
		"before": [["say", "cap", ["So you're from the guild? Good, we need everyone we can get. You'll find no demons here yet, only the people we are fighting for."]],
			["say", "farmer", ["We're bringing in the hay while we still can. My sons are over there, learning to hold a spear. Last year, they were learning to hold a plough."]],
			["say", "cap", ["The war is at the river, half a day east. The camp there needs help tonight. North of here, I'm gathering the main army in the Long Field. The Dawnlit Staff has already gone ahead to the frontier, and she doesn't like to wait."]]],
		"ask": "The recruits are watching us. What do we do before we go?", "ways": [
			{"text": "Show the recruits how to stand.", "foes": [], "tired": 0.5, "calm": 8, "say": "Keep your feet apart and your shield up. And breathe. Everybody forgets to breathe."},
			{"text": "Help with the hay.", "foes": [], "tired": 0.5, "gain": {"rations": 4}, "say": "Give me that fork. I haven't forgotten how to do this."}],
		"after": [["say", "farmer", ["You're good people. If you come back this way, my door is open."]], ["say", "cap", ["Go to the camp first. Ask for Sergeant Wyll, and tell him that I haven't forgotten him.", "And when you are back in the city, take this letter to the castle. It's for the knights of the round table."]]]},
	"camp": {
		"cast": {"sergeant": {"file": DIR + "city/guard_a.png", "name": "Sergeant Wyll", "x": 372.0, "left": true}, "picket": {"file": DIR + "city/guard_b.png", "name": "Picket", "x": 440.0, "left": true, "back": true}},
		"before": [["say", "sergeant", ["So you're what the guild sent us? No offence, but I asked for two hundred soldiers.", "The demons swim across the river at dusk. Every night there are more of them and fewer of us."]],
			["say", "picket", ["Sergeant, over there! They're early!"]]],
		"ask": "How should we meet them?", "ways": [
			{"text": "Hold the fires with the guards.", "foes": ["goblin", "hound", "imp"], "hurt": 0.15, "say": "Keep your backs to the fire, and let them come into the light."},
			{"text": "Charge at them before they are ready.", "foes": ["goblin", "hound"], "loud": true, "say": "We're not waiting for them tonight. GO!"}],
		"after": [["say", "sergeant", ["Hah! This will be my first good sleep in a month. There is always a place by the fire for you here.", "The bridge is just east of here, and it is still ours. Once you cross it, there is nobody left to ask for help."]]]},
	"chapel": {
		"cast": {},
		"standing": true, "before": [],
		"ask": "They've seen us! They were waiting between the graves. How do we fight them?", "ways": [
			{"text": "Ring the chapel bell. They hate that sound.", "foes": ["thrall", "thrall", "hound"], "loud": true, "hurt": 0.2, "say": "Wake up, all of you!"},
			{"text": "Fight them here, without making any noise.", "foes": ["thrall", "thrall", "hound"], "say": "Quickly, and no shouting. This is still a chapel."}],
		"after": [["with", "anselm", "anselm", ["Look at these candles. No priest ever places them in a ring."]], ["say", "leader", ["They were praying, but I don't know to whom. Let's light the proper candles and go."]]]},
	"fields": {
		"cast": {"guard": {"file": DIR + "city/guard_d.png", "name": "Wounded guard", "x": 470.0, "left": true},
			"dog": {"file": DIR + "demons/horned_hound_b.png", "name": "Horned hound", "x": 720.0, "foe": true}, "dog2": {"file": DIR + "demons/horned_hound.png", "name": "Horned hound", "x": 790.0, "foe": true, "back": true}},
		"before": [["run", {"guard": 350.0}, 1.3], ["say", "guard", ["Help! Over here! There are hounds in these fields!", "Four of us came to clear them out so that the farmers can sow again. They bit me in the leg, and I told the others to run."]],
			["shake", 2.0], ["run", {"dog": 520.0, "dog2": 580.0}, 1.2], ["face", "guard", "right"], ["say", "guard", ["They've smelled the blood. Here they come!"]]],
		"ask": "How should we deal with the hounds?", "ways": [
			{"text": "Throw them some meat, then strike.", "foes": ["hound", "hound", "imp"], "hurt": 0.25, "cost": {"rations": 2}, "say": "Get behind us, and throw them this meat. While they eat, we strike."},
			{"text": "Shout, so that they leave the guard alone.", "foes": ["hound", "hound", "imp"], "loud": true, "say": "Here, dogs. Come HERE!"}],
		"after_cast": {"guard": {"file": DIR + "city/guard_d.png", "name": "Wounded guard", "x": 350.0, "left": true}, "farmer": {"file": DIR + "city/man_b.png", "name": "Old farmer", "x": 700.0, "left": true}},
		"after": [["say", "guard", ["You came just in time. The leg will heal. Everybody at the queen's fields will hear who saved me."]],
			["walk", "farmer", 430.0, 1.8], ["say", "farmer", ["Are they gone? Really gone? Then I can sow again. Ash is good for barley, you know.", "Here, take some of last year's grain. And you, soldier, lean on me. I'll walk you back to your friends."]]], "gain": {"rations": 4}},
	"bridge": {
		"cast": {"ser": {"file": DIR + "city/guard_e.png", "name": "Bridge warden Tolly", "x": 372.0, "left": true}, "young": {"file": DIR + "city/guard_c.png", "name": "Spearman", "x": 438.0, "left": true, "back": true}, "hamo": {"file": DIR + "city/knight_hamo.png", "name": "Sir Hamo", "x": 506.0, "left": true}},
		"before": [["say", "ser", ["Halt! Ah, you're ours. Good. I'm tired of shouting that at things that don't stop."]],
			["say", "young", ["They tried to cross on the second night, and again on the fifth. We're still here. So is the bridge."]],
			["say", "ser", ["The queen's land ends at that last stone. Everything beyond it belongs to the demons. I can open the way for you, but I can't send anybody with you."]],
			["say", "hamo", ["Sir Hamo, of the round table! The queen sent me with their supper. I was going to have some of it myself, but have you seen how thin they are?"]]],
		"ask": "The wardens have been awake for two days. Do we help before we cross?", "ways": [
			{"text": "Carry their stores up from the cart.", "foes": [], "tired": 0.5, "gain": {"rations": 3, "torches": 1}, "say": "Sit down for an hour, all of you. We'll carry it."},
			{"text": "Ask what they have seen on the other side.", "foes": [], "say": "You watch that road all day. Tell us everything that moves on it."}],
		"after": [["say", "ser", ["Their depot lies straight ahead, and the forest is to the north. The burned village is behind all of that.", "But go south first, to the old mine. Demons climb out of it every night, and five Mountain Dwellers are trapped at the bottom. Their friends are at the entrance, and they can't get them out alone."]],
			["say", "young", ["We'll keep a lamp burning on the bridge. If you have to run, run towards the lamp."]], ["say", "hamo", ["Take this, too. It's my supper. I insist! ...Take it quickly, please, before I look at it again."]]], "gain": {"rations": 2}},
	"field": {
		"cast": {"cap": {"file": DIR + "city/knight_captain.png", "name": "Captain Harrow", "x": 344.0, "back": true}, "orc": {"file": DIR + "demons/war_cleaver.png", "name": "Orc cleaver", "x": 700.0, "foe": true}, "dog": {"file": DIR + "demons/horned_hound_b.png", "name": "Horned hound", "x": 760.0, "foe": true, "back": true}},
		"before": [["say", "cap", ["The Dawnlit Staff is a day ahead of us. She took the frontier fort with twenty guards, and now she has to hold it until the rest of us get there."]], ["shake", 3.0], ["run", {"orc": 500.0, "dog": 566.0}, 1.2],
			["say", "orc", ["Your holy woman is alone up there! Nobody is coming to help her!"]]],
		"ask": "They want to keep the army away from the fort. Where do we stand?", "ways": [
			{"text": "Stand in the line with the soldiers.", "foes": ["cleaver", "hound", "goblin"], "hurt": 0.25, "say": "We'll stand here, next to you. Nobody takes a step back."},
			{"text": "Run around the side and hit them hard.", "foes": ["cleaver", "goblin"], "loud": true, "say": "Keep them busy, Captain. We're going round!"}],
		"after_cast": {"cap": {"file": DIR + "city/knight_captain.png", "name": "Captain Harrow", "x": 372.0, "left": true}, "sold": {"file": DIR + "city/guard_c.png", "name": "Soldier", "x": 440.0, "left": true, "back": true},
			"late": {"file": DIR + "demons/war_orc.png", "name": "War orc", "x": 700.0, "foe": true}, "avice": {"file": DIR + "city/knight_avice.png", "name": "Dame Avice", "x": -60.0}},
		"after": [["shake", 2.0], ["run", {"late": 330.0}, 1.0], ["say", "sold", ["Look out! That one isn't dead!"]], ["sound", "arrow_in"], ["fall", "late"], ["run", {"avice": 312.0}, 1.6],
			["say", "avice", ["Dame Avice, of the round table. You're welcome."]], ["say", "leader", ["You hit him from up there? With one eye?"]], ["say", "avice", ["I only need one to aim."]], ["say", "cap", ["We held. Do you know how long it has been since I could say that?"]], ["say", "sold", ["Captain, there is smoke over the fort! They're attacking her right now!"]],
			["say", "cap", ["An army is slow, but you are not. Run ahead and tell her that we're coming."]]]},
	"fort": {
		"cast": {"leader": {"x": 214.0}, "c0": {"x": 168.0, "back": true}, "c1": {"x": 122.0}, "c2": {"x": 76.0, "back": true}, "c3": {"x": 32.0},
			"saint": {"file": DIR + "story/saintess.png", "name": "The Dawnlit Staff", "x": 376.0}, "godwin": {"file": DIR + "city/dawn_captain.png", "name": "Captain Godwin", "x": 432.0, "back": true},
			"k1": {"file": DIR + "city/dawn_guard_a.png", "name": "Dawn Guard", "x": 322.0, "back": true}, "k2": {"file": DIR + "city/dawn_guard_b.png", "name": "Dawn Guard", "x": 488.0},
			"d1": {"file": DIR + "city/guard_d.png", "name": "Soldier", "x": 640.0, "back": true, "down": true}, "s1": {"file": DIR + "city/guard_f.png", "name": "Soldier", "x": 272.0, "back": true}, "s2": {"file": DIR + "city/guard_c.png", "name": "Soldier", "x": 524.0, "back": true},
			"orc": {"file": DIR + "demons/war_ironclad.png", "name": "Ironclad orc", "x": 560.0, "foe": true}, "gob": {"file": DIR + "demons/war_goblin_b.png", "name": "War goblin", "x": 598.0, "foe": true, "back": true}, "orc2": {"file": DIR + "demons/war_cleaver.png", "name": "Orc cleaver", "x": 760.0, "foe": true}},
		"before": [["strike", "orc", "s2"], ["fall", "s2"], ["say", "godwin", ["Close the gap! Spears to the front! If this gate falls, there is nothing between them and the city!"]],
			["shake", 3.0], ["say", "godwin", ["Do you hear that drum? The harder it beats, the harder they fight. Somebody has to silence the drummer!", "And that big one wears iron! Swords slide right off it. Use a hammer, or crack the iron open first!"]],
			["strike", "gob", "k2"], ["say", "s1", ["My lady, there are only nine of us left!"]], ["strike", "saint", "orc"],
			["say", "saint", ["Then nine of us will hold it! The Dawn of Purity is watching, so stand up straight!"]], ["shake", 4.0], ["run", {"orc2": 626.0}, 1.0],
			["face", "saint", "left"], ["say", "saint", ["You there! Yes, you! Help us!"]], ["with", "anselm", "anselm", ["That is the Saintess, the Dawnlit Staff! That is really HER!"]], ["face", "saint", "right"]],
		"ask": "There's an ogre coming up the road behind them. What do we do?", "ways": [
			{"text": "Stand next to the Dawnlit Staff, in front of the gate.", "foes": ["cleaver", "ironclad", "goblin", "drummer"], "say": "We're with you! Tell us where you want us!"},
			{"text": "Stop the ogre before it reaches the gate.", "foes": ["ogre", "ironclad", "drummer"], "loud": true, "say": "Leave the big one to us!"}],
		"second": [["ironogre", "orc"], ["ironogre", "goblin", "orc"]],      # the other half of them, for each answer
		"after_cast": {"leader": {"x": 214.0}, "c0": {"x": 168.0, "back": true}, "c1": {"x": 122.0}, "c2": {"x": 76.0, "back": true}, "c3": {"x": 32.0},
			"saint": {"file": DIR + "story/saintess.png", "name": "The Dawnlit Staff", "x": 352.0, "left": true}, "godwin": {"file": DIR + "city/dawn_captain.png", "name": "Captain Godwin", "x": 408.0, "left": true, "back": true},
			"k1": {"file": DIR + "city/dawn_guard_a.png", "name": "Dawn Guard", "x": 466.0, "left": true}, "s1": {"file": DIR + "city/guard_f.png", "name": "Soldier", "x": 512.0, "left": true, "back": true}, "k2": {"file": DIR + "city/dawn_guard_b.png", "name": "Dawn Guard", "x": 340.0, "back": true, "down": true},
			"cap": {"file": DIR + "city/knight_captain.png", "name": "Captain Harrow", "x": 700.0, "left": true}, "s3": {"file": DIR + "city/guard_e.png", "name": "Soldier", "x": 760.0, "left": true, "back": true}},
		"after": [["say", "saint", ["The gate is still standing, and so are we. Thank you. I shouted at the first people I saw, and I was lucky that it was you."]],
			["say", "godwin", ["We were twenty this morning, my lady. I will need their names, all of them."]], ["say", "leader", ["We came from the village that burned. We know about names."]],
			["say", "saint", ["Then you know better than anybody why I am here. This is only the first step. We hold this fort, then we cross the river, and then we put out their summoning stones."]],
			["run", {"cap": 562.0, "s3": 616.0}, 1.4], ["say", "cap", ["The army is here, my lady. All of it, and most of it is out of breath."]], ["say", "s1", ["All hail the Dawn of Purity!"]],
			["say", "saint", ["Harrow will leave some soldiers on these walls and bring the rest over the river. Godwin rides with me. I must light the wards of the city again, because I can't leave them dark for long. You can find me at the cathedral.", "Thank you for standing with us. When I prayed just now, my goddess told me something. She said that I will see you again, and that it will be on a battlefield."]],
			["say", "godwin", ["And if you cross the river, look in on Ashford. Three knights of our table are guarding it, and one of them will tell you a joke."]], ["say", "leader", ["Did she say who wins?"]], ["say", "saint", ["No. She never tells me that part."]]]},
	"mine": {                              # Bekele and Tekle wait at the way in; Tekle fights beside us, unless he already came along
		"cast": {"bekele": {"file": DIR + "city/adv_tunneller_a.png", "name": "Bekele", "x": 366.0, "left": true, "back": true}, "tomas": {"file": DIR + "roster/shieldbearer_m.png", "name": "Tekle", "x": 462.0, "left": true}},
		"before": [["say", "bekele", ["You have weapons! Please, we need your help! But keep back from that hole. Demons climb out of it.", "I am Bekele, and I used to dig here. Five of our people were on their way to the city when the demons came down the road. So I hid them in the mine. I told them that it was safe."]],
			["say", "tomas", ["I'm Tekle Haile. I stayed behind to guard the way in. Then that hole broke open beside the door, and the demons went down after them.", "They're the same demons that burned the villages. They want this mine for something.", "They've closed the tunnel at the bottom with rocks and beams. They're still alive. Listen."]],
			["sound", "stone"], ["shake", 2.0], ["wait", 0.9], ["say", "leader", ["Somebody is knocking, far below us."]],
			["say", "tomas", ["Those rocks won't hold until morning. I'm going down there now. I'd much rather not go alone."]]],
		"ask": "Then we'll go together. But something is moving in that hole. What do we do?", "ways": [
			{"text": "Wait beside the hole, and catch them as they climb out.", "foes": ["goblin", "goblin", "imp"], "say": "Nobody makes a sound. Let them come to us."},
			{"text": "Roll barrels down the hole.", "foes": ["goblin", "goblin", "imp"], "hurt": 0.3, "loud": true, "say": "Everybody push! And then get ready!"}],
		"ranks": [["orc", "goblin", "hound", "goblin"], ["ogre", "goblin", "orc"]],
		"after_cast": {"bekele": {"file": DIR + "city/adv_tunneller_a.png", "name": "Bekele", "x": -60.0}, "tomas": {"file": DIR + "roster/shieldbearer_m.png", "name": "Tekle", "x": 330.0},
			"old": {"file": DIR + "city/dwarf_b.png", "name": "Old Gebre", "x": 456.0, "left": true, "hidden": true}, "d1": {"file": DIR + "city/dwarf_d.png", "name": "Mountain Dweller", "x": 520.0, "left": true, "hidden": true, "back": true}, "d2": {"file": DIR + "city/dwarf_e.png", "name": "Mountain Dweller", "x": 588.0, "left": true, "hidden": true}},
		"after": [["say", "tomas", ["It's over! It's me, Tekle! You can come out!"]], ["sound", "stone"], ["shake", 3.0], ["wait", 0.7], ["show", "old", 0.4], ["show", "d1", 0.4], ["show", "d2", 0.4],
			["say", "old", ["Tekle! We heard you shouting, and we thought that we were dreaming.", "Two of us can't walk. They will need somebody to lean on."]], ["say", "leader", ["Then they can lean on us."]],
			["run", {"bekele": 392.0}, 1.8], ["say", "bekele", ["Three, and two more in the tunnel. Five! All five of you!", "I told you that it was safe down here. I am so sorry."]], ["say", "old", ["You also came back for us, Bekele. Now stop talking, and show us the way out."]],
			["face", "bekele", "left"], ["run", {"old": -160.0, "d1": -160.0, "d2": -160.0, "bekele": -160.0}, 2.6],
			["say", "leader", ["Hold the light over there. The demons dug this tunnel themselves. It goes west, right under the city walls.", "And look at this drawing. Two stone hands, like the ones over the Abyss."]],
			["with", "bertram", "bertram", ["The very same. I would know them anywhere."]],
			["say", "leader", ["So they don't want the castle. They want the Abyss. Why would anybody want to break into that place?", "The Unbound Tome has to hear about this."]],
			["face", "tomas", "left"], ["say", "tomas", ["Our hall fell because nobody held the gate. I've thought about that every night.", "Tonight I'll sleep. And five people will eat soup because of you."]], ["thanks", "tomas"],
			["offer", "tomas", ["A wall is only as good as what stands behind it. I'd like to stand in front of you. Shall I come along?"], ["Come with us, Tekle.", "Not now, Tekle."],
				["Good. Tell me where to put my shield."], ["Then I'll walk them to the city. You will find me at the guild."], -160.0], ["complete"]],
		# Tekle's people are safe already (a company from before version 0.6.9.1): Bekele is alone, and it is his crew
		"known": {
			"ranks": [["orc", "goblin", "hound"], ["ogre", "goblin"]],      # smaller waves: nobody extra stands beside us
			"before": [["say", "bekele", ["You have weapons! Please, I need your help! But keep back from that hole. Demons climb out of it.", "I am Bekele, and this is my mine. My crew was digging at the bottom when that hole broke open, and the demons went down after them.", "They are the same demons that burned the villages. They want this mine for something.", "Five people! They have closed the tunnel with rocks and beams. Listen."]],
				["sound", "stone"], ["shake", 2.0], ["wait", 0.9], ["say", "leader", ["Somebody is knocking, far below us."]], ["say", "bekele", ["Those rocks will not hold until morning."]]],
			"after": [["say", "leader", ["It's over! You can come out!"]], ["sound", "stone"], ["shake", 3.0], ["wait", 0.7], ["show", "old", 0.4], ["show", "d1", 0.4], ["show", "d2", 0.4],
				["say", "old", ["We heard you, and we thought that we were dreaming.", "Two of us can't walk. They will need somebody to lean on."]], ["say", "leader", ["Then they can lean on us."]],
				["run", {"bekele": 392.0}, 1.8], ["say", "bekele", ["Three, and two more in the tunnel. Five! All five of you!"]], ["say", "old", ["Stop counting, Bekele, and show us the way out."]],
				["face", "bekele", "left"], ["run", {"old": -160.0, "d1": -160.0, "d2": -160.0, "bekele": -160.0}, 2.6],
				["say", "leader", ["Hold the light over there. The demons dug this tunnel themselves. It goes west, right under the city walls.", "And look at this drawing. Two stone hands, like the ones over the Abyss."]],
				["with", "bertram", "bertram", ["The very same. I would know them anywhere."]],
				["say", "leader", ["So they don't want the castle. They want the Abyss. Why would anybody want to break into that place?", "The Unbound Tome has to hear about this."]]]}},
	"depot": {
		"cast": {"sabine": {"file": DIR + "city/knight_sabine.png", "name": "Dame Sabine", "x": 330.0, "back": true}},
		"standing": true, "before": [],
		"ask": "Everything they stole from us is here. And this knight, Dame Sabine, has been hiding here for two days. She knows which guard sleeps. What do we do first?", "ways": [
			{"text": "Set fire to all of it.", "foes": ["ironogre", "orc", "drummer"], "loud": true, "hurt": 0.2, "deed": "burnt", "glad": "jun", "sour": "anselm", "say": "Light it. Don't leave a single sack... Wait. What is that coming through the smoke? It's wearing IRON!"},
			{"text": "Take back as much food as we can carry.", "foes": ["orc", "cleaver", "imp"], "gain": {"rations": 6, "water": 2}, "deed": "food", "glad": "anselm", "say": "Fill your packs first. It was our food anyway."},
			{"text": "Go in quietly, the way Sabine shows us.", "foes": ["orc", "cleaver"], "tired": 0.5, "gain": {"rations": 2}, "say": "You lead, and we'll walk where you walk."}],
		"after_cast": {"sabine": {"file": DIR + "city/knight_sabine.png", "name": "Dame Sabine", "x": 350.0, "left": true}},
		"after": [["with", "bertram", "bertram", ["They took our hinges, too. Why would they take the hinges?"]], ["say", "leader", ["One of those sacks had Edda's mark on it. They were eating our turnips!", "Hungry soldiers fight badly. That is true for demons, too."]], ["say", "sabine", ["Sabine, of the round table. I'm staying. Somebody has to count who comes looking for his supper. You never saw me."]]]},
	"forest": {
		"cast": {},
		"standing": true, "before": [],
		"ask": "The missing patrol came this way, and these orcs know where they are. How do we fight them?", "ways": [
			{"text": "Strike first, before they can call for help.", "foes": ["orc", "orc", "hound"], "hurt": 0.15, "say": "Now! Don't let them shout for the others!"},
			{"text": "Shout, so that the patrol can hear us.", "foes": ["orc", "orc", "hound", "imp"], "loud": true, "hurt": 0.35, "say": "PATROL! If you can hear us, throw everything you have at their backs!"}],
		"after_cast": {"scout": {"file": DIR + "city/guard_b.png", "name": "Lost scout", "x": 420.0, "left": true}, "scout2": {"file": DIR + "city/guard_a.png", "name": "Corporal Bede", "x": 484.0, "left": true, "back": true}},
		"after": [["say", "scout", ["You came for us! We had stopped believing that anybody would."]], ["say", "scout2", ["There were eight of us. The orcs dragged the other five away to the east, still alive. If you take back that village, we'll hold it for you. We owe you that."]]]},
	"village": {
		"cast": {"orc": {"file": DIR + "demons/war_cleaver.png", "name": "Orc cleaver", "x": 500.0, "foe": true}},
		"before": [["wait", 0.8], ["say", "leader", ["There is the oak. It's still standing.", "And there is the chapel door, hanging from one hinge."]], ["with", "bertram", "bertram", ["I kept that hinge oiled for eleven years."]], ["say", "orc", ["There are more of them? I thought we had burned this village already."]]],
		"ask": "The others are still asleep in the chapel. How do we get to them?", "ways": [
			{"text": "Take the back lanes, behind the houses.", "foes": ["cleaver", "orc", "drummer", "goblin"], "hurt": 0.2, "say": "We'll go behind the weaver's house and over the wall. Stay close to me."},
			{"text": "Walk up the middle of the street.", "foes": ["cleaver", "twinblade", "goblin"], "loud": true, "hurt": 0.2, "say": "We'll go in by the front. Look, their drummer is running away! Let him tell the others who is coming."}],
		"after": [["wait", 0.6], ["say", "leader", ["It's so quiet. There used to be children on this street.", "We'll bury them all properly, with their names. Then we'll go into the forest and finish this."]], ["with", "anselm", "anselm", ["I have their names. I wrote them on the wall in the city, and I know them by heart now."]]]},
	"edge": {                              # the queen's army fights in front of the wood
		"cast": {"leader": {"x": -40.0}, "c0": {"x": -96.0, "back": true}, "c1": {"x": -150.0}, "c2": {"x": -204.0, "back": true}, "c3": {"x": -256.0},
			"cap": {"file": DIR + "city/knight_captain.png", "name": "Captain Harrow", "x": 366.0}, "s1": {"file": DIR + "city/guard_c.png", "name": "Soldier", "x": 414.0, "back": true}, "s2": {"file": DIR + "city/guard_f.png", "name": "Soldier", "x": 318.0, "back": true}, "s3": {"file": DIR + "city/guard_e.png", "name": "Soldier", "x": 280.0, "down": true}, "s4": {"file": DIR + "city/guard_a.png", "name": "Soldier", "x": 342.0, "back": true}, "s5": {"file": DIR + "city/guard_b.png", "name": "Soldier", "x": 440.0, "back": true},
			"orc": {"file": DIR + "demons/war_cleaver.png", "name": "Orc cleaver", "x": 486.0, "foe": true}, "gob": {"file": DIR + "demons/war_goblin_b.png", "name": "War goblin", "x": 536.0, "foe": true, "back": true}, "orc2": {"file": DIR + "demons/war_orc.png", "name": "War orc", "x": 584.0, "foe": true}, "dog": {"file": DIR + "demons/horned_hound_b.png", "name": "Horned hound", "x": 740.0, "foe": true, "back": true}},
		"before": [["strike", "orc", "s1"], ["fall", "s1"], ["strike", "cap", "orc"], ["say", "cap", ["Close the gap! Nobody gives up one step of ground!"]],
			["say", "orc", ["Go home, little soldiers! These trees belong to us now!"]],
			["run", {"leader": 232.0, "c0": 180.0, "c1": 128.0, "c2": 76.0, "c3": 26.0}, 2.4], ["think", "leader", ["The queen's army is here. They're fighting for the edge of the wood."]],
			["face", "cap", "left"], ["say", "cap", ["You came! Good. The Dawnlit Staff is going around by the north with a few of her guards. She wants those summoning stones, and we're making all this noise so that nobody looks for her.",
				"But the demons keep prisoners in that wood. If we push any harder, they'll kill them first."]]],
		"ask": "The line is about to break. We can't walk past them. What do we do first?", "ways": [
			{"text": "Stand in the front line at once.", "foes": ["cleaver", "orc", "hound"], "hurt": 0.15, "say": "Step back and catch your breath. We'll take your place!"},
			{"text": "Get the wounded out first.", "foes": ["cleaver", "orc", "hound", "goblin"], "gain": {"medicine": 1}, "say": "Put your arm around my neck. I've got you. ...Now for the demons!"}],
		"after_cast": {"leader": {"x": 232.0}, "c0": {"x": 180.0, "back": true}, "c1": {"x": 128.0}, "c2": {"x": 76.0, "back": true}, "c3": {"x": 26.0},
			"maude": {"file": DIR + "city/knight_maude.png", "name": "Dame Maude", "x": -60.0}, "cap": {"file": DIR + "city/knight_captain.png", "name": "Captain Harrow", "x": 366.0, "left": true}, "s1": {"file": DIR + "city/guard_c.png", "name": "Soldier", "x": 414.0, "back": true, "down": true}, "s2": {"file": DIR + "city/guard_f.png", "name": "Soldier", "x": 318.0, "back": true}, "s3": {"file": DIR + "city/guard_e.png", "name": "Soldier", "x": 280.0, "down": true}, "s4": {"file": DIR + "city/guard_a.png", "name": "Soldier", "x": 342.0, "back": true}, "s5": {"file": DIR + "city/guard_b.png", "name": "Soldier", "x": 440.0, "back": true},
			"orc": {"file": DIR + "demons/war_cleaver.png", "name": "Orc cleaver", "x": 486.0, "foe": true, "down": true}, "gob": {"file": DIR + "demons/war_goblin_b.png", "name": "War goblin", "x": 536.0, "foe": true, "back": true}, "orc2": {"file": DIR + "demons/war_orc.png", "name": "War orc", "x": 584.0, "foe": true}, "dog": {"file": DIR + "demons/horned_hound_b.png", "name": "Horned hound", "x": 740.0, "foe": true, "back": true}},
		"after": [["say", "cap", ["Their first wave is broken! My soldiers will tell their grandchildren about that.", "But listen to those drums. The next wave is already coming."]], ["say", "leader", ["Can you hold them without us? Then we'll go in through the trees and get your people out."]], ["say", "cap", ["We can now. Go quietly. We'll make sure that they keep looking at us."]],
			["run", {"maude": 454.0}, 1.6], ["say", "maude", ["Dame Maude, of the round table! The queen has finally let me out! Where are they?"]], ["say", "cap", ["Everywhere, Dame Maude."]], ["say", "maude", ["GOOD! You go and do what you came for. Nothing gets past me into that wood behind you."]],
			["face", "cap", "right"], ["run", {"dog": 540.0}, 0.9], ["strike", "maude", "orc2"], ["strike", "orc2", "s2"], ["strike", "s2", "gob"], ["say", "cap", ["Shields up! For Morrowgard!"]], ["shake", 3.0]]},
	"deadwood": {
		"cast": {"woman": {"file": DIR + "city/woman_c.png", "name": "Prisoner", "x": 372.0, "back": true}, "sold": {"file": DIR + "city/guard_d.png", "name": "Captured soldier", "x": 424.0, "left": true, "back": true},
			"orc": {"file": DIR + "demons/war_ironclad.png", "name": "Ironclad orc", "x": 500.0, "foe": true}, "drum": {"file": DIR + "demons/war_drummer.png", "name": "War drummer", "x": 566.0, "foe": true, "back": true}},
		"before": [["think", "leader", ["I can still hear the battle behind us. Nobody has seen us yet. And there are the prisoners."]], ["say", "orc", ["Who is thirsty? Drink from the cup, and you will never be afraid again."]], ["say", "sold", ["Don't drink it! Bede's brother drank, and then he didn't know his own name!"]],
			["say", "orc", ["He is strong now. He doesn't need a name."]], ["with", "anselm", "anselm", ["So that is how they make the thralls. They were people. All of them were people."]]],
		"ask": "There is an ogre behind the stones, and the prisoners are tied up in between. What do we do?", "ways": [
			{"text": "Run in and break the cup before anybody drinks.", "foes": ["ogre", "cleaver", "ironclad"], "loud": true, "say": "NOBODY drinks tonight!"},
			{"text": "Wait for the drum, and move under its noise.", "foes": ["ironclad", "cleaver", "drummer", "orc"], "hurt": 0.2, "say": "Step when he beats. Stop when he stops."}],
		"after_cast": {"woman": {"file": DIR + "city/woman_c.png", "name": "Freed prisoner", "x": 372.0, "left": true}, "p1": {"file": DIR + "city/guard_f.png", "name": "Freed soldier", "x": 488.0, "left": true}, "p2": {"file": DIR + "city/guard_b.png", "name": "Freed soldier", "x": 540.0, "left": true, "back": true}, "sold": {"file": DIR + "city/guard_d.png", "name": "Freed soldier", "x": 430.0, "left": true, "back": true}},
		"after": [["say", "woman", ["I counted the days on this stone. I stopped at nineteen, because I was afraid of the number."]], ["say", "leader", ["Go down to the village. The oak is still standing, and nobody will hurt you there."]],
			["say", "sold", ["The orcs dragged five of us here from the northern forest. Two of us drank from the cup. You came in time for the rest."]],
			["say", "sold", ["The stones are just beyond these trees, and their Captain never leaves them. He is the strongest of them all, so don't go to him tired.", "There was a white light on that side last night. The orcs were afraid of it. I've never seen them afraid before.", "We'll leave you our fire. You will need it more than we do."]]], "gain": {"medicine": 1}},
	"captain": {
		"cast": {"captain": {"file": DIR + "demons/raid_captain.png", "name": "Baalzakar", "x": 470.0, "foe": true}},
		"before_cast": {"leader": {"x": -40.0}, "c0": {"x": -96.0, "back": true}, "c1": {"x": -150.0}, "c2": {"x": -204.0, "back": true}, "c3": {"x": -256.0},
			"saint": {"file": DIR + "story/saintess.png", "name": "The Dawnlit Staff", "x": 384.0}, "k1": {"file": DIR + "city/dawn_captain.png", "name": "Captain Godwin", "x": 336.0, "back": true}, "k2": {"file": DIR + "city/dawn_guard_b.png", "name": "Dawn Guard", "x": 420.0, "back": true}, "s1": {"file": DIR + "city/guard_d.png", "name": "Soldier", "x": 300.0, "back": true, "down": true}},
		"before": [["strike", "captain", "k2"], ["fall", "k2"], ["say", "captain", ["Is this the light that they sing about? I have seen candles burn longer than this!"]], ["strike", "saint", "captain"], ["say", "saint", ["Then come here, Baalzakar, and count how long I burn!"]],
			["strike", "captain", "saint"], ["shake", 4.0], ["say", "k1", ["My lady, there are only two of us left!"]],
			["run", {"leader": 262.0, "c0": 206.0, "c1": 150.0, "c2": 94.0, "c3": 40.0}, 2.2], ["say", "leader", ["Then count us, too!"]],
			["face", "saint", "left"], ["say", "saint", ["It's you! My goddess told me that I would see you again on a battlefield! I only wish that she had told me when.", "I can hold him, or I can hold his camp. I can't do both. Will you fight beside me once more?"]], ["say", "leader", ["To the end."]],
			["say", "saint", ["Godwin, watch the trees behind us, and let nobody through!"]], ["face", "k1", "left"], ["run", {"k1": -160.0}, 1.6], ["face", "saint", "right"],
			["say", "captain", ["You are from that village. I thought we had burned all of you!"]], ["say", "leader", ["Not all of us."]],
			["say", "captain", ["The knight left me here to guard the summoning stones, and then he rode on. He said that nobody would come. HE LIED!"]]],
		"ask": "This is the one who burned our home.", "ways": [
			{"text": "This is for Osric, for Hesper, and for all of them.", "foes": [], "say": "This is for every name on that wall."},
			{"text": "Say nothing, and draw your weapon.", "foes": [], "say": "..."}],
		"after_cast": {"captain": {"file": DIR + "demons/raid_captain.png", "name": "Baalzakar", "x": 470.0, "foe": true}, "saint": {"file": DIR + "story/saintess.png", "name": "The Dawnlit Staff", "x": 330.0}},
		"after": [["say", "saint", ["It's over, Baalzakar. Your guards are dead."]],
			["say", "captain", ["Hah... Hahaha... HAHAHAHA!"]], ["say", "leader", ["Why is he laughing?"]],
			["say", "captain", ["You fought so hard to reach me. All day long! And I only had to keep you here."]],
			["say", "leader", ["Keep us here? What for?"]],
			["say", "captain", ["Go and look behind my camp, little heroes. You're too late. Hahaha... too... late..."]],
			["fall", "captain"], ["shake", 3.0], ["wait", 0.7], ["say", "saint", ["He was only stalling. Come, quickly!"]]]},
	"ashford": Ashford.PEACE,
	"castle": Ashford.FIRE,
}

# ---- any order ----
# Nothing is locked, so some lines have a second version. [place, won or not won yet, the line, what is said then]
const INSTEAD := [
	["camp", true, "The war is at the river, half a day east. The camp there needs help tonight. North of here, I'm gathering the main army in the Long Field. The Dawnlit Staff has already gone ahead to the frontier, and she doesn't like to wait.", "You've already been to the river camp, so you know how bad it is. North of here, I'm gathering the main army in the Long Field."],
	["camp", true, "Go to the camp first. Ask for Sergeant Wyll, and tell him that I haven't forgotten him.", "Sergeant Wyll sent me word about you. He said that you were useful. He has never said that about me."],
	["edge", false, "I can still hear the battle behind us. Nobody has seen us yet. And there are the prisoners.", "Somebody is fighting at the edge of the wood, so nobody is watching this side. And there are the prisoners."],
	["bridge", true, "The bridge is just east of here, and it is still ours. Once you cross it, there is nobody left to ask for help.", "You've already been over the bridge? Then you know what we're holding back here."],
	["mine", true, "But go south first, to the old mine. Demons climb out of it every night, and five Mountain Dwellers are trapped at the bottom. Their friends are at the entrance, and they can't get them out alone.", "And thank you for the mine. There are no more demons behind us, so the army can march now."],
	["fort", true, "The Dawnlit Staff is a day ahead of us. She took the frontier fort with twenty guards, and now she has to hold it until the rest of us get there.", "The fort is holding, and that was your work. But the soldiers there need bread and arrows, and the demons want to stop our carts here."],
	["fort", true, "Your holy woman is alone up there! Nobody is coming to help her!", "No bread for your fort! Nobody gets past us!"],
	["fort", true, "They want to keep the army away from the fort. Where do we stand?", "They want to keep our carts away from the fort. Where do we stand?"],
	["fort", true, "Captain, there is smoke over the fort! They're attacking her right now!", "Captain, the road is clear! The carts can go through!"],
	["fort", true, "An army is slow, but you are not. Run ahead and tell her that we're coming.", "Then the fort will eat tonight. Thank you, all of you."],
	["fort", false, "It's you! My goddess told me that I would see you again on a battlefield! I only wish that she had told me when.", "I don't know who you are, but you are the best thing I've seen all night!"],
	["fort", false, "I can hold him, or I can hold his camp. I can't do both. Will you fight beside me once more?", "I can hold him, or I can hold his camp. I can't do both. Will you fight beside me?"],
	["captain", true, "You there! Yes, you! Help us!", "It's you again! Good! Help us!"],
	["captain", true, "That is the Saintess, the Dawnlit Staff! That is really HER!", "Hold on, my lady! We're coming!"],
	["captain", true, "The gate is still standing, and so are we. Thank you. I shouted at the first people I saw, and I was lucky that it was you.", "The gate is still standing, and so are we. Thank you. That is twice now that you came when I needed you."],
	["captain", true, "Then you know better than anybody why I am here. This is only the first step. We hold this fort, then we cross the river, and then we put out their summoning stones.", "Then you know better than anybody why I am here. The summoning stones are dark, but the demons who came through them are still hungry."],
	["captain", true, "Thank you for standing with us. When I prayed just now, my goddess told me something. She said that I will see you again, and that it will be on a battlefield.", "Thank you for standing with us. My goddess says that this was not our last battlefield. I'm beginning to think that she likes you."],
	["captain", true, "Harrow will leave some soldiers on these walls and bring the rest over the river. Godwin rides with me. I must light the wards of the city again, because I can't leave them dark for long. You can find me at the cathedral.", "Harrow and Godwin will hold these walls now. I must light the wards of the city again, because I can't leave them dark for long. You can find me at the cathedral."],
	["village", true, "There were eight of us. The orcs dragged the other five away to the east, still alive. If you take back that village, we'll hold it for you. We owe you that.", "There were eight of us. The orcs dragged the other five away to the east, still alive. We'll go to your village and help to hold it. We owe you that."],
	["ashford", true, "Friends? Thank the Mother! The town is lost, but the people aren't. They're all in the castle, and Rowan is holding the door.", "It's YOU! You came back! The town is lost, but the people aren't. They're all in the castle, and Rowan is holding the door. That was the whole plan, remember?"],
	["captain", true, "And if you cross the river, look in on Ashford. Three knights of our table are guarding it, and one of them will tell you a joke.", "The knights of the round table won't forget your faces. Neither will I."],
	["village", false, "Go down to the village. The oak is still standing, and nobody will hurt you there.", "Go back west, and don't stop before the stone bridge. The soldiers there will take you in."],
]
# What the war map says about a place: [place, once this is won, words]
const DEEDS := {                      # an answer that comes back in the scene before the fight: [place, who comes along, steps]
	"bread": ["field", {"third": {"file": DIR + "city/guard_b.png", "name": "Lieutenant Aldous", "x": -60.0}},
		[["run", {"third": 306.0}, 1.6], ["say", "third", ["Do you remember us? You shared your bread with the queen's Third! We'll take one of them for you."]]]],
	"no_bread": ["field", {}, [["say", "cap", ["We're short of spears today. The Third had to stop on the road and look for bread."]]]],
	"burnt": ["captain", {}, [["say", "captain", ["And you burned my bread! My raiders haven't eaten for days, and some of them have run away. The others will eat YOU!"]]]],
}
const NEWS := [
	["mine", "field", "Demons come up out of the mine every night, much too close to our soldiers. Bring a torch."],
	["field", "fort", "The fort needs bread and arrows. The demons want to stop our carts here, in the open."],
	["fort", "captain", "The Dawnlit Staff took this fort with a few guards, and the demons want it back. Help her hold it."],
	["depot", "captain", "Everything they stole is stored here. Nobody has told these raiders that their Captain is dead."],
]

static func goal(company, id: String) -> String:
	for n in NEWS:
		if n[0] == id and n[1] in won(company):
			return n[2]
	return NODES[LAST].goal if id == "ashford" and burns(company) else NODES[id].goal


# Ashford burns: from the Raid Captain's death on. Whoever walks to the town now walks into the last battle.
static func burns(company) -> bool:
	return BOSS in won(company)


# A step of a scene (or any part of it) with the lines that fit what has been done.
static func _fitting(company, what: Variant) -> Variant:
	if what is String:
		for l in INSTEAD:
			if l[2] == what and (l[0] in won(company)) == l[1]:
				return l[3]
		return what
	if what is Array:
		return what.map(func(w): return _fitting(company, w))
	return what


# Without their Captain the demons run: the village and the Dead Wood are free, also when we never went there.
static func scatter(company) -> void:
	for id in ["village", "deadwood"] + (["ashford"] if LAST in won(company) else []):
		if not id in won(company):
			company.flags["map_won"] = won(company) + [id]


# Where the company stands in every scene.
const PARTY := {"leader": {"x": 262.0}, "c0": {"x": 206.0, "back": true}, "c1": {"x": 150.0}, "c2": {"x": 94.0, "back": true}, "c3": {"x": 40.0}}


static func won(company) -> Array:
	var out: Array = company.flags.get("map_won", [])
	if "deadwood" in out and not "edge" in out:      # the wood is free, so the battle in front of it is over
		out = out + ["edge"]
	return out


static func alert(company) -> int:
	return clampi(int(company.flags.get("alert", 0)), 0, 2)


# Beyond the bridge the land is theirs.
const EAST := ["mine", "depot", "forest", "ashford", "village", "edge", "deadwood", "captain", "castle"]

static func side(id: String) -> String:
	return "east" if id in EAST else "west"


static func level(id: String) -> int:
	return int(NODES[id].get("level", 1))


static func roamers(id: String) -> Array:
	var best := 1
	for l in ROAMERS:
		if l <= level(id):
			best = l
	return ROAMERS[best]


# A won place where demons still pass by: they can be hunted there again and again.
static func hunting(company, id: String) -> bool:
	return id in won(company) and NODES[id].has("foes")


# ---- exploring: black mist lies over everything we have not reached yet ----

# Every place we have stood at. Nothing is locked: any place can be walked to, and passed by.
static func seen(company) -> Array:
	var out: Array = [START] + company.flags.get("map_seen", [])
	for id in won(company) + [company.flags.get("map_at", START)]:
		if not id in out:
			out.append(id)
	return out


# The roads we know of.
static func roads(company) -> Array:
	return ROADS.filter(func(r): return r.size() < 5 or r[4] in won(company))


# The unknown places at the end of a road we can see.
static func edge(company) -> Array:
	var known := seen(company)
	var out: Array = []
	for r in roads(company):
		for p in [[r[0], r[1]], [r[1], r[0]]]:
			if p[0] in known and not p[1] in known and not p[1] in out:
				out.append(p[1])
	return out


# The way to a place as far as we know it: it ends at the first unknown place.
static func way(company, from: String, to: String) -> Array:
	var known := seen(company)
	var out: Array = []
	for id in path(company, from, to):
		out.append(id)
		if not id in known:
			break
	return out


# The places on the shortest way (without the start), over known places if that is possible.
static func path(company, from: String, to: String) -> Array:
	var known: Array = _roads(company, from, to, seen(company))
	return known if not known.is_empty() else _roads(company, from, to, NODES.keys())


static func _roads(company, from: String, to: String, over: Array) -> Array:
	var far := {from: 0.0}              # how far it is to each place, in pixels of road
	var come := {}
	var next: Array = [from]
	while not next.is_empty():
		next.sort_custom(func(a, b): return far[a] < far[b])
		var a: String = next.pop_front()
		if a == to:
			var way: Array = []
			while a != from:
				way.push_front(a)
				a = come[a]
			return way
		for r in roads(company):
			for p in [[r[0], r[1]], [r[1], r[0]]]:
				if p[0] != a or not (p[1] == to or p[1] in over):
					continue
				var d: float = far[a] + _length(road(a, p[1])[1])
				if d < float(far.get(p[1], INF)):
					far[p[1]] = d
					come[p[1]] = a
					if not p[1] in next:
						next.append(p[1])
	return []


static func _length(points: Array) -> float:
	var d := 0.0
	for k in points.size() - 1:
		d += points[k].distance_to(points[k + 1])
	return d


# [kind, points from a to b]
static func road(a: String, b: String) -> Array:
	for r in ROADS:
		if (r[0] == a and r[1] == b) or (r[0] == b and r[1] == a):
			var pts: Array = [NODES[r[0]].at] + r[3] + [NODES[r[1]].at]
			if r[0] == b:
				pts.reverse()
			return [r[2], pts]
	return []


# The fights of a mission, one after another. What was left undone makes the last one harder.
static func fights(company, id: String, way: int) -> Array:
	var deeds: Array = company.flags.get("deeds", [])
	if id == LAST:                       # the road, the street, and the one who came through the portal
		var street: Array = ["twinblade", "ironclad", "goblin"]
		return [TALES[id].ways[way].foes.duplicate(), street, [LORD]]
	if id != BOSS:
		var foes: Array = TALES[id].ways[way].foes.duplicate()
		if alert(company) == 2 and foes.size() < 4 and NODES[id].kind in ["Under attack", "Raid", "Liberate"]:
			foes.append("imp")
		if id == "field" and "bread" in deeds:      # the queen's Third takes one of them
			foes.erase("goblin")
		if id == "field" and "no_bread" in deeds and foes.size() < 4:
			foes.append("imp")
		var t: Dictionary = TALES[id].known if TALES[id].has("known") and knows_tekle(company) else TALES[id]
		return [foes] + ([t.second[way]] if t.has("second") else t.get("ranks", []))
	# The Raid Captain stands behind his guard.
	var guard: Array = ["twinblade", "orc", "drummer"]
	if not "depot" in won(company):
		guard.insert(2, "goblin")
	if "burnt" in deeds:                 # nothing to eat: some of them have run away
		guard.erase("orc")
	var last: Array = ["captain", "ironogre"]
	if not "fort" in won(company):
		last.append("goblin")
	return [guard, last]


# Who fights beside the company there: ids of Skills.GUESTS. Tekle only until his people are safe. Against Vorgath there are three: Godwin, the knight we saved, and the Dawnlit Staff.
static func help(company, id: String, foes := []) -> Array:
	if id == LAST:
		return ["godwin", Ashford.alive(company), "saintess"] if LORD in foes else []
	return [HELP[id]] if HELP.has(id) and not (id == "mine" and knows_tekle(company)) else []


static func knows_tekle(company) -> bool:
	return "tomas" in company.flags.get("guild", []) or company.party.find("tomas") != null


# The picture behind a fight or a scene: the first fight for the mine is at the way in, and everything after it is down below.
# The end of the act begins on the road to Ashford, goes through its streets, and ends in the castle yard.
static func picture(id: String, first: bool, foes := []) -> String:
	if id == LAST:
		return "ashford_yard" if LORD in foes else "forest_road" if first else NODES[id].place
	return "mine_gate" if id == "mine" and first else NODES[id].place


# How strong the demons of one fight are, beside the level of the place.
static func fierce(id: String, foes: Array, help: bool, left_out := -1) -> float:
	if id == LAST:                       # left_out 0: his drums still beat (Ashford._burning)
		return (float(FIERCE[id]) if LORD in foes else 1.0) * (DRUMS if LORD in foes and left_out == 0 else 1.0)
	return (float(FIERCE.get(id, 1.0)) if help else 1.0) * (RANK_EASE if id == BOSS and not BOSS in foes else 1.0) * (MINE_EASE if id == "mine" else 1.0)


# How much comes back after a fight, when so many are left (this one included): a whole hour by the fire before Ashford,
# and everything once more if we have saved its healer.
static func rest(company, id: String, left: int) -> float:
	if id == LAST:
		return 1.0 if left == 3 or int(company.flags.get("left_out", -1)) != 2 else REST_BOSS
	return REST_BOSS if id == BOSS else REST


# The archers shoot before he reaches us.
static func shot(company) -> float:
	return 0.0 if int(company.flags.get("left_out", -1)) == 1 else SHOT


# Captain Harrow's letter for the knights in the castle: as long as there is still a war to win.
static func letter(company) -> bool:
	return "meadow" in won(company) and not company.flags.get("hall", false) and not BOSS in won(company)


# The scene before the next fight, when so many are left. "" = straight on.
static func between(id: String, left: int, way := 0) -> String:
	if TALES[id].has("second"):
		return ["ogre", "gate"][way]
	if id == BOSS:
		return "last"
	if id == LAST:
		return "camp" if left == 2 else "yard"
	return ("deep" if left == 2 else "end") if TALES[id].has("ranks") else ""


# What happens before the Raid Captain's guard and he himself come on (and deeper in the mine): who runs in, and what is said.
const RANKS := {
	"guard": {"come": {"raid_captain_b": 424.0, "war_orc_b": 500.0, "war_drummer": 640.0}, "back": 570.0,
		"say": [["captain", "Guards! Bring me their heads, and I'll hang them on my banner!"]], "then": [["leader", "He's hiding behind his guard. We'll have to cut our way to him."]]},
	"last": {"come": {"war_ogre_iron": 545.0}, "back": 440.0,
		"say": [["captain", "Useless! All of them, useless! Must I do everything myself?"], ["leader", "There's nobody left to hide behind."], ["captain", "Hide? I burned your village with my own hands. And I kept the biggest one for last!"]],
		"then": [["leader", "It's covered in iron from head to foot! Swords won't do much. Hit it with something heavy!"]]},
	"ogre": {"come": {"war_ogre_iron": 520.0, "war_orc": 604.0},
		"say": [["godwin", "The drum has stopped, and they're running!"], ["saint", "They aren't running, Godwin. They're making room."]],
		"then": [["leader", "Here comes the ogre, and it wears iron from head to foot! Hit it with something heavy!"], ["saint", "Catch your breath, and stay close to me!"]]},
	"gate": {"come": {"war_ogre_iron": 500.0, "war_goblin": 566.0, "war_orc": 622.0},
		"say": [["leader", "The ogre is down!"], ["godwin", "That was only the first one! Look behind it!"]],
		"then": [["saint", "Then we turn around, and we do it all again! Is everybody still standing?"], ["leader", "Still standing. This one wears iron. Hit it with something heavy!"]]},
	"deep": {"come": {"war_goblin_b": 430.0, "war_orc": 490.0, "horned_hound_b": 550.0, "war_goblin": 606.0},
		"say": [["leader", "This is the bottom. Follow the rails. They must be in that tunnel."], ["tomas", "Hold on in there! We're coming!"]], "then": [["leader", "There are more of them down here!"]]},
	"end": {"come": {"war_ogre": 520.0, "war_goblin": 430.0, "war_orc_b": 598.0},
		"say": [["leader", "Is that all of them?"], ["tomas", "No. Put your hand on the floor. It's shaking."]], "then": [["leader", "An ogre! They used it to break through the rock!"]]},
}


static func _rank(cast: Dictionary, steps: Array, r: Dictionary) -> void:
	for l in r.say.filter(func(w): return w[0] != "tomas" or cast.has("tomas")):
		steps.append(["say", l[0], [l[1]]])
	if r.has("back"):
		steps.append(["walk", "captain", r.back, 0.9])
		steps.append(["face", "captain", "left"])
	if not r.come.is_empty():
		var to := {}
		for f in r.come:
			cast[f] = {"file": DIR + "demons/%s.png" % f, "name": "Demon", "x": 700.0 + 50.0 * to.size(), "foe": true}
			to[f] = r.come[f]
		steps.append(["run", to, 1.1])
	for l in r.then:
		steps.append(["say", l[0], [l[1]]])


# The demons who are there whatever we choose stand in the scene from the start, in the looks of the fight.
# Returns for every way who else runs in after the choice: {who: x}.
static func _stand(company, node: String, t: Dictionary, place: String, cast: Dictionary) -> Array:
	var lists: Array = range(t.ways.size()).map(func(w):
		var l: Array = fights(company, node, w)[0]
		return l.slice(0, l.size() - 1) if company.party.living().size() == 1 else l)
	var here: Array = []
	for f in lists[0]:
		if lists.all(func(l): return l.count(f) > here.count(f)):
			here.append(f)
	here = here.filter(func(f): return Skills.FOES[f].row != "back") + here.filter(func(f): return Skills.FOES[f].row == "back")
	var add := func(who: String, foe: String, look: String, x: float):
		cast[who] = {"file": Cfg.BATTLE_FOE_DIR + look + ".png", "name": Skills.FOES[foe].name, "x": x, "foe": true, "back": Skills.FOES[foe].row == "back"}
	var looks: Array = Skills.looks(here, place)
	# places are kept free for whoever of the front row runs in later, so that nobody ends up behind the back row
	var is_back := func(f): return Skills.FOES[f].row == "back"
	var ahead: int = here.filter(func(f): return not is_back.call(f)).size()
	var first_back: int = lists.map(func(l): return l.filter(func(f): return not is_back.call(f)).size()).max()
	for k in here.size():
		add.call("foe%d" % k, here[k], looks[k], 440.0 + 66.0 * (first_back + k - ahead if is_back.call(here[k]) else k))
	return range(lists.size()).map(func(w):
		var late: Array = lists[w].duplicate()
		for f in here:
			late.erase(f)
		var to := {}
		var late_looks: Array = Skills.looks(late, place)
		for k in late.size():
			var who := "late%d_%d" % [w, k]
			add.call(who, late[k], late_looks[k], 720.0 + 60.0 * k)
			var before: int = late.slice(0, k).filter(func(f): return is_back.call(f) == is_back.call(late[k])).size()
			to[who] = 440.0 + 66.0 * (first_back + here.size() - ahead + before if is_back.call(late[k]) else ahead + before)
		return to)


# A scene for story_scene.gd: id = "m_<node>_before" or "m_<node>_after", or "m_captain_<rank>".
static func scene(company, id: String) -> Dictionary:
	var part := id.split("_")
	var node := part[1]
	if part[2] in Ashford.CHAPTERS:
		var d: Dictionary = Ashford.chapter(company, part[2])
		d.cast = PARTY.duplicate(true).merged(d.cast, true)
		d.steps = _fitting(company, d.steps)
		return d.merged({"crowd": ""})
	var t: Dictionary = TALES[node].duplicate(true)
	if t.has("known") and knows_tekle(company):
		t.merge(t.known, true)
		t.cast.erase("tomas")
		t.after_cast.erase("tomas")
	var cast := PARTY.duplicate(true)
	var steps: Array = [["wait", 0.6]]
	var place: String = picture(node, part[2] == "before")
	if part[2] == "before":
		cast.merge(t.cast, true)         # a place may also move the company
		var more: Array = []
		if t.get("standing", false):
			more = _stand(company, node, t, place, cast)
		elif NODES[node].get("dark", false):
			steps.append(["say", "leader", ["The torch is lit. When we go down, everybody stay inside the light." if company.flags.get("lit", false) else "We have no torches left, so we'll have to go in blind. Hold on to each other."]])
		steps += t.before
		for d in company.flags.get("deeds", []):
			if DEEDS.has(d) and DEEDS[d][0] == node:
				cast.merge(DEEDS[d][1], true)
				steps += DEEDS[d][2]
		cast.merge(t.get("before_cast", {}), true)
		steps.append(["ask", "leader", [t.ask], t.ways.map(func(w): return w.text), "way"])
		if not t.get("standing", false):
			steps.append(["reply", "way", t.ways.map(func(w): return ["leader", w.say])])
		else:
			steps.append(["come", "way", more])
		if node == BOSS:                 # he goes behind his guard
			var rank: Dictionary = RANKS.guard.duplicate(true)
			if "burnt" in company.flags.get("deeds", []):
				rank.come.erase("war_orc_b")
			_rank(cast, steps, rank)
		steps.append(["dark", 0.5])
	elif RANKS.has(part[2]):             # between the fights with the Raid Captain
		cast.merge(t.cast, true)
		if node == BOSS:
			cast["saint"] = {"file": DIR + "story/saintess.png", "name": "The Dawnlit Staff", "x": 316.0}
			cast.captain = cast.captain.duplicate()
			cast.captain.x = 540.0
		if node == "fort":               # whoever stood against us is beaten
			for k in ["orc", "gob", "orc2", "s2", "k2", "d1"]:
				cast.erase(k)
			cast.saint = cast.saint.merged({"x": 330.0}, true)
			cast.godwin = cast.godwin.merged({"x": 390.0}, true)
			cast.k1 = cast.k1.merged({"x": 288.0}, true)
			cast.erase("s1")
		if node == "mine":
			cast.erase("bekele")         # he waits at the way in
			if cast.has("tomas"):
				cast.tomas = {"file": cast.tomas.file, "name": cast.tomas.name, "x": 330.0}
		var rank: Dictionary = RANKS[part[2]].duplicate(true)
		if node == "mine" and knows_tekle(company):
			rank.come.erase("war_goblin" if part[2] == "deep" else "war_orc_b")
		_rank(cast, steps, rank)
		steps.append(["dark", 0.5])
	else:
		cast.merge(t.get("after_cast", {}), true)
		if node in ["camp", "fields", "meadow", "bridge", "ashford"]:
			cast.merge(t.cast)
		if node == LAST:
			place = "ashford_yard"
			var one: Dictionary = Ashford.ROSAMUND if Ashford.alive(company) == "rosamund" else Ashford.WYSTAN
			cast["knight"] = Ashford.at(one, 384.0)
		steps += t.after + [["dark", 0.8]]
	return {"place": place, "crowd": place + ("_third" if cast.has("third") else ""), "cast": cast, "steps": _fitting(company, steps)}
