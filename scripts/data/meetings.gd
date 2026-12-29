extends RefCounted
# Who the company meets on the roads of the war map: the queen's soldiers, people on the run,
# traders, adventurers. Each once. Shown by story_scene.gd as "r_<id>", offered by map_scene.gd.
#
# side: "west" = the crown's side of the river, "east" = beyond it
# until: only as long as this place has not been won
# way:  text (the answer), say (what the leader says), then what comes of it:
#       cost / gain (supplies), gold (+ or -), mind (calm for everybody), alert (+ or -)
#       deed: what is remembered (company.flags.deeds), and comes back later: LATER; glad / sour: who of us likes it, or not
#       A way that cannot be paid is refused politely (NO).

const Cfg = preload("res://scripts/core/cfg.gd")
const FOLK := "res://assets/sprites/characters/city/"
const CHANCE := {"west": 0.6, "east": 0.35}
const FEEL := 5                     # calm won or lost by a friend who agrees, or does not
const LATER := {                    # said at once, so that nobody thinks it did not count
	"bread": "The queen's Third will remember your bread.", "no_bread": "The queen's Third will remember your answer.",
	"sent_back": "He will remember that you sent him back.", "let_go": "He will remember that you let him go.",
	"food": "The refugee quarter will eat this week, and Nell can sell her bread for less.",
	"burnt": "Baalzakar's raiders will go hungry. But so will the capital: bread will cost more."}
const NO := "I wish we could, but we don't have enough ourselves."

