class_name Rooms
extends RefCounted
## The layouts. One simulated metre here is about three real centimetres.


static func build(r: Room) -> void:
	match r.zone:
		"fridge": _fridge(r)
		"carpet": _carpet(r)
		"arcade": _arcade(r)
		"piano": _piano(r)
		"vending": _vending(r)
		"pipe": _pipe(r)
		"cake": _cake(r)
		"suitcase": _suitcase(r)
		"lock": _lock(r)
		"shoebox": _shoebox(r)
		"shelf": _shelf(r)


static func _house(r: Room, x: float, y: float, z: float, s: Vector3, col: Color, yaw := 0.0, roof := Color(0.6, 0.35, 0.3)) -> void:
	r.slab(x, y, z, s, col, Room.SOFT, yaw)
	r.box(Vector3(x, y + s.y + 0.3, z), Vector3(s.x + 0.8, 0.6, s.z + 0.8), roof, Room.SOFT, Vector3(0, yaw, 0), 0.15)
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	r.kit.at(Vector3(x, y, z) + b * Vector3(0, 1.0, -s.z * 0.5), Vector3(0, yaw, 0)).box(Vector3.ZERO, Vector3(1.0, 2.0, 0.12), roof * 0.7, Room.SOFT, 0.04)
	for sx: int in [-1, 1]:
		r.kit.at(Vector3(x, y, z) + b * Vector3(sx * s.x * 0.3, s.y * 0.6, -s.z * 0.5), Vector3(0, yaw, 0)).box(Vector3.ZERO, Vector3(0.9, 0.9, 0.12), Color(1, 0.8, 0.45), Vector2(1, 1.7), 0.04)
	r.kit.home()


static func _fridge(r: Room) -> void:
	var ice := Color(0.5, 0.74, 0.86)
	var snow := Color(0.93, 0.96, 0.98)
	r.bg = Color(0.55, 0.72, 0.84)
	r.amb = Color(0.8, 0.88, 1.0)
	r.amb_e = 0.62
	r.fog = 0.0015
	r.entry = Vector3(0, 0.6, 52)
	r.walls(110, 112, 74, Color(0.62, 0.76, 0.84))
	for i in 16:
		r.boulder(Vector3(r.rng.randf_range(-48, 48), -1.5, r.rng.randf_range(-46, 40)), Vector3(r.rng.randf_range(5, 12), r.rng.randf_range(3, 5.5), r.rng.randf_range(5, 12)), snow)
	# Three glass shelves, each reached a different way.
	r.box(Vector3(-14, 18, -14), Vector3(80, 1, 78), ice)
	r.box(Vector3(14, 38, -14), Vector3(80, 1, 78), ice)
	r.box(Vector3(-10, 58, -30), Vector3(86, 1, 46), ice)
	# A milk carton you can climb, butter to bounce between, eggs and peas.
	r.slab(34, 0, 10, Vector3(11, 24, 11), Color(0.95, 0.95, 0.92))
	r.box(Vector3(34, 26, 10), Vector3(11, 6, 7), Color(0.35, 0.55, 0.8), Room.SOFT, Vector3(0, 0, 0), 0.4)
	r.kit.at(Vector3(34, 13, 15.6)).box(Vector3.ZERO, Vector3(8, 6, 0.3), Color(0.35, 0.55, 0.8), Room.SOFT, 0.1).home()
	for i in 7: r.slab(-46 + i * 3.6, 0, 26 - i * 5.6, Vector3(6, 2.6 + i * 2.5, 5), Color(0.98, 0.87, 0.5))
	for i in 6: r.boulder(Vector3(-44 + (i % 3) * 9.5, 24, -44 + (i / 3) * 12), Vector3(4, 5.4, 4), Color(0.93, 0.78, 0.62))
	for i in 40: r.boulder(Vector3(r.rng.randf_range(-20, 20), 19.4, r.rng.randf_range(-48, -10)), Vector3.ONE * 1.1, Color(0.5, 0.75, 0.35))
	r.pillar(Vector3(20, 18.5, 18), 5.5, 14, Color(0.75, 0.25, 0.3))
	r.pillar(Vector3(20, 32.5, 18), 5.9, 2.4, Color(0.9, 0.8, 0.5))
	for i in 5: r.box(Vector3(36 + sin(i * 1.3) * 5, 41 + i * 3.8, 14 - i * 9), Vector3(8, 1.2, 8), Color(0.98, 0.85, 0.45), Room.SOFT, Vector3(0, i * 20, 0), 0.2)
	# Icicle lifts, and a fan that blows on a timer.
	r.mover(Vector3(7, 1, 7), ice, func(t: float) -> Transform3D: return Transform3D(Basis(), Vector3(-50, 19 + 9.5 * (1.0 - cos(t * 0.5)), 20)))
	r.mover(Vector3(6, 1, 6), ice, func(t: float) -> Transform3D: return Transform3D(Basis(), Vector3(-34, 39 + 10 * (1.0 - cos(t * 0.45)), 4)))
	r.winds.append([AABB(Vector3(-55, 38, -55), Vector3(110, 18, 90)), func(t: float) -> Vector3: return Vector3(26, 2, 0) if fmod(t, 14.0) > 10.5 else Vector3.ZERO])
	var fan := MeshInstance3D.new()
	fan.position = Vector3(-53, 47, -10)
	if not r._head:
		var k := MeshKit.new()
		for i in 5: k.at(Vector3.ZERO, Vector3(i * 72, 0, 0)).box(Vector3(0, 3.6, 0), Vector3(0.4, 6, 2.4), Color(0.4, 0.5, 0.58), Room.SOFT, 0.1)
		fan.mesh = k.mesh()
	r.add_child(fan)
	r.ticks.append(func(t: float, d: float) -> void: fan.rotation.x += d * (14.0 if fmod(t, 14.0) > 9.5 else 1.2))
	for i in 4: _house(r, -30 + i * 9.0, 18.5, 18 - (i % 2) * 4, Vector3(5, 3.4, 5), Color(0.95, 0.93, 0.86), i * 14 - 20, Color(0.45, 0.6, 0.72))
	r.person("frost1", "Captain Brie", Vector3(-22, 18.6, 11), 301, ["Welcome to Camembert Base. We have been on this shelf for six winters, or since Tuesday.", "The fan wakes up every fourteen seconds. Hold on to something. Hold on to each other.", "The Light went out when the Door closed. Some say it goes out every time. Nobody has checked and returned."], 0.4)
	r.person("frost2", "Navigator Edam", Vector3(-12, 18.6, 13), 302, ["Butter steps to the first shelf. Ice lift to the second. After that it is mostly regret.", "North is where the yoghurt is."], -0.6)
	r.thing("fridge_light", "The Light Switch", "Press", Vector3(0, 60.6, -48), Vector3(5, 4, 1.5), Color(1, 0.9, 0.55), Vector2(1, 1.9))
	r.light(Vector3(0, 52, 40), Color(0.75, 0.88, 1.0), 90, 1.0)
	if r.done("fridge_light"):
		r.light(Vector3(0, 70, 10), Color(1, 0.92, 0.7), 140, 2.2)
	for p: Vector3 in [Vector3(-44, 5, 40), Vector3(34, 31, 10), Vector3(-34, 31, -38), Vector3(20, 36.5, 18), Vector3(46, 40.5, -48), Vector3(-46, 60.5, -48)]: r.glim(p)


