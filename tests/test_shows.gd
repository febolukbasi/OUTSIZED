extends Node
## Each spectacle: starts, does its thing, can be won, and leaves the ledger and the city as it should.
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
	r.check(w.props.audit() == 0, "final ledger (%d)" % w.props.audit())


func cat() -> void:
	r.check(w.shows.start("cat"), "cat starts")
	var cat: Beast = (w.shows.cur as ShowCat).cat
	r.check("laser" in p.gadgets, "everyone gets a laser")
	r.check(w.props.audit() == 0, "cat ledger (%d)" % w.props.audit())
	var pounced := [false]
	var watch := func(e: Dictionary) -> void: if e.type == "pounce": pounced[0] = true
	Events.happened.connect(watch)
	var from := cat.global_position
	for i in 240:
		w.gadgets._dot(Vector3(110, 0, 7), 1)
		await r.frames(2)
	r.check(cat.global_position.distance_to(from) > 40.0, "cat follows the dot (%.0f m)" % cat.global_position.distance_to(from))
	r.check(await _dot_until(func() -> bool: return pounced[0], Vector3(70, 0, 30), 12.0), "cat pounces")
	p.teleport(cat.global_position + Vector3(0, cat.shown * 0.8, 3))
	w.gadgets.dot_t = 0.0
	await r.secs(1.0)
	r.check(p.global_position.y > 15.0, "a player can ride on its back (y %.1f)" % p.global_position.y)
	r.check(await _dot_until(func() -> bool: return w.shows.cur == null, ShowCat.SUN, 90.0), "leading it to the sun wins")
	r.check(w.props.audit() == 0, "cat ledger after (%d)" % w.props.audit())
	# Shrinking a cat also works.
	w.shows.start("cat")
	cat = (w.shows.cur as ShowCat).cat
	p.cap_mm = 60000
	await r.go(cat.global_position + Vector3(12, 1, 0))
	w.shows.req_zap.rpc_id(1, 600, false, 1.0)
	await r.secs(0.4)
	r.check(w.shows.cur == null and p.tank_mm > 40000, "shrinking the cat wins (%d stored)" % p.tank_mm)
	r.check(w.props.audit() == 0, "shrunk cat ledger (%d)" % w.props.audit())


func flood() -> void:
	await r.go(Vector3(57, 0.4, 40))
	w.shows.start("flood")
	await r.secs(24.0)
	r.check(w.flood > 1.5, "streets are flooded (%.1f)" % w.flood)
	r.check(p.mode == Player.M.SWIM, "players swim")
	var ducks: Array = w.shows.cur.data.ducks
	r.check(w.props.pos_of(ducks[0]).y > 0.8, "ducks float (%.1f)" % w.props.pos_of(ducks[0]).y)
	await r.go(w.props.pos_of(ducks[0]) + Vector3(2.5, 0.5, 0))
	w.players.req_ride.rpc_id(1, ducks[0])
	await r.frames(5)
	r.check(p.mode == Player.M.DRIVE, "aboard a duck")
	var foe := w.props.node(ducks[1])
	foe.global_position = p.global_position + p.forward() * 14.0 + Vector3.UP
	foe.linear_velocity = Vector3.ZERO
	r.press("fwd")
	r.check(await r.until(func() -> bool: return w.shows.cur.data.score.get(1, 0) > 0, 8.0), "ramming scores")
	r.press("fwd", false)
	w.players.req_dismount.rpc_id(1)
	await r.go(ShowFlood.TUB + Vector3(0, 11, 0))
	w.shows.req_use.rpc_id(1, 600)
	await r.frames(5)
	r.check(w.shows.cur == null and w.flood < -50.0, "pulling the plug drains the city")
	r.check(w.props.audit() == 0, "flood ledger (%d)" % w.props.audit())


