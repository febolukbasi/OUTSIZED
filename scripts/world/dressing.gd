class_name Dressing
extends RefCounted
## Things strung over the streets: bunting, washing and paper lanterns, each on its own striped poles.
## Scenery only: one shared mesh per kind, no collision, no shadow, gone beyond 190 m.

const SPAN := 15.0     # Just wider than a street, kerb to kerb.
const FLAGS := ["f27a4b", "ffd15c", "3fb6a8", "f3a6c0", "fff1d6", "7d8ff0"]

static var _mesh := {}


## Which strings hang over the two streets of a chunk, as [kind, along x (else z), distance]. Same on every machine.
static func plan(c: Vector2i, ds: int) -> Array:
	var out := []
	var h := absi(hash([c.x * 7 + 3, c.y * 13 + 1, "dressing"]))
	var kind: String = ["bunting", "washing", "bunting", "lanterns", "bunting", "", "bunting"][ds]
	if kind == "" or CityGen.is_sea(c):
		return out
	var odds: int = [30, 75, 40, 80, 45, 0, 50][ds]
	for way in 2:
		for i in 3:
			var roll := (h >> (way * 9 + i * 3)) % 100
			if roll < odds:
				out.append([kind, way == 0, 28.0 + i * 24.0 + roll % 7])
	if absi(c.x) <= 1 and absi(c.y) <= 1 and out.is_empty():
		out.append(["bunting", true, 40.0])
	return out


static func add(n: Node3D, c: Vector2i, ds: int) -> void:
	for s: Array in plan(c, ds):
		var mi := MeshInstance3D.new()
		mi.mesh = mesh(s[0])
		mi.position = Vector3(s[2], 0, 7) if s[1] else Vector3(7, 0, s[2])
		mi.rotation.y = PI / 2 if s[1] else 0.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 190.0
		mi.visibility_range_end_margin = 10.0
		n.add_child(mi)


static func _sag(f: float) -> Vector3:
	return Vector3((f - 0.5) * SPAN, 7.2 - 1.2 * sin(f * PI), 0)


static func mesh(kind: String) -> Mesh:
	if _mesh.has(kind):
		return _mesh[kind]
	var k := MeshKit.new()
	var r := RandomNumberGenerator.new()
	r.seed = hash(kind)
	var flat := Vector2(0.9, 0)
	for sx: int in [-1, 1]:
		for i in 7:
			k.cyl(Vector3(sx * SPAN / 2, 0.55 + i * 1.05, 0), 0.07, 1.05, Color("fff1d6") if i % 2 else Color("f27a4b"), flat, 6)
		k.ball(Vector3(sx * SPAN / 2, 7.5, 0), Vector3.ONE * 0.16, Color("ffd15c"), flat, 6)
	for i in 14:
		var a := _sag(i / 14.0)
		var b := _sag((i + 1) / 14.0)
		k.at((a + b) / 2, Vector3(0, 0, rad_to_deg(atan2(b.y - a.y, b.x - a.x)))).box(Vector3.ZERO, Vector3(a.distance_to(b), 0.03, 0.03), Color(0.2, 0.18, 0.24), flat)
	k.home()
	match kind:
		"bunting":
			for i in 17:
				var p := _sag((i + 1) / 18.0)
				var col := Color(FLAGS[i % FLAGS.size()])
				for q in 4: # A pennant, in four steps.
					k.box(p + Vector3(0, -0.09 - q * 0.17, 0), Vector3(0.6 - q * 0.17, 0.18, 0.03), col, flat)
		"washing":
			for i in 9:
				var p := _sag((i + 1) / 10.0)
				var col := Color(FLAGS[r.randi() % FLAGS.size()]).lightened(0.15)
				match i % 4:
					0: # Shirt.
						k.box(p + Vector3(0, -0.5, 0), Vector3(0.62, 0.9, 0.06), col, flat, 0.03)
						for sx: int in [-1, 1]: k.at(p + Vector3(sx * 0.42, -0.28, 0), Vector3(0, 0, sx * 35)).box(Vector3.ZERO, Vector3(0.4, 0.26, 0.06), col, flat, 0.03).home()
					1: # Trousers.
						k.box(p + Vector3(0, -0.12, 0), Vector3(0.52, 0.22, 0.07), col.darkened(0.25), flat, 0.03)
						for sx: int in [-1, 1]: k.box(p + Vector3(sx * 0.15, -0.68, 0), Vector3(0.21, 1.0, 0.07), col.darkened(0.25), flat, 0.03)
					2: k.box(p + Vector3(0, -0.6, 0), Vector3(1.15, 1.15, 0.03), Color("fff1d6"), flat, 0.02) # Sheet.
					3: # Socks, one of them.
						k.box(p + Vector3(0, -0.22, 0), Vector3(0.14, 0.42, 0.07), col, flat, 0.03).box(p + Vector3(0.1, -0.4, 0), Vector3(0.3, 0.13, 0.07), col, flat, 0.03)
		"lanterns":
			for i in 8:
				var p := _sag((i + 1) / 9.0)
				var col := Color(["ff8a5c", "ffd15c", "f3a6c0"][i % 3])
				k.ball(p + Vector3(0, -0.45, 0), Vector3(0.34, 0.4, 0.34), col, Vector2(0.9, 0.55), 10)
				for sy: int in [-1, 1]: k.box(p + Vector3(0, -0.45 + sy * 0.4, 0), Vector3(0.26, 0.07, 0.26), Color(0.25, 0.2, 0.3), flat)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, k.arrays())
	m.surface_set_material(0, Mats.prop())
	_mesh[kind] = m
	return m