static func _carpet(r: Room) -> void:
	r.bg = Color(0.55, 0.48, 0.4)
	r.amb = Color(1.0, 0.9, 0.75)
	r.fog = 0.005
	r.entry = Vector3(0, 0.6, 66)
	r.walls(150, 150, 60, Color(0.5, 0.36, 0.3), Room.SOFT, false)
	# Tufts: a forest of curling wool.
	var tuft := MeshKit.new()
	tuft.loft([[Vector3(0, 0, 0), 0.9, 0.9], [Vector3(0.4, 5, 0), 0.8, 0.8], [Vector3(0.2, 10, 0.6), 0.9, 0.9], [Vector3(1.8, 13, 1.0), 1.0, 1.0], [Vector3(4.0, 12, 0.6), 0.7, 0.7]], Color(1, 1, 1, 0), Room.SOFT, 9)
	var spots: Array[Vector3] = []
	for i in 420:
		var p := Vector3(r.rng.randf_range(-72, 72), 0, r.rng.randf_range(-72, 72))
		if p.distance_to(r.entry) < 9 or absf(p.x - sin(p.z * 0.07) * 18) < 4.5 or p.distance_to(Vector3(-38, 0, -30)) < 13:
			continue
		spots.append(p)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.instance_count = spots.size()
	if not r._head:
		mm.mesh = tuft.mesh()
	for i in spots.size():
		var k := r.rng.randf_range(0.7, 1.5)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r.rng.randf() * TAU).scaled(Vector3(1, k, 1)), spots[i]))
		mm.set_instance_custom_data(i, [Color("c97b72"), Color("e0b060"), Color("6aa38a"), Color("d8c8a0")][(int(spots[i].x + 80) / 20 + int(spots[i].z + 80) / 20) % 4])
		var sh := CylinderShape3D.new()
		sh.radius = 0.95
		sh.height = 11.0 * k
		r._hit(sh, Transform3D(Basis(), spots[i] + Vector3.UP * 5.5 * k))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	r.add_child(mi)
	# Things people dropped.
	r.boulder(Vector3(25, 2, 30), Vector3(5, 3.2, 4), Color(0.8, 0.6, 0.35))
	r.boulder(Vector3(-18, 1.5, 8), Vector3(3, 2.4, 3.4), Color(0.75, 0.55, 0.3))
	r.pillar(Vector3(44, 0, -8), 7, 1.4, Color(0.75, 0.6, 0.35))
	for i in 9: r.slab(-38 + cos(i * 0.7) * 9, 0, -30 + sin(i * 0.7) * 9, Vector3(4, 3 + i * 1.6, 4), [Color("d9534a"), Color("4f86c6"), Color("f2b84b"), Color("7fb069")][i % 4], Room.SOFT, i * 40)
	r.slab(-38, 0, -30, Vector3(6, 17, 6), Color("4f86c6"))
	r.kit.at(Vector3(18, 1.2, -46), Vector3(0, 30, 4)).box(Vector3.ZERO, Vector3(34, 1.0, 2.6), Color(0.95, 0.8, 0.3), Room.SOFT, 0.2).home()
	r.box(Vector3(18, 1.2, -46), Vector3(34, 1.0, 2.6), Color(0.95, 0.8, 0.3), Room.SOFT, Vector3(0, 30, 4))
	# Every so often, the Sweep.
	var sweep := func(t: float) -> Transform3D:
		var c := fmod(t, 70.0)
		return Transform3D(Basis(), Vector3(lerpf(-130, 130, clampf((c - 46.0) / 22.0, 0, 1)), 20.5, -4))
	r.mover(Vector3(34, 9, 34), Color(0.25, 0.27, 0.3), sweep, Room.SOFT, "cyl")
	r.winds.append([AABB(Vector3(-75, 0, -75), Vector3(150, 60, 150)), func(t: float) -> Vector3:
		var x: float = sweep.call(t).origin.x
		var p := Game.me().global_position - r.position
		return Vector3(x - p.x, 22, -4 - p.z).normalized() * 34.0 if absf(x) < 85 and Vector2(x - p.x, -4 - p.z).length() < 15 else Vector3.ZERO])
	r.ticks.append(func(t: float, _d: float) -> void:
		if absf(fmod(t, 70.0) - 42.0) < 0.03:
			Events.caption.emit("Everyone", "The Sweep! Get under something!"))
	r.person("pile1", "Ranger Burr", Vector3(6, 0.1, 56), 311, ["Stay on the path. The tufts all look the same because they are.", "The Sweep comes when you least expect it, or every seventy seconds.", "There is a ring out by the block castle. A big gold one. Big for here."], 0.0)
	r.person("pile2", "Crumb Farmer Odd", Vector3(20, 0.1, 37), 312, ["This crumb feeds four families.", "I had a second crumb. It was a good year."], 2.0)
	if not r.done("ring"):
		var rg := []
		for i in 9: rg.append(Vector2(2.0 + 0.35 * cos(i * TAU / 8), 0.35 * sin(i * TAU / 8)))
		r.kit.at(Vector3(-38, 19.4, -30), Vector3(80, 0, 0)).lathe(Vector3.ZERO, rg, Color(0.98, 0.78, 0.3), Vector2(1, 1.4), 26).home()
		r.thing("ring", "A wedding ring", "Take", Vector3(-38, 19.4, -30), Vector3(4.6, 4.6, 1.5))
	r.light(Vector3(0, 55, 0), Color(1, 0.85, 0.6), 130, 1.6)
	for p: Vector3 in [Vector3(25, 6.4, 30), Vector3(44, 2.6, -8), Vector3(18, 3.4, -46), Vector3(-60, 1.2, 50), Vector3(62, 1.2, -62), Vector3(-29, 9, -24)]: r.glim(p)


