extends RefCounted
# What happens when the leader dies in a fight: a short scene where it happened, and every few deaths a talk
# with those who keep count of them. Played by story_scene.gd (ids "d_..."); main.gd decides when (_dead).
#
# company.flags.deaths counts them. The black knight's blow in the raid is the first one.
# Nobody is told who the two are: their name is "???".
#   d_dead        the place of the fight, and somebody who was fond of us
#   d_ledger_N    every 5th death: one of them, or both, about how to get past what killed us (SCENES)
#   d_both, d_both_more    every 30th: the two of them, about what it costs

const Skills = preload("res://scripts/data/skills.gd")

const DEMONS := "res://assets/sprites/characters/demons/"
const STORY := "res://assets/sprites/characters/story/"
const EVERY := 5                    # so often he says something
const BOTH := 30                    # and so often they both come
const BEFORE := ["village", "forest", "warning", "raid", "stand"]      # before the first death nobody counts, and there is no way back

const LEDGER := {"file": STORY + "the_ledger.png", "name": "???", "veiled": true, "x": 440.0, "left": true, "hidden": true}
const HOUR := {"file": STORY + "the_hour.png", "name": "???", "veiled": true, "x": 130.0, "hidden": true}

static var place := "void"          # where the leader fell
static var foe := "goblin"          # and the strongest one who was still standing there (Skills.FOES)


############################################ When ############################################

static func count(co) -> int:
	return int(co.flags.get("deaths", 1))


# Who speaks after this many deaths ("" = nobody).
static func who_waits(n: int) -> String:
	if n <= 0:
		return ""
	if n % BOTH == 0:
		return "d_both" if n == BOTH else "d_both_more"
	return "d_ledger_%d" % n if n % EVERY == 0 else ""


########################################### Scenes ###########################################

const MOURN := [
	["{name}? {name}! Get up. Please, get up."],
	["No. No, no, no. Not you."],
	["Somebody help me! I can't stop the blood!"],
	["Open your eyes. Look at me. {name}, look at me."],
]
const ALONE := [["(It's cold. Is this all?)"], ["(Not here. Not like this.)"], ["(There is nobody left to call.)"]]

# The scenes of every 5th death. Each has its own stage and its own idea of how to get past what killed us.
# In every text: {foe} = "the war orc", {weak} = what helps against its kind of body, {deaths} = the count in words.
# "me0" to "me4" are ourselves, as we lay there. "foe" is the one that killed us.
const WEAK := {
	"armour": "It weareth iron, and a blade slideth off it. Bring a hammer, a staff, the rim of a shield.",
	"hide": "Its hide is thick, and a club reboundeth from it. Bring points, and bring fire.",
	"slime": "It hath neither bone nor blood. An arrow troubleth it little. Bring magic, or something heavy.",
	"flesh": "It hath neither armour nor hide. Whatever thou bearest will bite. It liveth only because thou fallest first.",
}

