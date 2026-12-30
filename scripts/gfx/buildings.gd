class_name Buildings
extends RefCounted
## Procedural building meshes. Origin at the centre of the bounding box. Facade detail lives in facade.gdshader.

# style alpha: 0 = trim (no windows), .2 brick, .4 punched concrete, .6 glass curtain wall


static func build(kind: String, v: int, d: Vector3) -> Mesh:
	var k := MeshKit.new()    # facade
	var p := MeshKit.new()    # props material: trim, signs, columns
	var r := RandomNumberGenerator.new()
	r.seed = v * 31 + 7
	var sd := r.randf()
	match kind:
		"building": _generic(k, p, r, d, v)
		"bank", "court", "museum": _temple(k, p, d, kind)
		"pizzeria": _pizzeria(k, p, d)
		"clock": _clock(k, p, d)
		"chapel": _chapel(k, p, d)
		"station": _station(k, p, d)
		"lighthouse": _lighthouse(k, p, d)
	for i in k.uv2.size():
		k.uv2[i].x = sd
	var m := ArrayMesh.new()
	if k.has_meta("boxes"): m.set_meta("boxes", k.get_meta("boxes"))
	for q: MeshKit in [k, p]:
		for i in q.v.size():
			q.v[i].y -= d.y * 0.5
		if q.v.size() > 0:
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, q.arrays())
			m.surface_set_material(m.get_surface_count() - 1, Mats.sh("facade") if q == k else Mats.prop())
	return m


## Wall colours, roof colours and window style of each district. The last digit of v is the district's style.
const LOOK := {
	0: [["8fb8c4", "f0dcb4", "9ccbb8", "f2b69a", "b9cdd6"], ["4f6f7c", "c96f5a"], 0.6],         # Grand Measure: sea glass and cream.
	1: [["e08a68", "eba56f", "d97f7a", "f0c48a", "c97b72", "f3b8a0"], ["8c4a45", "6f7f5a"], 0.2], # Thimble Row: warm brick.
	2: [["7fc4c0", "f5efe0", "6fa8cc", "f3d58c", "e98d74"], ["d9654f", "3f7f8c"], 0.4],         # Lower Quay: painted boat colours.
	3: [["a58fd0", "7f8fd6", "d58fc0", "8a7fb8", "f0a0b0"], ["4d4180", "8c3f74"], 0.2],         # Voltage: lilac by day, neon by night.
	4: [["f7e3b0", "bfe0b8", "f6cfc8", "cfe3e8", "f3efe0"], ["d97860", "5f9a78"], 0.4],         # Plumb Gardens: sugared almonds.
	5: [["d9a24f", "b8a890", "c98660", "9aa8a0"], ["6a5a50", "7a8a88"], 0.4],                   # The Works: mustard and rust.
	6: [["efdcc0", "f3c9a8", "d5d9b8", "ecd9e0"], ["4f8f80", "3f7f78"], 0.4],                   # Civic Hill: sandstone and copper.
	7: [["f0dcb4", "f2c4a4", "cfe0d0", "e8d0dc"], ["c96f5a", "5f8f98"], 0.4],                   # Older blocks between the towers.
}


static func style_of(v: int) -> Dictionary:
	var h := absi(hash(v * 92821 + 5))
	var l: Array = LOOK[v % 10] if LOOK.has(v % 10) else LOOK[7]
	return {"col": Color(l[0][h % l[0].size()]), "roof": Color(l[1][(h / 7) % l[1].size()]), "a": l[2]}


static func _shell(k: MeshKit, c: Vector3, s: Vector3, col: Color, a: float, v0 := 0.0, roof := Color.BLACK) -> void:
	var x := s.x / 2
	var z := s.z / 2
	var cc := Color(col, a)
	var pts := [Vector3(-x, 0, z), Vector3(x, 0, z), Vector3(x, 0, -z), Vector3(-x, 0, -z)]
	for i in 4:
		k.wall(c + pts[(i + 1) % 4], c + pts[i], s.y, cc, Vector2.ZERO, v0)
	var t := Color(col.darkened(0.45) if roof == Color.BLACK else roof, 0.0)
	var q := []
	for pt: Vector3 in pts:
		q.append(k._vert(c + pt + Vector3.UP * s.y, Vector3.UP, t, Vector2.ZERO, Vector2(pt.x, pt.z)))
	k._quad(q[0], q[1], q[2], q[3])


