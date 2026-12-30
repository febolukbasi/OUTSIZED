class_name GameGolf
extends Minigame
## Three holes through live traffic. The club is a spring glove, the ball is a marble, and the ball can be resized:
## a big one flies further and rolls over kerbs, but only a small one fits the cup.

const HOLES := [
	[Vector3(38, 0.2, 76), Vector3(82, 0.2, 30), 3, "Across the plaza"],
	[Vector3(92, 0.2, 22), Vector3(107, 0, -84), 4, "Up the avenue, with traffic"],
	[Vector3(107, 0, -84), Vector3(7, 0, -70), 5, "Round the block, or over it"],
]
const FITS := 700             ## A ball this many mm or smaller drops in.
const MOST := 9               ## Strokes before the city asks you to move along.

var ids := {}                 ## Host: peer -> ball.
var _flag: Node3D
var _hole := -1


func begin() -> void:
	length = 420.0


func host_begin() -> void:
	data.merge({"hole": 0, "strokes": {}, "in_cup": [], "total": {}, "balls": {}}, true)
	for p: Player in team():
		set_size(p, Player.NORMAL)
		if not "glove" in p.gadgets:
			Gadgets.grant(p, "glove")
		p.host_tell("Your club is the spring glove. Select it in your bag, look where you want to go, press G beside the ball.")
	_tee()


func _tee() -> void:
	var h: Array = HOLES[data.hole]
	data["in_cup"] = []
	data["strokes"] = {}
	var i := 0
	for p: Player in team():
		if ids.has(p.peer):
			_made.erase(ids[p.peer])
			Game.world.props.consume(ids[p.peer])
		var at: Vector3 = h[0] + Vector3(i * 1.4, 0.4, 0)
		ids[p.peer] = make("marble", Transform3D(Basis(), at), 500, {"title": "%s's ball" % Net.name_of(p.peer), "locked": false, "owner": p.peer})
		if p.ride_id:
			Game.world.players.dismount(p)
		var away: Vector3 = (h[0] - h[1]) * Vector3(1, 0, 1)
		p.teleport.rpc(at + away.normalized() * 1.5 + Vector3.UP * 0.2)
		i += 1
	data["balls"] = ids.duplicate()
	boss.push()


func on_event(e: Dictionary) -> void:
	if e.type != "use_gadget" or e.gadget != "glove" or not ids.has(e.peer) or e.peer in data.in_cup:
		return
	var p := Game.world.players.get_player(e.peer)
	var n := Game.world.props.node(ids[e.peer])
	if n == null or n.global_position.distance_to(p.global_position) > 3.0 + n.extents().length():
		p.host_tell("Stand beside your ball.")
		return
	_swing.call_deferred(p, n)


## Loft follows where the player looks; distance follows the size of the ball.
func _swing(p: Player, n: Prop) -> void:
	if not is_instance_valid(n) or not is_instance_valid(p):
		return
	var d := p.look()
	d.y = clampf(d.y, 0.0, 0.8) + 0.12
	n.sleeping = false
	n.linear_velocity = d.normalized() * clampf(17.0 * pow(n.spec.size / 500.0, 0.55), 5.0, 46.0)
	n.angular_velocity = Vector3.ZERO
	var s: Dictionary = data.strokes
	s[p.peer] = s.get(p.peer, 0) + 1
	var t: Dictionary = data.total
	t[p.peer] = t.get(p.peer, 0) + 1
	boss.push()


func tick(d: float) -> void:
	if not data.has("hole"):
		return
	var h: Array = HOLES[data.hole]
	if _hole != data.hole:
		_hole = data.hole
		_build(h[1])
	var me := Net.me()
	var bits := []
	for i: int in data.get("in", []):
		bits.append("%s %s" % [Net.name_of(i), "in, %d" % data.strokes.get(i, 0) if i in data.in_cup else str(data.strokes.get(i, 0))])
	status = "Hole %d of 3. %s, par %d. Punch the ball (G). Grow it to go far, shrink it below 70 cm to fit the cup.\n%s" % [data.hole + 1, h[3], h[2], ",  ".join(bits)]
	target = h[1] + Vector3.UP * 5.0
	if data.balls.has(me) and not me in data.in_cup and Game.me():
		var at := Game.world.props.pos_of(data.balls[me])
		if at.distance_to(Game.me().global_position) > 7.0:
			target = at + Vector3.UP * 1.2
	if _flag:
		_flag.get_child(1).rotation.y = sin(Game.time * 1.7) * 0.35
		_flag.get_child(1).scale = Vector3.ONE * lerpf(_flag.get_child(1).scale.x, 1.0, minf(1.0, d * 4.0))