const MEETS := {
	"march": {"side": "west", "until": "field", "place": "city_hill",
		"cast": {"cap": {"file": FOLK + "guard_b.png", "name": "Lieutenant Aldous", "x": -40.0}, "a": {"file": FOLK + "guard_c.png", "name": "Soldier", "x": -90.0, "back": true},
			"b": {"file": FOLK + "guard_e.png", "name": "Old soldier", "x": -140.0}, "d": {"file": FOLK + "guard_d.png", "name": "Soldier", "x": -190.0, "back": true}},
		"steps": [["run", {"cap": 520.0, "a": 464.0, "b": 408.0, "d": 352.0}, 2.6], ["face", "cap", "left"], ["say", "cap", ["Make way for the queen's Third! We're forty spears, and we're going to the bridge."]],
			["face", "b", "left"], ["say", "b", ["There were ninety of us last month. Have you got any bread, friend? The supply wagons are late again."]]],
		"ask": "The soldiers look at our packs.", "ways": [
			{"text": "Share two rations with them.", "cost": {"rations": 2}, "mind": 6, "alert": -1, "deed": "bread", "glad": "anselm", "sour": "jun", "say": "Here you are. Eat it before your captain counts it."},
			{"text": "Wish them luck.", "mind": 2, "deed": "no_bread", "glad": "jun", "sour": "anselm", "say": "We don't have much ourselves. Good luck at the river."}],
		"end": [["say", "cap", ["We'll remember you at the bridge. Third, forward!"]]]},
	"family": {"side": "west", "place": "forest_edge",
		"cast": {"deer": {"file": FOLK + "deer_b.png", "name": "Old deerfolk", "x": 372.0, "left": true}, "rabbit": {"file": FOLK + "rabbit_c.png", "name": "Rabbitfolk mother", "x": 432.0, "left": true, "back": true}, "frog": {"file": FOLK + "frog_c.png", "name": "Tideborn nurse", "x": 496.0, "left": true}},
		"steps": [["say", "deer", ["Please, put your weapons away. We're only walking. We've been walking for nine days."]], ["say", "rabbit", ["Is it true that the city still opens its gate? My little one can't sleep on the ground for another night."]]],
		"ask": "They have come a long way.", "ways": [
			{"text": "Give them some water and two rations.", "cost": {"rations": 2, "water": 1}, "mind": 10, "say": "Take this. The gate is open, and they serve soup at noon."},
			{"text": "Show them the way.", "mind": 3, "say": "Follow this road, and walk towards the stone hands. You'll be there before dark."}],
		"end": [["say", "frog", ["Bless you. If anybody asks, we'll say that it was you who told us not to be afraid."]]]},
	"pedlar": {"side": "west", "place": "city_hill",
		"cast": {"gecko": {"file": FOLK + "gecko_b.png", "name": "Pedlar Isko", "x": 380.0, "left": true}, "dwarf": {"file": FOLK + "dwarf_c.png", "name": "Pedlar's porter", "x": 448.0, "left": true, "back": true}},
		"steps": [["say", "gecko", ["Good day, good day! I sell honest goods at roadside prices. I would sell them in the city, but the city wants a permit."]], ["say", "dwarf", ["He had a permit. He sold it."]]],
		"ask": "What will you buy?", "ways": [
			{"text": "Four rations for 6 gold.", "gold": -6, "gain": {"rations": 4}, "say": "Four rations, please. Fresh ones, if you have any."},
			{"text": "One medicine for 8 gold.", "gold": -8, "gain": {"medicine": 1}, "say": "I'll take that bottle. The one that still has its cork."},
			{"text": "Nothing today.", "say": "Maybe next time. Keep off the road after dark."}],
		"end": [["say", "gecko", ["It was a pleasure! If you find anything strange out there, remember that I buy strange things too."]]]},
	"delvers": {"side": "west", "place": "city_hill",
		"cast": {"boar": {"file": FOLK + "adv_boar_c.png", "name": "Boarfolk delver", "x": 384.0, "left": true}, "merc": {"file": FOLK + "adv_mercenary_c.png", "name": "Rolf Carter", "x": 456.0, "left": true, "back": true}},
		"steps": [["say", "boar", ["Look at the size of those hands! You can see them from every road in the kingdom. My grandfather had a story about them, but I never listened."]],
			["say", "merc", ["We're going down tomorrow. He wants the silver, and I want to see what's behind the next door."]]],
		"ask": "They are on their way to the Abyss.", "ways": [
			{"text": "Ask them what they know about it.", "mind": 2, "gain": {"torches": 1}, "say": "What should we know before we go down there ourselves?"},
			{"text": "Tell them to join the war instead.", "alert": -1, "say": "There are demons at the river. We could use an axe like yours up here."}],
		"end": [["say", "boar", ["Take more torches than you think you need, and turn back sooner than you want to. That is all anybody knows."]]]},
	"deserter": {"side": "east", "until": "fort", "place": "forest_road",
		"cast": {"man": {"file": FOLK + "guard_d.png", "name": "Young soldier", "x": 400.0, "left": true, "back": true}},
		"steps": [["say", "man", ["Don't shout! Please. I was at the fort with the Dawnlit Staff. When the ogre came, I ran, and I have been running ever since."]]],
		"ask": "He has thrown his badge away, but he kept the spear.", "ways": [
			{"text": "Send him back to the bridge.", "alert": -1, "deed": "sent_back", "glad": "bertram", "sour": "anselm", "say": "They need every spear at the bridge. Nobody will ask you when you arrived."},
			{"text": "Let him go home.", "mind": 5, "alert": 1, "deed": "let_go", "glad": "anselm", "sour": "bertram", "say": "Go home, then. We won't say that we saw you."}],
		"end": [["say", "man", ["She didn't run. She stood in front of the gate and told it to come closer. If you can, please go and help her."]]]},
	"scouts": {"side": "east", "place": "forest_road",
		"cast": {"hunter": {"file": FOLK + "adv_hunter_b.png", "name": "Crown scout", "x": 392.0, "left": true}, "elf": {"file": FOLK + "elf_c.png", "name": "Sylvan elder", "x": 456.0, "left": true, "back": true}},
		"steps": [["say", "hunter", ["You walk like people and not like demons, so I came out of hiding. I'm bringing this elder back to our side of the river."]], ["say", "elf", ["My grove is ash. I carry its last branch. It weighs more than you would think."]]],
		"ask": "They still have a long way to go.", "ways": [
			{"text": "Give them a torch for the night.", "cost": {"torches": 1}, "mind": 8, "alert": -1, "say": "Take a torch. The forest is worse without one."},
			{"text": "Ask where the patrols are.", "alert": -1, "say": "Which roads are they watching today?"}],
		"end": [["say", "hunter", ["They change their guard at sunset. Walk then, and walk quietly."]]]},
}


