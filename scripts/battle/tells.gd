extends RefCounted
# What Attack, Defend and every skill do in somebody's hands, in plain words and with real numbers.
#   card()   two short lines for the card: whom it touches, and what it does
#   facts()  whole sentences for the box at the top. All of it is worked out from skills.gd and rules.gd.

const Skills = preload("res://scripts/data/skills.gd")
const Rules = preload("res://scripts/battle/rules.gd")

const WHOM := {"hit": "One enemy", "row": "One enemy row", "all": "All enemies", "show": "One enemy", "heal": "One friend",
	"ward": "One friend", "edge": "One friend", "healall": "Whole party", "wardall": "Whole party", "edgeall": "Whole party",
	"calm": "Whole party", "guard": "Protects friends", "lead": "One friend", "cover": "One friend", "raise": "One fallen friend"}


static func _pct(part: float) -> int:
	return roundi(part * 100.0)


static func _damage(u: Dictionary, s: Dictionary) -> int:
	return maxi(1, roundi(u.atk * Rules.power(u, s) * (Rules.WEAK if u.weak_t > 0 else 1.0) * (Rules.EDGE if u.edge_t > 0 else 1.0) * u.lift))


# How much health it gives back.
static func heals(u: Dictionary, s: Dictionary) -> int:
	return roundi((Rules.power(u, s) if s.get("kind", "") in ["heal", "healall", "raise"] else float(s.get("mends", 0))) * u.mends * u.grow)


static func _ward(u: Dictionary, s: Dictionary) -> int:
	return roundi(s.power * u.firm * u.grow)


static func calms(u: Dictionary, s: Dictionary) -> int:
	return roundi(float(s.get("calms", s.get("power", 0))) * u.firm * (u.beads if s.has("beads") else 1))


static func rest(u: Dictionary) -> int:
	return roundi(Rules.REST_DEFEND * u.rest)


######################################### The card ###########################################

static func card(u: Dictionary, s: Dictionary) -> Array:
	var kind: String = s.get("kind", "hit")
	return ["Yourself" if s.get("self", false) else WHOM[kind], _short(u, s, kind)]


static func _short(u: Dictionary, s: Dictionary, kind: String) -> String:
	match kind:
		"heal", "healall":
			return "+%d health" % heals(u, s)
		"ward":
			return "+%d health, shield" % heals(u, s) if s.has("mends") else "takes %d less damage" % _ward(u, s)
		"wardall":
			return "takes %d less damage" % _ward(u, s)
		"edge", "edgeall":
			return "+%d%% damage" % _pct(Rules.EDGE - 1.0)
		"calm":
			return "%d less stress" % calms(u, s)
		"guard":
			return "takes hits, hits back" if s.has("counter") else "takes their hits"
		"cover":
			return "takes hits, hits back"
		"raise":
			return "gets up, +%d health" % heals(u, s)
		"show":
			return "nobody misses it"
		"lead":
			return "another turn"
	var much := "%d damage" % _damage(u, s) if not s.has("hits") else "%d x %d damage" % [s.hits, _damage(u, s)]
	for e in [["bare", "cuts armour"], ["poison", "poisons"], ["stun", "may stun"], ["weak", "may weaken"], ["burn", "may burn"]]:
		if s.has(e[0]):
			return much + ", " + e[1]
	return much


######################################### The box ############################################