func _build(at: Vector3) -> void:
	if _flag:
		_flag.queue_free()
	_flag = Node3D.new()
	add_child(_flag)
	_flag.global_position = at
	if DisplayServer.get_name() == "headless":
		_flag.add_child(Node3D.new())
		_flag.add_child(Node3D.new())
		return
	for part in 2:
		var k := MeshKit.new()
		if part == 0:
			k.cyl(Vector3(0, 0.03, 0), 1.5, 0.06, Color("fff1d6"), Vector2(0.9, 0), 28)
			k.cyl(Vector3(0, 0.05, 0), 1.25, 0.06, Color(0.13, 0.11, 0.16), Vector2(0.9, 0), 28)
			for i in 8: k.cyl(Vector3(0, 0.5 + i, 0), 0.07, 1.0, Color("fff1d6") if i % 2 else Color("f27a4b"), Vector2(0.9, 0), 8)
		else:
			for i in 7: k.box(Vector3(0.25 + i * 0.36, 7.5, 0), Vector3(0.38, 1.5 - i * 0.2, 0.05), Color("f27a4b"), Vector2(0.9, 0))
		var mi := MeshInstance3D.new()
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, k.arrays())
		m.surface_set_material(0, Mats.prop())
		mi.mesh = m
		_flag.add_child(mi)
	(_flag.get_child(1) as Node3D).scale = Vector3.ONE * 0.1


func host_tick(d: float) -> void:
	var h: Array = HOLES[data.hole]
	var cup: Vector3 = h[1]
	for p: Player in team():
		if p.peer in data.in_cup or not ids.has(p.peer):
			continue
		var n := Game.world.props.node(ids[p.peer])
		var at := Game.world.props.pos_of(ids[p.peer])
		if n and not n.freeze:
			# Marbles roll for ever. Golf balls should not.
			if n.global_position.y < n.extents().y * 1.3 + 0.35:
				n.linear_velocity *= 1.0 - 0.75 * d
				n.angular_velocity *= 1.0 - 0.75 * d
				if n.linear_velocity.length() < 0.35: n.linear_velocity *= 1.0 - 4.0 * d
			var v := (cup - at) * Vector3(1, 0, 1)
			# The cup is hopeful: slow, small balls lean towards it.
			if v.length() < 4.0 and at.y < 1.5 and n.spec.size <= FITS and n.linear_velocity.length() < 12.0:
				n.linear_velocity += v.normalized() * 14.0 * d
			if v.length() < 1.3 and at.y < 1.6 and n.linear_velocity.length() < 14.0:
				if n.spec.size <= FITS: _cup(p, n, h)
				elif not n.get_meta("told", false):
					n.set_meta("told", true)
					p.host_tell("It does not fit. Shrink the ball below 70 cm.")
			continue_check(p, at, cup, h)
		if data.strokes.get(p.peer, 0) >= MOST and not p.peer in data.in_cup and (n == null or n.linear_velocity.length() < 0.6):
			data.in_cup.append(p.peer)
			p.host_tell("Nine strokes. The ball has been escorted to the next hole.")
			boss.push()
	if data.in_cup.size() >= team().size():
		_next_hole()


## A ball that leaves the course comes back to the tee, one stroke older.
func continue_check(p: Player, at: Vector3, cup: Vector3, h: Array) -> void:
	if at.distance_to(cup) < 230.0 and at.y > -4.0:
		return
	var n := Game.world.props.node(ids[p.peer])
	n.linear_velocity = Vector3.ZERO
	n.global_position = h[0] + Vector3.UP
	data.strokes[p.peer] = data.strokes.get(p.peer, 0) + 1
	data.total[p.peer] = data.total.get(p.peer, 0) + 1
	p.host_tell("Out of bounds. One stroke, and back to the tee.")
	boss.push()


func _cup(p: Player, n: Prop, h: Array) -> void:
	data.in_cup.append(p.peer)
	var s: int = data.strokes.get(p.peer, 0)
	var said: String = "Hole in one!" if s <= 1 else ["Eagle", "Birdie", "Par", "Bogey"][clampi(s - h[2] + 2, 0, 3)]
	boss.say.rpc("Golf", "%s, %d strokes. %s." % [Net.name_of(p.peer), s, said])
	boss.boom.rpc(h[1], 2.0)
	boss.sound.rpc("strike", h[1], 1.3, 90.0)
	n.linear_velocity = Vector3.UP * 16.0
	Events.emit_event("golf", {"peer": p.peer, "strokes": s, "under": h[2] - s, "pos": h[1], "title": h[3]})
	boss.push()


func _next_hole() -> void:
	if data.hole < HOLES.size() - 1:
		data["hole"] += 1
		_tee()
		return
	var best: Player = null
	for p: Player in team():
		if best == null or data.total.get(p.peer, 0) < data.total.get(best.peer, 0):
			best = p
	if best == null:
		boss.finish(false)
		return
	var n: int = data.total.get(best.peer, 0)
	boss.record("Size golf", n, "%d strokes" % n, true, best)
	boss.finish(true, "%s wins Size Golf in %d strokes." % [Net.name_of(best.peer), n] if team().size() > 1 else "Three holes in %d strokes. Par is 12." % n)
