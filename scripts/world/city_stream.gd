class_name CityStream
extends Node3D
## Streams chunks around every player. Dormant props are MultiMesh instances and shapes on one StaticBody3D per chunk,
## so tens of thousands of stealable things cost almost nothing until somebody touches one.

signal ready_all

const SMALL := 1500          ## mm; smaller props fade out early.

var gen: CityGen
var loaded := {}             ## Vector2i -> Node3D chunk (see _commit)
var pending := {}            ## Vector2i -> WorkerThreadPool task id
var results: Array = []
var lock := Mutex.new()
var sky_mm: MultiMesh
var sky_index := {}          ## building id -> instance index
var sky_xf := {}
var water: MeshInstance3D
var lights: Array[SpotLight3D] = []
var _lt := 0.0
var _t := 0.0
var _gen_task := -1


func _ready() -> void:
	gen = CityGen.new(Game.seed_value)
	Mats.prop(); Mats.sh("facade"); Mats.sh("ground"); Mats.noise()
	_gen_task = WorkerThreadPool.add_task(gen.generate_all)


func _process(d: float) -> void:
	if _gen_task >= 0:
		if WorkerThreadPool.is_task_completed(_gen_task):
			WorkerThreadPool.wait_for_task_completion(_gen_task)
			_gen_task = -1
			_skyline()
			_static_world()
			ready_all.emit()
		return
	_t -= d
	if _t <= 0.0:
		_t = 0.2
		_want()
	_lamplight(d)
	lock.lock()
	var job: Variant = results.pop_front() if not results.is_empty() else null
	lock.unlock()
	if job != null:
		_commit(job)


## A small pool of real lights follows the player and sits in the nearest lampposts after dark.
func _lamplight(d: float) -> void:
	var p := Game.me()
	if DisplayServer.get_name() == "headless" or p == null:
		return
	if lights.is_empty():
		for i: int in [6, 12, 18, 28][Settings.q()]:
			var l := SpotLight3D.new()
			l.rotation.x = -PI / 2
			l.spot_angle = 62.0
			l.spot_range = 13.0
			l.spot_attenuation = 0.8
			l.light_color = Color(1.0, 0.72, 0.42)
			l.shadow_enabled = i < Settings.q() * 2
			l.light_volumetric_fog_energy = 2.0
			l.distance_fade_enabled = true
			l.distance_fade_begin = 90.0
			add_child(l)
			lights.append(l)
	var night := 1.0 - smoothstep(18.3, 19.6, Game.hour()) if Game.hour() > 12.0 else smoothstep(5.8, 7.0, Game.hour())
	for l in lights:
		l.light_energy = 7.0 * (1.0 - night)
		l.visible = l.light_energy > 0.05 and l.has_meta("on")
	_lt -= d
	if _lt > 0.0:
		return
	_lt = 0.4
	var cp := get_viewport().get_camera_3d().global_position if get_viewport().get_camera_3d() else p.global_position
	var near := []
	var c := CityGen.chunk_of(cp)
	for x in range(-1, 2):
		for z in range(-1, 2):
			for sp: Dictionary in gen.chunks.get(c + Vector2i(x, z), []):
				if sp.kind == "lamp" and not Game.world.props.over.has(sp.id):
					near.append([sp.xf.origin.distance_squared_to(cp), sp.xf])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in lights.size():
		if i < near.size():
			var xf: Transform3D = near[i][1]
			lights[i].position = xf * Vector3(0, 2.8, -0.62)
			lights[i].set_meta("on", true)
		else:
			lights[i].remove_meta("on")


func _exit_tree() -> void:
	if _gen_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_gen_task)
	for c: Vector2i in pending:
		WorkerThreadPool.wait_for_task_completion(pending[c])


## Chunks each player needs. Bigger players see further.
func _want() -> void:
	var need := {}
	for p: Player in Game.world.players.all():
		var pos := p.city_pos()
		var r := 2
		if p.is_local and DisplayServer.get_name() != "headless":
			r = [2, 3, 4, 5][Settings.q()] + (1 if p.sc() > 6.0 else 0)
			if p.sc() < 0.2:
				r = 2
		var c := CityGen.chunk_of(pos)
		for x in range(-r, r + 1):
			for z in range(-r, r + 1):
				var cc := c + Vector2i(x, z)
				if CityGen.in_city(cc) and x * x + z * z <= (r + 0.5) * (r + 0.5):
					need[cc] = mini(need.get(cc, 999), x * x + z * z)
	for c: Vector2i in loaded.keys():
		if not need.has(c):
			_unload(c)
	var order := need.keys()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return need[a] < need[b])
	for c: Vector2i in order:
		if pending.size() >= 3:
			break
		if not loaded.has(c) and not pending.has(c):
			pending[c] = WorkerThreadPool.add_task(_build.bind(c))