static func _arcade(r: Room) -> void:
	r.bg = Color(0.05, 0.04, 0.13)
	r.amb = Color(0.5, 0.45, 0.85)
	r.amb_e = 0.75
	r.fog = 0.006
	r.entry = Vector3(0, 0.6, 50)
	r.walls(110, 110, 90, Color(0.12, 0.1, 0.24))
	var neon := [Color(0.95, 0.35, 0.6), Color(0.3, 0.8, 0.85), Color(0.95, 0.75, 0.3), Color(0.55, 0.45, 0.95)]
	for i in 11:
		for z: int in [0, 1]:
			r.kit.box(Vector3(-50 + i * 10, 0.03, 0) if z else Vector3(0, 0.03, -50 + i * 10), Vector3(0.16, 0.06, 108) if z else Vector3(108, 0.06, 0.16), neon[3], Vector2(1, 1.7))
	for i in 24:
		var x := -48.0 + (i % 6) * 19.0
		var z := -46.0 + (i / 6) * 20.0
		if absf(x) < 8:
			continue
		var h := r.rng.randf_range(6, 26)
		r.slab(x, 0, z, Vector3(10, h, 10), Color(0.2, 0.17, 0.36))
		var c: Color = neon[i % 4]
		for y in range(2, int(h), 3): r.kit.box(Vector3(x, y, z + 5.05), Vector3(8, 0.4, 0.1), c, Vector2(1, 1.8)).box(Vector3(x + 5.05, y, z), Vector3(0.1, 0.4, 8), c, Vector2(1, 1.8))
	# The run: moving platforms up to the high-score terminal.
	for i in 13:
		var a := i * 0.62
		var base := Vector3(cos(a) * 22, 5.0 + i * 5.2, sin(a) * 22)
		var ax := Vector3(-sin(a), 0, cos(a)) * (6.0 if i % 2 else 0.0) + Vector3.UP * (0.0 if i % 2 else 2.2)
		r.mover(Vector3(6.5, 0.8, 6.5), neon[i % 4], func(t: float) -> Transform3D: return Transform3D(Basis(), base + ax * sin(t * 0.9 + i)), Vector2(1, 1.35))
	r.box(Vector3(0, 74, 0), Vector3(16, 1, 16), Color(0.25, 0.2, 0.45))
	r.pads.append([AABB(Vector3(15, 0, -4), Vector3(9, 1.6, 9)), 16.0])
	r.kit.box(Vector3(19.5, 0.3, 0.5), Vector3(8, 0.5, 8), neon[1], Vector2(1, 1.8), 0.1)
	# Ghosts patrol the streets and are very polite about it.
	for i in 4:
		var c: Color = neon[i]
		r.mover(Vector3(3, 3.4, 3), c, func(t: float) -> Transform3D:
			var q := Traffic._rect(fposmod(t * 6.0 + i * 38.0, 152.0), 38, 38)
			return Transform3D(Basis(), Vector3(q.x - 19, 2.0 + 0.3 * sin(t * 3 + i), q.y - 19)), Vector2(1, 1.3), "cyl")
	r.person("arc1", "Sprite", Vector3(-4, 0.1, 42), 321, ["Welcome to Cabinet City. Please do not feed the high score.", "Touch the start post, then the terminal up top. The clock is watching.", "The ghosts are lovely. They are just always on their way somewhere."], 0.3)
	r.person("arc2", "Last Life Louis", Vector3(7, 0.1, 38), 322, ["I have been on my last life since 1983.", "Somebody put in a coin once. The sky said INSERT ANOTHER."], -0.5)
	r.thing("arcade_start", "Start post", "Start the run", Vector3(12, 1.5, 6), Vector3(1.4, 3, 1.4), neon[2], Vector2(1, 1.8))
	r.thing("arcade_top", "High-score terminal", "Enter your name", Vector3(0, 76.5, 0), Vector3(3, 4, 2), neon[0], Vector2(1, 1.8))
	r.light(Vector3(0, 40, 0), Color(0.7, 0.5, 1.0), 90, 1.4)
	r.light(Vector3(0, 80, 0), Color(1.0, 0.6, 0.7), 40, 1.4)
	for p: Vector3 in [Vector3(-48, 28, -46), Vector3(47, 28, -26), Vector3(-29, 28, 14), Vector3(28, 28, 14), Vector3(0, 1.4, -48), Vector3(5, 75.6, -5)]: r.glim(p)


const TUNE := [4, 6, 8, 11, 8]


