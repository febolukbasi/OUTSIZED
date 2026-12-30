class_name MeshKit
extends RefCounted
## Builds low-poly but smooth-shaded meshes in code. One material serves every prop:
## COLOR.rgb = albedo, COLOR.a = tint mask, UV2 = (roughness, metallic) or (roughness, 1 + glow).

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var idx := PackedInt32Array()
var xf := Transform3D.IDENTITY
var detail := 1.0          ## Below 1 builds round parts from fewer segments.


func at(pos: Vector3, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshKit:
	xf = Transform3D(Basis.from_euler(rot_deg * PI / 180.0).scaled_local(scl), pos)
	return self


func home() -> MeshKit:
	xf = Transform3D.IDENTITY
	return self


func _vert(p: Vector3, nn: Vector3, col: Color, m: Vector2, t := Vector2.ZERO) -> int:
	v.append(xf * p)
	n.append((xf.basis.inverse().transposed() * nn).normalized())
	c.append(col)
	uv.append(t)
	uv2.append(m)
	return v.size() - 1


func _tri(a: int, b: int, d: int) -> void:
	# Godot front faces wind clockwise; choose the order from the vertex normals.
	var g := (v[b] - v[a]).cross(v[d] - v[a])
	if g.dot(n[a] + n[b] + n[d]) > 0.0:
		idx.append_array([a, d, b])
	else:
		idx.append_array([a, b, d])


func _quad(a: int, b: int, d: int, e: int) -> void:
	_tri(a, b, d)
	_tri(a, d, e)


## Box with an optional rounded bevel (24 shared vertices, so light rolls over the edges).
func box(p: Vector3, s: Vector3, col: Color, m := Vector2(0.7, 0.0), bevel := 0.0) -> MeshKit:
	var h := s * 0.5
	var b := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.95)
	var ids := {}
	for ax in 3:
		for sg: int in [-1, 1]:
			var nn := Vector3.ZERO
			nn[ax] = sg
			var u := (ax + 1) % 3
			var w := (ax + 2) % 3
			var q: Array[int] = []
			for k: Array in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var o := Vector3.ZERO
				o[ax] = sg * h[ax]
				o[u] = k[0] * (h[u] - b)
				o[w] = k[1] * (h[w] - b)
				var sv := Vector3i.ZERO
				sv[ax] = sg
				sv[u] = k[0]
				sv[w] = k[1]
				var i := _vert(p + o, nn, col, m, Vector2(o[u], o[w]))
				ids[[ax, sv]] = i
				q.append(i)
			_quad(q[0], q[1], q[2], q[3])
	if b > 0.0001:
		for ax in 3:
			var u := (ax + 1) % 3
			var w := (ax + 2) % 3
			for su: int in [-1, 1]:
				for sw: int in [-1, 1]:
					var lo := Vector3i.ZERO
					lo[ax] = -1
					lo[u] = su
					lo[w] = sw
					var hi := lo
					hi[ax] = 1
					_quad(ids[[u, lo]], ids[[u, hi]], ids[[w, hi]], ids[[w, lo]])
		for sx: int in [-1, 1]:
			for sy: int in [-1, 1]:
				for sz: int in [-1, 1]:
					var k := Vector3i(sx, sy, sz)
					_tri(ids[[0, k]], ids[[1, k]], ids[[2, k]])
	return self


## Revolves a (radius, y) profile around Y. Repeat a point to get a hard edge.
func lathe(p: Vector3, prof: Array, col: Color, m := Vector2(0.6, 0.0), seg := 16) -> MeshKit:
	seg = maxi(4, int(seg * detail))
	var rows: Array = []
	for i in prof.size():
		var a: Vector2 = prof[i]
		var dirs := Vector2.ZERO
		if i > 0 and prof[i - 1] != a:
			dirs += (a - (prof[i - 1] as Vector2)).normalized()
		if i < prof.size() - 1 and prof[i + 1] != a:
			dirs += ((prof[i + 1] as Vector2) - a).normalized()
		var nn2 := Vector2(dirs.y, -dirs.x).normalized()
		var row: Array[int] = []
		for s in seg + 1:
			var an := TAU * s / seg
			var d := Vector3(cos(an), 0, sin(an))
			row.append(_vert(p + d * a.x + Vector3.UP * a.y, d * nn2.x + Vector3.UP * nn2.y, col, m, Vector2(float(s) / seg, a.y)))
		rows.append(row)
	for i in rows.size() - 1:
		if prof[i] == prof[i + 1]:
			continue
		for s in seg:
			_quad(rows[i][s], rows[i][s + 1], rows[i + 1][s + 1], rows[i + 1][s])
	return self


