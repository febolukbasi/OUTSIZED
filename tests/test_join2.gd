extends Node
## Client half of the second two-player test.
var r: Node


func run() -> void:
	r.check(await r.until(func() -> bool: return FileAccess.file_exists(Game.args.codefile), 60), "got a room code")
	await r.secs(0.3)
	r.check(Net.join(TransportEnet.encode("127.0.0.1", TransportEnet.decode(FileAccess.get_file_as_string(Game.args.codefile))[1])), "join starts")
	r.check(await r.ready_world(), "client world loads")
	var w := Game.world
	var p := Game.me()
	await r.secs(0.5)
	w.shows.req_start.rpc_id(1, "joust")
	r.check(await r.until(func() -> bool: return w.shows.cur is GameJoust and p.mode == Player.M.DRIVE, 20), "client is on a pigeon")
	r.check(Net.me() in w.shows.cur.data.get("in", []), "client is in the game")
	r.check(await r.until(func() -> bool: return w.shows.cur == null, 20), "game ends for the client")
	await r.secs(0.5)
	r.check(p.coins == 40 and p.ride_id == 0, "client paid (%d)" % p.coins)
	w.shows.req_start.rpc_id(1, "cat")
	r.check(await r.until(func() -> bool: return w.shows.cur is ShowCat, 10), "client sees the cat")
	var cat: Beast = (w.shows.cur as ShowCat).cat
	r.check("laser" in p.gadgets or await r.until(func() -> bool: return "laser" in p.gadgets, 5), "client has a laser")
	var at := cat.global_position
	r.check(await r.until(func() -> bool: return cat.global_position.distance_to(at) > 5.0, 15), "cat moves on the client's screen")
	for i in 6:
		if w.shows.cur == null: break
		await _hop(cat.global_position + Vector3(14, 1, 0))
		await r.secs(0.4)
		w.shows.req_zap.rpc_id(1, 600, false, 1.0)
		await r.secs(0.8)
		if p.tank_mm >= p.cap_mm - 10: # Full: put it into a building and carry on.
			break
	r.check(p.tank_mm > 20000, "client took size from the cat (%d)" % p.tank_mm)
	w.gadgets.req_dot.rpc_id(1, p.global_position)
	if w.shows.cur != null:
		# 45 m of cat does not fit in a 40 m tank: give some to a bench, then finish.
		var bench: int = r.find("bench")
		await _hop(w.props.pos_of(bench) + Vector3(1.5, 0.2, 0))
		await r.secs(0.4)
		w.players.req_resize.rpc_id(1, bench, true, 1.0)
		await r.secs(0.8)
		await _hop(cat.global_position + Vector3(4, 1, 0))
		await r.secs(0.4)
		w.shows.req_zap.rpc_id(1, 600, false, 1.0)
	r.check(await r.until(func() -> bool: return w.shows.cur == null, 8), "cat is cat-sized")
	# Tiny, pocketed, thrown.
	await _hop(Vector3(50, 0.3, 66))
	await r.secs(0.4)
	p.tank_mm = p.tank_mm
	for i in 4:
		if p.size_mm < 200: break
		w.players.req_self.rpc_id(1, false, 1.0)
		await r.secs(0.6)
		if p.size_mm > 200:
			var tree: int = r.find("bench")
			await _hop(w.props.pos_of(tree) + Vector3(1.5, 0.2, 0))
			await r.secs(0.4)
			w.players.req_resize.rpc_id(1, tree, true, 0.6)
			await r.secs(0.6)
	r.check(p.size_mm < 200, "client is %d mm" % p.size_mm)
	r.check(await r.until(func() -> bool: return w.hud.ask_box.visible, 25), "asked about the pocket")
	w.hud._reply(true)
	r.check(await r.until(func() -> bool: return p.passenger_of == -1, 8), "in the pocket")
	r.check(await r.until(func() -> bool: return p.passenger_of == 0, 15), "out of the pocket")
	r.check(p.velocity.length() > 3.0, "at speed (%.1f)" % p.velocity.length())
	await r.secs(1.5)
	# A fridge, from the client's side.
	var fr: int = r.find("fridge")
	await _hop(w.props.pos_of(fr) + Vector3(0.5, 0, 0.8))
	await r.secs(0.5)
	w.interiors.req_enter.rpc_id(1, fr)
	r.check(await r.until(func() -> bool: return p.zone == "fridge", 8), "client is inside the fridge")
	await r.secs(0.5)
	for id: int in w.interiors.things:
		if w.interiors.things[id].key == "fridge_light":
			await _hop(w.interiors.things[id].pos + Vector3(0, 0.5, 3))
			await r.secs(0.4)
			w.interiors.req_use.rpc_id(1, id)
			break
	r.check(await r.until(func() -> bool: return Game.flags.get("used", {}).has("fridge_light"), 8), "the light switch works for everyone")
	await r.secs(1.0)


## The host rejects impossible jumps, so travel in believable steps.
func _hop(to: Vector3) -> void:
	var p := Game.me()
	while p.global_position.distance_to(to) > 4.0:
		p.teleport(p.global_position.move_toward(to, 4.0))
		await r.frames(3)
	p.teleport(to)