# Somebody new for this side of the river, or "" (nobody comes along, or all have been met).
static func pick(company, side: String) -> String:
	var met: Array = company.flags.get("met", [])
	var free: Array = MEETS.keys().filter(func(k): return MEETS[k].side == side and not k in met and not MEETS[k].get("until", "") in company.flags.get("map_won", []))
	return "" if free.is_empty() or randf() > CHANCE[side] else free.pick_random()


static func can_pay(company, way: Dictionary) -> bool:
	return company.gold + int(way.get("gold", 0)) >= 0 and way.get("cost", {}).keys().all(func(k): return int(company.party.supplies[k]) >= int(way.cost[k]))


# A scene for story_scene.gd. party = where the company stands (missions.gd PARTY).
static func scene(company, id: String, party: Dictionary) -> Dictionary:
	var m: Dictionary = MEETS[id]
	var cast := party.duplicate(true)
	cast.merge(m.cast)
	var steps: Array = [["wait", 0.6]] + m.steps
	steps.append(["ask", "leader", [m.ask], m.ways.map(func(w): return w.text), "way"])
	steps.append(["reply", "way", m.ways.map(func(w): return ["leader", w.say if can_pay(company, w) else NO])])
	return {"place": m.place, "cast": cast, "crowd": "", "steps": steps + m.end + [["dark", 0.6]]}


# What came of it, in words for the line under the needs.
static func settle(company, id: String) -> Array:
	company.flags["met"] = company.flags.get("met", []) + [id]
	var way: Dictionary = MEETS[id].ways[int(company.flags.way)]
	var words: Array = []
	if not can_pay(company, way):
		return words
	var bag: Dictionary = company.party.supplies
	for k in way.get("cost", {}):
		bag[k] = int(bag[k]) - int(way.cost[k])
		words.append("Given: %d %s." % [way.cost[k], Cfg.SUPPLY_NAMES[k].to_lower()])
	for k in way.get("gain", {}):
		bag[k] = int(bag[k]) + int(way.gain[k])
		words.append("Received: %d %s." % [way.gain[k], Cfg.SUPPLY_NAMES[k].to_lower()])
	company.gold += int(way.get("gold", 0))
	if way.has("mind"):
		for c in company.party.living():
			c.gain_mind(int(way.mind))
		words.append("Everyone feels a little calmer.")
	if way.has("alert"):
		var was := clampi(int(company.flags.get("alert", 0)), 0, 2)
		company.flags["alert"] = clampi(was + int(way.alert), 0, 2)
		if company.flags.alert < was:
			words.append("The demons are less watchful now.")
		elif company.flags.alert > was:
			words.append("The bridge is one spear short, and the demons can see it.")
	return words + remember(company, way)


# ---- what is remembered ----
static func did(company, deed: String) -> bool:
	return deed in company.flags.get("deeds", [])


static func remember(company, way: Dictionary) -> Array:
	var words: Array = []
	for k in ["glad", "sour"]:
		var c = company.party.find(way.get(k, ""))
		if c != null and c.hp > 0:
			if k == "glad":
				c.gain_mind(FEEL)
				words.append("%s is glad about it." % c.name)
			else:
				c.lose_mind(FEEL)
				words.append("%s doesn't like it." % c.name)
	if way.has("deed"):
		company.flags["deeds"] = company.flags.get("deeds", []) + [way.deed]
		words.append(LATER[way.deed])
	return words
