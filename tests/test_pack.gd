extends SceneTree
# The pack (I): medicine is given to one of us, by keys, with one person and with five.

var bad := 0
var n := 0

func ok(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
		print("FAIL ", what)


func key(p, k: int) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = true
	p._input(e)


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	for friends in [[], ["anselm", "jun", "isolde", "bertram"]]:
		var co = load("res://scripts/data/company.gd").found({"name": "T", "cls": "oathsworn", "sex": "m"})
		for id in friends:
			co.add_candidate(id)
		var who: String = "with %d: " % co.party.members.size()
		var c = co.party.members.back()
		c.hp = 10
		c.injure("leg")
		co.party.supplies.medicine = 2
		var p = load("res://scripts/ui/pack.gd").new()
		root.add_child(p)
		p.open(co, true)
		await process_frame
		key(p, KEY_3)
		ok(p.whom and p.cards.list.size() == co.party.members.size() and p.cards.pick == co.party.members.size() - 1, who + "medicine asks for whom, and the worst off is lit")
		key(p, KEY_ESCAPE)
		ok(not p.whom and p.cards.list.size() == 4 and int(co.party.supplies.medicine) == 2, who + "Esc goes back and costs nothing")
		key(p, KEY_3)
		await process_frame
		key(p, KEY_ENTER)
		ok(c.hp == 35 and c.injuries.leg == "offset" and int(co.party.supplies.medicine) == 1, who + "one bottle: 25 health, and the wound is bound")
		if not friends.is_empty():
			key(p, KEY_1)
			ok(int(co.party.supplies.medicine) == 1, who + "the healthy get none")
		if p.whom:
			key(p, KEY_ESCAPE)
			p.choose(2)
		key(p, KEY_ENTER)
		ok(int(co.party.supplies.medicine) == 0 and not p.whom, who + "the last bottle: back to the first cards")
		key(p, KEY_3)
		ok(not p.whom, who + "no bottles, no choice")
		key(p, KEY_I)
		ok(p.is_queued_for_deletion() and not paused, who + "I closes the pack")
		await process_frame
	print("ALL PASSED (%d checks)" % n if bad == 0 else "%d FAILED" % bad)
	quit(1 if bad > 0 else 0)