static func _piano(r: Room) -> void:
	r.bg = Color(0.2, 0.13, 0.12)
	r.amb = Color(0.95, 0.78, 0.6)
	r.amb_e = 0.65
	r.fog = 0.007
	r.entry = Vector3(-62, 0.6, 24)
	var wood := Color(0.48, 0.3, 0.2)
	r.walls(140, 60, 60, wood)
	# Keys along the front: they sink and sound when stood on.
	for i in 16:
		var x := -52.0 + i * 7.0
		var k := i
		var b := r.mover(Vector3(6.6, 2, 20), Color(0.96, 0.94, 0.88), func(_t: float) -> Transform3D: return Transform3D(Basis(), Vector3(x, 1.0, 14)))
		b.set_meta("key", i)
		if i % 7 not in [2, 6]:
			r.box(Vector3(x + 3.5, 3.0, 9), Vector3(3.4, 2.4, 11), Color(0.15, 0.13, 0.15), Room.SOFT, Vector3.ZERO, 0.2)
		var lamp := r.light(Vector3(x, 6, 24), Color(1, 0.7, 0.3), 9, 0.0)
		r.ticks.append(func(t: float, _d: float) -> void:
			var on: bool = not r.done("piano_tune") and TUNE[int(fmod(t, 7.5) / 1.5)] == k and fmod(t, 1.5) < 1.0
			lamp.light_energy = 3.0 if on else 0.0)
	r.set_meta("step", 0)
	r.set_meta("last", -1)
	r.ticks.append(func(_t: float, _d: float) -> void: _keys(r))
	# Hammers behind, striking in a slow scale; strings make a ramp to the lid.
	for i in 9:
		var x := -48.0 + i * 12.0
		r.mover(Vector3(4.5, 12, 4.5), Color(0.9, 0.86, 0.8), func(t: float) -> Transform3D:
			return Transform3D(Basis(), Vector3(x, 6.0 + 9.0 * pow(maxf(0.0, sin(t * 1.3 + i * 0.7)), 3.0), -6)))
		r.box(Vector3(x + 6, 9, -6), Vector3(5, 18, 5), wood.lightened(0.12))
	for i in 10: r.kit.at(Vector3(-54 + i * 12.0, 26, -22), Vector3(-24, 0, 0)).cyl(Vector3.ZERO, 0.25, 58, Color(0.8, 0.68, 0.4), Room.SOFT, 8).home()
	r.box(Vector3(0, 30, -24), Vector3(136, 1.2, 9), wood.lightened(0.2))
	r.box(Vector3(48, 24, -14), Vector3(10, 1, 28), wood.lightened(0.25), Room.SOFT, Vector3(24, 0, 0))
	r.pads.append([AABB(Vector3(44, 0, -24), Vector3(9, 1.5, 8)), 24.0])
	r.kit.box(Vector3(48.5, 0.4, -20), Vector3(8, 0.7, 7), Color(0.75, 0.3, 0.3), Room.SOFT, 0.2)
	r.person("pia1", "Maestro Mote", Vector3(-58, 0.1, 18), 331, ["The hall remembers one tune. Step where the lamps ask you to.", "The hammers mean nothing by it. They are just very committed.", "Someone upstairs plays after dark. Beautifully. We hold on to the walls."], -1.4)
	if r.done("piano_tune"):
		r.thing("piano_heart", "The Heart of the Piano", "Touch", Vector3(0, 33, -24), Vector3(3, 4, 3), Color(1, 0.75, 0.4), Vector2(1, 1.9))
		r.light(Vector3(0, 40, -18), Color(1, 0.8, 0.5), 80, 2.0)
	r.light(Vector3(-40, 40, 10), Color(1, 0.75, 0.5), 80, 1.3)
	r.light(Vector3(40, 40, 10), Color(1, 0.65, 0.5), 80, 1.3)
	for p: Vector3 in [Vector3(-66, 1.2, -26), Vector3(6, 19.5, -6), Vector3(54, 19.5, -6), Vector3(-60, 31.8, -24), Vector3(60, 31.8, -24), Vector3(30, 5.4, 9)]: r.glim(p)


static func _keys(r: Room) -> void:
	var p := Game.me()
	if p == null or p.zone != "piano" or not p.is_on_floor():
		return
	var at := p.global_position - r.position
	var i := int(floorf((at.x + 55.5) / 7.0)) if at.z > 4 and at.z < 24 and at.y > 1.5 and at.y < 2.8 else -1
	if i == r.get_meta("last"):
		return
	r.set_meta("last", i)
	if i < 0 or i > 15:
		return
	var scale_ := [0, 2, 4, 5, 7, 9, 11]
	Sfx.play("bell", p.global_position, 0, 0.5 * pow(2.0, (scale_[i % 7] + 12 * (i / 7)) / 12.0), 40)
	if r.done("piano_tune"):
		return
	var step: int = r.get_meta("step")
	step = step + 1 if TUNE[step] == i else (1 if i == TUNE[0] else 0)
	r.set_meta("step", step)
	if step > 0:
		Events.say("%d of %d notes" % [step, TUNE.size()])
	if step == TUNE.size():
		r.set_meta("step", 0)
		Game.world.interiors.req_tune.rpc_id(1)


static func _vending(r: Room) -> void:
	r.bg = Color(0.75, 0.62, 0.5)
	r.amb = Color(1, 0.9, 0.8)
	r.amb_e = 0.75
	r.entry = Vector3(0, 0.6, 24)
	r.walls(70, 54, 110, Color(0.62, 0.66, 0.7))
	var pk := [Color("d9534a"), Color("4f86c6"), Color("f2b84b"), Color("7fb069"), Color("b57ba6")]
	# Five shelves of snacks, with a town on the fourth.
	for f in 5:
		var y := 14.0 + f * 18.0
		r.box(Vector3(-6 if f % 2 else 6, y, -6), Vector3(56, 1, 40), Color(0.5, 0.53, 0.58))
		for i in 5:
			var x := -24.0 + i * 11.5
			if f == 3:
				_house(r, x, y + 0.5, -18, Vector3(7, 7 + (i % 3) * 1.5, 7), pk[i], (i - 2) * 6, pk[(i + 2) % 5])
			elif (i + f) % 3:
				r.box(Vector3(x, y + 5.0, -14), Vector3(7.5, 9, 3), pk[(i + f) % 5], Room.SOFT, Vector3(8, i * 9, 0), 0.8)
			if f != 3:   # A real wire coil around every packet.
				var ring := []
				for q in 46:
					var a := q * TAU / 12.0
					ring.append([Vector3(x + cos(a) * 4.6, y + 5.2 + sin(a) * 4.6, -22 + q * 0.72), 0.28, 0.28])
				r.kit.home().loft(ring, Color(0.62, 0.65, 0.7), Room.SOFT, 5)
			r.kit.home()
	r.mover(Vector3(7, 0.8, 7), Color("f2b84b"), func(t: float) -> Transform3D: return Transform3D(Basis(), Vector3(-30.5, 0.6 + 45.5 * (1.0 - cos(t * 0.16)), 20)))
	for i in 12: r.box(Vector3(30, 5.0 + i * 7.0, 17 - (i % 2) * 7), Vector3(7, 0.8, 6), pk[i % 5], Room.SOFT, Vector3.ZERO, 0.2)
	for i in 3:
		var y: float = [15.7, 51.7, 87.7][i]
		r.thing("vend:%d" % i, "Dispenser lever", "Pull", Vector3(26 if i % 2 else -26, y, 6), Vector3(1.2, 2.4, 1.2), Color(0.35, 0.8, 0.4) if r.done("vend:%d" % i) else Color(0.85, 0.3, 0.25), Vector2(1, 1.5))
	r.person("vend_mayor", "Mayor Paprika", Vector3(0, 68.6, -8), 341, ["Welcome to Slot B4, founded when a packet got stuck in 1996. We have never looked back. There is a wall there.", "Three levers, three shelves. Pull them all and the machine finally lets go. We would miss it. We would also like windows.", "Population forty. Forty-one if you count the raisin."], 0.0)
	r.person("vend_b", "Postmistress Nib", Vector3(14, 68.6, -9), 342, ["Letters come through the coin slot. Mostly coins.", "I deliver by shoelace."], 0.5)
	r.person("vend_c", "Old Wrapper", Vector3(-15, 68.6, -8), 343, ["In my day the light was on all night. It still is. I am very tired."], -0.4)
	r.light(Vector3(0, 100, 20), Color(1, 0.95, 0.85), 70, 1.5)
	r.light(Vector3(0, 66, 18), Color(1, 0.85, 0.65), 60, 1.5)
	r.light(Vector3(0, 20, 20), Color(1, 0.9, 0.75), 55, 1.3)
	for p: Vector3 in [Vector3(30, 1.2, -22), Vector3(-1, 25.6, -14), Vector3(28, 34, 6), Vector3(-1, 80.2, -18), Vector3(-30, 52, -20), Vector3(12, 88, -22)]: r.glim(p)


