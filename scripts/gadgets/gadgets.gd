class_name Gadgets
extends Node
## Every gadget, what it is made of, and what it does. Passive ones simply work; the rest are used with G.
## The host runs effects on the world. Effects on your own movement run on your own machine.

# id: [title, description, passive, parts, stored size in mm]
const DATA := {
	"shoes": ["Trampoline shoes", "Jump nearly twice as high and land softly", true, {"spring": 2}, 0],
	"boots": ["Roller boots", "Run half as fast again", true, {"tire": 1}, 0],
	"gloves": ["Gecko gloves", "Climb twice as fast", true, {"donut": 1, "marble": 1}, 0],
	"cape": ["Umbrella cape", "Glide further", true, {"umbrella": 1}, 0],
	"hook": ["Long hook", "Grapple more than twice as far", true, {"fan": 1, "spring": 1}, 0],
	"anchor": ["Anchor boots", "Nothing knocks you over", true, {"extinguisher": 1, "tire": 1}, 0],
	"tank": ["Second tank", "Store 20 m more", true, {"extinguisher": 1, "fridge": 1}, 0],
	"tank2": ["Industrial tank", "Store 40 m more", true, {"watertank": 1}, 0],
	"pitcher": ["Pitcher's arm", "Throw twice as hard", true, {"chair": 1, "spring": 1}, 0],
	"snorkel": ["Snorkel", "Swim twice as fast", true, {"cup": 1, "duck": 1}, 0],
	"chute": ["Pocket parachute", "Jump a second time in the air", true, {"suitcase": 1, "umbrella": 1}, 0],
	"trombone": ["Launch trombone", "Fires people, props and pride", false, {"trombone": 1}, 0],
	"blower": ["Leaf blower", "Hold to blow things away", false, {"blower": 1}, 0],
	"jet": ["Jet blower", "A leaf blower with 4 m of size in it. Hold to fly", false, {"blower": 1, "extinguisher": 1}, 4000],
	"door": ["Portable door", "Place two. Walk through one, arrive at the other", false, {"wardrobe": 1}, 0],
	"pad": ["Trampoline", "Put down a trampoline", false, {"rug": 1, "spring": 1}, 0],
	"tent": ["Pocket apartment", "A front door to the shoebox, wherever you are", false, {"shoebox": 1}, 0],
	"laser": ["Laser pointer", "Hold to shine a red dot. Cats have opinions", false, {"marble": 1, "matchbox": 1}, 0],
	"confetti": ["Confetti cannon", "For occasions, or to make one", false, {"cake": 1}, 0],
	"bubble": ["Bubble wand", "Float gently upwards for a while", false, {"cup": 1, "fan": 1}, 0],
	"freezer": ["Still camera", "Freeze an object in mid-air. Again to release", false, {"fridge": 1}, 0],
	"siphon": ["Size siphon", "Sip size from everything small nearby", false, {"vacuum": 1}, 0],
	"evener": ["The Evener", "Tether one thing, aim at another: they meet in the middle", false, {"table": 1, "marble": 1}, 0],
	"bell": ["Pigeon bell", "A pigeon arrives, saddled", false, {"cheese": 1}, 0],
	"whistle": ["Duck whistle", "Calls the nearest rubber duck to you", false, {"duck": 1}, 0],
	"vane": ["Weather vane", "Asks the sky to change its mind", false, {"fan": 1, "umbrella": 1}, 0],
	"clock": ["Alarm clock", "Skips to morning, or to evening. Friends must be nearby", false, {"arcade": 1}, 0],
	"pulse": ["Pulse bell", "Pushes everything away at once", false, {"extinguisher": 1, "fan": 1}, 0],
	"magnet": ["Big magnet", "Pulls small things towards you", false, {"tire": 1, "vacuum": 1}, 0],
	"swap": ["Swapper", "Trade places with what you point at", false, {"matchbox": 1, "paperplane": 1}, 0],
	"wheels": ["Wheel kit", "Bolt wheels to anything", false, {"tire": 2}, 0],
	"wings": ["Wing kit", "Bolt wings to anything", false, {"paperplane": 1, "umbrella": 1}, 0],
	"rockets": ["Rocket kit", "Bolt rockets to anything", false, {"extinguisher": 2}, 0],
	"legs": ["Leg kit", "Give anything legs", false, {"chair": 2}, 0],
	"balloon": ["Balloon kit", "Tie balloons to anything, small buildings included", false, {"umbrella": 1, "cup": 1}, 0],
	"glove": ["Spring glove", "One very decisive punch", false, {"spring": 2}, 0],
	"disco": ["Disco ball", "Everyone nearby has to dance. It is the law", false, {"marble": 1, "fan": 1}, 0],
}
const KITS := ["wheels", "wings", "rockets", "legs", "balloon"]
const PART_COINS := 20        ## Price of a missing part.
const WAIT := {"trombone": 0.8, "confetti": 0.5, "pulse": 1.5, "clock": 8.0, "vane": 4.0, "siphon": 1.0, "bell": 3.0, "glove": 0.7, "disco": 10.0, "swap": 1.0}

