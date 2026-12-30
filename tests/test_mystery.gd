extends Node
## The main mystery from first clue to every ending, and the ten errands that start spectacles or lead into tiny worlds.
var r: Node
var w: World
var p: Player


func run() -> void:
	Net.solo()
	r.check(await r.ready_world(), "world loads")
	w = Game.world
	p = Game.me()
	r.check(Cast.ALL.size() >= 30, "%d residents" % Cast.ALL.size())
	r.check(QuestData.ALL.size() >= 15, "%d quests" % QuestData.ALL.size())
	for id: String in Cast.ALL:
		r.check(Cast.ALL[id].lines.size() >= 2 and Cast.ALL[id].secret != "" and Cast.home_of(id) != "Somewhere nearby", id + " is written")
		for o: String in Cast.ALL[id].rel:
			r.check(Cast.ALL.has(o), id + " knows a real person")
	Game.time = 2.0 * Game.DAY + 6.9 / 24.0 * Game.DAY
	await r.frames(5)
	w.quests._news_day = Game.day() - 1
	var bank := 0
	for g: Dictionary in w.city.gen.chunks[Vector2i(1, 0)]:
		if g.kind == "bank": bank = g.id
	var h0: int = w.props.spec(bank).size
	Game.time += 0.2 / 24.0 * Game.DAY
	await r.frames(5)
	r.check(w.props.spec(bank).size < h0, "landmarks shrink overnight (%d mm)" % (h0 - w.props.spec(bank).size))
	r.check(w.props.audit() == 0, "the thief's jar balances (%d)" % w.props.audit())
	Game.time += 3.0 / 24.0 * Game.DAY
	await r.frames(3)
	r.check(Quests.options("bernard").all(func(o: Array) -> bool: return o[0] != "shrinkage:offer"), "the man with the jar waits for the first five chapters")
	await _say("ivo", "clock:offer")
	await _say("pell", "clock:0:1")
	await _say("ivo", "clock:1:0")
	for q: String in Story.CHAIN.slice(0, 5): Game.flags.quests[q] = "done"
	await _say("bernard", "shrinkage:offer")
	r.check(Quests.stage("shrinkage") == 0, "mystery begins")
	await _say("wick", "shrinkage:0:1")
	await _say("null", "shrinkage:1:1")
	r.check(Quests.stage("shrinkage") == 2, "Null confesses")
	# Climb out for real.
	w.props.vault -= 30000 - p.size_mm
	p.size_mm = 30000
	p._resize_body()
	await r.go(Interiors.HATCH + Vector3(12, -100, 0))
	w.interiors.req_use.rpc_id(1, 500)
	await r.frames(10)
	r.check(Zones.at(p.global_position) == "shelf", "out through the hatch")
	await _touch("shelf_label")
	r.check(Quests.stage("shrinkage") == 3, "read the label")
	var kept := Game.flags.duplicate(true)
	await _say("null", "shrinkage:3:1")
	r.check(Quests.stage("shrinkage") == 4, "plan to ask for help")
	p.teleport(Interiors.HATCH + Vector3(12, -100, 0))
	await r.frames(5)
	w.interiors.req_use.rpc_id(1, 500)
	await r.frames(10)
	await _touch("shelf_wake")
	r.check(Game.flags.get("ending", "") == "floor" and str(Quests.stage("shrinkage")) == "done", "ending: the floor")
	r.check(w.props.spec(bank).size == h0, "the bank is itself again")
	for e: Array in [["shrinkage:3:0", "restore"], ["shrinkage:3:2", "agree"]]:
		Game.flags = kept.duplicate(true)
		w.props.vault -= 20000 - Story.TRUE_MM      # Bernard is large again.
		await _say("null", e[0])
		r.check(Game.flags.get("ending", "") == e[1], "ending: " + e[1])
	r.check(w.props.audit() == 0, "ledger (%d)" % w.props.audit())
	# A quest that starts a spectacle.
	await _say("tilly", "cat:offer")
	r.check(await r.until(func() -> bool: return w.shows.cur != null, 9.0), "Tilly's quest brings the cat")
	w.shows.finish(true, "test")
	await r.frames(3)
	r.check(Quests.stage("cat") == 1, "and hears about it")
	# Errands inside tiny worlds.
	for q: Array in [["hob", "pipe", "pipe", ["valve:0", "valve:1", "valve:2"]], ["percy", "cold", "fridge", ["fridge_light"]], ["clem", "ring", "carpet", ["ring"]], ["kit", "score", "arcade", ["arcade_top"]], ["mina", "slot", "vending", ["vend:0", "vend:1", "vend:2"]]]:
		await _say(q[0], q[1] + ":offer")
		w.interiors.send(p, q[2])
		await r.frames(6)
		for k: String in q[3]:
			await _touch(k)
		r.check(Quests.stage(q[1]) == 1, "errand inside: " + q[1])
	await _say("marzi", "cake:offer")
	w.interiors.send(p, "cake")
	await r.frames(6)
	for th: Dictionary in w.interiors.things.values():
		if th.key == "fennimore": p.teleport(th.pos + Vector3(1, 0, 1))
	await r.frames(3)
	w.quests.req_choice.rpc_id(1, "fennimore", "cake:0:0")
	await r.frames(3)
	r.check(Quests.stage("cake") == 1, "invited the lodger")


func _touch(k: String) -> void:
	for id: int in w.interiors.things:
		if w.interiors.things[id].key == k:
			p.teleport(w.interiors.things[id].pos + Vector3(0, 0.5, 2))
			await r.frames(2)
			w.interiors.req_use.rpc_id(1, id)
			await r.frames(5)
			return
	r.check(false, "found " + k)


func _say(npc: String, key: String) -> void:
	p.teleport(w.residents.pos(npc) + Vector3(1.2, 0.2, -0.8))
	await r.frames(3)
	w.quests.req_choice.rpc_id(1, npc, key)
	await r.frames(3)
