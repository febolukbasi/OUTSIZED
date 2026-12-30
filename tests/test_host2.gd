extends Node
## Host half: spectacles, minigames, tiny worlds and pockets with two real players.
var r: Node


func run() -> void:
	r.check(Net.host(false), "host starts")
	r.check(await r.ready_world(), "host world loads")
	await r.until(func() -> bool: return Net.code != "", 10)
	var f := FileAccess.open(Game.args.codefile, FileAccess.WRITE)
	f.store_string(Net.code)
	f.close()
	var w := Game.world
	var p := Game.me()
	r.check(await r.until(func() -> bool: return w.players.list.size() == 2, 60), "client joined")
	# The client starts a game; the host is asked first.
	r.check(await r.until(func() -> bool: return w.hud.ask_box.visible, 30), "host is asked to play")
	w.hud._reply(true)
	r.check(await r.until(func() -> bool: return w.shows.cur is GameJoust, 20), "joust starts")
	await r.secs(1.0)
	r.check(p.mode == Player.M.DRIVE, "host is on a pigeon")
	r.check(w.props.audit() == 0, "ledger during the game (%d)" % w.props.audit())
	await r.secs(1.5)
	w.shows.finish(true, "Test over.")
	await r.secs(1.0)
	r.check(p.ride_id == 0 and w.props.audit() == 0, "everything given back (%d)" % w.props.audit())
	# The client starts the cat and shrinks it.
	r.check(await r.until(func() -> bool: return w.shows.cur is ShowCat, 20), "client starts the cat")
	r.check(await r.until(func() -> bool: return w.shows.cur == null, 30), "client deals with the cat")
	r.check(w.props.audit() == 0, "cat ledger (%d)" % w.props.audit())
	# The client is tiny: into the pocket, out again at speed.
	var c := _client()
	r.check(await r.until(func() -> bool: return c.size_mm < 200, 20), "client is tiny")
	await r.go(c.global_position + Vector3(1, 0.2, 0))
	await r.secs(0.5)
	w.players.req_pocket_friend.rpc_id(1, c.peer)
	if not is_instance_valid(c): return
	r.check(await r.until(func() -> bool: return c.passenger_of == -1, 20), "client agreed to the pocket")
	await r.secs(1.0)
	w.players.req_throw_friend.rpc_id(1, Vector3(0, 0.5, -1))
	r.check(await r.until(func() -> bool: return c.passenger_of == 0, 5), "client thrown")
	r.check(await r.until(func() -> bool: return Zones.at(c.global_position) == "fridge", 25), "host sees the client inside the fridge")
	r.check(await r.until(func() -> bool: return Game.flags.get("used", {}).has("fridge_light"), 25), "client's tiny deed reaches the host")
	r.check(await r.until(func() -> bool: return w.players.list.size() == 1, 30), "client leaves")
	r.check(w.props.audit() == 0, "final ledger (%d)" % w.props.audit())


func _client() -> Player:
	for q: Player in Game.world.players.all():
		if q.peer != 1:
			return q
	return null
