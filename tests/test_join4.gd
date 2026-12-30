extends Node
## Client half of the fourth two-player test.
var r: Node


func run() -> void:
	r.check(await r.until(func() -> bool: return FileAccess.file_exists(Game.args.codefile), 60), "got a room code")
	await r.secs(0.3)
	r.check(Net.join(TransportEnet.encode("127.0.0.1", TransportEnet.decode(FileAccess.get_file_as_string(Game.args.codefile))[1])), "join starts")
	r.check(await r.ready_world(), "client world loads")
	var w := Game.world
	var p := Game.me()
	r.check(await r.until(func() -> bool: return w.ducklings.follow.get(0, 0) == p.peer, 20), "client is told about its duckling")
	r.check(await r.until(func() -> bool: return Ducklings.home().has(0), 15), "client sees it get home")
	await r.until(func() -> bool: return p.global_position.distance_to(BigButton.SPOTS[0]) < 3.0, 15)
	w.actor_used(BigButton.ID)
	r.check(await r.until(func() -> bool: return Game.flags.get("button", {}).get("n", 0) == 1, 10), "press is counted")
	r.check(await r.until(func() -> bool: return p.fig.head.scale.x > 3.5, 10), "client has a large head")
	r.check(await r.until(func() -> bool: return w.shows.cur is ShowDominoes, 15), "client sees dominoes")
	var dm := w.shows.cur as ShowDominoes
	await r.until(func() -> bool: return dm.beasts.all(func(b: Beast) -> bool: return b.size == b.natural) and p.global_position.distance_to(Vector3(9, 0, 19)) < 3.0, 15)
	w.actor_used(600)
	r.check(await r.until(func() -> bool: return is_instance_valid(dm) and dm.angle[12] > 1.0, 30), "client sees them fall")
	r.check(await r.until(func() -> bool: return w.shows.cur is ShowFounder, 50), "client sees the Founder")
	var fo := w.shows.cur as ShowFounder
	r.check(await r.until(func() -> bool: return fo.him.shown > 160.0, 20), "at full height")
	for i in 40:
		if not is_instance_valid(fo) or int(fo.data.get("v", 0)) == 1: break
		w.actor_used(600)
		await r.secs(0.3)
	r.check(is_instance_valid(fo) and int(fo.data.v) == 1, "valve one is open")
	r.check(await r.until(func() -> bool: return w.shows.cur is GameBall and p.mode == Player.M.DRIVE, 20), "client is on a ball")
	var g := w.shows.cur as GameBall
	var id: int = p.ride_id
	for i in 40:
		if w.shows.cur == null or int(g.data.get("n", {}).get(p.peer, 0)) >= 6: break
		var best := Vector3.INF
		for sp: Dictionary in w.city.gen.chunks[Vector2i(0, 0)]:
			var o: Vector3 = sp.xf.origin
			if g._fits(sp, w.props.spec(id).size) and not w.props.over.has(sp.id) and o.y < 0.6 and (best == Vector3.INF or o.distance_to(p.global_position) < best.distance_to(p.global_position)): best = o
		if best == Vector3.INF: break
		for k in 30:
			var to := Vector3(best.x, p.global_position.y, best.z)
			if p.global_position.distance_to(to) < 0.3: break
			p.global_position = p.global_position.move_toward(to, 3.0)
			p.velocity = Vector3.ZERO
			await r.frames(5)
		await r.secs(0.2)
	r.check(w.shows.cur == null or w.props.spec(id).size > GameBall.START, "client sees its ball grow")
	r.check(await r.until(func() -> bool: return w.shows.cur == null and p.ride_id == 0 and p.mode != Player.M.DRIVE, 30), "client gets off")
	await r.secs(1.0)
	Net.end("done")
	await r.secs(0.5)
