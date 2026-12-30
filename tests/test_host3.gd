extends Node
## Host half: clothes, new moves, the Hand and the Moon with two real players.
var r: Node


func run() -> void:
	r.check(Net.host(false), "host starts")
	r.check(await r.ready_world(), "host world loads")
	await r.until(func() -> bool: return Net.code != "", 10)
	var f := FileAccess.open(Game.args.codefile, FileAccess.WRITE)
	f.store_string(Net.code)
	f.close()
	var w := Game.world
	r.check(await r.until(func() -> bool: return w.players.list.size() == 2, 60), "client joined")
	var c: Player = null
	for q: Player in w.players.all():
		if q.peer != 1: c = q
	r.check(await r.until(func() -> bool: return Net.roster[c.peer].get("wear", {}).get("hat", "") == "cone", 15), "client's hat arrives")
	await r.frames(3)
	r.check("cone" in c._dressed, "and is worn")
	r.check(not Net.roster[c.peer].wear.has("evil"), "nonsense is filtered out")
	r.check(await r.until(func() -> bool: return c.slamming, 15), "host sees the client slam")
	r.check(await r.until(func() -> bool: return Game.flags.get("mischief", {}).has("slam") or not c.slamming, 6), "and land")
	r.check(await r.until(func() -> bool: return c.flip >= 0.0, 12), "host sees the client flip")
	r.check(await r.until(func() -> bool: return Collect.found().has("cone"), 25), "client's found hat reaches everyone")
	await r.go(Vector3(20, 0.5, 60))
	w.shows.start("hand")
	r.check(await r.until(func() -> bool: return Game.flags.has("t_hand") or w.shows.cur.ids.size() >= 1, 45), "the hand stacks something")
	await r.secs(1.5)
	w.shows.finish(false)
	await r.secs(0.5)
	w.shows.start("moon")
	await r.secs(9.0)
	w.shows.finish(false)
	r.check(await r.until(func() -> bool: return w.players.list.size() == 1, 30), "client leaves")
	r.check(w.props.audit() == 0, "ledger (%d)" % w.props.audit())