var off := {}                 ## Local: passives switched off.
var dot := Vector3.INF        ## The laser dot, shared by everyone.
var dot_t := 0.0
var dot_by := 0
var _next := {}
var _dot_vis: MeshInstance3D
var _beam: MeshInstance3D
var _send := 0.0
var _portal_cd := 0.0


static func title(g: String) -> String:
	return DATA[g][0] if DATA.has(g) else ""


static func passive(g: String) -> bool:
	return DATA[g][2]


static func has(p: Player, g: String) -> bool:
	return g in p.gadgets and not (p.is_local and Game.world.gadgets and Game.world.gadgets.off.has(g))


static func multiplier(p: Player, what: String) -> float:
	match what:
		"jump": return 1.85 if has(p, "shoes") else 1.0
		"speed": return 1.5 if has(p, "boots") else 1.0
		"climb": return 2.0 if has(p, "gloves") else 1.0
		"grapple": return 2.4 if has(p, "hook") else 1.0
		"sink": return 0.45 if has(p, "cape") else 1.0
		"throw": return 2.0 if has(p, "pitcher") else 1.0
		"swim": return 2.0 if has(p, "snorkel") else 1.0
	return 1.0


## Host.
static func grant(p: Player, g: String) -> void:
	if g in p.gadgets:
		return
	p.gadgets.append(g)
	if g == "tank": p.cap_mm += 20000
	if g == "tank2": p.cap_mm += 40000
	p.host_sync()
	p.host_tell("New gadget: %s. %s." % [DATA[g][0], DATA[g][1]])
	Events.emit_event("gadget", {"peer": p.peer, "gadget": g, "title": DATA[g][0], "pos": p.global_position})


# --- Crafting --------------------------------------------------------------------------------

## What crafting would use: {"ids": pocketed props, "missing": count, "coins": price}
static func plan(p: Player, g: String) -> Dictionary:
	var ids := []
	var missing := 0
	var pk := Game.world.props.held_by(p.peer, Props.POCKET)
	for kind: String in DATA[g][3]:
		var need: int = DATA[g][3][kind]
		for id in pk:
			if need > 0 and Game.world.props.spec(id).kind == kind:
				ids.append(id)
				need -= 1
		missing += need
	return {"ids": ids, "missing": missing, "coins": missing * PART_COINS}


@rpc("any_peer", "call_local", "reliable")
func req_craft(g: String) -> void:
	var p := Game.world.players._me()
	if p == null or not DATA.has(g) or g in p.gadgets:
		return
	var pl := plan(p, g)
	if pl.coins > p.coins:
		p.host_tell("You are missing parts, and %d coins to buy them." % (pl.coins - p.coins))
		return
	if DATA[g][4] > p.tank_mm:
		p.host_tell("This needs %s of stored size." % Game.size_text(DATA[g][4]))
		return
	p.coins -= pl.coins
	p.tank_mm -= DATA[g][4]
	Game.world.props.built += DATA[g][4]
	for id: int in pl.ids:
		Game.world.props.consume(id, p)
	grant(p, g)
	_made.rpc_id(p.peer)


@rpc("authority", "call_local", "reliable")
func _made() -> void:
	Sfx.click("cash", -6)


# --- Using -------------------------------------------------------------------------------------

func use(aim: Dictionary) -> void:
	var p := Game.me()
	if p.gadget == "" or passive(p.gadget) or p.gadget in ["laser", "blower", "jet"]:
		return
	req_use.rpc_id(1, p.gadget, aim.pos, p.look(), aim.id if aim.type == "prop" else 0, Game.world.sizer.tether)


