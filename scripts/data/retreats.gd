extends RefCounted
# Short talks after a retreat, and when somebody who ran away from a fight comes back. Shown by story_scene.gd:
#   f_<number>   we ran, all of us (main.gd, _talk_after: not every time)
#   j_<id>       they lost their nerve in a fight (rules.gd, _nerve), and now they have found us again
#
# In a talk: "a" and "b" are two of our friends, "leader" is the hero. {a}, {b} and {name} are their names.

const SEEN := "run_seen"            # which talks we have had (company.flags); when all are told they come round again

# need: how many friends must be there. where: "map", "lab" (the Abyss) or "" (anywhere).
const TALKS := [
	{"need": 1, "steps": [["say", "a", ["Is anybody following us? No? Then let me sit down for a moment."]], ["say", "leader", ["Take your time. We'll go back when we're ready."]]]},
	{"need": 1, "steps": [["say", "leader", ["I gave the order to run. If you're angry, be angry with me."]], ["say", "a", ["Angry? We're all still breathing. That was a good order."]]]},
	{"need": 1, "steps": [["say", "a", ["We left them standing there, {name}. That feels wrong."]], ["say", "leader", ["Then we'll come back and finish it. But not today, and not like this."]]]},
	{"need": 1, "steps": [["say", "a", ["My hands won't stop shaking. Look at them."]], ["say", "leader", ["Mine are shaking, too. It will pass."]], ["say", "a", ["Really? You didn't look afraid at all."]]]},
	{"need": 2, "steps": [["say", "a", ["You run fast, {b}. I couldn't keep up with you!"]], ["say", "b", ["I was behind you the whole time."]], ["say", "a", ["Then who was in front of me?"]], ["say", "leader", ["That was me."]]]},
	{"need": 2, "steps": [["say", "a", ["We should have hit the weak ones first."]], ["say", "b", ["We should have eaten something first."]], ["say", "leader", ["Next time, we'll do both."]]]},
	{"need": 2, "steps": [["say", "b", ["Is everybody here? Count again, please."]], ["say", "a", ["Everybody is here. I have counted twice."]], ["say", "leader", ["Good. Then we haven't lost anything that matters."]]]},
	{"need": 1, "where": "map", "steps": [["say", "a", ["They'll tell the others that we're here. The next road will be harder."]], ["say", "leader", ["Then we'll be more careful on the next road."]]]},
	{"need": 1, "where": "lab", "steps": [["say", "a", ["Down here, every wall sounds as if something is running behind it."]], ["say", "leader", ["Stay close to the light. It's quiet in this room."]]]},
	{"need": 1, "where": "lab", "steps": [["say", "a", ["I heard some of our gold fall out of the bag."]], ["say", "leader", ["Leave it. Gold can't walk home, and we can."]]]},
]
const ALONE := [
	[["think", "leader", ["That was too close. I need a moment."]]],
	[["think", "leader", ["Running isn't losing. I can try again."]]],
	[["think", "leader", ["There is nobody here to ask me if I'm all right. So, am I? Yes. I think so."]]],
]