func toys() -> void:
	await r.go(Vector3(35, 0.4, 45))
	w.shows.start("toys")
	var toys := w.shows.cur as ShowToys
	var from := toys.beasts[1].global_position
	await r.until(func() -> bool: return toys.is_red(), 10.0)
	await r.frames(3)
	var held := toys.beasts[1].global_position
	r.check(held.distance_to(from) > 5.0, "robots walk on green (%.0f m)" % held.distance_to(from))
	await r.secs(1.2)
	r.check(toys.beasts[1].global_position.distance_to(held) < 0.1, "robots stop on red")
	var caught := [false]
	var watch2 := func(e: Dictionary) -> void: if e.type == "caught": caught[0] = true
	Events.happened.connect(watch2)
	toys.beasts[1].global_position = Vector3(107, 0, 60)
	await r.until(func() -> bool: return not toys.is_red(), 10.0)
	await r.until(func() -> bool: return toys.is_red(), 10.0)
	r.press("fwd")
	r.check(await r.until(func() -> bool: return caught[0], 3.0), "moving on red gets you out")
	r.press("fwd", false)
	for i in 3:
		await r.until(func() -> bool: return p.mode != Player.M.RAG, 8.0)
		p.teleport(toys.beasts[i].global_position + Vector3(toys.beasts[i].shown * 0.4, 1, 0))
		await r.frames(3)
		w.shows.req_use.rpc_id(1, 600 + i)
		await r.frames(3)
	r.check(w.shows.cur == null, "tagging all three wins")
	r.check(w.props.audit() == 0, "toy ledger (%d)" % w.props.audit())


func suitcase() -> void:
	await r.go(Vector3(66, 0.5, 80))
	w.shows.start("suitcase")
	await r.frames(10)
	var ids: Array = w.shows.cur.data.ids
	r.check(ids.size() > 0 and w.props.node(ids[0]) == null, "%d buildings are gone" % ids.size())
	var case_id: int = w.shows.cur.data.case
	var c0 := w.props.pos_of(case_id)
	await r.secs(4.0)
	r.check(w.props.pos_of(case_id).distance_to(c0) > 2.0, "the suitcase runs (%.1f m)" % w.props.pos_of(case_id).distance_to(c0))
	p.host_resize(150, p)
	await r.secs(0.4)
	p.teleport(w.props.pos_of(case_id) + Vector3(1.2, 0, 0))
	w.interiors.req_enter.rpc_id(1, case_id)
	await r.frames(8)
	r.check(p.zone == "suitcase", "inside the luggage")
	for i in 3:
		for id: int in w.interiors.things:
			if w.interiors.things[id].key == "latch:%d" % i:
				p.teleport(w.interiors.things[id].pos + Vector3(0, 0.5, 3))
				await r.frames(2)
				w.interiors.req_use.rpc_id(1, id)
				await r.frames(5)
				break
	await r.frames(10)
	r.check(w.shows.cur == null and w.props.spec(ids[0]).slot == Props.WORLD, "three latches put the street back")
	r.check(p.zone == "", "and players come out")
	r.check(w.props.audit() == 0, "suitcase ledger (%d)" % w.props.audit())


func storm() -> void:
	await r.go(Vector3(30, 0.5, 16.6))
	w.shows.start("storm")
	await r.secs(22.0)
	var st := w.shows.cur as ShowStorm
	r.check(st.hits >= 4, "lightning strikes (%d)" % st.hits)
	r.check(w.props.audit() == 0, "storm ledger (%d)" % w.props.audit())
	st.hits = 20
	st.next = 0.0
	await r.secs(2.0)
	r.check(st.finale != 0 and w.props.spec(st.finale).size > 20000, "the Hot Dog is a landmark")
	r.check(await r.until(func() -> bool: return w.shows.cur == null, 25.0), "the storm passes")
	r.check(w.sky.force == "", "weather released")
	r.check(w.props.audit() == 0, "final ledger (%d)" % w.props.audit())


func _dot_until(f: Callable, at: Vector3, limit: float) -> bool:
	var t := 0.0
	while t < limit:
		if f.call():
			return true
		w.gadgets._dot(at, 1)
		await r.frames(4)
		t += 4.0 / 60.0
	return false


func hand() -> void:
	await r.go(Vector3(20, 0.5, 60))
	w.shows.start("hand")
	var sh := w.shows.cur as ShowHand
	r.check(await r.until(func() -> bool: return sh.ids.size() >= 3, 75.0), "the hand stacks cars (%d, %s)" % [sh.ids.size(), sh.state])
	r.check(w.props.audit() == 0, "hand ledger (%d)" % w.props.audit())
	r.check(w.props.pos_of(sh.ids[2]).y > w.props.pos_of(sh.ids[0]).y + 2.0, "on top of each other")
	p.teleport(sh.hand.global_position + Vector3(0, 8, 0))
	await r.frames(3)
	w.shows.req_use.rpc_id(1, 600)
	await r.frames(3)
	r.check(sh.tickles == 1 and sh.hand.mode == "wiggle", "it is ticklish")
	await r.secs(3.0)
	p.teleport(Vector3(ShowHand.STACK.x, sh.top + 0.3, ShowHand.STACK.z))
	r.check(await r.until(func() -> bool: return w.shows.cur == null, 12.0), "standing on the tower earns a high five")
	await r.frames(20)
	r.check(p.velocity.y > 10.0 or p.global_position.y > sh.top + 5.0 if is_instance_valid(sh) else p.velocity.y > 5.0, "which is a strong one (%.1f)" % p.velocity.y)