@rpc("any_peer", "call_local", "reliable")
func req_use(g: String, at: Vector3, dir: Vector3, id: int, other: int) -> void:
	var p := Game.world.players._me()
	if p == null or not g in p.gadgets or not at.is_finite() or not dir.is_finite():
		return
	var now := Time.get_ticks_msec() * 0.001
	var key := "%d%s" % [p.peer, g]
	if now < _next.get(key, 0.0):
		return
	_next[key] = now + WAIT.get(g, 0.25)
	dir = dir.normalized()
	if at.distance_to(p.global_position) > p.reach() * 1.6 + 3.0:
		at = p.eye() + dir * p.h() * 2.0
		id = 0
	var props := Game.world.props
	var sp := props.spec(id) if id else {}
	var s := sqrt(p.sc())
	Events.emit_event("use_gadget", {"peer": p.peer, "gadget": g, "title": DATA[g][0], "pos": p.global_position, "id": id, "kind": sp.get("kind", "")})
	match g:
		"trombone":
			_noise.rpc("trombone", p.eye(), 1.0 / s, "ring", p.h())
			_cone(p, dir, p.h() * 9.0, 26.0 * s, true)
			p.launch.rpc_id(p.peer, Vector3.ZERO, p.velocity + (Vector3.UP * 4.0 - dir * 11.0) * s)
		"confetti":
			_confetti.rpc(p.eye() + dir * p.h() * 0.6, p.h())
		"pulse":
			_noise.rpc("whomp", p.global_position, 1.3 / s, "ring", p.h() * 3.0)
			props.disturb(AABB(p.global_position - Vector3.ONE * p.h() * 3.0, Vector3.ONE * p.h() * 6.0), Vector3.UP * 3.0)
			props.shock(p.global_position, p.h() * 6.0, 14.0 * s)
		"door":
			_place_door(p, at)
		"pad":
			_place(p, "pad", at, int(2200 * p.sc()))
		"tent":
			_place(p, "tent", at, 4200)
		"bubble":
			_bubble.rpc(p.peer)
		"freezer":
			if not sp.is_empty() and sp.slot == Props.WORLD and not PropDefs.is_building(sp.kind):
				var q := props.wake(id).duplicate()
				q["fixed"] = not q.get("fixed", false)
				props.put(q)
				_noise.rpc("ui", at, 1.6, "spark", sp.size / 1000.0)
		"siphon":
			_siphon(p)
		"evener":
			_even(p, id, other)
		"bell":
			_bring(p, "pigeon", 320.0 * p.sc() * 6.0, "coo")
		"whistle":
			_call_duck(p)
		"vane":
			var kinds := ["clear", "haze", "rain", "storm"]
			Game.world.sky.force = kinds[(kinds.find(Game.world.sky.forecast(Game.time)) + 1) % 4]
			Game.world.push_env()
			_noise.rpc("bell", p.eye(), 1.6, "spark", p.h())
		"clock":
			var h := Game.hour()
			var to := 18.4 if h >= 7.0 and h < 18.4 else 31.2 if h >= 18.4 else 7.2
			Game.time += (to - h) / 24.0 * Game.DAY
			Net.push_clock()
			_noise.rpc("bell", p.eye(), 1.0, "spark", p.h())
		"magnet":
			for n: Prop in props.nodes.values():
				if not n.freeze and n.global_position.distance_to(p.global_position) < p.h() * 9.0 and n.spec.size < p.size_mm * 0.8:
					n.sleeping = false
					n.linear_velocity = (p.eye() - n.global_position).limit_length(12.0 * s) + Vector3.UP * 2.0 * s
			props.disturb(AABB(p.global_position - Vector3.ONE * p.h() * 4, Vector3.ONE * p.h() * 8), (Vector3.UP * 4.0))
		"swap":
			if not sp.is_empty() and sp.slot == Props.WORLD and not sp.get("fixed", false) and not PropDefs.is_building(sp.kind) and p.ride_id == 0:
				var here := p.global_position
				var there := props.pos_of(id)
				var half: float = sp.dims.y * 0.5 * PropDefs.scale_of(sp) * Zones.mag(there)
				props.wake(id)
				var q := (props.over[id] as Dictionary).duplicate()
				q.xf = Transform3D(q.xf.basis, here + Vector3.UP * (half + 0.05))
				q["_move"] = true
				p.teleport.rpc(there - Vector3.UP * (half - 0.05))
				props.put(q)
				_noise.rpc("whomp_small", there, 1.4, "ring", p.h())
		"glove":
			_punch(p, dir, id)
		"disco":
			_party.rpc(p.global_position + p.forward() * p.h() * 1.5, p.h())
			Events.emit_event("party", {"peer": p.peer, "title": "disco", "pos": p.global_position})
		"wheels", "wings", "rockets", "legs", "balloon":
			_kit(p, id, g)


