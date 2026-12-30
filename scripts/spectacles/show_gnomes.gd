class_name ShowGnomes
extends Show
## Garden gnomes that only move when nobody is watching. They would like your size, please.

const COUNT := 6
var _seen: Array[bool] = []
var _hop: Array[float] = []


func begin() -> void:
	length = 240.0
	for i in COUNT:
		beast("gnome", i, ["Gerald", "Fenwick", "Old Pip", "Mossworth", "Brindle", "Little Thursday"][i], 300, 1300, Vector3(57 + cos(i * 1.047) * 34.0, 0.15, 57 + sin(i * 1.047) * 34.0))
		_seen.append(false)
		_hop.append(0.0)


func tick(_d: float) -> void:
	var left := 0
	var near := Vector3.INF
	var p := Game.me()
	for b in beasts:
		if b.mode != "sit":
			left += 1
			if p and (near == Vector3.INF or b.global_position.distance_to(p.global_position) < near.distance_to(p.global_position)):
				near = b.global_position + Vector3.UP * b.shown
	target = near
	status = "Gnomes move only when nobody looks at them. Keep one in sight, walk up and touch it (E). %d to go." % left


## Is any player looking at this point, with nothing in the way?
func watched(at: Vector3, tall: float) -> bool:
	for p: Player in Game.world.players.all():
		if p.zone != "":
			continue
		var from := p.eye()
		var v := at + Vector3.UP * tall * 0.6 - from
		if v.length() > 110.0 or v.normalized().dot(p.look()) < 0.62:
			continue
		var q := PhysicsRayQueryParameters3D.create(from, from + v * 0.97, 1)
		if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			return true
	return false


func host_tick(d: float) -> void:
	for i in beasts.size():
		var b := beasts[i]
		if b.mode == "sit":
			continue
		var p := nearest(b.global_position)
		if p == null:
			continue
		b.goal = p.global_position + Vector3.UP * p.h()
		var to := (p.global_position - b.global_position) * Vector3(1, 0, 1)
		_seen[i] = watched(b.global_position, b.shown)
		b.mode = "frozen" if _seen[i] else "walk"
		if _seen[i]:
			continue
		b.yaw = atan2(-to.x, -to.z)
		var gap := to.length()
		if gap > 55.0:
			_jump(b, p, i, d)
			continue
		if gap < 0.7 + p.h() * 0.25 + b.shown * 0.3:
			_touch(b, p)
			continue
		var step := to.normalized() * minf((3.4 + 0.5 * b.shown) * d, gap)
		var was := b.global_position
		var from := was + Vector3.UP * b.shown * 0.5
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + to.normalized() * (0.5 + b.shown * 0.3), 1))
		if hit.is_empty():
			b.global_position = _floor(was + step, p)
		else:
			_jump(b, p, i, d)


## Lost behind a building? It simply turns out to have been somewhere closer all along.
func _jump(b: Beast, p: Player, i: int, d: float) -> void:
	_hop[i] += d
	if _hop[i] < 1.5:
		return
	_hop[i] = 0.0
	for k in 8:
		var a := randf() * TAU
		var at := _floor(p.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(16.0, 34.0), p)
		if watched(at, b.shown):
			continue
		var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * b.shown, p.eye(), 1)
		if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			b.global_position = at
			b.net_pos = at
			return


func _floor(at: Vector3, _p: Player) -> Vector3:
	var x := fposmod(at.x, 100.0)
	var z := fposmod(at.z, 100.0)
	return Vector3(at.x, 0.0 if x < 14.0 or z < 14.0 else CityGen.KERB, at.z)


func _touch(b: Beast, p: Player) -> void:
	var take := mini(int(p.tank_mm * 0.3), 6000)
	if take > 50:
		p.host_tank(-take)
		b.size += take
		p.host_tell("%s has helped itself to %s of your size." % [b.title, Game.size_text(take)])
	else:
		p.host_tell("%s has tied your shoelaces together." % b.title)
	Events.emit_event("gnomed", {"peer": p.peer, "pos": p.global_position, "title": b.title})
	p.knock.rpc_id(p.peer, (p.global_position - b.global_position).normalized() * 3.0 + Vector3.UP * 4.0 * sqrt(p.sc()))
	boss.sound.rpc("blip", b.global_position, 0.6, 30.0)
	# It leaves, delighted, by a route nobody sees.
	var a := randf() * TAU
	b.global_position = _floor(p.global_position + Vector3(cos(a), 0, sin(a)) * 30.0, p)
	b.net_pos = b.global_position


func on_use(i: int, p: Player) -> void:
	if i < 0 or i >= beasts.size() or beasts[i].mode == "sit":
		return
	var b := beasts[i]
	if p.global_position.distance_to(b.global_position) > 1.6 + p.h() * 0.7 + b.shown * 0.5:
		p.host_tell("Closer. Do not blink.")
		return
	_caught(b, p)


func _caught(b: Beast, p: Player) -> void:
	# Whatever it is carrying goes to whoever caught it, as far as their tank allows.
	var spare := b.size - b.natural
	var gain := clampi(spare, 0, maxi(p.cap_mm - p.tank_mm, 0)) if p else 0
	if gain > 0: p.host_tank(gain)
	Game.world.props.vault += spare - gain
	b.size = b.natural
	b.mode = "sit"
	boss.sound.rpc("trick", b.global_position, 0.8, 40.0)
	boss.say.rpc(b.title, ["Fair enough.", "You blinked first. Mostly.", "I was only admiring the lawn.", "We will discuss this at the shed.", "Good evening.", "I have always been this size."][b.id % 6])
	if beasts.all(func(q: Beast) -> bool: return q.mode == "sit"):
		boss.finish(true, "Six gnomes, all accounted for. Do count them again tonight.")


func on_zap(b: Beast) -> void:
	if b.size <= b.natural + 40 and b.mode != "sit":
		_caught(b, null)
