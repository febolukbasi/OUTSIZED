extends Node
## The button, and the ducklings.
var r: Node
var w: World
var p: Player


func run() -> void:
	Net.solo()
	r.check(await r.ready_world(), "world loads")
	w = Game.world
	p = Game.me()
	await ducklings()
	await button()


func button() -> void:
	var b := w.button
	for s: Vector3 in BigButton.SPOTS:
		await r.go(s + Vector3(0, 0.3, -3))
		var near := w.city.dormant_in(AABB(s - Vector3(0.8, 0.0, 0.8), Vector3(1.6, 1.5, 1.6)), 5)
		r.check(near.is_empty(), "button spot %s is clear" % s)
	p.teleport(BigButton.SPOTS[0] + Vector3(0, 0.3, 20))
	await r.frames(3)
	w.actor_used(BigButton.ID)
	await r.frames(3)
	r.check(Game.flags.get("button", {}).is_empty(), "cannot be pressed from afar")
	p.teleport(BigButton.SPOTS[0] + Vector3(0, 0.3, -1.6))
	await r.frames(3)
	var q := PhysicsRayQueryParameters3D.create(p.eye(), b.position + Vector3.UP * 0.7, 4)
	var hit := w.get_world_3d().direct_space_state.intersect_ray(q)
	r.check(not hit.is_empty() and hit.collider.get_meta("actor") == BigButton.ID, "button can be aimed at")
	for i in 9:
		b.busy = 0.0
		p.teleport(b.position + Vector3(0, 0.3, -1.6))
		await r.frames(2)
		w.actor_used(BigButton.ID)
		await r.frames(4)
		r.check(Game.flags.button.n == i + 1, "press %d counts" % (i + 1))
		match BigButton.PRANKS[i]:
			"upside":
				await r.secs(2.0)
				r.check(p.cam.cam.global_basis.y.y < -0.7, "the view turns over")
				await r.secs(9.0)
				r.check(p.cam.cam.global_basis.y.y > 0.7, "and back")
			"head":
				await r.secs(1.5)
				r.check(p.fig.head.scale.x > 3.5, "big head")
			"run":
				for k in 4:
					await r.until(func() -> bool: return b.position.distance_to(BigButton.SPOTS[b.spot]) < 0.05, 12.0)
					p.teleport(b.position + Vector3(0, 0.3, -2.0))
					await r.frames(6)
				r.check(b.chase == 0, "it gives up running")
				await r.until(func() -> bool: return b.position.distance_to(BigButton.SPOTS[b.spot]) < 0.05, 12.0)
			"squeak": r.check(b.squeaky.has(p.peer), "shoes squeak")
			"ducks":
				r.check(b.ducks.size() == BigButton.DUCKS, "ducks fall")
				r.check(w.props.audit() == 0, "ledger during ducks")
				await r.secs(8.0)
				r.check(w.props.pos_of(b.ducks[25]).y < 6.0, "and land")
				var ids := b.ducks.duplicate()
				b.duck_t = 0.1
				await r.secs(0.5)
				r.check(ids.all(func(i2: int) -> bool: return not w.props.over.has(i2)), "ducks are tidied away")
	b.busy = 0.0
	b.play_prank("head", p)
	r.check(w.props.audit() == 0, "ledger")
	r.check(Mischief.done().has("button2"), "mischief noted")


func ducklings() -> void:
	var k := w.ducklings
	r.check(k.spots.size() == 12, "twelve hiding places")
	r.check(w.city.dormant_in(AABB(Ducklings.POOL - Vector3(3, 0, 4), Vector3(6, 3, 7)), 5).is_empty(), "the pool is clear")
	for i in 12:
		await r.go(k.spots[i] + Vector3(0.5, 0.3, 0.5))
		var ok: bool = await r.until(func() -> bool: return k.follow.has(i), 3.0)
		r.check(ok, "%s found at %s" % [Ducklings.NAMES[i], k.spots[i]])
		if i == 0:
			r.press("fwd")
			await r.secs(2.0)
			r.press("fwd", false)
			r.check(k.nodes[0].position.distance_to(p.global_position) < 3.5, "and follows (%.1f m behind)" % k.nodes[0].position.distance_to(p.global_position))
		if i == 5:
			p.teleport(Ducklings.POOL + Vector3(4, 0.3, 0))
			await r.secs(1.0)
			r.check(Ducklings.home().size() == 6, "six home")
	var coins := p.coins
	p.teleport(Ducklings.POOL + Vector3(4, 0.3, 0))
	await r.secs(1.0)
	r.check(Ducklings.home().size() == 12 and k.follow.is_empty(), "all twelve home")
	r.check(p.coins >= coins + 150, "reward")
	r.check(Mischief.done().has("ducklings"), "noted")
	r.check(Ducklings.walk(0.0).distance_to(Ducklings.POOL) < 0.1 and Ducklings.walk(Ducklings.walk_length()).distance_to(Ducklings.POOL) < 0.1, "walks start and end at home")