func _kit(p: Player, id: int, g: String) -> void:
	var sp := Game.world.props.spec(id)
	if g == "balloon" and not sp.is_empty() and PropDefs.is_building(sp.kind) and sp.size > 6000:
		p.host_tell("Too heavy. Shrink it below 6 m first.")
		return
	if sp.is_empty() or sp.slot != Props.WORLD or (PropDefs.is_building(sp.kind) and g != "balloon") or sp.get("locked", false):
		p.host_tell("Point at something you would like to drive.")
		return
	sp = Game.world.props.wake(id).duplicate()
	var m: Array = sp.get("mods", []).duplicate()
	if g in m: m.erase(g)
	else: m.append(g)
	sp["mods"] = m
	Game.world.props.put(sp)
	_noise.rpc("ui", Game.world.props.pos_of(id), 0.8, "spark", sp.size / 1000.0)
	if g == "balloon" and g in m:
		p.host_tell("%s is now lighter than air. Hop on with E." % PropDefs.title(sp).capitalize())
		Events.emit_event("float", {"peer": p.peer, "kind": sp.kind, "title": PropDefs.title(sp), "pos": p.global_position})
	elif g in m:
		p.host_tell("%s now has %s. Press E to drive it." % [PropDefs.title(sp).capitalize(), g])
		Events.emit_event("kit", {"peer": p.peer, "kind": sp.kind, "title": PropDefs.title(sp), "mod": g, "pos": p.global_position})


## Whatever is in front of the glove leaves. Light things leave the district.
func _punch(p: Player, dir: Vector3, id: int) -> void:
	var props := Game.world.props
	var s := sqrt(p.sc())
	var reach := p.h() * 2.4
	_noise.rpc("boing", p.eye(), 1.0 / s, "ring", p.h() * 0.6)
	_glove.rpc(p.peer)
	if id and props.pos_of(id).distance_to(p.eye()) < reach + props.spec(id).size / 1000.0:
		props.wake(id)
	else:
		props.disturb(AABB(p.eye() + dir * reach * 0.5 - Vector3.ONE * reach * 0.4, Vector3.ONE * reach * 0.8))
	var up := (dir + Vector3.UP * 0.45).normalized()
	var hit := 0
	for n: Prop in props.nodes.values():
		var v := n.global_position - p.eye()
		if n.freeze or v.length() > reach + n.extents().length() * 0.5 or (v.normalized().dot(dir) < 0.45 and n.id != id):
			continue
		n.sleeping = false
		n.linear_velocity = up * 34.0 * s * clampf(sqrt(p.sc() * p.sc() * 260.0 / n.mass), 0.12, 1.5)
		n.angular_velocity = Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 14.0
		hit += 1
	for q: Player in Game.world.players.all():
		var v := q.global_position + Vector3.UP * q.h() * 0.5 - p.eye()
		if q != p and v.length() < reach + q.h() * 0.4 and v.normalized().dot(dir) > 0.4:
			q.knock.rpc_id(q.peer, up * 24.0 * s)
			hit += 1
	if hit > 0:
		_noise.rpc("slam", p.eye() + dir * reach * 0.6, 1.3 / s, "dust", p.h() * 0.6)
	else:
		p.launch.rpc_id(p.peer, Vector3.ZERO, p.velocity - dir * 9.0 * s)