func moon() -> void:
	await r.go(ShowMoon.BEAM + Vector3.UP * 0.4)
	w.shows.start("moon")
	r.check(await r.until(func() -> bool: return p.global_position.y > 130.0, 60.0), "the moonbeam lifts you (%.0f m)" % p.global_position.y)
	r.check(w.grav < 0.5, "gravity is low")
	p.yaw = -PI / 2
	r.press("fwd")
	r.press("jump")
	r.check(await r.until(func() -> bool: return Vector2(p.global_position.x - 57, p.global_position.z - 57).length() < 5.0 or p.global_position.y < 60.0, 30.0) and p.global_position.y > 115.0, "and you can glide onto the moon (y %.0f)" % p.global_position.y)
	r.press("fwd", false)
	r.press("jump", false)
	r.check(await r.until(func() -> bool: return p.is_on_floor(), 10.0) and p.global_position.y > 117.0, "and stand on it")
	await r.frames(5)
	r.check(Collect.found().has("moon"), "there is a hat")
	w.shows.req_use.rpc_id(1, 600)
	await r.frames(5)
	r.check(w.shows.cur == null and w.grav == 1.0, "the cord turns it off")
	r.check(p.bubble > 0.0, "and you are let down gently")
	r.check(w.props.audit() == 0, "moon ledger (%d)" % w.props.audit())


func gnomes() -> void:
	await r.go(Vector3(57, 0.4, 70))
	p.tank_mm = 5000
	w.props.vault -= 5000
	w.shows.start("gnomes")
	var sh := w.shows.cur as ShowGnomes
	var g := sh.beasts[0]
	for b in sh.beasts: b.global_position = Vector3(57, 0.15, 100)
	g.global_position = Vector3(57, 0.15, 55)
	p.yaw = 0.0
	p.pitch = 0.0
	await r.frames(5)
	var at := g.global_position
	await r.secs(0.6)
	r.check(g.global_position.distance_to(at) < 0.05, "a watched gnome stands still")
	for b in sh.beasts.slice(1): b.mode = "sit"
	p.yaw = PI
	await r.secs(2.2)
	r.check(g.global_position.distance_to(at) > 1.0, "an unwatched one does not")
	r.check(await r.until(func() -> bool: return g.size > 1300, 12.0), "it takes size (%d)" % g.size)
	r.check(w.props.audit() == 0, "gnome ledger (%d)" % w.props.audit())
	await r.until(func() -> bool: return p.mode == Player.M.WALK, 8.0)
	g.global_position = p.global_position + p.forward() * 1.5
	await r.frames(2)
	w.shows.req_use.rpc_id(1, 600)
	await r.frames(4)
	r.check(w.shows.cur == null and p.tank_mm > 5000, "catching the last one wins it back (%d)" % p.tank_mm)


