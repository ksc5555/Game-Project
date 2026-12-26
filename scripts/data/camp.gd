extends RefCounted
# A night in the wild (GDD 4.4): the tasks by the fire, who is good at them, what the night does,
# and what the companions talk about. Shown by scripts/world/camp_scene.gd.
#
# Everyone gets one task; each task once, only "sleep" is open to all.
# company.flags: told {companion id: talks heard}, edge (sharpened weapons, for the next battle).

const PartyState = preload("res://scripts/data/party_state.gd")
const Greetings = preload("res://scripts/data/greetings.gd")

const TASKS := {
	"cook": {"name": "Cook", "icon": "meat", "text": "A warm meal. Everyone heals more.", "good": ["alchemist", "slinger", "tidecaller", "forgepriest"]},
	"tend": {"name": "Bandage", "icon": "bandage", "text": "Bandages everyone and heals the worst hurt.", "good": ["dawnpriest", "druid", "alchemist"]},
	"watch": {"name": "Keep watch", "icon": "torch", "text": "Fewer attacks at night, but little sleep.", "good": ["archer", "arbalister", "stalker", "ninja", "lamplighter"]},
	"calm": {"name": "Calm someone", "icon": "heart", "text": "Calms whoever is most afraid.", "good": ["dawnpriest", "monk", "talisman", "arcanist"]},
	"sharpen": {"name": "Sharpen", "icon": "sword", "text": "Everyone hits harder in the next battle.", "good": ["oathsworn", "shieldbearer", "runesmith", "forgepriest", "tidespear"]},
	"sleep": {"name": "Sleep early", "icon": "moon", "text": "This person heals more.", "good": []},
}
# The painted camp for a place: among trees, or by a ruined wall everywhere else.
const WOODS := ["forest_road", "forest_edge", "forest_deep", "forest_dead", "night_forest", "captains_camp"]

static func picture(place: String) -> String:
	return "night_camp_woods" if place in WOODS else "night_camp_ruins"


const HEAL := 0.55                          # of what is missing, for everybody
const COOK := [0.15, 0.25]                  # [anyone, someone good at it]
const TEND := [0.25, 0.4]
const EARLY := 0.25
const WATCHER := 0.5                        # the watcher's share of the healing
const MIND := 11
const CALM := [14, 24]
const EDGE := [0.08, 0.14]
const ATTACK := [0.15, 0.3, 0.45]           # chance of a night attack, by alert
const WATCHED := [0.35, 0.0]                # ... times this with someone on watch
const FIRES := {"big": {"mind": 6, "risk": 0.15}, "low": {"mind": 0, "risk": -0.05}}
const STARTLED := 6                         # stress when nobody saw them coming


static func good(c, task: String) -> bool:
	return c.cls in TASKS[task].good


static func risk(tasks: Dictionary, party, fire: String, alert: int, safe: bool) -> float:
	if safe:
		return 0.0
	var v: float = ATTACK[clampi(alert, 0, 2)] + FIRES[fire].risk
	for c in party.living():
		if tasks.get(c.id, "") == "watch":
			v *= WATCHED[int(good(c, "watch"))]
	return maxf(0.0, v)


