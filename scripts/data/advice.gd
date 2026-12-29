extends RefCounted
# What the company should do and buy next. Nothing is kept here: it is read from the quests, the pack
# and the gear, so it can never disagree with the game. Used by the shops (shop.gd, gear_screen.gd),
# the streets (village_scene.gd), the list of places (places.gd) and the war map.

const Cfg = preload("res://scripts/core/cfg.gd")
const M = preload("res://scripts/data/missions.gd")
const City = preload("res://scripts/data/city.gd")
const Guild = preload("res://scripts/data/guild.gd")
const Bounties = preload("res://scripts/data/bounties.gd")
const Quests = preload("res://scripts/data/quests.gd")
const Settings = preload("res://scripts/core/settings.gd")
const Gear = preload("res://scripts/data/gear.gd")

const ICONS := {"rations": "bread", "water": "water", "torches": "torch", "medicine": "medicine", "camp_kits": "tent", "antidote": "antidote", "bandages": "bandage", "salts": "salts", "tea": "herbs"}
const USES := {
	"rations": "Eaten on open roads.",
	"water": "Eases the party's thirst.",
	"torches": "Light for dark places.",
	"medicine": "Heals a friend.",
	"camp_kits": "Sleep out on the road.",
	"antidote": "Ends poison.",
	"bandages": "Stop bleeding.",
	"salts": "End stun and silence.",
	"tea": "Ends weakness and bad dreams.",
}


########################################### Supplies #########################################

# [the least we should have, enough]
static func want(company, k: String) -> Array:
	var eat: int = company.party.ration_cost()
	match k:
		"rations": return [eat * 2, eat * 4]
		"water": return [2, 4]
		"torches": return [1 if dark(company) != "" else 0, 3]
		"medicine": return [1, 2]
		"bandages": return [0, 2]
	return [0, 1]


# 2 = needed, 1 = good to have, 0 = enough
static func need(company, k: String) -> int:
	var have := int(company.party.supplies[k])
	var w := want(company, k)
	return 2 if have < w[0] else (1 if have < w[1] else 0)


# One line on why, or "".
static func why(company, k: String) -> String:
	var have := int(company.party.supplies[k])
	match k:
		"rations":
			var roads := have / maxi(1, company.party.ration_cost())
			return "Enough for %d road%s." % [roads, "" if roads == 1 else "s"]
		"torches":
			if have < 1 and dark(company) != "":
				return "%s is dark." % _cap(M.NODES[dark(company)].name)
	return ""