func is_loaded_at(p: Vector3) -> bool:
	var c := CityGen.chunk_of(p)
	return loaded.has(c) or not CityGen.in_city(c)


## Worker thread: heavy mesh building only. Touches no shared caches.
func _build(c: Vector2i) -> void:
	var meshes := {}
	if DisplayServer.get_name() != "headless":
		for sp: Dictionary in gen.chunks[c]:
			if PropDefs.is_building(sp.kind):
				meshes[sp.id] = Buildings.build(sp.kind, sp.v, sp.dims)
	lock.lock()
	results.append({"c": c, "meshes": meshes})
	lock.unlock()


func _commit(job: Dictionary) -> void:
	var c: Vector2i = job.c
	WorkerThreadPool.wait_for_task_completion(pending[c])
	pending.erase(c)
	var n := Node3D.new()
	n.position = Vector3(c.x, 0, c.y) * CityGen.CHUNK
	var specs: Array = gen.chunks[c]
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.set_meta("chunk", c)
	n.add_child(body)
	var info := {"node": n, "body": body, "shape": {}, "ids": [], "mm": {}, "vis": {}, "cast": {}, "cast_mm": null, "cast_xf": []}
	add_child(n)
	_ground(n, body, c, info)
	var groups := {}
	var cast := []
	for sp: Dictionary in specs:
		var s := PropDefs.scale_of(sp)
		var local: Transform3D = sp.xf
		local.origin -= n.position
		var sh := PropDefs.shape(sp.kind, sp.dims, s)
		if sp.kind == "station":
			_station_shapes(body, info, sp, local)
		else:
			info.shape[sp.id] = [_shape(body, info, sp.id, sh, local)]
		if PropDefs.is_building(sp.kind):
			var mi := MeshInstance3D.new()
			mi.mesh = job.meshes.get(sp.id)
			mi.transform = local
			n.add_child(mi)
			info.vis[sp.id] = mi
			if mi.mesh and mi.mesh.has_meta("boxes"):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				info.cast[sp.id] = []
				for b: AABB in mi.mesh.get_meta("boxes"):
					info.cast[sp.id].append(cast.size())
					cast.append(local * Transform3D(Basis.from_scale(b.size), b.get_center()))
			if sp.kind == "building" and sp.dims.y > 10.0 and DisplayServer.get_name() != "headless":
				var oc := OccluderInstance3D.new()
				var bo := BoxOccluder3D.new()
				bo.size = sp.dims * Vector3(0.62, 0.9, 0.62)
				oc.occluder = bo
				mi.add_child(oc)
		else:
			var key: String = sp.kind + (str(sp.v % 5) if sp.kind == "billboard" else "")
			if not groups.has(key):
				groups[key] = []
			groups[key].append(sp)
	if DisplayServer.get_name() != "headless":
		_casters(n, info, cast)
		for key: String in groups:
			_multimesh(n, info, groups[key])
		Dressing.add(n, c, CityGen.district(c))
	loaded[c] = info
	for sp: Dictionary in specs:
		if Game.world.props.over.has(sp.id):
			hide_dormant(sp.id)
	_sky_visible(c, false)


static var _cube: BoxMesh


