extends Node
## The storyline, played for real: every puzzle solved with sizes, by more than one trick where there are several.
var r: Node
var w: World
var p: Player


func run() -> void:
	Net.solo()
	r.check(await r.ready_world(), "world loads")
	w = Game.world
	p = Game.me()
	Game.flags["opened"] = {"x": true}
	Game.time = 2.0 * Game.DAY + 12.0 / 24.0 * Game.DAY
	await r.go(Vector3(54, 0.3, 40))
	await bernard()
	await lunch()
	await post()
	await weigh()
	await attic()
	await locks()
	await finish()


func ledger(where: String) -> void:
	r.check(w.props.audit() == 0, "ledger after %s (%d)" % [where, w.props.audit()])


func tank(mm: int) -> void:
	w.props.vault -= mm - p.tank_mm
	p.host_tank(mm - p.tank_mm)


func size(mm: int) -> void:
	w.props.vault -= mm - p.size_mm
	p.size_mm = mm
	p._resize_body()
	p.host_sync()
	await r.frames(3)


func ask(q: String) -> void:
	await r.go(Vector3(60, 0.3, 33))
	r.check(Story.current() == q and Story.waiting(), q + " is next")
	r.check(w.story.target().distance_to(Vector3(60, 11, 20)) < 1.0, "marker is on Bernard")
	w.quests.req_choice.rpc_id(1, "bernard", q + ":offer")
	await r.frames(20)
	r.check(Quests.stage(q) == 0, q + " begins")


func bernard() -> void:
	var b := w.residents.size_of("bernard")
	r.check(b == 20000, "Bernard is 20 m tall")
	await r.frames(10)
	r.check(w.residents.nodes.bernard.root.visible, "and visible")
	var q := PhysicsRayQueryParameters3D.create(p.eye(), Vector3(60, 7, 18), 8)
	var hit := w.get_world_3d().direct_space_state.intersect_ray(q)
	r.check(not hit.is_empty() and w.residents.by_index(hit.collider.get_meta("actor")) == "bernard", "and can be talked to")
	for a: Array in [["shed", Story.SHED_AT, 2.0], ["scale", Story.SCALE_AT, 1.5], ["pan", Story.SCALE_AT + Vector3(4, 0, 0), 2.2], ["jar", Story.SCALE_AT - Vector3(4, 0, 0), 2.2], ["door", Story.DOOR_AT, 3.0], ["bernard", Vector3(60, 0, 18), 3.0]]:
		var near := w.city.dormant_in(AABB(a[1] - Vector3(a[2], 0, minf(a[2], 2.2)), Vector3(a[2] * 2, 3, minf(a[2], 2.2) * 2)), 5)
		r.check(near.is_empty(), "%s has room (%s)" % [a[0], near.map(func(i: int) -> String: return w.props.spec(i).kind)])
	w.hud.dialogue.open("bernard")
	await r.frames(5)
	r.check(w.hud.dialogue.visible, "conversation stays open")
	w.hud.dialogue.choose(0)
	await r.secs(0.4)
	r.check(Quests.stage("lunch") == 0 and w.hud.dialogue.opts[0][0] == "more", "his speech has pages")
	for i in 3: w.hud.dialogue.choose(0)
	r.check(w.hud.dialogue.opts[0][0] != "more", "and ends")
	w.hud.dialogue.close()
	r.check("PROPER LUNCH" in Quests.tracker(), "tracker shows the story")


func lunch() -> void:
	var dog: int = r.find("hotdog", Vector3(44, 0, 26))
	await r.go(w.props.pos_of(dog) + Vector3(1.0, -0.8, 4))
	var car: int = r.find("bench", p.global_position)
	w.props.resize(p, car, false, 1.0)
	await r.secs(0.5)
	r.check(p.tank_mm > 1000, "stole from a bench (%d)" % p.tank_mm)
	tank(6000)
	w.props.wake(dog)
	w.players.req_carry.rpc_id(1, dog)
	await r.frames(5)
	await r.go(Vector3(54, 0.3, 33))
	w.players.req_release.rpc_id(1, dog, p.global_position + Vector3(0, 0.2, 2), 0.0, Vector3.ZERO)
	await r.secs(0.6)
	w.props.resize(p, dog, true, 0.9)
	await r.frames(2)
	r.check(w.props.spec(dog).size >= Story.LUNCH_MM, "the hot dog is large (%d)" % w.props.spec(dog).size)
	r.check(await r.until(func() -> bool: return str(Quests.stage("lunch")) == "done", 6.0), "Bernard eats it")
	r.check(w.residents.size_of("bernard") > 21000, "and grows by it (%d)" % w.residents.size_of("bernard"))
	ledger("lunch")