func cyl(p: Vector3, r: float, h: float, col: Color, m := Vector2(0.6, 0.0), seg := 14, r2 := -1.0) -> MeshKit:
	var t := r if r2 < 0.0 else r2
	return lathe(p, [Vector2(0, -h / 2), Vector2(r, -h / 2), Vector2(r, -h / 2), Vector2(t, h / 2), Vector2(t, h / 2), Vector2(0, h / 2)], col, m, seg)


func ball(p: Vector3, r: Vector3, col: Color, m := Vector2(0.6, 0.0), seg := 16) -> MeshKit:
	var prof: Array = []
	var rn := maxi(6 if detail >= 1.0 else 3, int(seg * detail) / 2)
	for i in rn + 1:
		var a := -PI / 2 + PI * i / rn
		prof.append(Vector2(maxf(cos(a), 0.0), sin(a)))
	var keep := xf
	xf = keep * Transform3D(Basis.from_scale(r), p)
	lathe(Vector3.ZERO, prof, col, m, seg)
	xf = keep
	return self


## Lofts ellipses [center, rx, ry] along a path. Good for animals, sausages and limbs.
func loft(rings: Array, col: Color, m := Vector2(0.7, 0.0), seg := 14) -> MeshKit:
	seg = maxi(4, int(seg * detail))
	var rows: Array = []
	var side := Vector3.ZERO
	for i in rings.size():
		var ce: Vector3 = rings[i][0]
		var pa: Vector3 = rings[maxi(i - 1, 0)][0]
		var pb: Vector3 = rings[mini(i + 1, rings.size() - 1)][0]
		var f := (pb - pa).normalized()
		# Carry the frame along the path so tubes never twist.
		if side == Vector3.ZERO:
			side = Vector3.RIGHT if absf(f.y) > 0.9 else f.cross(Vector3.UP).normalized()
		var flat := side - f * side.dot(f)
		side = flat.normalized() if flat.length() > 0.05 else side
		var up := side.cross(f).normalized()
		var row: Array[int] = []
		for s in seg + 1:
			var an := TAU * s / seg
			var o: Vector3 = side * cos(an) * float(rings[i][1]) + up * sin(an) * float(rings[i][2])
			var nn: Vector3 = side * cos(an) / maxf(rings[i][1], 0.001) + up * sin(an) / maxf(rings[i][2], 0.001)
			nn = nn.normalized()
			if i == 0:
				nn = (nn - f * 1.5).normalized()
			elif i == rings.size() - 1:
				nn = (nn + f * 1.5).normalized()
			row.append(_vert(ce + o, nn, col, m, Vector2(float(s) / seg, i)))
		rows.append(row)
	for i in rows.size() - 1:
		for s in seg:
			_quad(rows[i][s], rows[i][s + 1], rows[i + 1][s + 1], rows[i + 1][s])
	for e: int in [0, rows.size() - 1]:
		var f2: Vector3 = (rings[1][0] - rings[0][0]) if e == 0 else (rings[-1][0] - rings[-2][0])
		var ci := _vert(rings[e][0], -f2.normalized() if e == 0 else f2.normalized(), col, m)
		for s in seg:
			_tri(ci, rows[e][s], rows[e][s + 1])
	return self


## Flat wall quad with metre UVs, for facades.
func wall(a: Vector3, b: Vector3, h: float, col: Color, m: Vector2, v0 := 0.0) -> MeshKit:
	var nn := (b - a).cross(Vector3.UP).normalized() * -1.0
	var w := a.distance_to(b)
	var up := Vector3.UP * h
	_quad(_vert(a, nn, col, m, Vector2(0, v0)), _vert(b, nn, col, m, Vector2(w, v0)),
		_vert(b + up, nn, col, m, Vector2(w, v0 + h)), _vert(a + up, nn, col, m, Vector2(0, v0 + h)))
	return self


func arrays() -> Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = idx
	return a


func mesh(mat: Material = null) -> ArrayMesh:
	var m := mat if mat else Mats.prop()
	if idx.size() > 900 and DisplayServer.get_name() != "headless":
		# Simplified versions for distance, picked by the renderer by size on screen.
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays(), [], {}, m)
		im.generate_lods(25.0, 60.0, [])
		return im.get_mesh()
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays())
	am.surface_set_material(0, m)
	return am