static func _pipe(r: Room) -> void:
	r.bg = Color(0.16, 0.24, 0.24)
	r.amb = Color(0.65, 0.88, 0.85)
	r.amb_e = 0.7
	r.fog = 0.005
	r.entry = Vector3(0, 4.6, 92)
	var br := Color(0.62, 0.46, 0.3)
	r.walls(34, 200, 26, br)
	r.water = 2.0 if not r.done("valve:2") else 0.4
	r.flow = Vector3(0, 0, -7) if not (r.done("valve:0") and r.done("valve:1") and r.done("valve:2")) else Vector3.ZERO
	r.slab(0, 0, 92, Vector3(20, 4, 12), Color(0.45, 0.5, 0.48))
	for i in 11:
		r.kit.at(Vector3(0, 13, 85 - i * 18), Vector3(90, 0, 0)).lathe(Vector3.ZERO, [Vector2(17.4, -1), Vector2(16.0, -1), Vector2(16.0, 1), Vector2(17.4, 1)], br.lightened(0.15), Room.SOFT, 28).home()
	for i in 14:
		var s := -1.0 if i % 2 else 1.0
		r.boulder(Vector3(s * r.rng.randf_range(4, 12), 1.2, 74 - i * 12.0), Vector3(3.6, 2.6, 3.0), Color(0.5, 0.62, 0.45))
	# Three side ledges with valves, with drips and jets on the way.
	for i in 3:
		var z := 44.0 - i * 62.0
		var s := -1.0 if i % 2 else 1.0
		r.box(Vector3(s * 12.5, 9 + i * 2, z), Vector3(9, 1, 14), Color(0.45, 0.5, 0.48))
		for q in 4: r.box(Vector3(s * (4.0 + q * 1.5), 3.2 + q * (1.6 + i * 0.5), z + 13 - q * 2.4), Vector3(4, 0.8, 4), Color(0.5, 0.42, 0.34), Room.SOFT, Vector3.ZERO, 0.15)
		var on := r.done("valve:%d" % i)
		var vc := Color(0.4, 0.75, 0.45) if on else Color(0.85, 0.32, 0.25)
		r.kit.at(Vector3(s * 14.6, 12.4 + i * 2, z), Vector3(0, 0, 90)).cyl(Vector3.ZERO, 0.4, 3, br).lathe(Vector3(0, s * 1.4, 0), [Vector2(1.9, -0.25), Vector2(2.3, 0), Vector2(1.9, 0.25), Vector2(1.7, 0)], vc, Vector2(1, 1.3), 20).home()
		r.thing("valve:%d" % i, "Valve %s" % ["one", "two", "three"][i], "Turn", Vector3(s * 13.4, 12.4 + i * 2, z), Vector3(3, 4.6, 4.6))
		if not on:
			r.winds.append([AABB(Vector3(-17, 0, z - 22), Vector3(34, 14, 7)), func(t: float) -> Vector3: return Vector3(-s * 34, 6, 0) if fmod(t + i * 1.7, 5.0) > 3.2 else Vector3.ZERO])
			r.kit.at(Vector3(s * 16, 5, z - 18), Vector3(0, 0, 90)).cyl(Vector3.ZERO, 1.6, 2, Color(0.35, 0.5, 0.55)).home()
	r.person("pipe1", "Stopcock Stan", Vector3(5, 4.1, 92), 351, ["Somebody should call someone. I called. I am the someone.", "Three valves. Left, right, then the rude one.", "Do not drink the river. It has been to a lot of baths."], 0.9)
	r.person("pipe2", "Limescale Lil", Vector3(-6, 0.6 if r.done("valve:2") else 2.2, -92), 352, ["I have been here since the building went up. I am most of the building now.", "Quiet, is it not. Just the drip. Then the other drip."], 3.0)
	r.slab(-6, 0, -92, Vector3(9, 2.0, 9), Color(0.5, 0.62, 0.45))
	for i in 5: r.light(Vector3(0, 20, 80 - i * 40), Color(0.7, 0.95, 0.88), 40, 1.2)
	if not r._head:
		var w := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(34, 200)
		pm.subdivide_depth = 60
		pm.subdivide_width = 10
		w.mesh = pm
		w.material_override = Mats.sh("water", {"flow": 1.4})
		w.position.y = r.water
		r.add_child(w)
	for p: Vector3 in [Vector3(12.5, 10.6, 39), Vector3(-12.5, 12.6, -23), Vector3(12.5, 14.6, -85), Vector3(-10, 3.4, 10), Vector3(0, 3.0, -60), Vector3(8, 3.2, -95)]: r.glim(p)