static func _parapet(p: MeshKit, y: float, w: float, l: float, col: Color, hh := 0.9, out := 0.0) -> void:
	for sz: int in [-1, 1]:
		p.box(Vector3(0, y + hh / 2, sz * (l / 2 - 0.15 + out)), Vector3(w + out * 2, hh, 0.35), col, Vector2(0.85, 0), 0.05)
		p.box(Vector3(sz * (w / 2 - 0.15 + out), y + hh / 2, 0), Vector3(0.35, hh, l + out * 2), col, Vector2(0.85, 0), 0.05)


static func _generic(k: MeshKit, p: MeshKit, r: RandomNumberGenerator, d: Vector3, v: int) -> void:
	var st := style_of(v)
	var col: Color = st.col
	var a: float = st.a
	var trim := Color(col.lightened(0.18), 1.0)
	var pod := 4.4
	# Shopfront podium: big lit panes, awnings, doors.
	_shell(k, Vector3.ZERO, Vector3(d.x - 0.5, pod, d.z - 0.5), col.darkened(0.25), 0.0)
	var neon := v % 10 == 3
	for side in 4:
		var w := d.x if side % 2 == 0 else d.z
		var dep := d.z if side % 2 == 0 else d.x
		p.xf = Transform3D(Basis(Vector3.UP, side * PI / 2), Vector3.ZERO)
		var n := maxi(1, int(w / 5.0))
		var bw := (w - 0.5) / n
		for i in n:
			var x := -w / 2 + 0.25 + bw * (i + 0.5)
			var roll := r.randf()
			var warm := Color(1, r.randf_range(0.65, 0.9), r.randf_range(0.4, 0.8))
			if roll < 0.72:
				p.box(Vector3(x, 1.95, -dep / 2 + 0.2), Vector3(bw * 0.82, 2.7, 0.12), warm * 0.5, Vector2(0.06, 1.12))
				p.box(Vector3(x, 1.95, -dep / 2 + 0.12), Vector3(0.07, 2.7, 0.08), Color(0.1, 0.1, 0.1), Vector2(0.4, 0.5))
				var sign_c := Color.from_hsv(r.randf(), 0.55, 0.9) if neon else Color.from_hsv(r.randf(), 0.45, 0.75)
				p.box(Vector3(x, 3.65, -dep / 2 + 0.08), Vector3(bw * 0.8, 0.5, 0.16), sign_c, Vector2(0.4, 1.5 if neon else 0.0), 0.03)
				if roll < 0.3 and not neon:
					p.box(Vector3(x, 3.25, -dep / 2 - 0.42), Vector3(bw * 0.84, 0.06, 1.3), Color.from_hsv(r.randf(), 0.5, 0.8), Vector2(0.9, 0))
			else:
				p.box(Vector3(x, 1.25, -dep / 2 + 0.18), Vector3(1.5, 2.5, 0.16), Color(0.16, 0.12, 0.1), Vector2(0.4, 0), 0.02)
				p.box(Vector3(x, 2.8, -dep / 2 + 0.05), Vector3(2.0, 0.14, 0.7), trim, Vector2(0.8, 0), 0.03)
			p.box(Vector3(x - bw / 2, pod / 2, -dep / 2 + 0.17), Vector3(0.4, pod, 0.34), trim, Vector2(0.85, 0), 0.04)
	p.home()
	p.box(Vector3(0, pod, 0), Vector3(d.x, 0.35, d.z), trim, Vector2(0.8, 0), 0.06)
	var y := pod + 0.17
	var w2 := d.x - 0.5
	var l2 := d.z - 0.5
	var top := d.y - (1.0 if d.y < 25.0 else 4.0)
	# Setbacks make towers read as towers.
	var tiers := 1 if d.y < 32.0 else (2 if d.y < 60.0 else 3)
	# The same shape as plain boxes, for shadows. Slightly inside the walls, so nothing shades itself.
	var boxes: Array[AABB] = [AABB(Vector3(-d.x / 2 + 0.2, -d.y / 2, -d.z / 2 + 0.2), Vector3(d.x - 0.4, pod, d.z - 0.4))]
	k.set_meta("boxes", boxes)
	for i in tiers:
		var hh := (top - y) / (tiers - i) * (1.15 if i < tiers - 1 else 1.0)
		_shell(k, Vector3(0, y, 0), Vector3(w2, hh, l2), col, a, y, st.roof)
		boxes.append(AABB(Vector3(-w2 / 2 + 0.15, y - d.y / 2, -l2 / 2 + 0.15), Vector3(w2 - 0.3, hh - 0.1, l2 - 0.3)))
		y += hh
		if a < 0.5:
			p.box(Vector3(0, y - 0.2, 0), Vector3(w2 + 0.7, 0.45, l2 + 0.7), trim, Vector2(0.8, 0), 0.1)
			_parapet(p, y, w2, l2, trim, 0.8)
		else:
			_parapet(p, y, w2, l2, (st.roof as Color).darkened(0.25), 1.0)
		if i < tiers - 1:
			w2 *= r.randf_range(0.72, 0.88)
			l2 *= r.randf_range(0.72, 0.88)
	if a > 0.1 and a < 0.3 and d.y < 26.0:
		# Fire escape zigzag on brick walk-ups.
		for f in int((top - pod) / 3.2):
			var fy := pod + 1.0 + f * 3.2
			p.box(Vector3(d.x * 0.2, fy, -d.z / 2 - 0.35), Vector3(3.2, 0.06, 1.1), Color(0.08, 0.08, 0.08), Vector2(0.6, 0.6))
			p.box(Vector3(d.x * 0.2, fy + 0.95, -d.z / 2 - 0.88), Vector3(3.2, 0.05, 0.05), Color(0.08, 0.08, 0.08), Vector2(0.6, 0.6))
			for q in 5: p.box(Vector3(d.x * 0.2 - 1.55 + q * 0.775, fy + 0.5, -d.z / 2 - 0.88), Vector3(0.04, 1.0, 0.04), Color(0.08, 0.08, 0.08), Vector2(0.6, 0.6))
	if d.y >= 25.0:
		p.box(Vector3(w2 * 0.1, y + 1.4, 0), Vector3(w2 * 0.45, 2.8, l2 * 0.4), trim.darkened(0.3), Vector2(0.85, 0), 0.05)
		if d.y > 60.0:
			p.cyl(Vector3(w2 * 0.1, d.y - 0.6 + 3.0, 0), 0.16, 9.0, Color(0.5, 0.5, 0.5), Vector2(0.4, 0.8), 8, 0.04)
			p.ball(Vector3(w2 * 0.1, d.y + 7.0, 0), Vector3.ONE * 0.3, Color(1, 0.05, 0.03), Vector2(0.3, 5.0), 8)
	else:
		p.box(Vector3(w2 * 0.25, y + 0.5, l2 * 0.2), Vector3(2.4, 1.0, 2.4), trim.darkened(0.3), Vector2(0.85, 0), 0.05)
	if neon:
		p.box(Vector3(d.x / 2 + 0.5, d.y * 0.55, -d.z * 0.35), Vector3(0.9, d.y * 0.45, 0.25), Color.from_hsv(r.randf(), 0.85, 1), Vector2(0.4, 2.0), 0.05)
		for i in 5: p.box(Vector3(d.x / 2 + 0.5, d.y * (0.38 + i * 0.085), -d.z * 0.35), Vector3(0.6, d.y * 0.045, 0.3), Color(1, 0.95, 0.9), Vector2(0.4, 2.6), 0.03)