static func facts(u: Dictionary, s: Dictionary) -> String:
	var kind: String = s.get("kind", "hit")
	var me: bool = s.get("self", false)
	var out: Array = []
	match kind:
		"heal":
			out.append("Heals %s for %d health." % ["yourself" if me else "one friend, or yourself,", heals(u, s)])
		"healall":
			out.append("Heals your whole party for %d health." % heals(u, s) if not s.has("beads") or u.beads > 0 else "Heals your whole party, more for every full bead.")
		"ward", "wardall":
			if s.has("mends"):
				out.append("Heals %s for %d health." % ["yourself" if me else "one friend, or yourself,", heals(u, s)])
			out.append("Enemies deal %d less damage to %s with every blow, for two turns." % [_ward(u, s), "your whole party" if kind == "wardall" else ("you" if me else "them")])
		"edge", "edgeall":
			out.append("%s %d%% more damage for two turns." % ["Your whole party does" if kind == "edgeall" else "One friend does", _pct(Rules.EDGE - 1.0)])
		"calm":
			out.append("Takes %d stress away from everyone in your party." % calms(u, s))
		"guard":
			out.append("Until your next turn, blows meant for your friends hit you instead, and do about %d%% less damage." % (roundi((1.0 - Rules.GUARD_TAKEN * (0.75 if u.shield else 1.0)) * 20.0) * 5))
		"cover":
			out.append("Until your next turn, blows meant for this friend hit you instead, and do about %d%% less damage." % (roundi((1.0 - Rules.GUARD_TAKEN) * 20.0) * 5))
		"raise":
			out.append("Gets one fallen friend up again with %d health. You can do this once in every fight." % heals(u, s))
		"lead":
			out.append("One friend gets another turn right away, and does %d%% more damage in it. It takes %d full beads." % [_pct(Rules.EDGE - 1.0), int(s.beads)])
		"show":
			out.append("Lights up one enemy for two turns. Nobody misses it, and it takes %d%% more damage." % _pct(Rules.SHOWN - 1.0))
		_:
			var n := _damage(u, s)
			var on: String = {"hit": "one enemy", "row": "every enemy in one row", "all": "every enemy"}[kind]
			out.append("Hits %s for about %d damage." % [on, n] if not s.has("hits") else "Hits one enemy %s, for about %d damage each time." % [{2: "twice"}.get(int(s.hits), "%d times" % s.hits), n])
	var it := "each of them" if kind in ["row", "all"] else "it"
	if s.has("again"):
		out.append("Then %d more on each of the next two turns." % roundi(s.again * u.mends * u.grow))
	if s.has("cures"):
		out.append("Ends %s." % " and ".join(s.cures))
	if s.get("seals", false):
		out.append("Stops bleeding.")
	if s.has("bead") and kind == "hit":
		out.append("Every full bead makes it %d%% stronger. The beads stay full." % _pct(float(s.bead) / float(s.power)))
	if s.has("beads") and kind == "healall":
		out.append("Spends every full bead.")
	if s.has("calms") and calms(u, s) > 0:
		out.append("Takes %d stress away from everyone." % calms(u, s))
	if s.has("lifts"):
		out.append("Everyone does %d%% more damage." % _pct(s.lifts - 1.0))
	if s.has("counter"):
		out.append("You hit back at those who come close, for about %d damage." % roundi(u.atk * s.counter))
	if s.get("anyrow", false) and not u.reach:
		out.append("Reaches the back row too.")
	if s.get("pierce", false):
		out.append("Armour does not stop it.")
	if s.get("sure", false):
		out.append("It never misses.")
	if s.has("bare"):
		out.append("Breaks armour: for two turns, every blow on it does %d more damage." % int(s.bare))
	if s.has("poison"):
		out.append("Poison: %d damage a turn, for two turns." % _venom(u, s))
	if s.has("stun"):
		out.append("%d%% chance to stun %s. Whoever is stunned loses a turn." % [_pct(minf(0.95, float(s.stun) + Rules.STUN_SKILL * u.skill)), it])
	if s.has("weak"):
		out.append("%d%% chance to make %s %s: %d%% less damage for two turns." % [_pct(s.weak), it, "brittle" if s.get("brittle", false) else "weak", _pct(1.0 - Rules.WEAK)])
	if s.has("burn"):
		out.append("%d%% chance to set %s on fire: %d damage a turn, for %s turns." % [_pct(s.burn), it, _after(u, "burn"), "three" if u.cls == "alchemist" else "two"])
	if s.has("bleed"):
		out.append("%d%% chance of bleeding: %d damage a turn, for two turns." % [_pct(s.bleed), _after(u, "cut")])
	if s.get("soaks", false):
		out.append("The next blow on each does %d%% more damage." % _pct(Rules.SOAKED - 1.0))
	return " ".join(out)


static func _after(u: Dictionary, what: String) -> int:
	return maxi(2, roundi(u.atk * Skills.AFTER[what].part))


static func _venom(u: Dictionary, s: Dictionary) -> int:
	return maxi(1, roundi((int(s.poison) + Rules.VENOM * u.skill) * u.grow))
