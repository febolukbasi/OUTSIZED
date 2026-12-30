extends Node
## Slams, flips, squash and chained moves.
var r: Node


func run() -> void:
	Net.solo()
	r.check(await r.ready_world(), "world loads")
	var w := Game.world
	var p := Game.me()
	await r.go(Vector3(57, 0.4, 70))
	await r.secs(0.5)
	p.yaw = 0.0
	var ball: Dictionary = w.props.spawn("beachball" if PropDefs.K.has("beachball") else "cone", Transform3D(Basis(), p.global_position + Vector3(1.6, 0.6, 0)), 400)
	w.props.vault -= 0
	await r.secs(0.8)
	var y0: float = w.props.pos_of(ball.id).y
	p.global_position.y += 6.0
	p.velocity = Vector3.ZERO
	await r.secs(0.3)
	r.press("crouch")
	await r.frames(3)
	r.press("crouch", false)
	r.check(p.slamming, "crouch in the air starts a slam")
	r.check(await r.until(func() -> bool: return not p.slamming, 3.0), "the slam lands")
	r.check(p._slam_t < 0.3 and p.mode == Player.M.WALK, "and does not knock you over")
	r.press("jump")
	await r.frames(3)
	r.press("jump", false)
	r.check(p.velocity.y > 8.5, "slam jump is higher (%.1f)" % p.velocity.y)
	r.check("Slam jump" in p.flow.names, "and counts as flow")
	var top := y0
	for i in 40:
		top = maxf(top, w.props.pos_of(ball.id).y)
		await r.frames(1)
	r.check(top > y0 + 0.3, "things nearby hop (%.2f m)" % (top - y0))
	# Finish a flip.
	p.global_position.y += 9.0
	p.velocity = Vector3.UP * 3.0
	p.flow._clear()
	await r.frames(10)
	r.press("sprint")
	await r.frames(3)
	r.press("sprint", false)
	r.check(p.flip >= 0.0, "sprint in the air flips")
	await r.until(func() -> bool: return p.is_on_floor(), 4.0)
	r.check("Flip" in p.flow.names, "a finished flip scores")
	r.check(p.mode == Player.M.WALK, "and lands on its feet")
	p.flow.add("Slide")
	p.flow.add("Wall kick")
	var c := p.coins
	var t := p.flow.total()
	await r.until(func() -> bool: return p.flow.names.is_empty(), 4.0)
	await r.frames(4)
	r.check(p.coins > c, "a banked chain pays (%d points, %d coins)" % [t, p.coins - c])
	r.check(Game.flags.get("records", {}).has("Best flow"), "and is remembered")
	# Fumble one.
	await r.secs(0.6)
	p.global_position.y += 0.7
	p.velocity = Vector3.ZERO
	await r.frames(8)
	r.press("sprint")
	await r.frames(3)
	r.press("sprint", false)
	await r.until(func() -> bool: return p.is_on_floor(), 3.0)
	await r.frames(2)
	r.check(p.mode == Player.M.RAG, "an unfinished flip ends face first")
	r.check(absf(p.sq) < 0.45, "squash stays bounded")
	# Hats.
	r.check(w.collect.spots.size() >= Hats.HATS.size() - 1, "%d of %d hats have a hiding place" % [w.collect.spots.size(), Hats.HATS.size()])
	await r.go(w.collect.spots["cone"] + Vector3(0.5, 0.3, 0))
	await r.until(func() -> bool: return Collect.found().has("cone"), 5.0)
	r.check(Collect.found().has("cone"), "walking up to a hat takes it")
	r.check(w.props.audit() == 0, "ledger (%d)" % w.props.audit())
