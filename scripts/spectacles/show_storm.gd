class_name ShowStorm
extends Show
## Lightning that resizes whatever it hits. The last bolt always finds a hot dog.

var next := 4.0
var hits := 0
var finale := 0


func begin() -> void:
	length = 110.0
	status = "Lightning is resizing things. Stay curious. Steal the size it leaves behind."


func host_begin() -> void:
	Game.world.sky.force = "storm"
	Game.world.push_env()


func tick(_d: float) -> void:
	if finale:
		target = Game.world.props.pos_of(finale)
		status = "A hot dog has become a landmark. Climb it, take from it, or name it."


func host_tick(d: float) -> void:
	next -= d
	if finale and age() > data.get("ends", 1e9):
		boss.finish(true, "The storm moved on. The hot dog did not.")
		return
	if next > 0.0 or finale:
		return
	next = randf_range(2.4, 4.2)
	if hits >= 20:
		_hotdog()
		return
	var ps := Game.world.players.all().filter(func(q: Player) -> bool: return q.zone == "" and Zones.at(q.global_position) == "")
	if ps.is_empty():
		return
	var p: Player = ps.pick_random()
	var c := p.global_position + p.velocity * 1.5 + Vector3(randf_range(-32, 32), 0, randf_range(-32, 32))
	var ids := Game.world.city.dormant_in(AABB(c - Vector3(22, 4, 22), Vector3(44, 14, 44)), 60)
	ids = ids.filter(func(i: int) -> bool:
		var s := Game.world.props.spec(i)
		return not PropDefs.is_building(s.kind) and not PropDefs.has(s.kind, "keep") and s.xf.origin.distance_to(p.global_position) > 6.0)
	if ids.is_empty():
		next = 0.4
		return
	strike(ids.pick_random(), hits % 3 != 2)


## Host: resize one thing, paid for by the thief's stash.
func strike(id: int, grow: bool, mm := 0) -> void:
	hits += 1
	var pr := Game.world.props
	var sp := pr.spec(id)
	var to: int = mm if mm else (clampi(int(sp.size * randf_range(3.0, 7.0)), 600, 26000) if grow else maxi(PropDefs.min_mm(sp), int(sp.size * 0.12)))
	if grow: to = pr.fit(sp, maxi(to, sp.size))
	pr.vault += int(sp.size) - to
	var at := pr.pos_of(id)
	bolt.rpc(at)
	pr.commit(id, to, at + Vector3.UP * 60.0, 0)
	Events.emit_event("strike", {"peer": 0, "title": PropDefs.title(sp), "to": to, "pos": at, "id": id})


func _hotdog() -> void:
	var sp := Game.world.props.spawn("hotdog", Transform3D(Basis(Vector3.UP, 0.7), Vector3(57, 1.0, 84)), 180, {"title": "the Hot Dog"})
	finale = sp.id
	data["ends"] = age() + 18.0
	strike(sp.id, true, 30000)
	_mark.rpc(sp.id)


@rpc("authority", "call_local", "reliable")
func _mark(id: int) -> void:
	finale = id


@rpc("authority", "call_local", "reliable")
func bolt(at: Vector3) -> void:
	Game.world.sky.flash = 1.0
	Sfx.play("thunder", at, 6, 1.0, 160)
	if DisplayServer.get_name() == "headless":
		return
	var k := MeshKit.new()
	var p := at + Vector3(randf_range(-20, 20), 130, randf_range(-20, 20))
	var ring := [[p, 0.5, 0.5]]
	for i in 9:
		p = p.lerp(at, 1.0 / (9 - i)) + (Vector3(randf_range(-7, 7), 0, randf_range(-7, 7)) if i < 8 else Vector3.ZERO)
		ring.append([p, 0.45, 0.45])
	k.loft(ring, Color(1, 0.95, 0.7), Vector2(1, 2.2), 6)
	var mi := MeshInstance3D.new()
	mi.mesh = k.mesh()
	get_parent().add_child(mi)
	var tw := mi.create_tween()
	tw.tween_interval(0.22)
	tw.tween_callback(mi.queue_free)


func host_end(_won: bool) -> void:
	Game.world.sky.force = ""
	Game.world.push_env()
