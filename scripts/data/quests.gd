extends RefCounted
# Everything the company has to do, for the quest page (scripts/ui/quest_log.gd). Nothing is kept here:
# each quest is read from what has happened (company.flags), so it can never disagree with the game.
#
# all(company) -> [{group, name, about, steps [[words, done?, place on the war map or ""]], got, need, pay, face, icon}]
#   group   main | quest | bounty | open (nobody has said yes to it) | done
#   steps   only what is behind us and what comes next: later steps would give the story away
#   from    who wants it done
#   got / need   how far it is, for the bar

const Cfg = preload("res://scripts/core/cfg.gd")
const M = preload("res://scripts/data/missions.gd")
const City = preload("res://scripts/data/city.gd")
const Guild = preload("res://scripts/data/guild.gd")
const Bounties = preload("res://scripts/data/bounties.gd")
const Skills = preload("res://scripts/data/skills.gd")
const Laby = preload("res://scripts/data/labyrinth.gd")
const Village = preload("res://scripts/data/village.gd")

const GROUPS := ["main", "quest", "bounty", "open", "done"]
const FROM := {"Take back our home": "Our own village", "News from the mine": "Our own discovery"}      # who wants it done
const HALE := "Guildmaster Hale pays us at the guild."

# ---- Act 1, place by place: [name, about, icon, opens after, [[words, places (one of them is enough)]]] ----
const HOME := ["Take back our home", "Demons live in our village now. Every night, their Raid Captain, Baalzakar, calls more of them with his summoning stones.", "sword", "", [
	["Hear what the queen has to say in the castle court.", []],
	["Go to the adventurers' guild and talk to Guildmaster Hale.", []],
	["Take a job from the jobs board.", []],
	["Go to the queen's fields and hear how the war is going. The city gate leads out.", ["meadow"]],
	["Help the soldiers at the border camp.", ["camp"]],
	["Go to the old stone bridge.", ["bridge"]],
	["Open a road to the east: the raider depot or the northern forest.", ["depot", "forest"]],
	["Free our village.", ["village"]],
	["Fight beside the queen's army at the edge of the Dead Wood.", ["edge"]],
	["Free the prisoners in the Dead Wood.", ["deadwood"]],
	["Help the Dawnlit Staff to defeat the Raid Captain.", ["captain"]],
	["Go to Ashford. Something huge has come through the portal.", ["castle"]]]]
const LETTER := ["A letter for the knights", "Captain Harrow has given us a letter for the knights of the round table. They sit in the castle.", "book", "meadow", [
	["Bring the letter to the castle court in Morrowgard.", []]]]
const SIDE := [
	["The last town", "Three of the queen's knights guard Ashford, the last town beyond the river that still stands.", "shield", "bridge", [
		["Visit Ashford, east of the northern forest.", ["ashford"]]]],
	["The army's march", "The Dawnlit Staff is holding the frontier fort with only a few guards. The queen's army has to reach her in time.", "shield", "bridge", [
		["Clear the old mine. Bring a torch.", ["mine"]],
		["Stand with the army on the Long Field.", ["field"]],
		["Help the Dawnlit Staff hold the frontier fort.", ["fort"]]]],
	["News from the mine", "The demons in the old mine were digging towards the Abyss. The Unbound Tome has to hear about it.", "book", "mine", [
		["Tell the Unbound Tome at the Abyss gate.", []]]],
	["The raiders' stores", "Everything the demons stole lies in one depot, even the turnips from our own gardens. Burn it, and the Raid Captain will have fewer fighters.", "torch", "bridge", [
		["Burn the raider depot.", ["depot"]]]],
	["The lost patrol", "Eight soldiers went into the northern forest, and nobody came out. Some of them could still be alive.", "torch", "bridge", [
		["Find the patrol in the northern forest.", ["forest"]]]],
]