## One draw for the shadows of a whole block, however fancy its facades are.
func _casters(n: Node3D, info: Dictionary, cast: Array) -> void:
	if cast.is_empty():
		return
	if _cube == null:
		_cube = BoxMesh.new()
		_cube.size = Vector3.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _cube
	mm.instance_count = cast.size()
	for i in cast.size():
		mm.set_instance_transform(i, cast[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	n.add_child(mi)
	info.cast_mm = mm
	info.cast_xf = cast


func _shape(body: StaticBody3D, info: Dictionary, id: int, sh: Shape3D, xf: Transform3D) -> int:
	PhysicsServer3D.body_add_shape(body.get_rid(), sh.get_rid(), xf)
	info.ids.append(id)
	info[str(info.ids.size())] = sh  # Keep the resource alive while the body uses its RID.
	return info.ids.size() - 1


func _station_shapes(body: StaticBody3D, info: Dictionary, sp: Dictionary, local: Transform3D) -> void:
	var a := []
	var ramp := BoxShape3D.new()
	ramp.size = Vector3(2.4, 0.3, 18.6)
	a.append(_shape(body, info, sp.id, ramp, local * Transform3D(Basis(Vector3.RIGHT, atan2(7.0, 16.8)), Vector3(-4.0, -1.1, 2.6))))
	var top := BoxShape3D.new()
	top.size = Vector3(12, 0.5, 24)
	var hole := BoxShape3D.new()
	hole.size = Vector3(9.2, 0.5, 24)
	a.append(_shape(body, info, sp.id, hole, local * Transform3D(Basis(), Vector3(1.4, 2.5, 0))))
	var strip := BoxShape3D.new()
	strip.size = Vector3(2.8, 0.5, 6)
	a.append(_shape(body, info, sp.id, strip, local * Transform3D(Basis(), Vector3(-4.6, 2.5, -9))))
	var kiosk := BoxShape3D.new()
	kiosk.size = Vector3(4, 3.2, 8)
	a.append(_shape(body, info, sp.id, kiosk, local * Transform3D(Basis(), Vector3(2.5, -2.9, 0))))
	info.shape[sp.id] = a


func _multimesh(n: Node3D, info: Dictionary, sps: Array) -> void:
	var kind: String = sps[0].kind
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = PropDefs.mesh(kind, sps[0].v, sps[0].dims)
	mm.instance_count = sps.size()
	var biggest := 0
	for i in sps.size():
		var sp: Dictionary = sps[i]
		var xf: Transform3D = sp.xf
		xf.origin -= n.position
		mm.set_instance_transform(i, xf.scaled_local(Vector3.ONE * (PropDefs.scale_of(sp))))
		mm.set_instance_custom_data(i, PropDefs.tint_of(kind, sp.v))
		info.mm[sp.id] = [mm, i]
		biggest = maxi(biggest, sp.size)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.set_meta("kind", kind)
	if biggest < SMALL:
		mi.visibility_range_end = clampf(biggest * 0.12, 25.0, 130.0) * [0.7, 1.0, 1.4, 2.0][Settings.q()]
		mi.visibility_range_end_margin = 6.0
	if biggest < 700:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)


static var _plane := {}


func _slab(n: Node3D, size: Vector3, pos: Vector3, kind: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not _plane.has(size):
		var bm := BoxMesh.new()
		bm.size = size
		_plane[size] = bm
	var mi := MeshInstance3D.new()
	mi.mesh = _plane[size]
	mi.material_override = Mats.sh("ground")
	mi.position = pos
	mi.set_instance_shader_parameter("kind", kind)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)


func _ground(n: Node3D, body: StaticBody3D, c: Vector2i, info: Dictionary) -> void:
	if CityGen.is_sea(c):
		var bed := BoxShape3D.new()
		bed.size = Vector3(100, 2, 100)
		_shape(body, info, 0, bed, Transform3D(Basis(), Vector3(50, -13, 50)))
		_slab(n, bed.size, Vector3(50, -13, 50), 2.0)
		if c.y == CityGen.SEA_Z and absi(c.x) % 3 == 0:
			var pier := BoxShape3D.new()
			pier.size = Vector3(10, 14, 76)
			_shape(body, info, 0, pier, Transform3D(Basis(), Vector3(50, -7, 38)))
			_slab(n, pier.size, Vector3(50, -7, 38), 3.0)
		return
	var g := BoxShape3D.new()
	g.size = Vector3(100, 12, 100)
	_shape(body, info, 0, g, Transform3D(Basis(), Vector3(50, -6, 50)))
	_slab(n, g.size, Vector3(50, -6, 50), 0.0)
	var k := BoxShape3D.new()
	k.size = Vector3(86, CityGen.KERB + 0.4, 86)
	_shape(body, info, 0, k, Transform3D(Basis(), Vector3(57, CityGen.KERB / 2 - 0.2, 57)))
	_slab(n, k.size, Vector3(57, CityGen.KERB / 2 - 0.2, 57), 1.0)
	if c in CityGen.PARKS:
		_slab(n, Vector3(78, 0.1, 78), Vector3(57, CityGen.KERB - 0.03, 57), 2.0)
	elif c == CityGen.PLAZA:
		_slab(n, Vector3(76, 0.1, 76), Vector3(57, CityGen.KERB - 0.03, 57), 3.0)


func _unload(c: Vector2i) -> void:
	loaded[c].node.queue_free()
	for id: int in loaded[c].vis:
		var sp := gen.spec(id)
		PropDefs.forget(sp.kind, sp.v, sp.dims)
	loaded.erase(c)
	_sky_visible(c, true)


## A dormant prop became a real object (or was moved): remove its instance and collision.
func hide_dormant(id: int) -> void:
	_sky_show(id, false)
	var info: Variant = loaded.get(CityGen.id_chunk(id))
	if info == null:
		return
	for i: int in info.shape.get(id, []):
		PhysicsServer3D.body_set_shape_disabled(info.body.get_rid(), i, true)
	if info.mm.has(id):
		var a: Array = info.mm[id]
		(a[0] as MultiMesh).set_instance_transform(a[1], Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
	if info.vis.has(id):
		(info.vis[id] as Node3D).visible = false
	for i: int in info.cast.get(id, []):
		if info.cast_mm: info.cast_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))


