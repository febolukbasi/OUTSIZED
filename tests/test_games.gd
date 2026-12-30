extends Node
## Minigames alone, bus surfing, movement never covered before, map, photo mode and replay.
var r: Node
var w: World
var p: Player


func run() -> void:
	Net.solo()
	r.check(await r.ready_world(), "world loads")
	w = Game.world
	p = Game.me()
	await r.frames(20)
	await call(Game.args.part)
	r.check(w.props.audit() == 0, "ledger (%d)" % w.props.audit())


func hide() -> void:
	w.shows.req_start.rpc_id(1, "hide")
	await r.frames(5)
	var g := w.shows.cur as GameHide
	r.check(g != null and p.size_mm == 9000, "seeker is a giant")
	r.check(w.props.audit() == 0, "ledger during (%d)" % w.props.audit())
	await r.secs(1.0)
	for i in 7:
		if g.toys.is_empty(): break
		p.teleport(w.props.pos_of(g.toys.keys()[0]) + Vector3(0.5, 0.5, 0))
		await r.frames(4)
	await r.frames(5)
	r.check(w.shows.cur == null and p.size_mm == 1800, "all found, size returned (%d)" % p.size_mm)
	r.check(Game.flags.records.has("Hide and seek") and p.coins == 40, "record and coins")


func race() -> void:
	w.shows.req_start.rpc_id(1, "race")
	await r.frames(5)
	r.check(p.mode == Player.M.DRIVE, "on a sofa")
	r.press("fwd")
	var z := p.global_position.z
	r.check(await r.until(func() -> bool: return w.shows.cur.data.at.get(1, 0) >= 1, 15.0), "first gate under own power (from %.0f to %.0f)" % [z, p.global_position.z])
	r.press("fwd", false)
	for i in 30:
		if w.shows.cur == null: break
		p.teleport(GameRace.GATES[w.shows.cur.data.at.get(1, 0) % 6] + Vector3.UP)
		await r.frames(4)
	r.check(w.shows.cur == null and p.ride_id == 0, "race finishes and the sofa is returned")


func joust() -> void:
	w.shows.req_start.rpc_id(1, "joust")
	await r.frames(5)
	var g := w.shows.cur as GameJoust
	r.check(p.mode == Player.M.DRIVE and g.rings.size() == 5, "mounted, five doughnuts up")
	r.press("jump")
	r.press("fwd")
	await r.secs(2.5)
	r.check(p.global_position.y > 4.0, "pigeon carries an adult (%.1f)" % p.global_position.y)
	r.press("jump", false)
	r.press("fwd", false)
	for i in 30:
		if w.shows.cur == null: break
		p.teleport(w.props.pos_of(g.rings[0]) - Vector3.UP * 0.8)
		await r.frames(4)
	r.check(w.shows.cur == null, "ten doughnuts win")


func bowl() -> void:
	w.shows.req_start.rpc_id(1, "bowl")
	await r.secs(3.0)
	var g := w.shows.cur as GameBowl
	r.check(g.data.down == 0, "pins stand (%d down)" % g.data.down)
	var cars := g._made.filter(func(i: int) -> bool: return w.props.spec(i).kind == "car")
	for c: int in cars:
		w.players.req_carry.rpc_id(1, c)
		await r.frames(3)
		r.check(p.carry_id == c or w.props.spec(c).holder == 1, "picked up a car")
		p.teleport(Vector3(37.5, 0.2, 46))
		await r.frames(3)
		w.players.req_release.rpc_id(1, c, p.global_position + Vector3(0, 1.0, -1.6), 0.0, Vector3(0, 2.0, -15))
		await r.secs(2.5)
	r.check(g.data.down >= 3, "thrown cars knock down %d pins" % g.data.down)
	g.t0 -= 80.0
	await r.frames(5)
	r.check(w.shows.cur == null, "game ends")