func post() -> void:
	await ask("post")
	var kept := Game.flags.duplicate(true)
	r.check(w.story.mouse != null and w.story.mouse.visible, "the mouse runs")
	var a := Story.mouse_pos()
	await r.secs(1.0)
	r.check(Story.mouse_pos().distance_to(a) > 9.0, "fast")
	# Standing in the way at normal size does nothing.
	p.teleport(Story.mouse_pos(Game.time + 0.6) + Vector3.UP * 0.2)
	await r.secs(2.0)
	r.check(Quests.stage("post") == 0, "it dodges ordinary feet")
	# One: something in its way.
	var id: int = w.props.spawn("sofa", Transform3D(Basis(), Story.RING + Vector3(0, 0.4, Story.RING_R))).id
	r.check(await r.until(func() -> bool: return Quests.stage("post") == 1, 14.0), "a sofa stops it")
	w.props.consume(id)
	# Two: a big foot.
	Game.flags = kept.duplicate(true)
	await size(5000)
	p.teleport(Story.RING + Vector3(-Story.RING_R, 0.2, 0))
	r.check(await r.until(func() -> bool: return Quests.stage("post") == 1, 14.0), "a big foot catches it")
	await size(1800)
	# Three: shorter legs.
	Game.flags = kept.duplicate(true)
	tank(100)
	for i in 4:
		p.teleport(Story.mouse_pos(Game.time + 0.1) + Vector3(0, 0.2, 5))
		await r.frames(2)
		w.actor_zapped(Story.MOUSE, false, 1.0)
		await r.secs(0.3)
	r.check(Story.mouse_mm() < 34, "the mouse shrinks (%d)" % Story.mouse_mm())
	ledger("mouse")
	p.teleport(Story.mouse_pos(Game.time + 0.5) + Vector3.UP * 0.2)
	r.check(await r.until(func() -> bool: return Quests.stage("post") == 1, 5.0), "and is caught at a stroll")
	# The Sorting Office. Too big to go in, then small enough, on foot.
	await r.secs(0.5)
	p.teleport(Story.SHED_AT + Vector3(0, 0.1, -3))
	await r.frames(5)
	w.actor_used(Story.LETTER)
	await r.frames(5)
	r.check(Quests.stage("post") == 1, "arms do not fit")
	await _walk_in(150, "a mouse-sized person walks in")
	kept = Game.flags.duplicate(true)
	# Or a bigger door.
	p.teleport(Story.SHED_AT + Vector3(0, 0.1, -8))
	await size(1000)
	tank(20000)
	w.actor_zapped(Story.SHED, true, 1.0)
	await r.secs(0.6)
	r.check(Story.data().shed == Story.SHED_MAX, "the building grows (%d)" % Story.data().shed)
	await _walk_in(1000, "and a child-sized person walks in", 8.0)
	w.actor_used(Story.LETTER)
	await r.frames(10)
	r.check(Quests.stage("post") == 2, "letter taken")
	var l := w.story.find_marked("letter")
	r.check(l != 0 and w.props.spec(l).slot == Props.POCKET, "and pocketed")
	ledger("letter")
	await size(1800)
	await r.go(Vector3(58, 0.3, 38))
	w.players.req_release.rpc_id(1, l, p.global_position + Vector3(0, 0.2, 2), 0.0, Vector3.ZERO)
	await r.secs(0.6)
	w.props.resize(p, l, true, 1.0)
	r.check(await r.until(func() -> bool: return str(Quests.stage("post")) == "done", 4.0), "Bernard reads it (%d)" % w.props.spec(l).get("size", 0))
	ledger("post")


func _walk_in(mm: int, what: String, from := 2.0) -> void:
	await size(mm)
	p.teleport(Story.SHED_AT + Vector3(0, 0.05, -from))
	p.yaw = PI
	await r.frames(5)
	r.check(not w.story.in_shed(p.global_position), "starts outside")
	Input.action_press("fwd")
	var ok: bool = await r.until(func() -> bool: return w.story.in_shed(p.global_position), 12.0)
	await r.secs(0.4)
	Input.action_release("fwd")
	r.check(ok and w.story.in_shed(p.global_position), "%s (%v)" % [what, p.global_position - Story.SHED_AT])


func weigh() -> void:
	await ask("weigh")
	var pan := Story.SCALE_AT + Vector3(Story.PAN, 0, 0)
	await r.secs(1.0)
	var up: float = w.story.pans[1].position.y
	r.check(up > w.story.pans[0].position.y + 0.5, "the empty side is up")
	# A person on the pan, growing to match.
	await size(1800)
	p.teleport(pan + Vector3(0, up + 0.3, 0))
	await r.secs(1.5)
	r.check(w.story.weighed() == 1800, "the pan holds a person (%d)" % w.story.weighed())
	r.check(Quests.stage("weigh") == 0, "who is not enough")
	var kept := Game.flags.duplicate(true)
	await size(5100)
	r.check(await r.until(func() -> bool: return str(Quests.stage("weigh")) == "done", 6.0), "a 5 m person balances it (%d)" % w.story.weighed())
	Game.flags = kept.duplicate(true)
	await size(1800)
	p.teleport(Story.SCALE_AT + Vector3(0, 0.3, 5))
	# Several things that add up.
	var c := w.props.spawn("crate", Transform3D(Basis(), pan + Vector3(0, 3.5, -1.1)), 1500)
	var d := w.props.spawn("sofa", Transform3D(Basis(), pan + Vector3(0, 3.5, 0.9)), 2100)
	await r.secs(3.0)
	r.check(w.story.weighed() == 3600, "things add up (%d)" % w.story.weighed())
	r.check(Quests.stage("weigh") == 0, "3.6 m is not 5 m")
	tank(20000)
	for i in 12:
		var short := Story.JAR_MM - w.story.weighed()
		if absi(short) <= Story.SLACK: break
		var now: int = w.props.spec(c.id).size
		var top := mini(PropDefs.max_mm(c), now + p.tank_mm)
		w.props.resize(p, c.id, true, log(float(now + short) / now) / log(float(top) / now))
		await r.secs(1.5)
	r.check(await r.until(func() -> bool: return str(Quests.stage("weigh")) == "done", 5.0), "trimmed to balance (%d)" % w.story.weighed())
	w.props.consume(c.id)
	w.props.consume(d.id)
	ledger("scale")