static func all(company) -> Array:
	var f: Dictionary = company.flags
	var out: Array = _early(company)
	if f.get("stage", "") != "act1":
		return out
	var won: Array = M.won(company)
	out.append(_places(HOME, won, "main", [f.get("queen", false), "master" in f.get("met", []) or hired(company), hired(company)]))
	if f.get("hall", false) or M.letter(company):
		out.append(_places(LETTER, won, "quest", [f.get("hall", false)]))
	for s in SIDE:
		if s[3] in won and not (s[4][0][1] == ["ashford"] and M.burns(company) and not "ashford" in won):
			out.append(_places(s, won, "quest", [f.get("mine_told", false)]))
	_contracts(company, out)
	for id in Guild.QUESTS:
		_asker(company, id, out)
	if f.get("ulric", false) or f.get("lab_mulu", false):
		out.append(_abyss(company))
	var crown: Array = Guild.owed(company).filter(func(o): return M.NODES.has(o.id))
	if not crown.is_empty():
		out.append(_quest("quest", "The crown's pay", "We did the queen's work, and her gold is waiting at the guild. Finished: %s." % ", ".join(crown.map(func(o): return o.name)), [
			[HALE, false, ""]], {"pay": "%d gold" % crown.reduce(func(n, o): return n + int(o.gold), 0), "icon": "coin", "from": "The queen"}))
	for b in Bounties.taken(company):
		out.append(_bounty(company, b))
	var sorted: Array = []
	for g in GROUPS:
		sorted += out.filter(func(q): return q.group == g)
	return company.Doubles.tell(company, sorted)


# Have we ever taken a paper from the guild's board? (Whoever has already fought out there needs no telling.)
static func hired(company) -> bool:
	var f: Dictionary = company.flags
	return f.get("contract", "") != "" or not M.won(company).filter(func(id): return id != M.START).is_empty() \
		or [f.get("contracts_done", []), f.get("bounties_done", []), f.get("bounties", [])].any(func(l): return not l.is_empty())


# The step to do now ([] = finished).
static func now(q: Dictionary) -> Array:
	for s in q.steps:
		if not s[1]:
			return s
	return []


######################################### One by One #########################################

# list = [[words, done?, place]]; what comes after the next step is cut off.
static func _quest(group: String, name: String, about: String, list: Array, more := {}) -> Dictionary:
	var got: int = list.filter(func(s): return s[1]).size()
	var steps: Array = list.filter(func(s): return s[1])
	for s in list:
		if not s[1]:
			steps.append(s)
			break
	var q := {"group": "done" if got == list.size() else group, "name": name, "about": about, "steps": steps, "got": got, "need": list.size(), "pay": "", "face": "", "icon": "book", "from": "The guild's board"}
	q.merge(more, true)
	return q


# told = what is done for the steps that have no place on the map, in order.
static func _places(d: Array, won: Array, group: String, told: Array) -> Dictionary:
	var list: Array = []
	var k := 0
	for s in d[4]:
		if s[1].is_empty():
			list.append([s[0], true if told[k] else false, ""])
			k += 1
		else:
			list.append([s[0], s[1].any(func(p): return p in won) or (d == HOME and M.BOSS in won and s[1][0] != M.LAST), s[1][0]])      # with him gone, home is free
	var gold: int = d[4].reduce(func(n, s): return n + (int(M.NODES[s[1][0]].get("gold", 0)) if not s[1].is_empty() else 0), 0)
	return _quest(group, d[0], d[1], list, {"icon": d[2], "from": FROM.get(d[0], "The queen"), "pay": "%d gold" % gold if group != "main" and gold > 0 else ""})


static func _early(company) -> Array:
	var f: Dictionary = company.flags
	match f.get("stage", ""):
		"village", "forest":
			return [_quest("main", "The noise beyond the forest", "For three nights the village has heard something break beyond the trees. The elder wants to know what it is.", [
				["Speak with the elder at the longhouse.", Village.ELDER in f.get("met", []) or f.stage == "forest", ""],
				["Ask who will come with you, then leave by the east gate.", f.stage == "forest", ""],
				["Follow the forest path and find out what it is.", false, ""]], {"from": "The elder"})]
		"trek", "city":
			return [_quest("main", "The road to Morrowgard", "Our village is gone. Morrowgard is the last safe place we know, and somebody there has to hear what happened.", [["Follow the road to Morrowgard.", false, ""]], {"from": "Our own village"})]
	return []