static func _temple(k: MeshKit, p: MeshKit, d: Vector3, kind: String) -> void:
	var st := Color(0.72, 0.68, 0.6)
	var sm := Vector2(0.8, 0)
	p.box(Vector3(0, 0.6, 0), Vector3(d.x, 1.2, d.z), st, sm, 0.05)
	for i in 5: p.box(Vector3(0, 0.12 + i * 0.24, -d.z / 2 + 0.2 + i * 0.35), Vector3(d.x * 0.6, 0.24, 0.8), st, sm, 0.02)
	_shell(k, Vector3(0, 1.2, 2), Vector3(d.x - 2, d.y - 6.2, d.z - 5), st, 0.4, 1.0)
	var n := 6 if d.x < 26 else 8
	var ch := d.y - 7.2
	for i in n:
		var x := -d.x / 2 + 1.6 + (d.x - 3.2) * i / (n - 1)
		p.box(Vector3(x, 1.45, -d.z / 2 + 2.6), Vector3(1.7, 0.5, 1.7), st, sm, 0.05)
		p.lathe(Vector3(x, 1.7, -d.z / 2 + 2.6), [Vector2(0.72, 0), Vector2(0.66, 0.3), Vector2(0.64, ch * 0.4), Vector2(0.54, ch - 0.5), Vector2(0.78, ch)], st, sm, 14)
	p.box(Vector3(0, d.y - 5.0, 0), Vector3(d.x, 1.6, d.z - 1.5), st, sm, 0.08)
	# Pediment.
	for i in 8:
		var f := 1.0 - i / 8.0
		p.box(Vector3(0, d.y - 4.0 + i * 0.44, 0), Vector3(d.x * f, 0.45, d.z - 1.5 - 0.02 * i), st.darkened(0.03 * (i % 2)), sm, 0.03)
	var gold := Color(0.85, 0.65, 0.25)
	p.box(Vector3(0, 3.3, -d.z / 2 + 4.45), Vector3(3.4, 4.4, 0.3), Color(0.25, 0.15, 0.1), Vector2(0.35, 0.2), 0.04)
	p.box(Vector3(0, d.y - 5.0, -d.z / 2 + 0.72), Vector3(d.x * 0.5, 0.9, 0.12), gold, Vector2(0.25, 1.1), 0.03)
	match kind:
		"bank": p.cyl(Vector3(0, d.y - 2.6, -d.z / 2 + 0.8), 1.1, 0.25, gold, Vector2(0.2, 1.0), 24)
		"court":
			p.box(Vector3(0, d.y - 2.4, -d.z / 2 + 0.7), Vector3(3.6, 0.14, 0.14), gold, Vector2(0.2, 1.0))
			for sx: int in [-1, 1]: p.lathe(Vector3(sx * 1.7, d.y - 3.4, -d.z / 2 + 0.6), [Vector2(0, 0), Vector2(0.5, 0.15), Vector2(0.6, 0.35)], gold, Vector2(0.2, 1.0), 14)
		"museum": p.ball(Vector3(0, d.y - 2.4, 0), Vector3(5, 2.4, 5), Color(0.3, 0.5, 0.45), Vector2(0.35, 0.6), 24)