func attic() -> void:
	await ask("attic")
	r.check(not w.story.sets.has("weigh"), "the scale is tidied away")
	w.actor_used(Story.KEY)
	await r.frames(5)
	r.check(Quests.stage("attic") == 0, "the key is out of reach from the ground")
	# Stand on a crate and grow it.
	var at := Story.HUT_AT * Vector3(1, 0, 1) + Vector3(0, 0, -11)
	var c := w.props.spawn("crate", Transform3D(Basis(), at + Vector3(0, 0.6, 0)))
	await r.secs(0.8)
	p.teleport(at + Vector3(0, 1.1, 0))
	await r.secs(0.6)
	tank(16000)
	w.props.resize(p, c.id, true, 1.0)
	var top := [0.0]
	await r.until(func() -> bool:
		top[0] = maxf(top[0], p.global_position.y)
		return top[0] > 26.0, 6.0)
	r.check(top[0] > Story.HUT_AT.y + 1.0, "growing a crate underfoot throws you above the hut (%.1f m)" % top[0])
	# Steer over and land.
	p.global_position = Vector3(Story.HUT_AT.x, p.global_position.y, Story.HUT_AT.z - 2.0)
	p.velocity = Vector3.ZERO
	await r.secs(2.5)
	r.check(absf(p.global_position.y - Story.HUT_AT.y) < 0.6, "the deck holds (%.2f)" % p.global_position.y)
	w.actor_used(Story.KEY)
	await r.frames(10)
	r.check(str(Quests.stage("attic")) == "done" and w.story.find_marked("key") != 0, "key taken")
	w.props.consume(c.id)
	ledger("hut")


func locks() -> void:
	await ask("locks")
	# Losing the key is not possible.
	w.props.consume(w.story.find_marked("key"))
	await r.secs(0.6)
	var k := w.story.find_marked("key")
	r.check(k != 0, "a lost key comes back")
	await r.go(Story.DOOR_AT + Vector3(0, 0.3, -9))
	await r.secs(1.0)
	r.check(Story.open_locks() == 0, "wrong size opens nothing")
	tank(10000)
	for i in 3:
		var want: int = Story.LOCKS[i][0]
		for n in 8:
			var sp := w.props.spec(k)
			if absf(float(sp.size) / want - 1.0) < 0.1: break
			var give: bool = sp.size < want
			var lim := mini(PropDefs.max_mm(sp), sp.size + p.tank_mm) if give else PropDefs.min_mm(sp)
			w.props.resize(p, k, give, log(float(want) / sp.size) / log(float(lim) / sp.size))
			await r.secs(0.7)
		await r.secs(0.6)
		r.check(Story.open_locks() == i + 1, "lock %d opens at %d mm" % [i + 1, w.props.spec(k).get("size", 0)])
	r.check(await r.until(func() -> bool: return str(Quests.stage("locks")) == "done", 3.0), "the door opens")
	ledger("locks")


func finish() -> void:
	await ask("shrinkage")
	r.check(Story.wanted() == "lucia" and w.story.target() != Vector3.INF, "on to Lucia")
	var tall := w.residents.size_of("bernard")
	for e: String in ["lucia|shrinkage:0:0", "null|shrinkage:1:0"]:
		var a := e.split("|")
		await r.go(w.residents.pos(a[0]) + Vector3(1.2, 0.3, 0.5))
		w.quests.req_choice.rpc_id(1, a[0], a[1])
		await r.frames(3)
	r.check(Quests.stage("shrinkage") == 2 and w.story.target() == Interiors.HATCH, "on to the hatch")
	Game.flags.quests["shrinkage"] = 3
	await r.go(w.residents.pos("null") + Vector3(1.2, 0.3, 0.5))
	w.quests.req_choice.rpc_id(1, "null", "shrinkage:3:0")
	await r.frames(10)
	r.check(w.residents.size_of("bernard") == Story.TRUE_MM and tall > 20000, "Bernard is little again")
	r.check(Story.current() == "" and Story.goal().is_empty(), "the story is over")
	await r.go(Vector3(60, 0.3, 30))
	await r.secs(2.0)
	var n: Dictionary = w.residents.nodes.bernard
	r.check(not (n.shape as CollisionShape3D).disabled and n.shown < 1.7, "and standing up")
	ledger("the end")
