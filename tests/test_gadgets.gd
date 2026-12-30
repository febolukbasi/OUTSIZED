extends Node
## Every gadget can be made, and every active one does what its description says.
var r: Node
var w: World
var p: Player
var gd: Gadgets


func run() -> void:
	Net.solo()
	r.check(await r.ready_world(), "world loads")
	w = Game.world
	p = Game.me()
	gd = w.gadgets
	await r.frames(20)
	r.check(Gadgets.DATA.size() >= 25, "%d gadgets" % Gadgets.DATA.size())
	for g: String in Gadgets.DATA:
		for k: String in Gadgets.DATA[g][3]:
			r.check(PropDefs.K.has(k), "%s uses a real part: %s" % [g, k])
	gd.req_craft.rpc_id(1, "shoes")
	r.check(p.gadgets.is_empty(), "no parts and no coins means no gadget")
	# Make one honestly from a pocketed part.
	var tr: int = r.find("trombone", Vector3(52, 0, 44))
	await r.go(w.props.pos_of(tr) + Vector3(1.5, 0.2, 0))
	w.players.req_resize.rpc_id(1, tr, false, 0.6)
	await r.secs(0.4)
	w.players.req_pocket.rpc_id(1, tr)
	await r.frames(3)
	gd.req_craft.rpc_id(1, "trombone")
	await r.frames(3)
	r.check("trombone" in p.gadgets and w.props.held_by(1).is_empty(), "made a trombone from a trombone")
	r.check(w.props.audit() == 0, "ledger balanced after crafting (%d)" % w.props.audit())
	p.coins = 5000
	p.tank_mm += 5000
	w.props.vault -= 5000
	for g: String in Gadgets.DATA:
		gd.req_craft.rpc_id(1, g)
	await r.frames(3)
	r.check(p.gadgets.size() == Gadgets.DATA.size(), "all %d can be made" % p.gadgets.size())
	r.check(p.cap_mm == 100000, "tanks add capacity")
	r.check(w.props.audit() == 0, "stored size went into the jet (%d)" % w.props.audit())
	# Kits: any furniture becomes a vehicle.
	var sofa: int = r.find("sofa", Vector3(30, 0, 34))
	await r.go(w.props.pos_of(sofa) + Vector3(2.2, 0.2, 0))
	r.check(not VehicleKit.can_ride(p, w.props.spec(sofa)), "a sofa is only a sofa")
	await _use("wheels", sofa)
	await _use("wings", sofa)
	r.check(w.props.spec(sofa).mods == ["wheels", "wings"], "sofa has wheels and wings")
	w.players.req_ride.rpc_id(1, sofa)
	await r.frames(4)
	r.check(p.mode == Player.M.DRIVE, "driving the sofa")
	var x := p.global_position
	r.press("fwd")
	await r.secs(1.5)
	r.press("jump")
	await r.secs(2.0)
	r.check(p.global_position.y > 2.0, "the sofa flies (%.1f m up)" % p.global_position.y)
	r.press("jump", false)
	r.press("fwd", false)
	r.check(p.global_position.distance_to(x) > 8.0, "and goes places")
	w.players.req_dismount.rpc_id(1)
	await r.go(Vector3(50, 0.3, 66))
	# Portable doors.
	p.yaw = 0.0
	await _use("door", 0, p.global_position + Vector3(0, 0, -4))
	await r.secs(0.3)
	await _use("door", 0, p.global_position + Vector3(9, 0, 0))
	var ps := []
	for id: int in w.props.over:
		if w.props.over[id].kind == "portal": ps.append(id)
	r.check(ps.size() == 2, "two doors placed")
	await r.secs(1.0)
	p.teleport(w.props.pos_of(ps[0]) - Vector3.UP * 0.95 + Vector3(0, 0, 0.3))
	await r.secs(0.5)
	r.check(p.global_position.distance_to(w.props.pos_of(ps[1])) < 3.0, "walked through one and out of the other")
	w.players.req_resize.rpc_id(1, ps[0], false, 1.0)
	await r.secs(0.4)
	r.check(w.props.spec(ps[0]).size == w.props.spec(ps[0]).gen, "placed gadgets cannot be milked for size")
	await r.go(Vector3(50, 0.3, 66))
	# Trampoline, bubble, trombone recoil.
	await _use("pad", 0, p.global_position + Vector3(3, 0, 0))
	await r.go(p.global_position + Vector3(3, 1.4, 0))
	r.check(await r.until(func() -> bool: return p.global_position.y > 3.5, 4), "trampoline bounces (%.1f)" % p.global_position.y)
	await r.go(Vector3(44, 0.3, 66))
	await _use("bubble")
	await r.secs(2.0)
	r.check(p.global_position.y > 3.0, "bubble floats (%.1f)" % p.global_position.y)
	p.bubble = 0.0
	await r.go(Vector3(44, 0.3, 66))
	p.yaw = 0.0
	p.pitch = 0.0
	await _use("trombone")
	await r.frames(3)
	r.check(p.velocity.z > 4.0, "trombone kicks backwards")
	# Jet.
	p.gadget = "jet"
	p.pitch = 0.9
	r.press("gadget")
	await r.secs(1.5)
	r.press("gadget", false)
	r.check(p.global_position.y > 8.0, "jet blower flies (%.1f)" % p.global_position.y)
	await r.go(Vector3(44, 0.3, 66))
	# World effects.
	var duck: int = r.find("duck", Vector3(57, 0, 47))
	await _use("whistle")
	r.check(w.props.pos_of(duck).distance_to(p.global_position) < 5.0, "duck answers the whistle")
	await _use("freezer", duck)
	r.check(w.props.spec(duck).fixed == true, "still camera freezes")
	await _use("freezer", duck)
	var before := w.props.pos_of(duck)
	var me := p.global_position
	await _use("swap", duck)
	await r.frames(5)
	r.check(w.props.pos_of(duck).distance_to(me) < 1.0 and p.global_position.distance_to(before) < 1.0, "swapped places with a duck")
	await _use("bell")
	var pg := 0
	for id: int in w.props.nodes:
		if w.props.nodes[id].spec.kind == "pigeon": pg = id
	r.check(pg != 0, "pigeon answers the bell")
	var t0 := p.tank_mm
	await r.go(Vector3(30, 0.3, 84))
	await _use("siphon")
	await r.secs(0.4)
	r.check(p.tank_mm > t0, "siphon sips %d mm" % (p.tank_mm - t0))
	r.check(w.props.audit() == 0, "ledger balanced (%d)" % w.props.audit())
	var a: int = r.find("table")
	var b: int = r.find("chair")
	var sum: int = w.props.spec(a).size + w.props.spec(b).size
	w.sizer.tether = a
	await _use("evener", b)
	await r.secs(0.4)
	r.check(absi(w.props.spec(a).size - w.props.spec(b).size) <= 2 and w.props.spec(a).size + w.props.spec(b).size == sum, "evener meets in the middle")
	var day := Game.hour()
	await _use("clock")
	r.check(absf(Game.hour() - day) > 1.0, "alarm clock moves time (%.1f to %.1f)" % [day, Game.hour()])
	await _use("vane")
	r.check(w.sky.force != "", "weather vane sets the sky to " + w.sky.force)
	await _use("tent", 0, p.global_position + Vector3(6, 0, 0))
	for g: String in ["confetti", "pulse", "magnet"]:
		await _use(g)
	# Spring glove, balloons, disco.
	var bin: Dictionary = w.props.spawn("tire", Transform3D(Basis(), p.global_position + p.forward() * 2.0 + Vector3.UP * 0.5))
	await r.frames(5)
	await _use("glove", bin.id)
	await r.frames(4)
	r.check(w.props.node(bin.id).linear_velocity.length() > 15.0, "the spring glove punches (%.0f m/s)" % w.props.node(bin.id).linear_velocity.length())
	var hut: Dictionary = w.props.spawn("pizzeria", Transform3D(Basis(), p.global_position + Vector3(9, 3, 0)), 4000)
	await r.secs(0.6)
	await _use("balloon", hut.id)
	var y0: float = w.props.pos_of(hut.id).y
	await r.secs(4.0)
	r.check(w.props.pos_of(hut.id).y > y0 + 4.0, "a small pizzeria floats away (%.1f m up)" % (w.props.pos_of(hut.id).y - y0))
	await _use("disco")
	r.check(Party.at(p.global_position), "the disco ball calls a party")
	p.gadget = "laser"
	gd.req_dot.rpc_id(1, p.global_position + Vector3(3, 0, 0))
	await r.frames(2)
	r.check(gd.dot != Vector3.INF, "laser dot is shared")
	# Tiny rider on a pigeon.
	await r.go(w.props.pos_of(pg) + Vector3(0.5, 0.1, 0))
	w.players.req_self.rpc_id(1, false, 1.0)
	await r.secs(0.5)
	await r.go(w.props.pos_of(pg) + Vector3(0.3, 0.05, 0))
	w.players.req_ride.rpc_id(1, pg)
	await r.frames(4)
	r.check(p.mode == Player.M.DRIVE, "riding a pigeon")
	r.press("fwd")
	r.press("jump")
	await r.secs(3.0)
	r.check(p.global_position.y > 2.0, "the pigeon flies (%.1f)" % p.global_position.y)
	r.press("fwd", false)
	r.press("jump", false)
	r.check(w.props.audit() == 0, "ledger balanced at the end (%d)" % w.props.audit())


func _use(g: String, id := 0, at := Vector3.INF) -> void:
	p.gadget = g
	gd._next.clear()
	gd.req_use.rpc_id(1, g, at if at != Vector3.INF else (w.props.pos_of(id) if id else p.global_position + p.forward() * 2.0), p.look(), id, w.sizer.tether)
	await r.frames(3)