const SCENES := {
	# The page: he reads our own death to us, and stops before the last word.
	5: {"place": "void", "cast": {"ledger": LEDGER}, "steps": [
		["show", "ledger", 1.2],
		["say", "ledger", ["Back again, {name}? I had scarce put down my pen.", "Come, I shall read it to thee. \"Here falleth {name}, slain by {foe}.\" {Deaths} times I have written such a line, and {deaths} times the ink hath run off the page."]],
		["say", "leader", ["It was too strong."]],
		["say", "ledger", ["So say they all. But I have a page on {foe} as well. Shall I read thee that one?", "{weak}"]],
		["think", "leader", ["Why is he helping me?"]],
		["say", "ledger", ["I help thee not. I do but spare mine ink."]]]},
	# The moment before the blow, held still: we may walk round the one that killed us.
	10: {"place": "here", "cast": {"hour": {"file": HOUR.file, "name": "???", "veiled": true, "hidden": true, "x": 90.0, "back": true}, "foe": {"x": 430.0}}, "leader": 190.0, "steps": [
		["think", "leader", ["Nothing is moving. Not even the leaves."]],
		["show", "hour", 1.4],
		["face", "leader", "left"],
		["say", "hour", ["I have stayed it for thee. This is the breath ere the blow falleth. Go nearer. It seeth thee not."]],
		["walk", "leader", 330.0, 1.8],
		["face", "leader", "right"],
		["say", "leader", ["It looks smaller when it isn't trying to kill me."]],
		["say", "hour", ["So do all walls, when one may stand still before them. Look well. {weak}"]],
		["say", "hour", ["And look where it standeth, and who standeth beside it. Fell one, and then the next. Thou strikest at them all, and fellest none."]],
		["say", "leader", ["How long can you hold it?"]],
		["say", "hour", ["Until thou hast done with asking."]],
		["shake", 5.0]]},
	# All of us who lie here: what each of them did wrong.
	15: {"place": "void", "cast": {"me0": {"x": 110.0}, "me1": {"x": 160.0, "back": true}, "me2": {"x": 222.0}, "me3": {"x": 372.0, "back": true}, "ledger": LEDGER}, "steps": [
		["think", "leader", ["Who are all these... No."]],
		["show", "ledger", 1.2],
		["say", "ledger", ["Mind thy feet, {name}. On every side thou liest dead."]],
		["face", "leader", "left"],
		["say", "ledger", ["That one did keep the medicine for the morrow. There came no morrow.", "That one did never raise a guard. That one was hungry, and had not slept, and deemed it no matter.", "And that one saw that it was lost, and would not run."]],
		["say", "leader", ["Which of them came closest?"]],
		["face", "leader", "right"],
		["say", "ledger", ["Lo, the first wise question thou hast asked me. All of them. Each died of one thing only.", "Do what none of these did, and I shall have no room to find for thee."]]]},
	# He keeps a tavern tonight, and there is only one guest.
	20: {"place": "tavern", "cast": {"ledger": LEDGER}, "steps": [
		["think", "leader", ["The tavern? But where is everybody?"]],
		["show", "ledger", 1.2],
		["say", "ledger", ["Closed, for all but thee. Sit. Nay? Thou never dost.", "Kings have offered me their crowns for one day more. Thou takest thy days, and leavest me the bill. {Deaths} of them now."]],
		["ask", "ledger", ["So tell me, as one telleth an innkeeper. Against {foe}: what hast thou never tried?"],
			["Running away.", "Letting the others help me.", "Sleeping first."], "asked_the_ledger"],
		["reply", "asked_the_ledger", [
			["ledger", "Then try it. Many are my books, and none is written in them because he ran in time."],
			["ledger", "They stand beside thee, and thou fightest as if alone. Let one take the blows, and one mend the wounds, and all the rest strike at one foe."],
			["ledger", "A bed, a meal, a sharper blade. Kings have lost their wars for want of less."]]],
		["say", "leader", ["What do I owe you?"]],
		["say", "ledger", ["'Tis on the bill."]]]},
	# Home, long ago, and the first wall we could not get over.
	25: {"place": "village_right", "cast": {"hour": {"file": HOUR.file, "name": "???", "veiled": true, "hidden": true, "x": 150.0}}, "leader": 290.0, "steps": [
		["think", "leader", ["This is the village. Before the fire."]],
		["show", "hour", 1.4],
		["face", "leader", "left"],
		["say", "hour", ["I keep all days, {name}. Here is a wall, and it is much like another. Thou wert seven, and thou wouldst climb over that one."]],
		["say", "leader", ["I remember. I fell off. Again and again."]],
		["say", "hour", ["All the morning. Thy knees bled, and thou wouldst not go home. And in the evening thou stoodest upon the other side. How?"]],
		["face", "leader", "right"],
		["wait", 1.0],
		["say", "leader", ["I went round. Through the gate."]],
		["face", "leader", "left"],
		["say", "hour", ["Thou wert a clever child. When didst thou forget it?", "{Foe} is a wall. Thou needest not climb it today. Seek thou another way first, and come again taller."]]]},
	# A day that went on without us: how they did it.
	35: {"place": "here", "cast": {"ledger": {"file": LEDGER.file, "name": "???", "veiled": true, "left": true, "hidden": true, "x": 84.0, "back": true}, "me0": {"x": 290.0}, "c0": {"x": 350.0}, "c1": {"x": 232.0, "back": true}, "foe": {"x": 470.0}}, "leader": 156.0, "friends": true, "steps": [
		["think", "leader", ["That is me, on the ground. And they can't see me."]],
		["show", "ledger", 1.2],
		["say", "ledger", ["Never hast thou asked what becometh of those thou leavest behind. Here is one such day. Hush, and watch."]],
		["say", "c0", ["It's for {name}! All of us, now! At the same one!"]],
		["strike", "c1", "foe"],
		["strike", "c0", "foe"],
		["fall", "foe"],
		["wait", 0.8],
		["say", "leader", ["They did it. They did it without me."]],
		["say", "ledger", ["They wept, and then they struck as one. Thou wert ever so busy leading them that thou didst never look upon them."]],
		["think", "leader", ["All at the same one."]]]},
	# The night before, at its own fire: it has never seen us.
	40: {"place": "night_camp_ruins", "cast": {"hour": {"file": HOUR.file, "name": "???", "veiled": true, "hidden": true, "x": 90.0, "back": true}, "foe": {"x": 430.0}}, "leader": 180.0, "steps": [
		["show", "hour", 1.4],
		["face", "leader", "left"],
		["say", "hour", ["Softly. This is the night before. It resteth, as thou dost."]],
		["face", "leader", "right"],
		["say", "leader", ["Does it know that I'm coming?"]],
		["say", "hour", ["It hath never seen thee. For {foe} there is only ever the first time.", "But thou knowest it. Thou knowest how it lifteth its arm, and upon whom it looketh ere it striketh. {weak}"]],
		["say", "leader", ["Then I'm not the one who should be afraid."]],
		["say", "hour", ["Now speakest thou as one who hath lived this day already."]]]},
	# The two of them have a wager on it.
	45: {"place": "void", "cast": {"ledger": LEDGER, "hour": HOUR}, "steps": [
		["show", "ledger", 1.0],
		["show", "hour", 1.0],
		["say", "hour", ["Thou comest early. I did say it should be the next."]],
		["say", "leader", ["Are you two betting on me?"]],
		["say", "ledger", ["Nay."]],
		["face", "leader", "left"],
		["say", "hour", ["Yea."]],
		["face", "leader", "right"],
		["say", "ledger", ["I hold with {foe}. It hath been the safer wager. If I lose, I must tear out a page."]],
		["face", "leader", "left"],
		["say", "hour", ["And I hold with thee. So hear me, for I like not to lose. {weak}"]],
		["face", "leader", "right"],
		["say", "ledger", ["Thou cheatest."]],
		["say", "hour", ["Nay. I spend my time well."]]]},
	# He is tired of writing it, and hands us the pen.
	50: {"place": "void", "cast": {"ledger": LEDGER}, "steps": [
		["show", "ledger", 1.2],
		["say", "ledger", ["{Deaths}. My hand is weary of thee. Here is the pen. Write it thyself."]],
		["say", "leader", ["Write what?"]],
		["ask", "ledger", ["The line that cometh after \"{name} stood once more before {foe}\"."],
			["\"And it fell.\"", "\"And was not alone.\"", "\"And was afraid, and went anyway.\""], "asked_the_pen"],
		["reply", "asked_the_pen", [
			["ledger", "Brief. It pleaseth me. But the ink drieth not until thou hast done it."],
			["ledger", "Then remember it when thou standest there. Look to thy left and to thy right, ere thou lookest forward."],
			["ledger", "That is the truest line in all this book, and I wrote it not."]]],
		["say", "ledger", ["Now give me back my pen."]]]},
	# Nobody came.
	55: {"place": "void", "cast": {}, "steps": [
		["wait", 1.6],
		["say", "leader", ["Hello?"]],
		["face", "leader", "left"],
		["wait", 1.4],
		["face", "leader", "right"],
		["think", "leader", ["Nobody. Only the book, lying open on the ground."]],
		["think", "leader", ["\"Gone out. Thou knowest the way by now. As to {foe}: {weak}\""]],
		["wait", 0.6],
		["think", "leader", ["\"Shut the book when thou goest.\""]],
		["sound", "book_close"],
		["wait", 0.8]]},
}