static func _pizzeria(k: MeshKit, p: MeshKit, d: Vector3) -> void:
	var c := Color(0.62, 0.3, 0.2)
	_shell(k, Vector3(0, 3.4, 0), Vector3(d.x - 0.6, 3.6, d.z - 0.6), c, 0.2, 0.0)
	_shell(k, Vector3.ZERO, Vector3(d.x - 0.6, 3.4, d.z - 0.6), Color(0.75, 0.68, 0.55), 0.0)
	_parapet(p, 7.0, d.x - 0.4, d.z - 0.4, Color(0.8, 0.75, 0.65), 0.7)
	for i in 2: p.box(Vector3(-3.2 + i * 6.4, 1.75, -d.z / 2 + 0.28), Vector3(4.4, 2.3, 0.12), Color(1, 0.75, 0.42) * 0.7, Vector2(0.06, 1.3))
	p.box(Vector3(0, 1.3, -d.z / 2 + 0.25), Vector3(1.4, 2.6, 0.16), Color(0.1, 0.3, 0.18), Vector2(0.4, 0), 0.03)
	for i in 12: p.at(Vector3(-d.x / 2 + 0.5 + i * (d.x - 1) / 11.0, 3.15, -d.z / 2 - 0.3), Vector3(20, 0, 0)).box(Vector3.ZERO, Vector3((d.x - 1) / 11.0, 0.06, 1.5), [Color(0.1, 0.4, 0.2), Color(0.9, 0.88, 0.82), Color(0.65, 0.1, 0.08)][i % 3], Vector2(0.9, 0))
	p.home().at(Vector3(0, 5.6, -d.z / 2 - 0.1), Vector3(-90, 0, 0), Vector3.ONE * 7.0)
	PropDefs._model(p, "pizza", 0, Vector3(0.34, 0.03, 0.34))
	p.home().cyl(Vector3(3.5, 7.4, 2.5), 0.5, 1.2, Color(0.4, 0.25, 0.2), Vector2(0.9, 0))