static func _cake(r: Room) -> void:
	r.bg = Color(0.8, 0.62, 0.5)
	r.amb = Color(1, 0.93, 0.86)
	r.amb_e = 0.6
	r.entry = Vector3(0, 0.6, 28)
	var sponge := Color(0.86, 0.64, 0.36)
	var ic := Color(0.99, 0.95, 0.92)
	var jam := Color(0.85, 0.3, 0.38)
	r.walls(70, 66, 34, sponge)
	for s: int in [-1, 1]:
		r.box(Vector3(s * 24, 8, 4), Vector3(22, 16, 2), sponge.lightened(0.1))
		r.box(Vector3(s * 24, 16.6, -14), Vector3(22, 1.2, 36), jam)
	for i in 8: r.pillar(Vector3(-28 + i * 8, 0, -30), 1.4, 34, ic, Room.SOFT, 1.1)
	# A one-bedroom sponge: bed of marshmallow, bath of custard, a study.
	r.slab(-22, 0, -20, Vector3(10, 2.6, 7), ic)
	r.box(Vector3(-26, 3.3, -20), Vector3(2.6, 1.6, 5), Color(0.98, 0.8, 0.85), Room.SOFT, Vector3.ZERO, 0.6)
	r.slab(20, 0, -18, Vector3(8, 1.4, 5), Color(0.55, 0.35, 0.25))
	r.slab(20, 1.4, -20, Vector3(8, 6, 1), Color(0.45, 0.28, 0.2))
	for i in 9: r.kit.home().box(Vector3(16.8 + i * 0.8, 3.0, -19.3), Vector3(0.6, 2.2, 1.0), Color.from_hsv(i * 0.11, 0.45, 0.8), Room.SOFT, 0.08)
	for i in 8: r.slab(26 - i * 4.0, 0, 16 - i * 0.6, Vector3(4, 2.0 + i * 2.0, 6), ic)
	r.box(Vector3(-20, 17.0, 14), Vector3(26, 1, 14), ic)
	r.slab(0, 0, 2, Vector3(8, 1.8, 5), Color(0.55, 0.35, 0.25))
	r.pillar(Vector3(0, 1.8, 2), 1.0, 1.6, ic)
	for i in 5: r.pillar(Vector3(-28 + i * 14, 0, 31), 0.8, 9, [jam, Color(0.5, 0.7, 0.85)][i % 2])
	r.person("fennimore", "Fennimore Crumb", Vector3(-3, 0.1, -4), 361, ["Oh. Is it the wedding already? I thought cakes were ornamental.", "The rent is very reasonable. I eat it.", "The second tier is quieter than the first. The top has two plastic people on it who never leave."], 0.0)
	r.thing("cake_letter", "An eviction notice", "Read", Vector3(0, 4.0, 2), Vector3(1.6, 1.2, 1.2), Color(0.98, 0.97, 0.9))
	r.light(Vector3(0, 28, 6), Color(1, 0.86, 0.66), 60, 1.6)
	for p: Vector3 in [Vector3(-22, 4.2, -20), Vector3(20, 9.0, -20), Vector3(-30, 19, 16), Vector3(28, 18.8, -28), Vector3(-28, 18.8, -28), Vector3(30, 1.2, 28)]: r.glim(p)


static func _suitcase(r: Room) -> void:
	r.bg = Color(0.42, 0.3, 0.36)
	r.amb = Color(1.0, 0.85, 0.8)
	r.amb_e = 0.7
	r.fog = 0.005
	r.entry = Vector3(0, 0.6, 52)
	r.walls(150, 112, 56, Color(0.62, 0.36, 0.32))
	for i in 38: r.kit.home().box(Vector3(-74 + i * 4, 56.0, 0), Vector3(2.2, 0.8, 5), Color(0.8, 0.68, 0.4), Room.SOFT, 0.2)
	# A stolen street, folded between the socks.
	for i in 10:
		var x := -58.0 + (i % 5) * 28.0
		var z := -34.0 + (i / 5) * 42.0
		_house(r, x, -0.5, z, Vector3(13, 13 + (i * 7 % 4) * 3.0, 12), [Color("d98a6a"), Color("e3b98c"), Color("c97b72"), Color("e8c9a0")][i % 4], (i * 37 % 21) - 10 + (180 if i >= 5 else 0))
	for i in 7:
		r.boulder(Vector3(-66 + i * 21, 0, -50 + (i % 3) * 5), Vector3(11, 8, 9), [Color("7088c0"), Color("d8c8a0"), Color("6aa38a")][i % 3])
	r.box(Vector3(0, 26, -38), Vector3(70, 1.6, 12), Color(0.93, 0.9, 0.84), Room.SOFT, Vector3(0, 0, 8), 0.3)
	r.pads.append([AABB(Vector3(-6, 0, -10), Vector3(12, 1.8, 10)), 22.0])
	r.slab(0, 0, -5, Vector3(11, 1.0, 9), Color(0.95, 0.75, 0.8))
	for i in 9: r.box(Vector3(-68, 5 + i * 4.5, 40 - i * 6), Vector3(9, 1, 7), Color(0.5, 0.36, 0.28), Room.SOFT, Vector3.ZERO, 0.2)
	for i in 3:
		var p: Vector3 = [Vector3(-68, 45, -14), Vector3(32, 34, -38), Vector3(68, 3, 44)][i]
		r.box(p - Vector3.UP * 2.6, Vector3(9, 1, 9), Color(0.8, 0.68, 0.4))
		r.thing("latch:%d" % i, "Suitcase latch", "Undo", p, Vector3(3, 4, 3), Color(0.45, 0.8, 0.5) if r.done("latch:%d" % i) else Color(0.95, 0.75, 0.3), Vector2(1, 1.5))
	r.person("case1", "Mrs. Dollop", Vector3(8, 0.1, 30), 371, ["One moment I was watering the step. Then the sky zipped shut.", "Three latches. Undo them and somebody will have to put us back. In order, please.", "It is dark, but we are saving a fortune on curtains."], 0.0)
	r.person("case2", "Constable Hem", Vector3(-12, 0.1, 34), 372, ["This is highly irregular. It is also my beat, so I am still on duty.", "I have cautioned the socks."], 0.6)
	r.light(Vector3(-35, 46, 10), Color(1, 0.8, 0.6), 80, 1.5)
	r.light(Vector3(35, 46, 10), Color(1, 0.75, 0.65), 80, 1.5)
	for p: Vector3 in [Vector3(-58, 24, -34), Vector3(26, 24, -34), Vector3(0, 30, -38), Vector3(-66, 9.5, -50), Vector3(54, 25, 8), Vector3(72, 1.2, 10)]: r.glim(p)