const BOTH_FIRST := [
	["say", "ledger", ["{Deaths}, {name}. I have closed the book. I can no longer lift it with one hand."]],
	["show", "hour", 1.6],
	["face", "leader", "left"],
	["say", "hour", ["I lent thee one morning. Thou hast worn out {deaths}."]],
	["say", "leader", ["You said that you would lend it to me."]],
	["say", "hour", ["And I shall lend it still. But hear what it costeth, for thou didst not listen the first time."]],
	["face", "leader", "right"],
	["say", "ledger", ["Dying is not free. Each time, a little of thee stayeth lying there, and only the rest of thee standeth up again."]],
	["face", "leader", "left"],
	["say", "hour", ["The others forget. Thou alone rememberest every death, and all that thou rememberest, thou must carry."]],
	["face", "leader", "right"],
	["ask", "ledger", ["{Deaths} deaths are a great weight for one small soul. Greater souls have broken under less."],
		["I can carry it.", "What if I can't?"], "asked_the_weight"],
	["reply", "asked_the_weight", [
		["hour", "Then carry it. I shall not look away."],
		["ledger", "Then thou shalt set it down here, beside me, and walk no farther."]]],
	["say", "leader", ["There are people waiting for me. Send me back."]],
	["face", "leader", "left"],
	["say", "hour", ["Then hear this also. {Foe} is no stronger than it was. It is thou who art more weary. Rest thou, and eat, and come unto it as if for the first time."]],
	["face", "leader", "right"],
	["say", "ledger", ["Go, then. Let us see whether thy soul can bear such a burden."]],
	["sound", "book_close"],
	["wait", 0.7],
	["face", "leader", "left"],
	["say", "hour", ["Strive to need me less, {name}."]],
]
const BOTH_MORE := [
	["show", "hour", 1.2],
	["say", "ledger", ["{Deaths} deaths. And still thou standest."]],
	["say", "hour", ["Still."]],
	["say", "ledger", ["I had wagered otherwise."]],
	["face", "leader", "left"],
	["say", "hour", ["It is grown heavier, is it not? Thou needest not answer. I remember every one of them with thee."]],
	["think", "leader", ["I can't remember what it was like to be light."]],
	["face", "leader", "right"],
	["say", "ledger", ["As to {foe}, thou knowest what I know. {weak}", "Go. I shall keep thy place."]],
	["sound", "book_close"],
	["wait", 0.7],
]