func founder() -> void:
	await r.go(Vector3(30, 0.5, 60))
	w.shows.start("founder")
	var sh := w.shows.cur as ShowFounder
	r.check(sh.statue != 0 and w.props.spec(sh.statue).slot == Props.GADGET, "the plinth is empty")
	await r.until(func() -> bool: return sh.age() > ShowFounder.WAKE + 6.0, 20.0)
	r.check(sh.him.shown > 160.0, "he is %.0f m tall" % sh.him.shown)
	r.check(w.props.audit() == 0, "ledger while tall (%d)" % w.props.audit())
	var at := sh.him.global_position
	# Stand where the foot comes down.
	var ph := floori(sh.walk_phase()) + 2.0
	var q := ShowFounder.path((ph + 1.0) * FounderModel.STRIDE * 170.0)
	p.teleport((q[0] as Vector3) + (q[1] as Vector3) * 13.0 + Vector3.UP * 0.3)
	var top := 0.0
	for i in 760:
		await r.frames(1)
		top = maxf(top, p.global_position.y)
	r.check(sh.him.global_position.distance_to(at) > 25.0, "he walks (%.0f m)" % sh.him.global_position.distance_to(at))
	r.check(top > 5.0, "his step throws people (%.1f m)" % top)
	p.teleport(Vector3(57, 0.5, 80))
	await r.frames(3)
	w.shows.req_use.rpc_id(1, 600)
	await r.frames(2)
	r.check(sh.opened == 0, "no valve from far away")
	p.teleport(sh.valve_pos(0) + Vector3(0, -4, 0))
	w.shows.req_use.rpc_id(1, 600)
	await r.secs(2.5)
	r.check(sh.data.v == 1 and sh.him.shown < 120.0, "boot valve lets him down to %.0f m" % sh.him.shown)
	# Climb his leg for real.
	var b := sh.him.global_transform
	p.teleport(b * Vector3(0.034 * 115, 6.5, -9.0))
	p.yaw = sh.him.yaw + PI
	p.pitch = 0.3
	r.press("fwd")
	await r.secs(1.5)
	r.press("jump")
	await r.secs(0.3)
	r.press("jump", false)
	await r.secs(4.0)
	r.check(p.global_position.y > 20.0, "his leg can be climbed (%.0f m up)" % p.global_position.y)
	var ok: bool = await r.until(func() -> bool: return p.global_position.distance_to(sh.valve_pos(1)) < p.reach() + sh.him.shown * 0.07, 14.0)
	r.press("fwd", false)
	r.check(ok, "all the way to his belt (%.0f m up, valve at %.0f)" % [p.global_position.y, sh.valve_pos(1).y])
	w.shows.req_use.rpc_id(1, 600)
	await r.secs(2.5)
	r.check(sh.data.v == 2, "belt valve")
	# On his shoulders, waiting for a hiccup.
	p.teleport(sh.him.global_transform * Vector3(0.15 * 80, 0.71 * 80, 0))
	await r.secs(0.6)
	r.check(p.global_position.y > 50.0, "shoulders hold (%.0f)" % p.global_position.y)
	top = 0.0
	for i in 480:
		await r.frames(1)
		top = maxf(top, p.global_position.y)
	r.check(top > 82.0, "a hiccup throws you over the hat (%.0f m)" % top)
	p.teleport(sh.him.global_transform * Vector3(0, 80.8, 3))
	await r.secs(0.5)
	r.check(p.global_position.y > 78.0, "his hat can be stood on")
	w.shows.req_use.rpc_id(1, 600)
	await r.frames(10)
	r.check(w.shows.cur == null, "third valve ends it")
	r.check(w.props.spec(sh.statue if is_instance_valid(sh) else r.find("statue")).slot == Props.WORLD, "the statue is back")


func dominoes() -> void:
	await r.go(Vector3(18, 0.5, 19))
	w.shows.start("dominoes")
	var sh := w.shows.cur as ShowDominoes
	r.check(sh.beasts.size() == 18 and w.props.audit() == 0, "eighteen, and the books balance (%d)" % w.props.audit())
	await r.secs(1.0)
	r.check(sh.where[17] + ShowDominoes.tall(17) > 95.0 and sh.where[17] + ShowDominoes.tall(17) < 113.0, "the last one reaches the cushion (z %.0f)" % (sh.where[17] + ShowDominoes.tall(17)))
	# Pushed too early: it stops at the first wrong one and resets.
	w.shows.req_use.rpc_id(1, 600)
	await r.frames(2)
	r.check(sh.data.stop == 4, "chain stops at number 5")
	await r.secs(8.0)
	r.check(sh.data.push < 0.0 and sh.angle[0] < 0.1, "and stands up again")
	# Fix them with the Sizer.
	for i: int in [7, 12, 4, 9, 14]:
		p.teleport(sh.beasts[i].global_position + Vector3(9, 0.3, 0))
		await r.frames(3)
		if sh.beasts[i].size < sh.beasts[i].natural and p.tank_mm < 6000: p.host_tank(6000); w.props.vault -= 6000
		for k in 3:
			w.actor_zapped(600 + i, sh.beasts[i].size < sh.beasts[i].natural, 1.0)
			await r.frames(2)
		r.check(sh.right(i), "number %d fixed (%d of %d)" % [i + 1, sh.beasts[i].size, sh.beasts[i].natural])
	r.check(w.props.audit() == 0, "ledger after fixing (%d)" % w.props.audit())
	p.teleport(Vector3(9, 0.3, 19))
	await r.frames(3)
	w.shows.req_use.rpc_id(1, 600)
	await r.frames(2)
	r.check(sh.data.stop == 18, "chain runs")
	p.teleport(Vector3(30, 0.4, 107))
	var top := 0.0
	for i in 2400:
		await r.frames(1)
		top = maxf(top, p.global_position.y)
		if w.shows.cur == null: break
	r.check(w.shows.cur == null, "it ends")
	r.check(top > 12.0, "the cushion launches people (%.0f m)" % top)
	r.check(Mischief.done().has("tiles"), "counted as a win")