# What somebody says who has come back, and what they answer when we take them in again.
const BACK := {
	"bertram": [["I stood at a gate for twelve winters and never left it once. And today I ran.", "I'm ashamed of myself."], ["Thank you. I'll stand in front again, if you'll let me."]],
	"jun": [["I was half a mile away before I noticed that I was running.", "Then I read my own tracks and followed them back."], ["Good. I don't like walking alone out here."]],
	"isolde": [["I'm sorry! I'm so sorry! Everything was too loud, and my feet just went.", "I didn't drop a single flask, if that helps."], ["It does? Oh, good. I'll do better, I promise."]],
	"anselm": [["I tell everybody not to be afraid. Then I was afraid, and I left you there.", "Can you forgive me?"], ["Then I will try to forgive myself, too. That may take longer."]],
	"maren": [["I ran until there were only trees around me. None of them told me to go back. I had to tell myself."], ["Thank you. I would not have waited for me."]],
	"tomas": [["My brother never ran. Not once! And look at me.", "You can shout at me. I have earned it."], ["No shouting? Ha! That's worse. Give me my place in front, then."]],
	"oona": [["I followed the water. It was going away from the noise, so I went, too.", "But water never comes back, and I wanted to."], ["Good. Then I'm here, all of me."]],
	"sela": [["The person I used to be would still be running.", "I stopped. I thought you should know that."], ["You kept my place? You're strange people. I like it."]],
	"mulu": [["I was so angry with Ulric for running. And now I did it myself!", "I know what he felt now, and I hate that I know."], ["Thank you. I'll tell him I'm sorry for some of what I said. Not all of it."]],
	"yue": [["I lost count of my breath, and then I lost count of my steps.", "I am back. I have counted every step of the way."], ["Then I will begin again, at one."]],
	"feldor": [["The lantern was shaking so much that I thought it was the light that was afraid.", "It was only my hand."], ["You waited in the dark for me? Then I will hold it steadier next time."]],
}
const ANYBODY := [["I couldn't stay. I'm sorry. My legs decided it before I did.", "I came back as soon as I could think again."], ["Thank you. It won't happen again. I hope."]]
const WELCOME := ["You came back. That is what counts.", "Everybody has a day like that. Come here.", "We kept your place for you.", "You're here now. Are you hurt?"]

static var place := "forest_road"   # where we have ended up (main.gd sets it)


# Which talk now? A number for "f_<number>"; one we have not had yet, as long as there is one.
static func pick(company, below: bool) -> int:
	var friends: int = company.party.living().size() - 1
	if friends < 1:
		return randi() % ALONE.size()
	var may: Array = range(TALKS.size()).filter(func(i): return friends >= TALKS[i].need and TALKS[i].get("where", "") in ["", "lab" if below else "map"])
	var seen: Array = company.flags.get(SEEN, [])
	var new: Array = may.filter(func(i): return not str(i) in seen)
	if new.is_empty():
		seen = []
		new = may
	var i: int = new.pick_random()
	company.flags[SEEN] = seen + [str(i)]
	return i


static func _face(c, x: float, left: bool, back := false) -> Dictionary:
	return {"file": c.look(), "name": c.name, "x": x, "left": left, "back": back}


static func scene(company, id: String) -> Dictionary:
	var hero = company.party.leader()
	var friends: Array = company.party.living().filter(func(c): return not c.is_leader)
	var cast := {"leader": {"x": 270.0}}
	var steps: Array = []
	if id.begins_with("j_"):
		var who = company.party.find(id.substr(2))
		var said: Array = BACK.get(who.id, ANYBODY)
		cast[who.id] = _face(who, 700.0, true)
		var others: Array = friends.filter(func(c): return c != who)
		if not others.is_empty():
			cast["a"] = _face(others[0], 206.0, false)
		steps = [["walk", who.id, 380.0, 1.6], ["say", who.id, said[0]], ["say", "leader", [WELCOME[(hero.name.length() + who.id.length()) % WELCOME.size()]]], ["say", who.id, said[1]]]
	elif friends.is_empty():
		steps = ALONE[int(id.substr(2)) % ALONE.size()]
	else:
		var k := int(id.substr(2)) % TALKS.size()
		var first: int = (k + company.flags.get(SEEN, []).size()) % friends.size()      # not always the same one
		cast["a"] = _face(friends[first], 372.0, true)
		if friends.size() > 1:
			cast["b"] = _face(friends[(first + 1) % friends.size()], 206.0, false)
		steps = _told(TALKS[k].steps, {"a": friends[first].name, "b": friends[(first + 1) % friends.size()].name, "name": hero.name})
	return {"place": place, "crowd": "", "cast": cast, "steps": [["wait", 0.6]] + steps + [["dark", 0.5]]}


static func _told(what, names: Dictionary):
	if what is Array:
		return what.map(func(x): return _told(x, names))
	return what.format(names) if what is String else what