@rpc("authority", "call_local", "unreliable")
func _glove(who: int) -> void:
	var p := Game.world.players.get_player(who)
	if p == null or DisplayServer.get_name() == "headless":
		return
	var k := MeshKit.new()
	k.ball(Vector3(0, 0, -0.1), Vector3(0.2, 0.18, 0.22), Color("e2483c"), Vector2(0.8, 0), 16).ball(Vector3(-0.15, 0.04, -0.02), Vector3(0.08, 0.08, 0.12), Color("e2483c"), Vector2(0.8, 0), 10).cyl(Vector3(0, 0, 0.14), 0.12, 0.1, Color("fff6e6"), Vector2(0.8, 0), 12)
	for i in 14: k.ball(Vector3(cos(i * 1.2) * 0.07, sin(i * 1.2) * 0.07, 0.2 + i * 0.06), Vector3.ONE * 0.025, Color("9aa3b2"), Vector2(0.5, 0), 6)
	var mi := MeshInstance3D.new()
	mi.mesh = k.mesh()
	add_child(mi)
	var b := Basis.looking_at(p.look()).scaled(Vector3.ONE * p.h() / 1.8)
	var a := p.eye() - Vector3.UP * p.h() * 0.3
	var tw := mi.create_tween()
	tw.tween_method(func(x: float) -> void: mi.global_transform = Transform3D(b, a - b.z * x), 0.2, 2.2, 0.07)
	tw.tween_method(func(x: float) -> void: mi.global_transform = Transform3D(b, a - b.z * x), 2.2, 0.1, 0.3).set_trans(Tween.TRANS_BACK)
	tw.tween_callback(mi.queue_free)


## Ten seconds of compulsory dancing.
@rpc("authority", "call_local", "reliable")
func _party(at: Vector3, tall: float) -> void:
	var pt := Party.new()
	pt.tall = tall
	add_child(pt)
	pt.global_position = at


func _cone(p: Player, dir: Vector3, r: float, power: float, people: bool) -> void:
	var props := Game.world.props
	var c := p.eye() + dir * r * 0.4
	props.disturb(AABB(c - Vector3.ONE * r * 0.35, Vector3.ONE * r * 0.7))
	for n: Prop in props.nodes.values():
		var v := n.global_position - p.eye()
		if not n.freeze and v.length() < r and v.normalized().dot(dir) > 0.6:
			n.sleeping = false
			n.linear_velocity = (dir + Vector3.UP * 0.35) * power * clampf(sqrt(p.sc() * 80.0 / n.mass), 0.1, 1.4)
	if people:
		for q: Player in Game.world.players.all():
			var v := q.global_position - p.global_position
			if q != p and v.length() < r and v.normalized().dot(dir) > 0.5:
				q.launch.rpc_id(q.peer, Vector3.ZERO, (dir + Vector3.UP * 0.5) * power)


func _place(p: Player, kind: String, at: Vector3, mm: int) -> int:
	# Placed gadgets are locked, so nobody can milk them for free size.
	for id: int in Game.world.props.over.keys():
		var o: Dictionary = Game.world.props.over[id]
		if o.kind == kind and o.get("owner", 0) == p.peer:
			Game.world.props.consume(id)
	var d := PropDefs.dims_of(kind)
	var k := float(mm) / PropDefs.base_mm(d) * Zones.mag(at)
	var sp := Game.world.props.spawn(kind, Transform3D(Basis(Vector3.UP, p.yaw), at + Vector3.UP * (d.y * 0.5 * k + 0.02)), mm, {"owner": p.peer, "locked": true, "fixed": true})
	_noise.rpc("unpocket", at, 0.8, "dust", mm / 1000.0)
	return sp.id


func _place_door(p: Player, at: Vector3) -> void:
	var mine := []
	for id: int in Game.world.props.over:
		var o: Dictionary = Game.world.props.over[id]
		if o.kind == "portal" and o.get("owner", 0) == p.peer:
			mine.append(id)
	mine.sort()
	if mine.size() >= 2:
		Game.world.props.consume(mine[0])
	var mm := clampi(int(2100 * p.sc()), 120, 40000)
	var k := mm / 2100.0 * Zones.mag(at)
	Game.world.props.spawn("portal", Transform3D(Basis(Vector3.UP, p.yaw), at + Vector3.UP * (1.05 * k + 0.02)), mm, {"owner": p.peer, "locked": true, "fixed": true})
	_noise.rpc("unpocket", at, 1.4, "spark", mm / 1000.0)


