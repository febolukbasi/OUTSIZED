extends Node
## Host half: the Founder, the button, dominoes, the sticky ball and the ducklings, with a friend.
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
	await r.secs(1.0)
	c.teleport.rpc(w.ducklings.spots[0] + Vector3(0.4, 0.3, 0.4))
	r.check(await r.until(func() -> bool: return w.ducklings.follow.get(0, 0) == c.peer, 12), "client's duckling follows the client")
	c.teleport.rpc(Ducklings.POOL + Vector3(4, 0.3, 0))
	r.check(await r.until(func() -> bool: return Ducklings.home().has(0), 10), "and gets home")
	c.teleport.rpc(BigButton.SPOTS[0] + Vector3(0, 0.3, -1.6))
	r.check(await r.until(func() -> bool: return Game.flags.get("button", {}).get("n", 0) == 1, 10), "client presses the button")
	w.button.busy = 0.0
	w.button.play_prank("head", c)
	r.check(await r.until(func() -> bool: return c.fig.head.scale.x > 3.5, 5), "host sees the head")
	await r.secs(1.0)
	w.shows.start("dominoes")
	await r.secs(1.0)
	var dm := w.shows.cur as ShowDominoes
	for b in dm.beasts:
		w.props.vault += b.size - b.natural
		b.size = b.natural
	await r.secs(1.0)
	c.teleport.rpc(Vector3(9, 0.3, 19))
	r.check(await r.until(func() -> bool: return is_instance_valid(dm) and dm.data.push >= 0.0, 12), "client pushes the first domino")
	r.check(await r.until(func() -> bool: return w.shows.cur == null, 50), "all fall")
	w.shows.start("founder")
	var fo := w.shows.cur as ShowFounder
	await r.until(func() -> bool: return fo.age() > ShowFounder.WAKE + 2.0, 20)
	c.teleport.rpc(fo.valve_pos(0) + Vector3(4, -6, 0))
	r.check(await r.until(func() -> bool: return is_instance_valid(fo) and int(fo.data.v) == 1, 15), "client opens the boot valve")
	await r.secs(1.5)
	w.shows.finish(false)
	await r.secs(1.0)
	w.shows.start("ball", [1, c.peer])
	var g := w.shows.cur as GameBall
	r.check(await r.until(func() -> bool: return c.ride_id == g.balls[c.peer] and w.players.get_player(1).ride_id == g.balls[1], 8), "two balls, two riders")
	w.players.get_player(1).teleport(Vector3(30, 0.3, 80))
	r.check(await r.until(func() -> bool: return int(g.data.n.get(c.peer, 0)) >= 3, 25), "client's ball picks things up")
	await r.secs(1.5)
	g.t0 = Game.time - GameBall.TIME - 0.1
	r.check(await r.until(func() -> bool: return w.shows.cur == null and c.ride_id == 0, 8), "the game ends for both")
	r.check(await r.until(func() -> bool: return w.players.list.size() == 1, 30), "client leaves")
	r.check(w.props.audit() == 0, "ledger (%d)" % w.props.audit())