static func _clock(k: MeshKit, p: MeshKit, d: Vector3) -> void:
	var c := Color(0.66, 0.58, 0.46)
	_shell(k, Vector3.ZERO, Vector3(d.x - 1, d.y - 18, d.z - 1), c, 0.4)
	p.box(Vector3(0, 1.5, 0), Vector3(d.x, 3, d.z), c.darkened(0.2), Vector2(0.85, 0), 0.1)
	p.box(Vector3(0, d.y - 13, 0), Vector3(d.x, 10, d.z), c, Vector2(0.8, 0), 0.2)
	for y: float in [d.y - 18, d.y - 8]: p.box(Vector3(0, y, 0), Vector3(d.x + 0.8, 0.7, d.z + 0.8), c.lightened(0.15), Vector2(0.8, 0), 0.15)
	for i in 4:
		p.at(Vector3(0, d.y - 13, 0), Vector3(0, i * 90, 0)).at(Basis(Vector3.UP, i * PI / 2) * Vector3(0, 0, -d.z / 2) + Vector3(0, d.y - 13, 0), Vector3(-90, i * 90, 0))
		p.cyl(Vector3.ZERO, 3.6, 0.3, Color(0.2, 0.17, 0.14), Vector2(0.4, 0.7), 32).cyl(Vector3(0, 0.1, 0), 3.2, 0.3, Color(1, 0.93, 0.75), Vector2(0.3, 1.5), 32)
		for q in 12: p.box(Vector3(sin(q * TAU / 12) * 2.7, 0.27, cos(q * TAU / 12) * 2.7), Vector3(0.22, 0.06, 0.22), Color(0.08, 0.07, 0.06))
	p.home().lathe(Vector3(0, d.y - 7.6, 0), [Vector2(6.0, 0), Vector2(3.0, 2.5), Vector2(0.4, 7.0), Vector2(0, 7.6)], Color(0.2, 0.36, 0.33), Vector2(0.45, 0.6), 4)


static func _chapel(k: MeshKit, p: MeshKit, d: Vector3) -> void:
	var c := Color(0.8, 0.76, 0.7)
	_shell(k, Vector3(0, 0, 2), Vector3(d.x - 2, 9, d.z - 4), c, 0.2)
	for i in 14:
		var f := 1.0 - i / 14.0
		p.box(Vector3(0, 9 + i * 0.36, 2), Vector3((d.x - 1) * f, 0.38, d.z - 3.4), Color(0.28, 0.3, 0.33), Vector2(0.8, 0))
	p.box(Vector3(0, 7, -d.z / 2 + 2.5), Vector3(4.6, 14, 4.6), c, Vector2(0.85, 0), 0.1)
	p.lathe(Vector3(0, 14, -d.z / 2 + 2.5), [Vector2(3.4, 0), Vector2(0.2, 7.4), Vector2(0, 7.8)], Color(0.28, 0.3, 0.33), Vector2(0.7, 0), 4)
	p.box(Vector3(0, 1.7, -d.z / 2 + 0.15), Vector3(2.2, 3.4, 0.2), Color(0.4, 0.12, 0.1), Vector2(0.4, 0), 0.03)
	p.cyl(Vector3(0, 10.5, -d.z / 2 + 0.2), 0.01, 0.01, c)
	p.at(Vector3(0, 6.5, -d.z / 2 + 0.2), Vector3(-90, 0, 0)).cyl(Vector3.ZERO, 1.2, 0.2, Color(0.9, 0.5, 0.35), Vector2(0.2, 1.4), 24).home()