func _siphon(p: Player) -> void:
	var props := Game.world.props
	var n := 0
	var box := AABB(p.global_position - Vector3.ONE * p.h() * 3.0, Vector3.ONE * p.h() * 6.0)
	var ids: Array = Game.world.city.dormant_in(box, 12) if p.zone == "" else []
	for id: int in props.nodes:
		if box.has_point((props.nodes[id] as Prop).global_position):
			ids.append(id)
	for id: int in ids:
		var sp := props.spec(id)
		if n >= 12 or PropDefs.is_building(sp.kind) or sp.get("locked", false) or props._busy.has(id):
			continue
		var to := maxi(PropDefs.min_mm(sp), int(sp.size * 0.75))
		var gain: int = sp.size - to
		if gain > 0 and p.tank_mm + gain <= p.cap_mm:
			p.tank_mm += gain
			props.commit(id, to, p.eye(), p.peer)
			n += 1
	p.host_sync()
	if n == 0:
		p.host_tell("Nothing nearby has any size to spare.")


func _even(p: Player, a: int, b: int) -> void:
	var props := Game.world.props
	var x := props.spec(a)
	var y := props.spec(b)
	if x.is_empty() or y.is_empty() or a == b or x.slot != Props.WORLD or y.slot != Props.WORLD or x.get("locked", false) or y.get("locked", false):
		p.host_tell("Tether one thing first (middle mouse), then point at another.")
		return
	if props._busy.has(a) or props._busy.has(b) or props.pos_of(a).distance_to(props.pos_of(b)) > p.reach() * 6.0:
		return
	var sum: int = x.size + y.size
	var big := x if x.size > y.size else y
	var small := y if x.size > y.size else x
	var to := props.fit(small, mini(sum / 2, PropDefs.max_mm(small)))
	to = mini(to, sum - PropDefs.min_mm(big))
	if to <= small.size:
		p.host_tell("They are even already.")
		return
	props.commit(big.id, sum - to, props.pos_of(small.id), p.peer)
	props.commit(small.id, to, props.pos_of(big.id), p.peer)


## Moves the nearest loose thing of a kind to the player, so nothing is created.
func _bring(p: Player, kind: String, _mm: float, snd: String) -> void:
	var props := Game.world.props
	var best := 0
	var bd := INF
	for c: Vector2i in Game.world.city.gen.chunks:
		if absi(c.x - CityGen.chunk_of(p.city_pos()).x) > 3 or absi(c.y - CityGen.chunk_of(p.city_pos()).y) > 3:
			continue
		for g: Dictionary in Game.world.city.gen.chunks[c]:
			if g.kind == kind:
				var sp := props.spec(g.id)
				var d: float = sp.xf.origin.distance_to(p.city_pos())
				if sp.slot == Props.WORLD and d < bd:
					bd = d
					best = g.id
	if best == 0:
		p.host_tell("Nobody answers.")
		return
	var sp := props.wake(best).duplicate()
	sp.xf = Transform3D(Basis(Vector3.UP, p.yaw), p.global_position + p.forward() * (p.h() + sp.size / 1000.0) + Vector3.UP * (p.h() * 0.4 + sp.size / 2000.0))
	sp["_move"] = true
	props.put(sp)
	_noise.rpc(snd, sp.xf.origin, 1.0, "dust", sp.size / 1000.0)


func _call_duck(p: Player) -> void:
	_bring(p, "duck", 0, "squeak")


@rpc("authority", "call_local", "unreliable")
func _noise(snd: String, at: Vector3, pitch: float, fx: String, big: float) -> void:
	Sfx.play(snd, at, 0, pitch, 30)
	Game.world.fx.burst(fx, at, big)


@rpc("authority", "call_local", "unreliable")
func _confetti(at: Vector3, big: float) -> void:
	Sfx.play("pocket", at, 4, 0.7, 30)
	for i in 3: Game.world.fx.burst("confetti", at, big * (1.0 + i * 0.5))


@rpc("authority", "call_local", "reliable")
func _bubble(who: int) -> void:
	var p := Game.world.players.get_player(who)
	if p:
		p.bubble = 7.0
		Sfx.play("splash", p.global_position, -8, 2.0)


# --- Every frame ---------------------------------------------------------------------------------

func _process(d: float) -> void:
	dot_t -= d
	if dot_t <= 0.0:
		dot = Vector3.INF
	var p := Game.me()
	if p and p.act("gadget") and p.gadget in ["laser", "blower"]:
		_send -= d
		if _send <= 0.0:
			_send = 1.0 / 15.0
			var aim := Game.world.sizer.aim
			if p.gadget == "laser" and not aim.is_empty():
				req_dot.rpc_id(1, aim.pos)
			elif p.gadget == "blower":
				req_blow.rpc_id(1, p.look())
	_draw_dot()
	_portal_cd -= d
	if p and _portal_cd <= 0.0 and p.passenger_of == 0:
		_check_portals(p)