func golf() -> void:
	w.shows.req_start.rpc_id(1, "golf")
	await r.secs(1.0)
	var g := w.shows.cur as GameGolf
	r.check("glove" in p.gadgets, "given a club")
	var ball: int = g.ids[1]
	# A real swing, small then grown: the bigger ball goes further.
	var far := []
	for grow: bool in [false, true]:
		var at := Vector3(38, 0.8, 76)
		w.props.node(ball).global_position = at
		w.props.node(ball).linear_velocity = Vector3.ZERO
		p.teleport(at + Vector3(0, 0, 1.5))
		p.tank_mm = 1500
		w.props.vault -= 1500
		if grow:
			w.props.commit(ball, 1500, p.eye())
			p.tank_mm -= 1000
			await r.secs(1.0)
		p.pitch = 0.35
		p.yaw = -0.8
		await r.secs(0.8)
		at = w.props.pos_of(ball)
		w.gadgets._next.clear()
		w.gadgets.req_use.rpc_id(1, "glove", p.eye(), p.look(), 0, 0)
		await r.secs(1.2)
		far.append(w.props.pos_of(ball).distance_to(at))
		w.props.vault += p.tank_mm
		p.tank_mm = 0
	r.check(far[0] > 9.0 and far[1] > far[0] * 1.2, "a grown ball flies further (%.0f m, %.0f m)" % far)
	r.check(g.data.strokes[1] == 2, "strokes counted")
	for hole in 3:
		ball = g.ids[1]
		var n := w.props.node(ball)
		if n.spec.size > 1000:
			n.global_position = GameGolf.HOLES[hole][1] + Vector3(0.5, 1.0, 0)
			n.linear_velocity = Vector3.ZERO
			await r.secs(0.6)
			r.check(g.data.hole == hole and g.data.in_cup.is_empty(), "a big ball does not fit")
			w.props.vault += n.spec.size - 500
			w.props.commit(ball, 500, p.eye())
			await r.secs(0.8)
		if g.data.hole == hole:
			w.props.node(ball).global_position = GameGolf.HOLES[hole][1] + Vector3(2.5, 0.8, 0)
			w.props.node(ball).linear_velocity = Vector3.ZERO
		r.check(await r.until(func() -> bool: return w.shows.cur == null or g.data.hole > hole, 8), "hole %d done" % (hole + 1))
		await r.secs(0.5)
	r.check(w.shows.cur == null and Game.flags.get("records", {}).has("Size golf"), "game ends with a record")


func moves() -> void:
	# Grapple up a wall, slide, surf a bus, photo mode, replay, map.
	await r.go(Vector3(36, 0.4, 24))
	p.yaw = 0.0
	p.pitch = 0.5
	p.cap_mm = 40000
	await r.frames(5)
	r.press("grapple")
	await r.secs(1.2)
	r.check(p.global_position.y > 3.0 or p.global_position.z < 14.0, "grapple pulls (%.1f, %.1f)" % [p.global_position.y, p.global_position.z])
	r.press("grapple", false)
	await r.go(Vector3(40, 0.4, 66))
	p.pitch = 0.0
	r.press("fwd")
	r.press("sprint")
	await r.secs(0.8)
	r.press("crouch")
	await r.frames(4)
	r.check(p.mode == Player.M.SLIDE, "sprint into a slide")
	r.press("fwd", false)
	r.press("sprint", false)
	r.press("crouch", false)
	await r.secs(1.0)
	# Bus.
	var best := 0
	for i in w.traffic.LOOPS * w.traffic.PER:
		if w.traffic.kind_of(i) == "bus":
			best = i
			break
	var xf := w.traffic.car_xf(best, w.traffic.clock())
	p.teleport(xf.origin + Vector3.UP * 3.6)
	await r.frames(2)
	for i in 40:
		xf = w.traffic.car_xf(best, w.traffic.clock())
		if i < 30: p.global_position = xf.origin + Vector3.UP * 3.3
		await r.frames(1)
	await r.secs(3.0)
	xf = w.traffic.car_xf(best, w.traffic.clock())
	r.check(p.global_position.distance_to(xf.origin) < 9.0 and p.global_position.y > 2.0, "surfing a bus for 3 s (%.1f m away, y %.1f)" % [p.global_position.distance_to(xf.origin), p.global_position.y])
	# Metro: ride a carriage roof for five seconds.
	var car: AnimatableBody3D = w.traffic.trains[0][1]
	for i in 30:
		p.global_position = car.global_position + Vector3.UP * 2.2
		p.velocity = Vector3.ZERO
		await r.frames(1)
	var c0 := car.global_position
	await r.secs(5.0)
	r.check(p.global_position.distance_to(car.global_position) < 6.0, "riding the metro (train moved %.0f m, %.1f m from it)" % [c0.distance_to(car.global_position), p.global_position.distance_to(car.global_position)])
	# The airship deck, and a balloon basket.
	await r.go(w.skylife.ship.global_position + Vector3(0, 9, 0))
	p.teleport(w.skylife.ship.global_transform * Vector3(0, -7.4, 1))
	print("heights ", w.skylife.ship_y, " ", w.skylife.whale_y, " ", w.skylife.lift)
	await r.secs(2.0)
	var l := w.skylife.ship.global_transform.affine_inverse() * p.global_position
	r.check(l.length() < 9.0 and l.y > -8.6, "riding the airship (%s)" % l)
	await r.go(w.skylife.balloons[0].global_position + Vector3(0, 20, 0))
	p.teleport(w.skylife.balloons[0].global_transform * Vector3(0, 0.5, 0))
	await r.secs(3.0)
	r.check(p.global_position.distance_to(w.skylife.balloons[0].global_position) < 3.0, "riding a balloon")
	var tools: CamTools = null
	for c in w.get_children():
		if c is CamTools: tools = c
	await r.go(Vector3(50, 0.4, 66))
	await r.secs(3.0)
	r.check(tools.frames.size() > 40, "replay remembers (%d frames)" % tools.frames.size())
	tools.play()
	r.check(tools.playing >= 0.0 and tools.cam.current and p.frozen, "replay plays")
	await r.until(func() -> bool: return tools.playing < 0.0, 25.0)
	r.check(tools.playing < 0.0 and p.cam.cam.current and not p.frozen and p.visible, "and hands control back")
	tools._photo(true)
	r.check(p.cam.photo and w.hud.hidden, "photo mode hides the interface")
	tools._photo(false)
	for t: String in ["map", "journal", "bag"]:
		w.bag.open(t)
		await r.frames(2)
		r.check(w.bag.visible, t + " opens")
	w.bag.close()
	r.check(not p.frozen, "control back after menus")
	# Startled pigeons come home.
	var pg: int = r.find("pigeon")
	w.city.hide_dormant(pg)
	w.city.show_dormant(pg)
	r.check(w.props.wake(pg).kind == "pigeon", "pigeon still a pigeon")