static func _lock(r: Room) -> void:
	r.bg = Color(0.24, 0.2, 0.16)
	r.amb = Color(1, 0.88, 0.65)
	r.amb_e = 0.6
	r.fog = 0.008
	r.entry = Vector3(-60, 0.6, 0)
	var br := Color(0.78, 0.6, 0.32)
	r.walls(136, 30, 60, br * Color(0.7, 0.7, 0.7))
	for i in 5:
		var x := -42.0 + i * 21.0
		var sp: float = [0.7, 0.9, 1.1, 1.3, 0.6][i]
		# Pins rise and fall; ride each one up to the next ledge.
		r.mover(Vector3(9, 26, 9), br, func(t: float) -> Transform3D: return Transform3D(Basis(), Vector3(x, -12.0 + i * 7.5 + 4.5 * (1.0 - cos(t * sp + i)), 0)), Room.SOFT, "cyl")
		r.box(Vector3(x + 10.5, 4.0 + i * 7.5, 0), Vector3(11, 8.0 + i * 15.0 if i < 1 else 1.4, 14), br.darkened(0.25), Room.SOFT, Vector3.ZERO, 0.2)
		r.mover(Vector3(7.5, 12, 7.5), Color(0.6, 0.62, 0.66), func(t: float) -> Transform3D: return Transform3D(Basis(), Vector3(x, 26.0 + i * 7.5 + 5.0 * (1.0 - cos(t * sp + i)), 0)), Room.SOFT, "cyl")
	for i in 4: r.kit.at(Vector3(-50 + i * 30, 40, -13), Vector3(90, 0, 0)).lathe(Vector3.ZERO, [Vector2(4, -0.8), Vector2(8, -0.8), Vector2(8, 0.8), Vector2(4, 0.8)], br.lightened(0.1), Room.SOFT, 18).home()
	r.person("lock1", "Tumbler", Vector3(-56, 0.1, 6), 381, ["Five pins. Four are polite.", "Ride them up. When you reach the end, turn the bolt. That is all a key ever does, really.", "The manager lost the key in March. We have had a lovely quiet spring."], 2.0)
	r.thing("lock_bolt", "The bolt", "Turn", Vector3(60, 40, 0), Vector3(4, 5, 8), Color(0.45, 0.8, 0.5) if r.done("lock_bolt") else Color(0.95, 0.75, 0.3), Vector2(1, 1.4))
	r.box(Vector3(60, 36, 0), Vector3(16, 1.4, 16), br.darkened(0.25))
	r.light(Vector3(-40, 30, 8), Color(1, 0.85, 0.6), 60, 1.6)
	r.light(Vector3(30, 50, 8), Color(1, 0.85, 0.6), 60, 1.6)
	for p: Vector3 in [Vector3(-64, 1.2, -12), Vector3(-10.5, 13.6, 5), Vector3(10.5, 21.0, -5), Vector3(31.5, 28.6, 5), Vector3(66, 38, -6), Vector3(62, 1.2, 10)]: r.glim(p)


static func _shoebox(r: Room) -> void:
	r.bg = Color(0.75, 0.64, 0.52)
	r.amb = Color(1, 0.93, 0.84)
	r.amb_e = 0.75
	r.fog = 0.002
	r.entry = Vector3(0, 0.6, 24)
	var card := Color(0.78, 0.62, 0.45)
	r.walls(84, 54, 32, card, Room.SOFT, false)
	r.box(Vector3(0, 32.5, -21), Vector3(88, 1, 12), card.lightened(0.1))
	r.box(Vector3(0, 0.05, 0), Vector3(40, 0.1, 26), Color("c97b72"))
	# Tissue-paper mezzanine, a postage stamp, a fairy light.
	r.box(Vector3(-30, 12, -8), Vector3(22, 0.8, 34), Color(0.95, 0.93, 0.88))
	for i in 9: r.box(Vector3(-17 + i * 0.1, 0.65 + i * 1.3, 24 - i * 2.8), Vector3(6, 0.6, 3), card.darkened(0.15))
	r.box(Vector3(-20, 6, 9), Vector3(0.6, 11.8, 0.6), card.darkened(0.3))
	r.kit.home().box(Vector3(10, 14, -26.8), Vector3(12, 14, 0.2), Color(0.55, 0.7, 0.78)).box(Vector3(10, 14, -26.6), Vector3(8, 10, 0.2), Color(0.9, 0.85, 0.7))
	for i in 8:
		var c := Color.from_hsv(0.08 + 0.1 * (i % 3), 0.45, 1.0)
		r.kit.ball(Vector3(-36 + i * 10.3, 27 + sin(i * 1.9), -24), Vector3.ONE * 0.8, c, Vector2(1, 2.1), 12)
	r.light(Vector3(0, 26, -14), Color(1, 0.82, 0.6), 70, 1.6)
	r.light(Vector3(-30, 20, 0), Color(1, 0.8, 0.65), 40, 1.0)
	r.thing("shoebox_bell", "Delivery bell", "Ring", Vector3(16, 1.6, 20), Vector3(1.4, 1.4, 1.4), Color(0.95, 0.78, 0.35), Vector2(1, 1.3))
	r.slab(16, 0, 20, Vector3(2, 0.9, 2), card.darkened(0.3))
	r.person("keeper", "Miss Lidd", Vector3(-6, 0.1, 18), 391, ["Welcome home. Shrink something you love, pocket it, and put it down in here. It will stay.", "If you ever bring a pizzeria, ring the bell. They still deliver.", "The lid stays off. I like the weather."], 0.0)
	for p: Vector3 in [Vector3(-38, 13.6, -22), Vector3(38, 1.2, -22), Vector3(10, 22.2, -25.8)]: r.glim(p)