static func _cap(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


# A dark place that can be reached and is not won yet, or "".
static func dark(company) -> String:
	for id in M.NODES:
		if M.NODES[id].get("dark", false) and not id in M.won(company) and id in M.seen(company):
			return id
	return ""


# The most needed thing this seller has, or "".
static func missing(company, seller: String) -> String:
	for g in City.GOODS.get(seller, []):
		if need(company, g[0]) == 2:
			return g[0]
	return ""


############################################ Gear ############################################

# How much Defence somebody gains by wearing this armour (0 = none, or they cannot wear it).
static func gain(c, id: String) -> int:
	if Gear.ITEMS[id].slot != "armour" or not Gear.fits(c, "armour", id):
		return 0
	return maxi(0, int(round(Gear.sheet(c, "armour", id).Defence)) - int(round(Gear.sheet(c).Defence)))


static func gainers(company, id: String) -> Array:
	return company.party.members.filter(func(c): return gain(c, id) > 0)


# The armour we can pay for that protects somebody the most, or "".
static func best_buy(company) -> String:
	var best := ""
	var most := 0
	for id in Gear.stock(company):
		if company.gold < Gear.price(id) or id in company.stash:
			continue
		for c in company.party.members:
			if gain(c, id) > most:
				most = gain(c, id)
				best = id
	return best


########################################## Where Next ########################################

# In the city: {part, id (whom or what to go to), words}, or {} when the main quest is done.
static func city(company) -> Dictionary:
	return _city(company)


# What the sign at the right says, the same for every quest and in every place: {title, todo [[words, state]]}.
#   "done"   the step that was finished last       "first"  something that comes before it       "now"  what to do next
# to = where the arrow leads (city). When the chosen quest is over, the main quest takes its place.
static func sign_(company, to := {}) -> Dictionary:
	var q := followed(company)
	if q.is_empty():
		return {}
	var todo: Array = []
	var over := _over(company, q)
	var past: Array = q.steps.filter(func(s): return s[1])
	if over != "":
		todo.append(["%s: finished" % over, "done"])
	elif not past.is_empty():
		todo.append([past.back()[0], "done"])
	var left: Array = q.steps.filter(func(s): return not s[1]).map(func(s): return s[0])
	var first := ""
	if to_hand_in(company):
		first = "" if Quests.HALE in left else "Hand in your finished quest to Hale at the guild."
	elif q.group == "main" and to.get("id", "") == "archmage":
		first = to.words + "."
	elif City.GOODS.has(to.get("id", "")):
		first = to.words + " first."
	if first != "":
		todo.append([first, "first"])
	for words in left:
		todo.append([words, "now"])
	return {"title": q.name, "todo": todo}


# The same sign in the Abyss, for the quests that are done down there.
static func below(company) -> Dictionary:
	var q := followed(company)
	return sign_(company) if q.get("name", "") in ["The lost expedition", Guild.QUESTS.feldor.name] or q.get("name", "").begins_with("Abyss") else {}


# The name of the chosen quest if it is over, until the quest that took its place moves on; or "".
static func _over(company, q: Dictionary) -> String:
	var f: Dictionary = company.flags
	var name: String = f.get("follow", "")
	if name == "" or name == q.name or not Quests.all(company).any(func(x): return x.name == name and x.group == "done"):
		f.erase("follow_at")
		return ""
	if not f.has("follow_at"):
		f["follow_at"] = q.got
	if int(f.follow_at) != q.got:
		f.erase("follow")
		f.erase("follow_at")
		return ""
	return name


# Is there anything Hale has to pay us for?
static func to_hand_in(company) -> bool:
	var f: Dictionary = company.flags
	return (f.get("contract", "") != "" and f.get("contract_won", false)) or not Bounties.ready(company).is_empty() or not Guild.owed(company).is_empty()


static func _city(company) -> Dictionary:
	var f: Dictionary = company.flags
	if not f.get("queen", false):
		return {"part": City.CASTLE, "id": "castle_door", "words": "Hear the queen"}
	if to_hand_in(company):              # before everything else: it is done, and there is gold for it
		var pay := _to("master", "Hand in your quest to Guildmaster Hale")
		pay.merge({"flag": "Hand in"})
		return pay
	var mine := followed(company)
	if not mine.is_empty() and mine.group != "main":
		return _to(whom(mine), Quests.now(mine)[0].trim_suffix("."))
	if "mine" in M.won(company) and not f.get("mine_told", false):
		return _to("archmage", "Tell the Unbound Tome about the mine")
	if not "master" in f.get("met", []):
		return _to("master", "Go to the guild and meet Guildmaster Hale")
	if not Quests.hired(company):
		return _to("quests", "Take a job from the jobs board")
	var to := place(company)
	if to == "":
		return {}
	for seller in City.GOODS:
		var k := missing(company, seller)
		if k != "" and City.GOODS[seller].any(func(g): return g[0] == k and company.gold >= City.price(company, g)):
			return _to(seller, "Buy %s" % Cfg.SUPPLY_NAMES[k].to_lower())
	return _to("west_gate", "Go to the %s" % M.NODES[to].name.trim_prefix("The ").trim_prefix("the ").to_lower())


static func _to(id: String, words: String) -> Dictionary:
	return {"part": City.PEOPLE[id].part, "id": id, "words": words}


# The place on the war map where the followed quest goes on (or else the main quest), or "".
static func place(company) -> String:
	var main := {}
	for q in Quests.all(company):
		if q.group == "main":
			main = q
	for q in [followed(company), main]:
		if not q.is_empty() and spot(company, q) not in ["", M.START]:
			return spot(company, q)
	return ""


# ---- the chosen quest: picked in the quest book, shown with a gold pin on the city map ----

# The one the signs lead to: chosen in the book, or else the main quest, or else whatever is still to do.
static func followed(company) -> Dictionary:
	var main := {}
	for q in Quests.all(company):
		if main.is_empty() and q.group in ["quest", "bounty"]:
			main = q
		if q.group in ["main", "quest", "bounty"] and q.name == company.flags.get("follow", ""):
			return q
		if q.group == "main":
			main = q
	return main


# What has a pin on the city map: the chosen quest, unless the settings say no.
static func pinned(company) -> Array:
	var q := followed(company)
	return [q] if Settings.value("pins") and not q.is_empty() else []


# Where on the war map a quest goes on: a place, M.START when it is in the city or the Abyss, or "" when
# nobody can say (demons that only walk the roads).
static func spot(company, q: Dictionary) -> String:
	var s: Array = Quests.now(q)
	if s.is_empty():
		return ""
	if s[2] != "":
		return s[2]
	if whom(q) != "west_gate":
		return M.START
	for b in Bounties.LIST.values():         # demons to kill: a place where they are, best one we can hunt at
		if b.name == q.name:
			var best := ""
			for id in M.NODES:
				if M.NODES[id].get("foes", []).any(func(x): return b.kill.has(x)) and id in M.seen(company) and (best == "" or id in M.won(company)):
					best = id
			return best
	return ""


# Whom or what in the city to go to for the next step of a quest.
static func whom(q: Dictionary) -> String:
	var s: Array = Quests.now(q)
	if s.is_empty() or s[0] == Quests.HALE:
		return "master"
	if s[2] != "":
		return "west_gate"
	if q.name == "News from the mine":
		return "archmage"
	if q.name == "The lost expedition":
		return "labyrinth"
	if q.group == "bounty":
		return "labyrinth" if q.name.begins_with("Abyss") else "west_gate"
	for id in Quests.LOG:
		if Guild.QUESTS[id].name == q.name:
			return id if s[0] == Quests.LOG[id].ask else ("labyrinth" if s[0] == Quests.LOG[id].do else "quests")
	return "quests"