static func _station(k: MeshKit, p: MeshKit, d: Vector3) -> void:
	var g := Color(0.16, 0.24, 0.24)
	p.box(Vector3(0, 7.0, 0), Vector3(d.x, 0.5, d.z), Color(0.5, 0.5, 0.48), Vector2(0.85, 0), 0.05)
	for sx: int in [-1, 1]:
		for i in 4: p.box(Vector3(sx * (d.x / 2 - 0.6), 3.4, -d.z / 2 + 1.5 + i * (d.z - 3) / 3.0), Vector3(0.5, 6.8, 0.5), g, Vector2(0.5, 0.6), 0.05)
	for i in 28: p.box(Vector3(-d.x / 2 + 2.0, 0.12 + i * 0.25, d.z / 2 - 1.0 - i * 0.6), Vector3(2.2, 0.25, 0.65), Color(0.5, 0.5, 0.48), Vector2(0.85, 0))
	p.box(Vector3(2.5, 1.6, 0), Vector3(4, 3.2, 8), Color(0.7, 0.62, 0.45), Vector2(0.6, 0), 0.05).box(Vector3(2.5, 1.8, -4.02), Vector3(2.6, 1.4, 0.06), Color(1, 0.85, 0.6), Vector2(0.2, 1.7))
	p.cyl(Vector3(-2.5, 5.0, -d.z / 2 + 0.6), 0.01, 0.01, g)
	p.at(Vector3(0, 6.0, -d.z / 2 - 0.1), Vector3(-90, 0, 0)).cyl(Vector3.ZERO, 1.0, 0.2, Color(0.95, 0.5, 0.12), Vector2(0.3, 1.8), 28).cyl(Vector3(0, 0.05, 0), 0.6, 0.2, Color(1, 1, 1), Vector2(0.3, 1.8), 28).home()
	k._vert(Vector3.ZERO, Vector3.UP, Color(0, 0, 0, 0), Vector2.ZERO)
	k._vert(Vector3.ZERO, Vector3.UP, Color(0, 0, 0, 0), Vector2.ZERO)
	k._vert(Vector3.ZERO, Vector3.UP, Color(0, 0, 0, 0), Vector2.ZERO)
	k.idx.append_array([0, 1, 2])


static func _lighthouse(k: MeshKit, p: MeshKit, d: Vector3) -> void:
	for i in 5: p.lathe(Vector3.ZERO, [Vector2(3.8 - i * 0.42, i * 5.4), Vector2(3.8 - (i + 1) * 0.42, (i + 1) * 5.4)], Color(0.9, 0.88, 0.84) if i % 2 else Color(0.6, 0.12, 0.1), Vector2(0.7, 0), 24)
	p.cyl(Vector3(0, 27.2, 0), 2.7, 0.4, Color(0.2, 0.2, 0.2), Vector2(0.5, 0.6), 24).cyl(Vector3(0, 29, 0), 1.3, 3.2, Color(1, 0.9, 0.6), Vector2(0.1, 3.0), 16)
	p.lathe(Vector3(0, 30.6, 0), [Vector2(1.9, 0), Vector2(1.2, 1.6), Vector2(0, 2.8)], Color(0.6, 0.12, 0.1), Vector2(0.5, 0.3), 24)
	p.box(Vector3(0, 1.2, -3.7), Vector3(1.3, 2.4, 0.4), Color(0.2, 0.3, 0.35), Vector2(0.5, 0), 0.03)
	k._vert(Vector3.ZERO, Vector3.UP, Color(0, 0, 0, 0), Vector2.ZERO)
	k._vert(Vector3.ZERO, Vector3.UP, Color(0, 0, 0, 0), Vector2.ZERO)
	k._vert(Vector3.ZERO, Vector3.UP, Color(0, 0, 0, 0), Vector2.ZERO)
	k.idx.append_array([0, 1, 2])