static func _contracts(company, out: Array) -> void:
	var f: Dictionary = company.flags
	for id in City.CONTRACTS:
		var c: Dictionary = City.CONTRACTS[id]
		var paid: bool = id in f.get("contracts_done", [])
		var mine: bool = f.get("contract", "") == id
		var beaten: bool = paid or (mine and f.get("contract_won", false))
		out.append(_quest("quest" if mine else "open", c.name, c.about, [
			["Take the paper from the guild's jobs board.", mine or paid, ""],
			["Win at the %s." % M.NODES[id].name.to_lower(), beaten, id],
			[HALE, paid, ""]], {"pay": "%d gold, %d XP" % [c.gold, c.xp], "icon": "sword"}))


static func who(id: String) -> Dictionary:
	return Cfg.CANDIDATES.filter(func(c): return c.id == id)[0]


# Somebody in the city who wants something done first. Shown once they have been met.
static func _asker(company, id: String, out: Array) -> void:
	var q: Dictionary = Guild.QUESTS[id]
	var won: bool = Guild.done(company, id)
	var out_there: bool = q.has("mission")      # nobody asks in the city: it begins on the war map
	if not won and not (q.after in M.won(company) if out_there else id in company.flags.get("met", []) or id in Guild.open_(company)):
		return
	var them := who(id)
	var on: bool = won or out_there or id in Guild.open_(company)
	var l: Dictionary = LOG[id]
	var list: Array = []
	if not won and not Guild.ready(company, id):
		list.append(["Finish a contract from the guild's board first.", false, ""])
	if l.ask != "":
		list.append([l.ask, on, ""])
	if l.do != "":
		list.append([l.do, won, "" if q.at == "abyss" else q.at])
	out.append(_quest("quest" if on else "open", q.name, l.about, list, {"pay": "%d XP, and %s may join us" % [q.xp, them.name], "from": them.name, "face": Cfg.look(them.cls, company.sex_of(id))}))


const LOG := {
	"tomas": {"about": "Two Mountain Dwellers are waiting at the old mine. Five of their people are trapped at the bottom of it.",
		"ask": "", "do": "Go down into the old mine and free Tekle's people. Bring a torch."},
	"yue": {"about": "Everybody wants Shi Yue in their company. But first you have to stand up to Shi Yue in a fight, alone.",
		"ask": "Hold out for four rounds against Shi Yue, alone. The training dummies are on Guild street.", "do": ""},
	"feldor": {"about": "A slime on floor 1 swallowed Anurak's arm. He can live without the arm, but his grandmother's silver ring was on it.",
		"ask": "Tell Anurak that we will help. He is at the expedition camp.", "do": "Meet him at the foot of the stair in the Abyss and follow the wet marks to the west."},
}


static func _abyss(company) -> Dictionary:
	var f: Dictionary = company.flags
	return _quest("quest", "The lost expedition", Laby.MISSING, [
		["Tell Ulric Stone that we will look for her. He waits at the foot of the stair, at the beginning of floor 1.", true, ""],
		["Get past the big rat in the nest.", f.get("lab_mother", false), ""],
		["Go through the gate behind the nest.", f.get("lab_gate", false), ""],
		["Look for Mulu in the cells on floor 2.", f.get("lab_mulu", false), ""]], {"icon": "hammer", "from": "Ulric Stone", "pay": "%d XP" % Laby.RESCUE})


static func _bounty(company, b: Dictionary) -> Dictionary:
	var d: Dictionary = Bounties.LIST[b.id]
	var got := 0
	var need := 0
	var list: Array = []
	for foe in d.kill:
		var n: int = d.kill[foe]
		var have := mini(int(b.got.get(foe, 0)), n)
		got += have
		need += n
		list.append(["%s: %d of %d" % [Skills.FOES[foe].name, have, n], have >= n, ""])
	var q := _quest("bounty", d.name, d.about, list + [[HALE, false, ""]], {"pay": Bounties.offer(company, b.id).trim_prefix(d.name + ", "), "icon": "coin"})
	q.steps = list + ([[HALE, false, ""]] if got >= need else [])      # everything to be killed, not only the next one
	q.got = got
	q.need = need
	return q