static func _shelf(r: Room) -> void:
	r.bg = Color(0.98, 0.78, 0.56)
	r.amb = Color(0.98, 0.84, 0.74)
	r.amb_e = 0.65
	r.fog = 0.0009
	r.entry = Vector3(20, 6.5, 74)
	var wood := Color(0.6, 0.42, 0.3)
	r.box(Vector3(0, -4, 0), Vector3(420, 8, 190), wood)
	# The city, in its tray.
	r.box(Vector3(0, 1.0, 0), Vector3(128, 2, 128), Color(0.42, 0.5, 0.46))
	for s: int in [-1, 1]:
		r.box(Vector3(s * 65, 2.6, 0), Vector3(2, 5.2, 132), Color(0.85, 0.7, 0.45))
		r.box(Vector3(0, 2.6, s * 65), Vector3(128, 5.2, 2), Color(0.85, 0.7, 0.45))
	var bl: Array = []
	for c: Vector2i in Game.world.city.gen.chunks:
		for sp: Dictionary in Game.world.city.gen.chunks[c]:
			if PropDefs.is_building(sp.kind):
				bl.append(sp)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.instance_count = bl.size()
	if not r._head:
		mm.mesh = MeshKit.new().box(Vector3.ZERO, Vector3.ONE, Color(1, 1, 1, 0), Room.SOFT, 0.04).mesh()
	for i in bl.size():
		var d: Vector3 = bl[i].dims * 0.05
		var o: Vector3 = bl[i].xf.origin * 0.05
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(d), Vector3(o.x, 2.0 + d.y * 0.5, o.z)))
		mm.set_instance_custom_data(i, Color.from_hsv(fmod(bl[i].v * 0.07, 1.0), 0.25, 0.85))
		if d.y > 1.5:
			var sh := BoxShape3D.new()
			sh.size = d
			r._hit(sh, Transform3D(Basis(), Vector3(o.x, 2.0 + d.y * 0.5, o.z)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	r.add_child(mi)
	r.kit.home().box(Vector3(0, 2.1, 56), Vector3(120, 0.2, 14), Color(0.35, 0.6, 0.72))
	# Shelf neighbours: books, a mug, a plant pot, a ball of string to climb.
	for i in 6: r.slab(-100 - i * 15.0, 0, -40, Vector3(13, 84 + (i * 37 % 5) * 8.0, 70), Color.from_hsv(i * 0.17, 0.4, 0.7), Room.SOFT, 0.0)
	r.pillar(Vector3(125, 0, -30), 24, 52, Color(0.9, 0.86, 0.78))
	r.kit.at(Vector3(152, 27, -30), Vector3(90, 0, 0)).lathe(Vector3.ZERO, [Vector2(10, -2), Vector2(14, -2), Vector2(14, 2), Vector2(10, 2)], Color(0.9, 0.86, 0.78), Room.SOFT, 24).home()
	for i in 8: r.slab(96 + i * 6.0, 0, 38 - i * 3.0, Vector3(9, 3 + i * 5.6, 9), Color.from_hsv(0.1 + i * 0.02, 0.5, 0.8))
	r.boulder(Vector3(-86, 14, 50), Vector3(15, 15, 15), Color("c97b72"))
	r.slab(20, 0, 78, Vector3(16, 6, 10), Color(0.95, 0.93, 0.85))
	r.box(Vector3(0, 90, -96), Vector3(420, 200, 2), Color(0.88, 0.76, 0.62))
	# The room beyond: a window onto a much larger city, with its own shelf-dust in the light.
	r.kit.home().box(Vector3(60, 120, 620), Vector3(640, 520, 6), Color(0.99, 0.86, 0.66), Vector2(1, 1.5))
	for i in 34:
		var h := 90.0 + (i * 53 % 17) * 15.0
		r.kit.box(Vector3(-250 + i * 19.0, -140 + h * 0.5, 600 - (i % 3) * 8), Vector3(20, h, 6), Color(0.62, 0.55, 0.6).lerp(Color(0.95, 0.75, 0.6), (i % 3) * 0.3), Vector2(1, 1.1))
	for x: float in [-262.0, 60.0, 382.0]: r.kit.box(Vector3(x, 120, 590), Vector3(18, 540, 10), wood)
	r.kit.box(Vector3(0, -330, 260), Vector3(1100, 10, 800), Color(0.7, 0.5, 0.4))
	r.kit.box(Vector3(-240, -200, 330), Vector3(220, 260, 200), Color(0.45, 0.55, 0.5), Room.SOFT, 30)
	# The Keeper of the shelf, asleep in an armchair.
	var f := Figure.new().build({"skin": Color("d8a888"), "coat": Color("6aa38a"), "trousers": Color("5a6270"), "hair": Color(0.9, 0.9, 0.88), "hat": 3, "belly": 1.25, "scarf": Color("e0b060")})
	f.position = Vector3(-240, -230, 250)
	f.rotation.y = PI * 0.92
	f.scale = Vector3.ONE * 150.0
	r.add_child(f)
	r.ticks.append(func(t: float, d: float) -> void:
		f.animate(d, 0.0, "sit", t * 0.25, -0.35)
		f.head.rotation.x = -0.35 + 0.04 * sin(t * 0.5))
	r.kit.box(Vector3(20, 9.5, 82.6), Vector3(13, 7, 0.4), Color(0.8, 0.68, 0.4))
	r.thing("shelf_label", "A small brass label", "Read", Vector3(20, 9, 82), Vector3(13, 6, 1))
	r.thing("shelf_wake", "A spoon against the mug", "Ring", Vector3(104, 5, -6), Vector3(4, 10, 4), Color(0.75, 0.77, 0.8))
	for p: Vector3 in [Vector3(-86, 31, 50), Vector3(125, 54, -30), Vector3(138, 46, 17), Vector3(0, 8, 0)]: r.glim(p)