func ball() -> void:
	var untouched := {}
	for id: int in w.city.dormant_in(AABB(Vector3(14, -1, 14), Vector3(86, 30, 86)), 400): untouched[id] = w.props.spec(id).xf
	var over: int = w.props.over.size()
	w.shows.req_start.rpc_id(1, "ball")
	await r.frames(5)
	var g := w.shows.cur as GameBall
	r.check(g != null and p.mode == Player.M.DRIVE, "rolling")
	r.press("fwd")
	await r.secs(3.0)
	r.press("fwd", false)
	r.check(p.global_position.z < 66.0, "ball moves (z %.0f)" % p.global_position.z)
	var id: int = g.balls[1]
	var t0 := Time.get_ticks_usec()
	var worst := 0
	# Visit everything edible, nearest first.
	for i in 420:
		if w.shows.cur == null: break
		var mm: int = w.props.spec(id).size
		var best := Vector3.INF
		for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
			for sp: Dictionary in w.city.gen.chunks[c]:
				if g._fits(sp, mm) and sp.size > mm * 0.2 and not w.props.over.has(sp.id) and sp.xf.origin.y < mm * 0.001 + 1.0 and (best == Vector3.INF or sp.xf.origin.distance_to(p.global_position) < best.distance_to(p.global_position)):
					best = sp.xf.origin
		if best == Vector3.INF: break
		p.teleport(Vector3(best.x, 0.3, best.z))
		await r.frames(8)
	var mm2: int = w.props.spec(id).size
	print("  ball reached %.1f m with %d things" % [mm2 / 1000.0, g.eaten.size()])
	r.check(mm2 > 5000 and g.eaten.size() > 30, "it grows a lot")
	r.check(w.props.audit() == 0, "ledger while rolling (%d)" % w.props.audit())
	g.t0 = Game.time - GameBall.TIME - 0.1
	await r.frames(10)
	r.check(w.shows.cur == null and p.ride_id == 0, "it ends")
	r.check(w.props.audit() == 0, "ledger after (%d)" % w.props.audit())
	var wrong := 0
	for k: int in untouched:
		if w.props.spec(k).slot != Props.WORLD or w.props.pos_of(k).distance_to(untouched[k].origin) > 2.0: wrong += 1
	r.check(wrong == 0, "everything is back (%d wrong of %d)" % [wrong, untouched.size()])
	r.check(w.props.over.size() < over + 40, "and asleep again (%d awake)" % (w.props.over.size() - over))
