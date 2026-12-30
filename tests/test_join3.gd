extends Node
## Client half of the third two-player test.
var r: Node


func run() -> void:
	r.check(await r.until(func() -> bool: return FileAccess.file_exists(Game.args.codefile), 60), "got a room code")
	await r.secs(0.3)
	r.check(Net.join(TransportEnet.encode("127.0.0.1", TransportEnet.decode(FileAccess.get_file_as_string(Game.args.codefile))[1])), "join starts")
	r.check(await r.ready_world(), "client world loads")
	var w := Game.world
	var p := Game.me()
	await r.secs(0.5)
	Settings.data.wear = {"hat": "cone", "evil": "x", "belly": 9.0}
	Net.dress()
	r.check(await r.until(func() -> bool: return "cone" in p._dressed, 8), "client sees its own hat")
	for step: float in [5.0, 5.0]:
		p.global_position.y += step
		p.velocity = Vector3.ZERO
		await r.secs(0.15)
	r.press("crouch")
	await r.frames(3)
	r.press("crouch", false)
	r.check(p.slamming, "client slams")
	await r.until(func() -> bool: return not p.slamming, 5)
	await r.secs(0.8)
	p.global_position.y += 5.0
	p.velocity = Vector3.UP * 3.0
	await r.secs(0.2)
	r.press("sprint")
	await r.frames(3)
	r.press("sprint", false)
	r.check(p.flip >= 0.0, "client flips")
	await r.secs(1.6)
	var to: Vector3 = w.collect.spots["cone"] + Vector3(0.4, 0.3, 0)
	for i in 60:
		if p.global_position.distance_to(to) < 1.0: break
		p.global_position = p.global_position.move_toward(to, 5.0)
		p.velocity = Vector3.ZERO
		await r.frames(8)
	r.check(await r.until(func() -> bool: return Collect.found().has("cone"), 8), "client finds a hat")
	r.check(await r.until(func() -> bool: return w.shows.cur is ShowHand, 15), "client sees the hand arrive")
	var h: Beast = (w.shows.cur as ShowHand).hand
	var moved := 0.0
	var at := h.global_position
	r.check(await r.until(func() -> bool: return h.mode == "grab", 40), "and grab")
	moved = h.global_position.distance_to(at)
	r.check(moved > 20.0, "having moved %.0f m on the client's screen" % moved)
	r.check(await r.until(func() -> bool: return w.shows.cur is ShowMoon, 40), "client sees the moon")
	r.check(await r.until(func() -> bool: return w.grav < 0.7, 12), "and feels it (%.2f)" % w.grav)
	r.check(await r.until(func() -> bool: return w.shows.cur == null and w.grav == 1.0, 15), "and lets go of it")
	Net.end("done")
	await r.secs(0.5)