@rpc("any_peer", "call_local", "unreliable")
func req_dot(at: Vector3) -> void:
	var p := Game.world.players._me()
	if p and at.is_finite() and "laser" in p.gadgets:
		_dot.rpc(at, p.peer)


@rpc("authority", "call_local", "unreliable")
func _dot(at: Vector3, by: int) -> void:
	if dot_t <= 0.0:
		Sfx.play("laser", at, -10, 1.5)
	dot = at
	dot_by = by
	dot_t = 0.35


@rpc("any_peer", "call_local", "unreliable")
func req_blow(dir: Vector3) -> void:
	var p := Game.world.players._me()
	if p == null or not "blower" in p.gadgets or not dir.is_finite():
		return
	for n: Prop in Game.world.props.nodes.values():
		var v := n.global_position - p.eye()
		if not n.freeze and v.length() < p.h() * 7.0 and v.normalized().dot(dir) > 0.75:
			n.sleeping = false
			n.apply_central_impulse((dir + Vector3.UP * 0.2) * minf(n.mass * 2.6, 60.0 * p.sc() * p.sc()))
	_noise.rpc("flap", p.eye() + dir * p.h(), 1.6, "dust", p.h() * 0.5)


func _draw_dot() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _dot_vis == null:
		_dot_vis = MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		_dot_vis.mesh = s
		_dot_vis.material_override = Mats.std(Color(1, 0.12, 0.1), 0.5, 0.0, 2.0)
		add_child(_dot_vis)
		_beam = MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 1.0
		c.bottom_radius = 1.0
		c.height = 1.0
		c.radial_segments = 6
		_beam.mesh = c
		_beam.material_override = _dot_vis.material_override
		add_child(_beam)
	var q := Game.world.players.get_player(dot_by)
	var on := dot != Vector3.INF and q != null
	_dot_vis.visible = on
	_beam.visible = on
	if on:
		_dot_vis.global_position = dot
		_dot_vis.scale = Vector3.ONE * (0.12 + 0.02 * q.global_position.distance_to(dot))
		var a := q.eye() - Vector3.UP * q.h() * 0.25
		var v := dot - a
		if v.length() > 0.05:
			var up := v.normalized()
			var side := up.cross(Vector3.UP if absf(up.y) < 0.95 else Vector3.RIGHT).normalized()
			var w := 0.008 * q.sc()
			_beam.global_transform = Transform3D(Basis(side * w, v, side.cross(up) * w), a + v * 0.5)


func _check_portals(p: Player) -> void:
	for id: int in Game.world.props.nodes:
		var n: Prop = Game.world.props.nodes[id]
		if n.spec.kind == "portal":
			var e := n.extents()
			var l := n.global_transform.affine_inverse() * (p.global_position + Vector3.UP * p.h() * 0.5)
			if absf(l.x) < e.x * 0.5 + p.h() * 0.1 and absf(l.z) < e.z * 0.5 + p.h() * 0.4 and absf(l.y) < e.y * 0.6:
				_portal_cd = 1.2
				req_portal.rpc_id(1, id)
				return


@rpc("any_peer", "call_local", "reliable")
func req_portal(id: int) -> void:
	var p := Game.world.players._me()
	var a := Game.world.props.spec(id)
	if p == null or a.is_empty() or a.kind != "portal" or p.global_position.distance_to(Game.world.props.pos_of(id)) > a.size / 1000.0 * Zones.mag(p.global_position) + p.h() * 2.0:
		return
	for o: int in Game.world.props.over:
		var b: Dictionary = Game.world.props.over[o]
		if o != id and b.kind == "portal" and b.owner == a.owner and b.slot == Props.WORLD:
			var k: float = b.size / 2100.0 * Zones.mag(b.xf.origin)
			p.teleport.rpc(b.xf.origin - Vector3.UP * 1.0 * k + b.xf.basis.z * (0.4 * k + p.size_mm / 1000.0 * Zones.mag(b.xf.origin) * 0.7))
			_noise.rpc("whomp_small", b.xf.origin, 1.5, "ring", k)
			return
	p.host_tell("A door needs somewhere to go. Place a second one.")