# id as in story_scene.play().
static func scene(co, id: String) -> Dictionary:
	var n := count(co)
	if id == "d_dead":
		var alone: bool = co.party.living().size() < 2
		var said: Array = (ALONE if alone else MOURN)
		return {"place": place, "crowd": "",
			"cast": {"leader": {"x": 392.0, "down": true}, "c0": {"x": 280.0}, "c1": {"x": 212.0, "back": true}, "c2": {"x": 146.0}, "c3": {"x": 84.0, "back": true}},
			"steps": [["wait", 0.9], ["say", "leader" if alone else "c0", said[n % said.size()]], ["dark", 1.0]]}
	if id.begins_with("d_both"):
		return {"place": "void", "cast": {"leader": {"x": 300.0}, "ledger": LEDGER, "hour": HOUR},
			"steps": [["wait", 0.9], ["show", "ledger", 1.2]] + _told(BOTH_FIRST if id == "d_both" else BOTH_MORE, n) + [["dark", 1.0]]}
	var d: Dictionary = SCENES[_slot(n, co.party.living().size() > 1)]
	var cast := {"leader": {"x": d.get("leader", 300.0)}}
	for who in d.cast:
		var c: Dictionary = d.cast[who].duplicate()
		if who == "foe":
			c.merge({"file": DEMONS + Skills.FOES[foe].file + ".png", "name": Skills.FOES[foe].name, "foe": true})
		elif who.begins_with("me"):
			c.merge({"file": co.party.leader().look(), "name": co.party.leader().name, "down": true})
		cast[who] = c
	return {"place": place if d.place == "here" else d.place, "crowd": "", "cast": cast,
		"steps": [["wait", 0.9]] + _told(d.steps, n) + [["dark", 1.0]]}


# Which of the scenes: after the 60th they come round again. The day that went on needs somebody who went on.
static func _slot(n: int, friends: bool) -> int:
	var k := n % (2 * BOTH)
	return 45 if SCENES[k].has("friends") and not friends else k


# The words in { } filled in, everywhere in the steps.
static func _told(what, n: int):
	if what is Array:
		return what.map(func(x): return _told(x, n))
	if what is String:
		var it: String = Skills.FOES[foe].name
		it = it if Skills.FOES[foe].has("proper") else "the " + (it.substr(4) if it.begins_with("The ") else it.to_lower())
		return what.replace("{weak}", WEAK[Skills.FOES[foe].get("body", "flesh")]).replace("{foe}", it).replace("{Foe}", _large(it)) \
			.replace("{deaths}", words(n)).replace("{Deaths}", _large(words(n)))
	return what


static func _large(t: String) -> String:
	return t[0].to_upper() + t.substr(1)


const ONES := ["", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen",
	"fifteen", "sixteen", "seventeen", "eighteen", "nineteen"]
const TENS := ["", "", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"]

static func words(n: int) -> String:
	if n >= 100:
		return "%s hundred%s" % [words(n / 100), " and " + words(n % 100) if n % 100 > 0 else ""]
	if n < 20:
		return ONES[n]
	return TENS[n / 10] + ("-" + ONES[n % 10] if n % 10 > 0 else "")