# The whole night. tasks: {member id: task}. Changes the party and returns what to tell the player.
static func night(company, tasks: Dictionary, fire: String, kit: bool) -> Array:
	var p = company.party
	var lines: Array = []
	if kit:
		p.supplies.camp_kits = maxi(0, int(p.supplies.camp_kits) - 1)
	var full: bool = int(p.supplies.rations) >= p.ration_cost()
	p.supplies.rations = maxi(0, int(p.supplies.rations) - p.ration_cost())
	p.needs.tiredness = 0.0
	p.needs.thirst = 0.0
	if full:
		p.needs.hunger = 0.0
	else:
		lines.append("There was not enough to eat, so everyone slept badly.")
	var share := HEAL if full else HEAL * 0.5
	for c in p.living():
		if tasks.get(c.id, "") == "cook" and full:
			share += COOK[int(good(c, "cook"))]
			lines.append("%s made a warm meal out of very little." % c.name)
	var worst = null
	var afraid = null
	for c in p.living():
		if worst == null or float(c.hp) / c.max_hp() < float(worst.hp) / worst.max_hp():
			worst = c
		if afraid == null or PartyState.stress_of(c) > PartyState.stress_of(afraid):
			afraid = c
	for c in p.living():
		var t: String = tasks.get(c.id, "sleep")
		var part := share + (EARLY if t == "sleep" else 0.0)
		if t == "watch":
			part *= WATCHER
		c.heal(int(ceil((c.max_hp() - c.hp) * minf(1.0, part))))
		c.stamina = c.max_stamina()
		c.magic = c.max_magic()
		c.gain_mind(MIND + int(FIRES[fire].mind))
	for c in p.living():
		var k := int(good(c, tasks[c.id])) if tasks.has(c.id) else 0
		match tasks.get(c.id, ""):
			"tend":
				for x in p.living():
					x.treat()
				worst.heal(int(ceil(worst.max_hp() * TEND[k])))
				lines.append("%s changed every bandage, and took care of %s first." % [c.name, "their own" if worst == c else worst.name])
			"calm":
				afraid.gain_mind(CALM[k])
				lines.append("%s sat up %s." % [c.name, "alone until the fear passed" if afraid == c else "with %s until the fear passed" % afraid.name])
			"sharpen":
				company.flags["edge"] = EDGE[k]
				lines.append("%s sharpened everyone's weapons." % c.name)
	return lines


######################################### Talks ##############################################

