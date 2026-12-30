extends Node
## Resizing, conservation, fitting, pockets, vehicles, movement.
var r: Node


func run() -> void:
	r.check(TransportEnet.decode(TransportEnet.encode("192.168.1.77", 24681)) == ["192.168.1.77", 24681], "room code round trip")
	r.check(TransportEnet.decode("HELLO").is_empty(), "bad room code rejected")
	r.check(TransportEnet.pick_ip(["127.0.0.1", "192.168.1.77", "100.101.2.3"]) == "100.101.2.3", "room code prefers Tailscale")
	r.check(TransportEnet.pick_ip(["127.0.0.1", "100.20.2.3", "192.168.1.77"]) == "192.168.1.77", "room code uses the home network otherwise")
	Net.solo()
	r.check(await r.ready_world(), "world loads")
	var w := Game.world
	var p := Game.me()
	await r.frames(30)
	r.check(p.is_on_floor(), "player stands on the ground (y=%.3f)" % p.global_position.y)
	r.check(w.props.audit() == 0, "ledger starts at zero")

	# Steal from a car, then give it to a duck.
	var car: int = r.find("car")
	await r.go(w.props.pos_of(car) + Vector3(3, 0, 3))
	var before: int = w.props.spec(car).size
	w.players.req_resize.rpc_id(1, car, false, 1.0)
	await r.secs(0.6)
	var after: int = w.props.spec(car).size
	r.check(after < before / 20, "car shrank %d -> %d" % [before, after])
	r.check(p.tank_mm == before - after, "tank holds exactly what the car lost")
	r.check(w.props.audit() == 0, "ledger balanced after stealing")
	r.check(w.props.node(car) != null, "shrunk car is a real object")
	r.check(w.props.node(car).scale.is_equal_approx(Vector3.ONE), "physics body is not scaled")
	w.players.req_pocket.rpc_id(1, car)
	await r.frames(3)
	r.check(w.props.held_by(1, Props.POCKET) == [car], "tiny car fits in a pocket")
	r.check(w.props.node(car) == null, "pocketed car left the street")
	var duck: int = r.find("duck", Vector3(57, 0, 57))
	await r.go(w.props.pos_of(duck) + Vector3(2, 0.5, 2))
	w.players.req_resize.rpc_id(1, duck, true, 1.0)
	await r.secs(0.6)
	r.check(w.props.spec(duck).size > 3500, "duck grew to %d" % w.props.spec(duck).size)
	r.check(w.props.audit() == 0, "ledger balanced after giving")
	await r.secs(1.5)
	var dn := w.props.node(duck)
	r.check(dn != null and dn.global_position.y > 1.0 and dn.global_position.y < 6.0, "grown duck rests on the plaza")
	# Unfold the car and drive it.
	w.players.req_release.rpc_id(1, car, p.global_position + Vector3(0, 0.2, 5), 0.0, Vector3.ZERO)
	await r.frames(10)
	w.players.req_resize.rpc_id(1, duck, false, 1.0)
	await r.secs(0.5)
	w.players.req_resize.rpc_id(1, car, true, 1.0)
	await r.secs(1.2)
	r.check(w.props.spec(car).size > 3000, "car unfolded to %d" % w.props.spec(car).size)
	w.players.req_ride.rpc_id(1, car)
	await r.frames(5)
	r.check(p.mode == Player.M.DRIVE, "driving")
	var from := p.global_position
	r.press("fwd")
	await r.secs(1.5)
	r.press("fwd", false)
	r.check(p.global_position.distance_to(from) > 5.0, "car moves (%.1f m)" % p.global_position.distance_to(from))
	w.players.req_dismount.rpc_id(1)
	await r.frames(5)
	r.check(p.mode == Player.M.WALK and w.props.spec(car).slot == Props.WORLD, "got out again")

	# Tether: straight from one object to another.
	var sofa: int = r.find("sofa", Vector3(30, 0, 34))
	var bench: int = r.find("bench", w.props.pos_of(sofa))
	await r.go(w.props.pos_of(sofa) + Vector3(2, 0.3, 0))
	var s0: int = w.props.spec(sofa).size
	var b0: int = w.props.spec(bench).size
	w.req_link.rpc_id(1, sofa, bench, 1.0)
	await r.secs(0.6)
	r.check(w.props.spec(sofa).size + w.props.spec(bench).size == s0 + b0 and w.props.spec(sofa).size < s0, "tether moves size directly")

	# Growth never pushes through a wall.
	await r.go(Vector3(17, 0.3, 60))
	p.tank_mm += 0
	var crate := w.props.spawn("crate", Transform3D(Basis(), Vector3(118.0, 0.7, 40)))
	r.check(w.props.fit(crate, 60000) < 60000, "growth is limited by nearby buildings")

	# Self resizing.
	var bank: int = r.find("bank")
	await r.go(w.props.pos_of(bank) + Vector3(0, -7, -20))
	w.players.req_resize.rpc_id(1, bank, false, 1.0)
	await r.secs(0.8)
	r.check(w.props.spec(bank).size <= 400, "the bank is now %d mm" % w.props.spec(bank).size)
	w.players.req_pocket.rpc_id(1, bank)
	await r.frames(3)
	r.check(bank in w.props.held_by(1, Props.POCKET), "the bank is in a pocket")
	await r.go(Vector3(150, 0.3, 7))
	w.players.req_self.rpc_id(1, true, 1.0)
	await r.secs(0.8)
	r.check(p.size_mm > 15000, "player is a giant (%d mm)" % p.size_mm)
	r.check(w.props.audit() == 0, "ledger balanced as a giant")
	await r.secs(0.5)
	r.check(p.is_on_floor(), "giant stands")
	from = p.global_position
	p.yaw = -PI / 2
	r.press("fwd")
	r.press("sprint")
	await r.secs(2.0)
	r.press("fwd", false)
	r.press("sprint", false)
	r.check(p.global_position.distance_to(from) > 15.0, "giant strides (%.0f m)" % p.global_position.distance_to(from))
	w.players.req_self.rpc_id(1, false, 1.0)
	await r.secs(0.8)
	r.check(p.size_mm == Player.MIN_MM or p.tank_mm == p.cap_mm, "player is tiny (%d mm)" % p.size_mm)
	await r.secs(0.5)
	from = p.global_position
	r.press("fwd")
	await r.secs(2.0)
	r.press("fwd", false)
	r.check(p.global_position.distance_to(from) > 0.3 and p.global_position.y > -0.05, "tiny player walks (%.2f m, y %.3f)" % [p.global_position.distance_to(from), p.global_position.y])
	r.check(w.props.audit() == 0, "ledger balanced when tiny")

	# Climb, grapple, ragdoll, glide at normal size.
	w.players.req_self.rpc_id(1, true, 0.0)
	var need := log(float(Player.NORMAL) / p.size_mm) / log(float(mini(Player.MAX_MM, p.size_mm + p.tank_mm)) / p.size_mm)
	w.players.req_self.rpc_id(1, true, need)
	await r.secs(0.8)
	r.check(absi(p.size_mm - Player.NORMAL) < 40, "back to normal height (%d)" % p.size_mm)
	var bld: int = r.find("building", Vector3(-150, 0, -50))
	var bs := w.props.spec(bld)
	await r.go(bs.xf.origin + Vector3(0, -bs.dims.y * 0.5 + 0.3, bs.dims.z * 0.5 + 0.55))
	p.yaw = 0.0
	r.press("fwd")
	r.press("jump")
	await r.secs(2.0)
	r.check(p.mode == Player.M.CLIMB and p.global_position.y > 3.0, "climbs a wall (y %.1f, mode %d)" % [p.global_position.y, p.mode])
	r.press("fwd", false)
	r.press("jump", false)
	p.set_mode(Player.M.WALK)
	await r.go(Vector3(7, 60, 57))
	r.press("jump")
	await r.secs(1.0)
	r.check(p.mode == Player.M.GLIDE and p.velocity.y > -8.0, "glides (mode %d, vy %.1f)" % [p.mode, p.velocity.y])
	r.press("jump", false)
	await r.go(Vector3(7, 0.3, 57))
	await r.tap("ragdoll")
	r.check(p.mode == Player.M.RAG, "ragdolls on command")
	r.check(await r.until(func() -> bool: return p.mode == Player.M.WALK, 6.0), "gets back up")
	r.check(w.props.audit() == 0, "ledger balanced at the end")
