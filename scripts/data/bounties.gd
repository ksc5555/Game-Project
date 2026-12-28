extends RefCounted
# Bounties: the papers on the guild's board that say "kill three goblins" and what it pays. Demons
# carry no gold; this is where it comes from. Up to SLOTS at a time, taken at the board, paid by
# Guildmaster Hale, and most of them can be taken again and again.
#
# LIST: id -> name, kill {foe: how many}, gold,
#       xp (only the first time: papers can be farmed for gold, not for levels),
#       after (a place on the war map that must be won) / needs (a flag), once (never again)
# company.flags.bounties       [{id, got {foe: how many}}]
# company.flags.bounties_known  ids that were paid at least once
# company.flags.bounties_done  ids of the "once" ones that are paid

const SLOTS := 4                    # jobs we can have at once, the one with a place on the war map among them
const LIST := {
	"imps": {"name": "Kill 3 imps", "about": "Imps steal from the farms at night, and they laugh about it.", "kill": {"imp": 3}, "gold": 18, "xp": 15},
	"hounds": {"name": "Kill 3 hounds", "about": "Horned hounds chase the farmers' sheep, and sometimes the farmers.", "kill": {"hound": 3}, "gold": 24, "xp": 18},
	"goblins": {"name": "Kill 3 goblins", "about": "War goblins rob the carts on the road to the city.", "kill": {"goblin": 3}, "gold": 30, "xp": 22},
	"slimes": {"name": "Abyss: kill 4 dregs", "about": "Dregs lie in the first halls, and the delvers can't get past them.", "kill": {"dreg": 4}, "gold": 24, "xp": 20, "needs": "queen"},
	"rats": {"name": "Abyss: kill 4 rats", "about": "The rats eat the delvers' food faster than the guild can send it down.", "kill": {"rat": 4}, "gold": 20, "xp": 18, "needs": "queen"},
	"snuffers": {"name": "Abyss: kill 2 Snuffers", "about": "Snuffers put out the torches. The delvers want to see where they walk.", "kill": {"snuffer": 2}, "gold": 26, "xp": 25, "needs": "queen"},
	"raiders": {"name": "Kill 2 goblins and an orc", "about": "A small band is watching the river. Stop them before they call for more.", "kill": {"goblin": 2, "orc": 1}, "gold": 36, "xp": 35, "after": "camp"},
	"orcs": {"name": "Kill 3 orcs", "about": "Orcs walk the eastern roads as if they owned them.", "kill": {"orc": 3}, "gold": 40, "xp": 50, "after": "bridge"},
	"cleavers": {"name": "Kill 2 orc cleavers", "about": "The axes of the orc cleavers have cost the army too many shields.", "kill": {"cleaver": 2}, "gold": 34, "xp": 50, "after": "bridge"},
	"ogre": {"name": "Kill an ogre", "about": "An ogre keeps knocking over the army's wagons.", "kill": {"ogre": 1}, "gold": 28, "xp": 55, "after": "mine"},
	"drummer": {"name": "Kill a war drummer", "about": "Demons fight harder when they hear a war drum. Silence one.", "kill": {"drummer": 1}, "gold": 20, "xp": 45, "after": "field"},
	"warband": {"name": "Kill an ogre and 2 orcs", "about": "An ogre and its orcs hunt together. The guild pays well for all three.", "kill": {"ogre": 1, "orc": 2}, "gold": 55, "xp": 85, "after": "fort"},
	"mother": {"name": "Abyss: kill the Gnaw-mother", "about": "She sits in the nest on floor 1, and every rat down there is her child.", "kill": {"mother": 1}, "gold": 40, "xp": 80, "needs": "queen", "once": true, "gone": "lab_mother"},
	"weepers": {"name": "Abyss: kill 2 Weepers", "about": "Something is crying on floor 2. It isn't a person, and it isn't alone.", "kill": {"weeper": 2}, "gold": 34, "xp": 75, "needs": "lab_gate"},
	"hollows": {"name": "Abyss: kill 2 hollow faces", "about": "From behind, they look like people. The guild wants two of them gone.", "kill": {"hollow": 2}, "gold": 40, "xp": 85, "needs": "lab_gate"},
	"unremembered": {"name": "Abyss: kill the Unremembered", "about": "It waits at the end of floor 2. Nobody remembers what it looked like.", "kill": {"unremembered": 1}, "gold": 80, "xp": 150, "needs": "lab_gate", "once": true, "gone": "lab_two"},
}