## Undo hide_dormant for something that never really left (a startled pigeon coming home).
func show_dormant(id: int) -> void:
	var info: Variant = loaded.get(CityGen.id_chunk(id))
	if Game.world.props.over.has(id):
		return
	if info == null:
		_sky_show(id, true)
		return
	if info.vis.has(id):
		(info.vis[id] as Node3D).visible = true
	for i: int in info.cast.get(id, []):
		if info.cast_mm: info.cast_mm.set_instance_transform(i, info.cast_xf[i])
	for i: int in info.shape.get(id, []):
		PhysicsServer3D.body_set_shape_disabled(info.body.get_rid(), i, false)
	if info.mm.has(id):
		var a: Array = info.mm[id]
		var xf: Transform3D = Game.world.props.spec(id).xf
		xf.origin -= Vector3(CityGen.id_chunk(id).x, 0, CityGen.id_chunk(id).y) * CityGen.CHUNK
		(a[0] as MultiMesh).set_instance_transform(a[1], xf.scaled_local(Vector3.ONE * PropDefs.scale_of(Game.world.props.spec(id))))


## Prop id under a raycast hit on a chunk body.
func id_from_shape(body: Object, shape: int) -> int:
	if not body.has_meta("chunk"):
		return 0
	var info: Variant = loaded.get(body.get_meta("chunk"))
	return info.ids[shape] if info != null and shape < info.ids.size() else 0


func highlight(id: int, on: float) -> void:
	var info: Variant = loaded.get(CityGen.id_chunk(id))
	if info != null and info.vis.has(id):
		(info.vis[id] as MeshInstance3D).set_instance_shader_parameter("highlight", on)


## Dormant props whose centre is inside a world box.
func dormant_in(box: AABB, limit := 40) -> Array[int]:
	var out: Array[int] = []
	var a := CityGen.chunk_of(box.position)
	var b := CityGen.chunk_of(box.end)
	for x in range(a.x, b.x + 1):
		for z in range(a.y, b.y + 1):
			for sp: Dictionary in gen.chunks.get(Vector2i(x, z), []):
				if box.has_point(sp.xf.origin) and not Game.world.props.over.has(sp.id):
					out.append(sp.id)
					if out.size() >= limit:
						return out
	return out


func _skyline() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var all: Array = []
	for c: Vector2i in gen.chunks:
		for sp: Dictionary in gen.chunks[c]:
			if PropDefs.is_building(sp.kind) and sp.kind != "station":
				all.append(sp)
	sky_mm = MultiMesh.new()
	sky_mm.transform_format = MultiMesh.TRANSFORM_3D
	sky_mm.use_colors = true
	sky_mm.use_custom_data = true
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	bm.material = Mats.sh("facade", {"far": true})
	sky_mm.mesh = bm
	sky_mm.instance_count = all.size()
	for i in all.size():
		var sp: Dictionary = all[i]
		var st := Buildings.style_of(sp.v)
		var xf: Transform3D = sp.xf
		var col: Color = st.col if sp.kind == "building" else Color(0.7, 0.66, 0.6)
		xf = xf.scaled_local(sp.dims - Vector3(0.6, 1.0, 0.6))
		sky_mm.set_instance_transform(i, xf)
		sky_mm.set_instance_color(i, Color(col, 1.0))
		sky_mm.set_instance_custom_data(i, Color(fmod(sp.v * 0.137, 1.0), st.a, (st.roof as Color).h, (st.roof as Color).v))
		sky_index[sp.id] = i
		sky_xf[sp.id] = xf
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = sky_mm
	mi.custom_aabb = AABB(Vector3(-1300, 0, -1300), Vector3(2600, 200, 2600))
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(mi)


func _sky_show(id: int, on: bool) -> void:
	if sky_index.has(id):
		sky_mm.set_instance_transform(sky_index[id], sky_xf[id] if on else Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))


func _sky_visible(c: Vector2i, on: bool) -> void:
	if sky_mm:
		for sp: Dictionary in gen.chunks[c]:
			_sky_show(sp.id, on and not Game.world.props.over.has(sp.id))


## Far ground, sea surface and the invisible-but-suspicious edge of the world.
func _static_world() -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	var floor_s := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2800, 10, 2800)
	floor_s.shape = bs
	floor_s.position = Vector3(0, -19.2, 0)
	b.add_child(floor_s)
	add_child(b)
	var far := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(2400, 1, 2200)
	far.mesh = pm
	far.material_override = Mats.sh("ground")
	far.set_instance_shader_parameter("kind", 0.0)
	far.position = Vector3(0, -0.75, -100)
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(far)
	water = MeshInstance3D.new()
	var w := PlaneMesh.new()
	w.size = Vector2(3200, 700)
	w.subdivide_width = 60
	w.subdivide_depth = 16
	water.mesh = w
	water.material_override = Mats.sh("water", {"noise_tex": Mats.noise()})
	water.position = Vector3(0, CityGen.SEA_Y, 1350)
	add_child(water)