# By the fire. {name} = the leader. answers: [what the leader says, what comes back].
const TALKS := {
	"yue": [
		{"say": ["You leave your left side open when you are tired, {name}. I saw it in the yard."],
			"answers": [["Why didn't you hit me there?", "Because I wanted to see if you knew."], ["Then stand on my left.", "I already do. Have you not noticed?"]]},
		{"say": ["My teacher could break a stone with one finger. Then the demons came, and one finger was not enough.", "I hit things with my whole hand now."],
			"answers": [["Do you miss your teacher?", "Every morning, at the first breath. Then I breathe out."], ["Show me how to break a stone.", "First carry it up a hill for ten years. Then we will talk."]]},
	],
	"bailian": [
		{"say": ["I wrote a charm for each of you. Do not read them. If you can read them, they have stopped working."],
			"answers": [["What does mine say?", "It says that you are not home. Death is very polite. It leaves a note and goes away."], ["Thank you, Bai Lian.", "Thank me when it burns. That means it did its work."]]},
		{"say": ["In the city I was paid by the coffin. I was getting rich, {name}.", "That is why I left."],
			"answers": [["You asked us for sixty gold.", "Yes. Leaving is expensive."], ["Then help us make fewer coffins.", "That is the first good order I have had all year."]]},
	],
	"hiraya": [
		{"say": ["The river is quiet tonight. I don't like a quiet river. It means that something is lying in it."],
			"answers": [["Do you want to move the camp?", "No. I want it to come out."], ["Try to sleep, Hiraya.", "I'm a turtle. I can sleep and be angry at the same time."]]},
		{"say": ["I had a boat once. She was called Patience. The demons burned her while I was asleep."],
			"answers": [["We'll find you another boat.", "I don't want another one. I want theirs."], ["Is that why you don't sleep much?", "That, and all of you snore."]]},
	],
	"brigid": [
		{"say": ["There is a mouse living in my shoulder. In the bark, here. Please do not wake it."],
			"answers": [["Doesn't it bother you?", "It pays its rent in seeds. That is more than most guests do."], ["What is it called?", "It has not told me yet. You must not rush a mouse."]]},
		{"say": ["You all look at the burned trees and see the end of something. I see a great deal of ash, and ash is where a forest begins."],
			"answers": [["Will it grow back in our time?", "No. But somebody will sit in its shade and not know our names. I like that."], ["Save some of your seeds for my village.", "I put them aside the day we met."]]},
	],
	"dawit": [
		{"say": ["Come and sit closer to the fire, {name}. A fire is a small forge, and a forge is a small church."],
			"answers": [["Do you pray to the fire?", "No, my friend. I pray near it, because my knees are old."], ["What are you making?", "Hinges, for the fort. A prayer is good, but a hinge holds the door."]]},
		{"say": ["I have buried two apprentices and a brother. I sang for each of them with a hammer in my hand.", "I am tired of that song."],
			"answers": [["Then teach us a better one.", "It has only three notes, and you must sing it badly. Listen."], ["We'll bring everyone home.", "Do not promise it. Only do it."]]},
	],
	"feldor": [
		{"say": ["You can put that fire out if you like. I have the lantern. I am not saying it is better than a fire. I am only saying it has never burnt anybody's boots."],
			"answers": [["We like the fire.", "Everybody does. Nobody writes a song about a lantern."], ["Does it ever go out?", "Twice. I got new fingers both times."]]},
		{"say": ["People ask if it hurts, {name}. It does. Then it itches for a week, and then I have an arm again.", "The itching is worse."],
			"answers": [["Do you ever miss the old ones?", "Only the one with the ring."], ["Has it ever grown back wrong?", "Once. Six fingers. It was a very good month for carrying things."]]},
	],
	"mulu": [
		{"say": ["You are all looking at my hammer. Go on, ask. Yes, I still count the hours. Every hour, my hand wants to hit something."],
			"answers": [["Nobody has to hear you now.", "No. But I like that you would."], ["Then hit something useful tomorrow.", "Ha! Now you sound like my grandmother."]]},
		{"say": ["The runes on that gate were not a lock, {name}. Not really. My grandmother taught me to read the old ones slowly, so I did.", "They said, \"Please do not open.\" Somebody wrote please."],
			"answers": [["Why did you open it, then?", "Because it was already open from the other side. I only moved the door."], ["Don't tell the others.", "I will tell them in daylight. Some words are too heavy for the night."]]},
	],
	"bertram": [
		{"say": ["I watched that gate for twelve winters. Do you know what I was watching for? Wolves and pedlars.", "Then came the one night that mattered. I was looking the right way, and it made no difference at all."],
			"answers": [["You held it long enough to save fourteen people.", "Fourteen people. Then I'll learn all their names. That's something I can still do."], ["Nobody could have held it.", "I know. That's what I'm afraid of."]]},
		{"say": ["This was my father's sword. He never drew it once. He said that was the whole point of a sword."],
			"answers": [["He would be proud of you.", "He'd say I was holding it wrong. But maybe you're right."], ["The world has changed.", "Then I'll change it back. I'd like to be bored again before I die."]]},
	],
	"jun": [
		{"say": ["Listen. There are no owls and no foxes. A forest is never truly quiet, {name}. It's either talking or holding its breath."],
			"answers": [["What is it saying now?", "It says that we aren't the hunters here. Not yet."], ["Try to sleep.", "I will, when the forest breathes out."]]},
		{"say": ["The deer knew three days before we did. I saw them leave, and all I thought was that they'd be easy to track."],
			"answers": [["You couldn't have known.", "I could have wondered. Next time, I'll wonder out loud."], ["We listen to you now.", "Good. Then listen to this: make that fire smaller."]]},
	],
	"isolde": [
		{"say": ["I left the shop door open. Isn't that stupid? The whole street is ash, and I keep thinking about that open door."],
			"answers": [["It isn't stupid.", "Thank you. You're a poor liar, but thank you."], ["What would your master say?", "He'd say, \"Isolde, did you at least bring the good scales?\" And I did. They're in my bag."]]},
		{"say": ["My master taught me that fire is only impatience. Every flask is somebody who couldn't wait."],
			"answers": [["And what about you?", "Oh, I'm terribly impatient. I'm just careful where I aim it."], ["Keep those flasks away from my blanket.", "They're UNDER your blanket. It's the driest place."]]},
	],
	"anselm": [
		{"say": ["I ran from door to door that night, and I shouted until my voice was gone. I keep asking myself if I woke people in time, or if I only told the demons where we were."],
			"answers": [["You woke me.", "Then that is one good answer. I will hold on to it."], ["You did what you could.", "I did. It is a small thing to say, isn't it? But people can live with it for years."]]},
		{"say": ["Do you pray, {name}? You don't have to tell me. I only want to know if I should leave you some room."],
			"answers": [["Leave me a little room.", "There you are. It's no trouble. There was always more room than people."], ["I don't pray any more.", "Then I'll pray for you as well. I have a good, loud voice."]]},
	],
	"maren": [
		{"say": ["Where I was born, the trees remember. You could put your hand on the bark, and they told you who had passed by. Then one spring, they said nothing."],
			"answers": [["Do you miss it?", "I miss being known by something that old."], ["What do these trees say?", "They are very young. All they say is that it will rain soon."]]},
		{"say": ["I count my arrows every night. I never lose them. But it is the only thing I have left that always adds up."],
			"answers": [["How many are there tonight?", "There are twenty-two, the same as yesterday. You see? It helps."], ["You have us, too.", "Yes, I do. I had not started counting you yet. Perhaps I should."]]},
	],
	"tomas": [
		{"say": ["Back in our hall, we would have a song for this. It's a terrible song. It has forty verses, and they're all about stone."],
			"answers": [["Sing it for us.", "Ha! I'll sing one verse. Then you'll beg me to stop, and I'll have won."], ["How was the hall lost?", "We dug down, and something else dug up. The song has no verse about that. Someone ought to write one."]]},
		{"say": ["Do you know why I stand in front? It's because I'm short. If I stood behind you lot, I'd never see a thing."],
			"answers": [["And what is the real reason?", "My brother stood in front, and I stood behind him. That's all there is to tell."], ["We're glad to have our wall.", "And the wall is glad to have company. Now go to sleep."]]},
	],
	"oona": [
		{"say": ["This water is tired. It has flowed past bad things for a long way, and nobody has thanked it."],
			"answers": [["Thank you, water.", "It heard you. Don't laugh, it really did."], ["Is it safe to drink?", "It is now. I asked it to leave the bad things behind."]]},
		{"say": ["My people say that the first river was a tear cried by the Mother. I used to think it was a sad story."],
			"answers": [["And what do you think now?", "She wept, and something came to live in her tears. Now I think that is a happy story."], ["What was she crying about?", "Nobody will say. When a story has a hole like that, someone dug it on purpose."]]},
	],
	"sela": [
		{"say": ["You sleep on your back, like someone who has never been robbed. It's sweet, but you should stop doing it."],
			"answers": [["Then teach me.", "Lie on your side with your knees up, and hold a knife in your weaker hand. There. Now you look as unhappy as the rest of us."], ["You watch us while we sleep?", "Someone has to. I'd rather it were me than the person I used to be."]]},
		{"say": ["You never asked me what I left behind."],
			"answers": [["You asked me not to.", "I did, and you're the first person who listened. Ask me again when this is over."], ["Do you want me to ask?", "No, but I like that you wondered."]]},
	],
}


# Who has something to tell tonight: {id, talk}, or {} when every story has been told.
static func talk(company) -> Dictionary:
	var told: Dictionary = company.flags.get("told", {})
	var best := {}
	var least := 99
	for c in company.party.living():
		var own: Dictionary = Greetings.camp(c.id, company.party.leader(), company.flags.get(Greetings.TOLD, []))
		if not own.is_empty():               # somebody of the leader's own people
			return {"id": c.id, "talk": own, "kin": true}
		var n := int(told.get(c.id, 0))
		if TALKS.has(c.id) and n < TALKS[c.id].size() and n < least:
			least = n
			best = {"id": c.id, "talk": TALKS[c.id][n]}
	return best


static func heard(company, id: String, kin := false) -> void:
	if kin:
		company.flags[Greetings.TOLD] = company.flags.get(Greetings.TOLD, []) + [id]
		return
	var told: Dictionary = company.flags.get("told", {})
	told[id] = int(told.get(id, 0)) + 1
	company.flags["told"] = told