static func taken(company) -> Array:
	if not company.flags.has("bounties"):
		company.flags["bounties"] = []
	return company.flags.bounties


# What hangs on the board now, the best paid first.
static func open_(company) -> Array:
	var f: Dictionary = company.flags
	var have: Array = taken(company).map(func(b): return b.id)
	var list: Array = LIST.keys().filter(func(id):
		var d: Dictionary = LIST[id]
		return not id in have and not id in f.get("bounties_done", []) and not f.get(d.get("gone", "-"), false) \
			and (not d.has("after") or d.after in f.get("map_won", [])) and (not d.has("needs") or f.get(d.needs, false)))
	list.sort_custom(func(a, b): return LIST[a].gold > LIST[b].gold)
	return list


# How many more jobs we can take.
static func room(company) -> int:
	return SLOTS - taken(company).size() - (1 if company.flags.get("contract", "") != "" else 0)


static func take(company, id: String) -> bool:
	if room(company) <= 0 or not id in open_(company):
		return false
	taken(company).append({"id": id, "got": {}})
	return true


static func give_back(company, id: String) -> void:
	company.flags["bounties"] = taken(company).filter(func(b): return b.id != id)


static func done(b: Dictionary) -> bool:
	return LIST[b.id].kill.keys().all(func(f): return int(b.got.get(f, 0)) >= LIST[b.id].kill[f])


# "Kill 3 goblins: 2 of 3"
static func line(b: Dictionary) -> String:
	if done(b):
		return "%s: done" % LIST[b.id].name
	var got := 0
	var all := 0
	for f in LIST[b.id].kill:
		got += int(b.got.get(f, 0))
		all += LIST[b.id].kill[f]
	return "%s: %d of %d" % [LIST[b.id].name, got, all]


# After a won fight: these fell. Returns what to say about it.
static func count(company, dead: Array) -> Array:
	var words: Array = []
	for b in taken(company):
		if done(b):
			continue
		var more := false
		for d in dead:
			var f: String = {"ironclad": "orc", "twinblade": "orc", "ironogre": "ogre"}.get(d, d)      # an orc is an orc, in iron or in furs
			if int(b.got.get(f, 0)) < int(LIST[b.id].kill.get(f, 0)):
				b.got[f] = int(b.got.get(f, 0)) + 1
				more = true
		if done(b):
			words.append("Job done! Hale owes us %d gold." % LIST[b.id].gold)
		elif more:
			words.append(line(b) + ".")
	return words


static func ready(company) -> Array:
	return taken(company).filter(func(b): return done(b))


# What this paper still teaches: nothing the second time.
static func xp(company, id: String) -> int:
	return 0 if id in company.flags.get("bounties_known", []) else int(LIST[id].xp)


# The experience in everything that is done now (ask before pay()).
static func lesson(company) -> int:
	return ready(company).reduce(func(n, b): return n + xp(company, b.id), 0)


# "Kill 3 goblins, 30 gold, 22 XP"
static func offer(company, id: String) -> String:
	return "%s, %d gold" % [LIST[id].name, LIST[id].gold] + (", %d XP" % xp(company, id) if xp(company, id) > 0 else "")


# Hale pays for everything that is done. Returns the gold.
static func pay(company) -> int:
	var gold := 0
	for b in ready(company):
		gold += int(LIST[b.id].gold)
		if LIST[b.id].get("once", false):
			company.flags["bounties_done"] = company.flags.get("bounties_done", []) + [b.id]
		if not b.id in company.flags.get("bounties_known", []):
			company.flags["bounties_known"] = company.flags.get("bounties_known", []) + [b.id]
		give_back(company, b.id)
	company.gold += gold
	return gold
