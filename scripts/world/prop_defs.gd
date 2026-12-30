class_name PropDefs
extends RefCounted
## The catalogue: every kind of thing, its real dimensions and its procedural model.
## To replace a model, drop assets/models/<kind>.glb (or .tscn) in; it is fitted to `dims` automatically.

# kind: [display name, dims (w,h,d) metres, mass kg, flags]
# flags: car/furn/boat/food/npc_ok; keep = important, can never be lost; hard = does not break
const K := {
	"car": ["hatchback", Vector3(1.8, 1.5, 4.2), 1200.0, "car"],
	"taxi": ["taxi", Vector3(1.8, 1.65, 4.5), 1400.0, "car"],
	"van": ["delivery van", Vector3(2.0, 2.3, 5.2), 2100.0, "car"],
	"bus": ["city bus", Vector3(2.5, 3.1, 11.0), 9000.0, "car"],
	"tram": ["tram", Vector3(2.5, 3.3, 14.0), 16000.0, "keep"],
	"lamp": ["lamppost", Vector3(0.5, 6.0, 1.6), 160.0, ""],
	"signal": ["traffic light", Vector3(0.45, 4.2, 0.5), 120.0, ""],
	"bench": ["bench", Vector3(1.8, 0.85, 0.7), 60.0, "furn"],
	"bin": ["litter bin", Vector3(0.55, 1.0, 0.55), 25.0, "break"],
	"hydrant": ["fire hydrant", Vector3(0.45, 0.85, 0.45), 90.0, ""],
	"vending": ["vending machine", Vector3(1.0, 1.9, 0.85), 300.0, ""],
	"postbox": ["postbox", Vector3(0.55, 1.45, 0.55), 110.0, ""],
	"phonebox": ["phone box", Vector3(0.95, 2.4, 0.95), 350.0, "keep"],
	"tree": ["plane tree", Vector3(5.0, 8.0, 5.0), 900.0, ""],
	"planter": ["planter", Vector3(1.4, 1.1, 0.6), 120.0, "break"],
	"cone": ["traffic cone", Vector3(0.38, 0.7, 0.38), 4.0, ""],
	"crate": ["crate", Vector3(0.9, 0.9, 0.9), 30.0, "break"],
	"barrel": ["barrel", Vector3(0.62, 0.92, 0.62), 40.0, "break"],
	"pallet": ["container", Vector3(2.4, 2.6, 6.1), 2400.0, ""],
	"table": ["café table", Vector3(0.8, 0.75, 0.8), 14.0, "furn break"],
	"chair": ["café chair", Vector3(0.46, 0.88, 0.5), 5.0, "furn break"],
	"sofa": ["sofa", Vector3(2.1, 0.85, 0.95), 55.0, "furn"],
	"armchair": ["armchair", Vector3(0.95, 0.95, 0.9), 32.0, "furn"],
	"bed": ["bed", Vector3(1.6, 1.05, 2.1), 70.0, "furn"],
	"bathtub": ["bathtub", Vector3(0.8, 0.62, 1.7), 110.0, "furn boat"],
	"desk": ["desk", Vector3(1.5, 0.76, 0.75), 45.0, "furn"],
	"fridge": ["refrigerator", Vector3(0.75, 1.85, 0.72), 90.0, "furn"],
	"piano": ["upright piano", Vector3(1.5, 1.25, 0.65), 220.0, "furn"],
	"arcade": ["arcade machine", Vector3(0.75, 1.85, 0.9), 120.0, "furn"],
	"wardrobe": ["wardrobe", Vector3(1.3, 2.0, 0.6), 80.0, "furn"],
	"rug": ["living-room carpet", Vector3(3.0, 0.03, 2.0), 12.0, "furn"],
	"duck": ["rubber duck", Vector3(0.09, 0.09, 0.11), 0.06, "boat"],
	"sandwich": ["sandwich", Vector3(0.14, 0.06, 0.12), 0.2, "food"],
	"hotdog": ["hot dog", Vector3(0.055, 0.055, 0.18), 0.15, "food"],
	"donut": ["doughnut", Vector3(0.1, 0.035, 0.1), 0.07, "food"],
	"pizza": ["pizza", Vector3(0.34, 0.03, 0.34), 0.5, "food"],
	"cake": ["wedding cake", Vector3(0.5, 0.75, 0.5), 9.0, "food keep"],
	"apple": ["apple", Vector3(0.08, 0.085, 0.08), 0.15, "food"],
	"cup": ["coffee cup", Vector3(0.085, 0.12, 0.085), 0.25, "break"],
	"matchbox": ["matchbox", Vector3(0.055, 0.018, 0.036), 0.01, ""],
	"paperplane": ["paper plane", Vector3(0.16, 0.05, 0.24), 0.005, ""],
	"vacuum": ["robot vacuum", Vector3(0.34, 0.09, 0.34), 3.2, ""],
	"pigeon": ["pigeon", Vector3(0.18, 0.32, 0.4), 0.35, ""],
	"suitcase": ["suitcase", Vector3(0.7, 0.55, 0.24), 6.0, ""],
	"shoebox": ["shoebox", Vector3(0.34, 0.13, 0.2), 0.4, "keep"],
	"robot": ["toy robot", Vector3(0.14, 0.24, 0.1), 0.35, ""],
	"trombone": ["trombone", Vector3(0.24, 0.24, 1.1), 1.8, ""],
	"blower": ["leaf blower", Vector3(0.24, 0.34, 0.95), 4.5, ""],
	"umbrella": ["umbrella", Vector3(1.0, 0.85, 1.0), 0.5, ""],
	"tire": ["wheel", Vector3(0.22, 0.62, 0.62), 14.0, ""],
	"fan": ["desk fan", Vector3(0.36, 0.5, 0.24), 2.4, ""],
	"spring": ["mattress spring", Vector3(0.12, 0.2, 0.12), 0.3, ""],
	"extinguisher": ["fire extinguisher", Vector3(0.2, 0.55, 0.2), 8.0, ""],
	"watertank": ["water tank", Vector3(3.0, 4.6, 3.0), 1800.0, "break"],
	"acunit": ["air-conditioning unit", Vector3(1.6, 1.1, 1.0), 140.0, ""],
	"billboard": ["billboard", Vector3(9.0, 6.5, 0.8), 900.0, ""],
	"stall": ["food cart", Vector3(2.2, 2.5, 1.3), 260.0, ""],
	"statue": ["statue of the Founder", Vector3(2.4, 7.0, 2.4), 9000.0, "keep hard"],
	"bigduck": ["harbour duck", Vector3(9.0, 9.0, 11.0), 800.0, "boat keep"],
	"pin": ["bowling pin", Vector3(1.2, 3.8, 1.2), 90.0, ""],
	"ring": ["wedding ring", Vector3(0.022, 0.022, 0.004), 0.005, "keep"],
	"key": ["vault key", Vector3(0.03, 0.09, 0.01), 0.04, "keep"],
	"letter": ["letter", Vector3(0.09, 0.006, 0.06), 0.02, "keep"],
	"cheese": ["wheel of cheese", Vector3(0.36, 0.12, 0.36), 9.0, "food"],
	"stickyball": ["sticky ball", Vector3(1.0, 1.0, 1.0), 20.0, ""],
	"marble": ["marble", Vector3(0.018, 0.018, 0.018), 0.008, ""],
	"portal": ["portable door", Vector3(1.0, 2.1, 0.12), 28.0, ""],
	"pad": ["trampoline", Vector3(2.2, 0.5, 2.2), 24.0, ""],
	"tent": ["pocket apartment", Vector3(4.2, 3.2, 4.2), 200.0, "keep"],
	"scrap": ["wreckage", Vector3(0.9, 0.4, 0.9), 20.0, ""],
	"building": ["building", Vector3(20, 20, 20), 9.0e5, "hard"],
	"bank": ["First Municipal Bank", Vector3(24, 16, 20), 9.0e5, "hard keep"],
	"court": ["Hall of Justice", Vector3(30, 18, 22), 9.0e5, "hard keep"],
	"pizzeria": ["Pizzeria Quattro Misure", Vector3(12, 8, 11), 3.0e5, "hard keep"],
	"clock": ["Correct Clock Tower", Vector3(9, 58, 9), 9.0e5, "hard keep"],
	"chapel": ["Registry Chapel", Vector3(14, 22, 20), 4.0e5, "hard keep"],
	"museum": ["Museum of Ordinary Things", Vector3(34, 15, 24), 9.0e5, "hard keep"],
	"station": ["metro station", Vector3(12, 9, 24), 4.0e5, "hard keep"],
	"lighthouse": ["Lighthouse No. 2", Vector3(8, 34, 8), 6.0e5, "hard keep"],
}

const GLASS := Color(0.05, 0.07, 0.09)
const STEEL := Color(0.62, 0.64, 0.66)
const DARK := Color(0.13, 0.13, 0.15)
const WOOD := Color(0.5, 0.34, 0.2)
const CAR_TINTS := ["d9534a", "4f86c6", "f0e6d2", "5a6270", "7fb069", "f2b84b", "a9b4c2", "5fb3b3", "b57ba6"]
const SOFT_TINTS := ["d0705a", "6aa38a", "e0b060", "7088c0", "b57b98", "d8c8a0"]

static var _mesh := {}
static var _shape := {}


static func scale_of(sp: Dictionary) -> float:
	return float(sp.size) / float(sp.base)


static func dims_of(kind: String) -> Vector3:
	return K[kind][1]


static func title(spec: Dictionary) -> String:
	if spec.has("title"):
		return spec.title
	if spec.kind == "building":
		return CityGen.building_name(spec.v)
	return K[spec.kind][0]


static func has(kind: String, flag: String) -> bool:
	return flag in String(K[kind][3]).split(" ")


static func is_building(kind: String) -> bool:
	return has(kind, "hard") and kind != "statue"


static func base_mm(dims: Vector3) -> int:
	return roundi(maxf(dims.x, maxf(dims.y, dims.z)) * 1000.0)


static func min_mm(spec: Dictionary) -> int:
	return maxi(8, mini(int(spec.base * 0.02), 400))


static func max_mm(spec: Dictionary) -> int:
	return mini(maxi(int(spec.base * 60), 3000), 140000)


## Square-law mass: heavy enough to feel, light enough that Jolt stays stable.
static func mass_of(spec: Dictionary) -> float:
	var s := float(spec.size) / float(spec.base)
	return clampf(K[spec.kind][2] * s * s, 0.02, 2.0e5)


static func tint_of(kind: String, v: int) -> Color:
	var h := absi(hash(v * 7919 + 13))
	if kind == "taxi":
		return Color("f2bd3a")
	if kind == "bus":
		return Color("d9534a")
	if kind in ["car", "van"]:
		return Color(CAR_TINTS[h % CAR_TINTS.size()])
	if kind in ["sofa", "armchair", "bed", "rug", "suitcase", "umbrella", "cup", "pallet"]:
		return Color(SOFT_TINTS[h % SOFT_TINTS.size()])
	if kind == "tree":
		if h % 13 == 0: return Color.from_hsv(0.95, 0.28, 0.93)     # Blossom.
		if h % 13 == 1: return Color.from_hsv(0.11, 0.6, 0.88)      # Autumn, early.
		return Color.from_hsv(0.24 + (h % 100) * 0.0007, 0.5, 0.62)
	return Color(0.6, 0.6, 0.6)


static func shape(kind: String, dims: Vector3, s: float) -> Shape3D:
	var key := "%s%.3v%.4f" % [kind if kind in ["barrel", "cone", "tree", "duck", "apple", "marble", "stickyball", "tire", "cheese"] else "", dims, s]
	if _shape.has(key):
		return _shape[key]
	var sh: Shape3D
	match kind:
		"barrel", "cone", "cheese":
			sh = CylinderShape3D.new()
			sh.radius = dims.x * 0.5 * s
			sh.height = dims.y * s
		"tree":
			sh = CylinderShape3D.new()
			sh.radius = 0.28 * s
			sh.height = dims.y * s
		"apple", "marble", "stickyball":
			sh = SphereShape3D.new()
			sh.radius = dims.x * 0.5 * s
		_:
			sh = BoxShape3D.new()
			sh.size = dims * s
	if sh is BoxShape3D or sh is CylinderShape3D:
		sh.margin = clampf(minf(dims.x, minf(dims.y, dims.z)) * s * 0.04, 0.0002, 0.04)
	if _shape.size() > 3000:
		_shape.clear()
	_shape[key] = sh
	return sh


static func mesh(kind: String, v: int, dims: Vector3) -> Mesh:
	var key := kind
	if is_building(kind):
		key = "%s%d%.1v" % [kind, v, dims]
	elif kind == "billboard":
		key = "billboard%d" % (v % 5)
	if _mesh.has(key):
		return _mesh[key]
	var path := "res://assets/models/%s.glb" % kind
	var m: Mesh
	if ResourceLoader.exists(path):
		m = _import(path, dims)
	elif is_building(kind):
		m = Buildings.build(kind, v, dims)
	else:
		var k := MeshKit.new()
		_model(k, kind, v, dims)
		for i in k.v.size():
			k.v[i].y -= dims.y * 0.5
		m = k.mesh()
	_mesh[key] = m
	return m


static func forget(kind: String, v: int, dims: Vector3) -> void:
	_mesh.erase("%s%d%.1v" % [kind, v, dims])


static func _import(path: String, dims: Vector3) -> Mesh:
	var root: Node = (load(path) as PackedScene).instantiate()
	var st := SurfaceTool.new()
	var out := ArrayMesh.new()
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			st.clear()
			st.append_from(mi.mesh, i, mi.transform)
			st.commit(out)
			out.surface_set_material(out.get_surface_count() - 1, mi.get_active_material(i))
	root.free()
	var bb := out.get_aabb()
	var fit := ArrayMesh.new()
	var s := dims / bb.size
	for i in out.get_surface_count():
		st.clear()
		st.append_from(out, i, Transform3D(Basis.from_scale(s), -bb.get_center() * s))
		st.commit(fit)
		fit.surface_set_material(i, out.surface_get_material(i))
	return fit


static func _t(c: Color) -> Color:
	return Color(c, 0.0)


static func _wheels(k: MeshKit, w: float, zs: Array, r: float, t := 0.22) -> void:
	for z: float in zs:
		for sx: int in [-1, 1]:
			k.at(Vector3(sx * (w / 2 - t / 2 + 0.01), r, z), Vector3(0, 0, 90))
			k.lathe(Vector3.ZERO, [Vector2(0, -t / 2), Vector2(r * 0.9, -t / 2), Vector2(r, -t * 0.3), Vector2(r, t * 0.3), Vector2(r * 0.9, t / 2), Vector2(0, t / 2)], Color(0.05, 0.05, 0.055), Vector2(0.9, 0), 18)
			k.lathe(Vector3.ZERO, [Vector2(r * 0.6, -t / 2 - 0.012), Vector2(r * 0.55, -t / 2 - 0.02), Vector2(0, -t / 2 - 0.012)], STEEL, Vector2(0.25, 0.9), 12)
			k.lathe(Vector3.ZERO, [Vector2(0, t / 2 + 0.012), Vector2(r * 0.55, t / 2 + 0.02), Vector2(r * 0.6, t / 2 + 0.012)], STEEL, Vector2(0.25, 0.9), 12)
	k.home()


## Vehicle body from side-profile slices: [z, half width, bottom, top].
static func _hull(k: MeshKit, sl: Array, col: Color, m: Vector2) -> void:
	var rows := []
	for s: Array in sl:
		var w: float = s[1]
		var b: float = s[2]
		var t: float = s[3]
		var c := (t - b) * 0.18
		rows.append([Vector3(-w * 0.92, b, s[0]), Vector3(-w, b + c, s[0]), Vector3(-w, t - c, s[0]), Vector3(-w * 0.9, t, s[0]),
			Vector3(w * 0.9, t, s[0]), Vector3(w, t - c, s[0]), Vector3(w, b + c, s[0]), Vector3(w * 0.92, b, s[0])])
	for i in rows.size() - 1:
		for j in 8:
			var a: Vector3 = rows[i][j]
			var b2: Vector3 = rows[i][(j + 1) % 8]
			var c2: Vector3 = rows[i + 1][(j + 1) % 8]
			var d: Vector3 = rows[i + 1][j]
			var nn := (c2 - a).cross(b2 - d).normalized()
			var mid := (a + b2 + c2 + d) / 4.0
			if nn.dot(mid - Vector3(0, (sl[i][2] + sl[i][3]) / 2, mid.z)) < 0:
				nn = -nn
			k._quad(k._vert(a, nn, col, m), k._vert(b2, nn, col, m), k._vert(c2, nn, col, m), k._vert(d, nn, col, m))
	for e: int in [0, -1]:
		var nn := Vector3(0, 0, -1 if e == 0 else 1)
		var ids := []
		for p: Vector3 in rows[e]:
			ids.append(k._vert(p, nn, col, m))
		for j in range(1, 7):
			k._tri(ids[0], ids[j], ids[j + 1])


static func _car(k: MeshKit, w: float, h: float, l: float, taxi: bool) -> void:
	var p := _t(Color.WHITE)
	var pm := Vector2(0.22, 0.35)
	var hw := w / 2
	_hull(k, [[-l / 2, hw * 0.82, 0.32, 0.62], [-l * 0.47, hw * 0.93, 0.24, 0.72], [-l * 0.25, hw, 0.22, 0.88], [l * 0.1, hw, 0.22, 0.93], [l * 0.42, hw * 0.97, 0.24, 0.93], [l / 2, hw * 0.86, 0.34, 0.82]], p, pm)
	_hull(k, [[-l * 0.24, hw * 0.86, 0.85, 0.9], [-l * 0.07, hw * 0.8, 0.85, h - 0.04], [l * 0.22, hw * 0.79, 0.85, h], [l * 0.43, hw * 0.82, 0.85, 0.95]], GLASS, Vector2(0.05, 0.6))
	_hull(k, [[-l * 0.06, hw * 0.76, h - 0.07, h + 0.005], [l * 0.23, hw * 0.75, h - 0.07, h + 0.02]], p, pm)
	for z: float in [-l * 0.06, l * 0.1, l * 0.23]:
		for sx: int in [-1, 1]:
			k.box(Vector3(sx * hw * 0.82, (0.9 + h) / 2, z), Vector3(0.05, h - 0.92, 0.07), p, pm, 0.01)
	for sx: int in [-1, 1]:
		k.box(Vector3(sx * hw * 0.62, 0.62, -l * 0.475), Vector3(0.36, 0.13, 0.12), Color(1, 0.95, 0.85), Vector2(0.1, 1.5), 0.04)
		k.box(Vector3(sx * hw * 0.68, 0.72, l * 0.485), Vector3(0.3, 0.12, 0.1), Color(0.75, 0.04, 0.03), Vector2(0.2, 1.35), 0.03)
		k.box(Vector3(sx * (hw + 0.07), 0.98, -l * 0.17), Vector3(0.16, 0.12, 0.09), p, pm, 0.03)
		k.box(Vector3(sx * hw * 0.985, 0.72, 0.05), Vector3(0.03, 0.03, 0.16), STEEL, Vector2(0.2, 0.9), 0.01)
	k.box(Vector3(0, 0.4, -l * 0.485), Vector3(w * 0.6, 0.14, 0.08), DARK, Vector2(0.5, 0.2), 0.02)
	k.box(Vector3(0, 0.34, 0), Vector3(w * 0.96, 0.16, l * 0.56), DARK, Vector2(0.9, 0), 0.03)
	k.box(Vector3(0, 0.5, l * 0.497), Vector3(0.5, 0.12, 0.02), Color(0.85, 0.83, 0.75))
	_wheels(k, w, [-l * 0.31, l * 0.31], 0.32)
	for sx: int in [-1, 1]:
		for z: float in [-l * 0.16, l * 0.07, l * 0.25]: k.box(Vector3(sx * (hw + 0.002), 0.62, z), Vector3(0.012, 0.5, 0.022), Color(0.25, 0.22, 0.24))
	for i in 4: k.box(Vector3(0, 0.44 + i * 0.05, -l * 0.492), Vector3(w * 0.4, 0.018, 0.05), DARK)
	if taxi:
		k.box(Vector3(0, h + 0.09, l * 0.06), Vector3(0.62, 0.15, 0.2), Color(1, 0.85, 0.5), Vector2(0.3, 1.5), 0.04)
		k.box(Vector3(0, 0.8, 0), Vector3(w * 1.005, 0.09, l * 0.5), DARK)


static func _coach(k: MeshKit, w: float, h: float, l: float, rail: bool) -> void:
	var p := _t(Color.WHITE)
	var pm := Vector2(0.28, 0.25)
	var cream := Color(0.86, 0.8, 0.66)
	k.box(Vector3(0, 0.75, 0), Vector3(w, 0.75, l), p, pm, 0.1)
	k.box(Vector3(0, h - 0.35, 0), Vector3(w, 0.5, l), cream if rail else p, pm, 0.16)
	k.box(Vector3(0, 0.45, 0), Vector3(w * 0.96, 0.12, l * 0.98), Color(0.3, 0.27, 0.24), Vector2(0.8, 0), 0.0)
	var nw := int(l / 1.5)
	for i in nw + 1:
		var z := -l / 2 + 0.06 + (l - 0.12) * i / nw
		for sx: int in [-1, 1]:
			k.box(Vector3(sx * (w / 2 - 0.05), 1.75, z), Vector3(0.09, 1.7, 0.1), cream if rail else p, pm, 0.02)
			if i < nw:
				k.box(Vector3(sx * w * 0.28, 1.0, z + 0.75), Vector3(0.8, 0.1, 0.45), Color(0.45, 0.13, 0.1) if rail else Color(0.15, 0.2, 0.35), Vector2(0.9, 0), 0.04)
				k.box(Vector3(sx * w * 0.28, 1.3, z + 0.98), Vector3(0.8, 0.6, 0.08), Color(0.45, 0.13, 0.1) if rail else Color(0.15, 0.2, 0.35), Vector2(0.9, 0), 0.04)
	for z: int in [-1, 1]:
		k.box(Vector3(0, 1.75, z * (l / 2 - 0.05)), Vector3(0.08, 1.7, 0.06), p, pm)
		k.box(Vector3(0, h - 0.4, z * (l / 2 + 0.005)), Vector3(w * 0.7, 0.26, 0.04), Color(1, 0.72, 0.25), Vector2(0.3, 1.5))
		for sx: int in [-1, 1]:
			k.ball(Vector3(sx * w * 0.36, 0.78, z * (l / 2 + 0.01)), Vector3(0.13, 0.13, 0.05), Color(1, 0.93, 0.78) if z < 0 else Color(0.8, 0.05, 0.03), Vector2(0.1, 1.7), 12)
	for i in 5:
		k.box(Vector3(0, h - 0.63, -l * 0.4 + l * 0.2 * i), Vector3(0.2, 0.05, 1.1), Color(1, 0.86, 0.62), Vector2(0.3, 1.6), 0.02)
	if rail:
		k.box(Vector3(0, h + 0.12, 0), Vector3(0.9, 0.2, 2.6), DARK, Vector2(0.6, 0.4), 0.05)
		for i in 4:
			k.box(Vector3(0, 0.24, [-l * 0.36, -l * 0.26, l * 0.26, l * 0.36][i]), Vector3(w * 0.75, 0.46, 0.46), Color(0.1, 0.1, 0.1), Vector2(0.5, 0.7), 0.2)
	else:
		_wheels(k, w, [-l * 0.33, l * 0.27], 0.46, 0.3)


static func _model(k: MeshKit, kind: String, v: int, d: Vector3) -> void:
	var w := d.x
	var h := d.y
	var l := d.z
	var tn := _t(Color.WHITE)
	var iron := Color(0.09, 0.1, 0.1)
	match kind:
		"car": _car(k, w, h - 0.03, l, false)
		"taxi": _car(k, w, h - 0.18, l, true)
		"van":
			_hull(k, [[-l / 2, w * 0.45, 0.35, 1.05], [-l * 0.42, w * 0.49, 0.28, 1.2], [-l * 0.27, w * 0.5, 0.28, h], [l / 2, w * 0.5, 0.3, h]], tn, Vector2(0.3, 0.2))
			_hull(k, [[-l * 0.435, w * 0.42, 1.2, 1.24], [-l * 0.285, w * 0.44, 1.2, h - 0.12]], GLASS, Vector2(0.05, 0.6))
			for sx: int in [-1, 1]:
				k.box(Vector3(sx * w * 0.5, 1.6, -l * 0.2), Vector3(0.02, 0.6, 0.9), GLASS, Vector2(0.05, 0.6))
				k.box(Vector3(sx * w * 0.34, 0.75, -l * 0.49), Vector3(0.36, 0.2, 0.1), Color(1, 0.95, 0.85), Vector2(0.1, 1.5), 0.04)
				k.box(Vector3(sx * w * 0.42, 1.0, l * 0.5), Vector3(0.16, 0.5, 0.05), Color(0.75, 0.04, 0.03), Vector2(0.2, 1.3), 0.02)
			_wheels(k, w, [-l * 0.32, l * 0.3], 0.36)
		"bus": _coach(k, w, h, l, false)
		"tram": _coach(k, w, h - 0.22, l, true)
		"lamp":
			k.lathe(Vector3.ZERO, [Vector2(0.2, 0), Vector2(0.2, 0.25), Vector2(0.12, 0.4), Vector2(0.1, 1.0), Vector2(0.06, 1.1), Vector2(0.045, h - 0.5)], iron, Vector2(0.5, 0.6), 12)
			k.loft([[Vector3(0, h - 0.6, 0), 0.045, 0.045], [Vector3(0, h - 0.2, -0.1), 0.04, 0.04], [Vector3(0, h - 0.06, -0.4), 0.035, 0.035], [Vector3(0, h - 0.06, -0.75), 0.03, 0.03]], iron, Vector2(0.5, 0.6), 8)
			k.box(Vector3(0, h - 0.07, -0.62), Vector3(0.26, 0.09, 0.5), iron, Vector2(0.5, 0.6), 0.03)
			k.box(Vector3(0, h - 0.125, -0.62), Vector3(0.2, 0.03, 0.42), Color(1, 0.78, 0.48), Vector2(0.3, 2.4))
		"signal":
			k.cyl(Vector3(0, h * 0.4, 0), 0.06, h * 0.8, iron, Vector2(0.5, 0.6), 10)
			k.box(Vector3(0, h - 0.5, -0.05), Vector3(0.32, 0.98, 0.24), iron, Vector2(0.5, 0.2), 0.05)
			for i in 3:
				k.ball(Vector3(0, h - 0.2 - i * 0.3, -0.17), Vector3(0.1, 0.1, 0.04), [Color(1, 0.08, 0.05), Color(0.3, 0.2, 0.02), Color(0.03, 0.25, 0.1)][i], Vector2(0.2, 2.2 if i == 0 else 1.05), 10)
		"bench":
			for i in 4: k.box(Vector3(0, 0.45, -0.22 + i * 0.14), Vector3(w, 0.04, 0.11), WOOD, Vector2(0.65, 0), 0.012)
			for i in 3: k.box(Vector3(0, 0.56 + i * 0.13, 0.28 + i * 0.03), Vector3(w, 0.1, 0.035), WOOD, Vector2(0.65, 0), 0.012)
			for sx: int in [-1, 1]:
				k.box(Vector3(sx * w * 0.42, 0.22, -0.2), Vector3(0.06, 0.44, 0.06), iron, Vector2(0.5, 0.6), 0.015)
				k.box(Vector3(sx * w * 0.42, 0.42, 0.28), Vector3(0.06, 0.85, 0.06), iron, Vector2(0.5, 0.6), 0.015)
				k.box(Vector3(sx * w * 0.42, 0.62, 0.0), Vector3(0.06, 0.05, 0.6), iron, Vector2(0.5, 0.6), 0.02)
		"bin":
			k.lathe(Vector3.ZERO, [Vector2(0.22, 0), Vector2(0.26, 0.06), Vector2(0.27, 0.75), Vector2(0.27, 0.75), Vector2(0.24, 0.75), Vector2(0.23, 0.4)], Color(0.13, 0.2, 0.17), Vector2(0.5, 0.3), 16)
			k.lathe(Vector3(0, 0.88, 0), [Vector2(0.27, 0), Vector2(0.2, 0.08), Vector2(0, 0.12)], Color(0.13, 0.2, 0.17), Vector2(0.5, 0.3), 16)
			for i in 3: k.cyl(Vector3(cos(i * 2.1) * 0.24, 0.82, sin(i * 2.1) * 0.24), 0.015, 0.16, iron)
		"hydrant":
			k.lathe(Vector3.ZERO, [Vector2(0.18, 0), Vector2(0.18, 0.06), Vector2(0.12, 0.08), Vector2(0.12, 0.58), Vector2(0.16, 0.6), Vector2(0.15, 0.7), Vector2(0.08, 0.8), Vector2(0.03, 0.85), Vector2(0, 0.85)], Color(0.68, 0.1, 0.06), Vector2(0.4, 0.1), 16)
			for sx: int in [-1, 1]: k.at(Vector3(sx * 0.15, 0.46, 0), Vector3(0, 0, 90)).cyl(Vector3.ZERO, 0.06, 0.12, Color(0.75, 0.62, 0.2), Vector2(0.35, 0.8), 8)
		"vending":
			k.box(Vector3(0, h / 2, 0), Vector3(w, h, l), Color(0.55, 0.08, 0.07), Vector2(0.35, 0.1), 0.04)
			k.box(Vector3(-0.12, 1.1, -l / 2), Vector3(0.66, 1.3, 0.03), Color(0.9, 0.95, 1.0), Vector2(0.1, 1.35))
			for r in 5:
				for c in 5: k.cyl(Vector3(-0.38 + c * 0.13, 0.6 + r * 0.26, -l / 2 - 0.02), 0.035, 0.14, Color.from_hsv(fmod(r * 0.17 + c * 0.31, 1.0), 0.75, 0.75), Vector2(0.3, 0.3), 8)
			k.box(Vector3(0.36, 1.15, -l / 2 - 0.01), Vector3(0.16, 0.3, 0.03), DARK, Vector2(0.3, 0), 0.01)
			k.box(Vector3(0, 0.28, -l / 2 - 0.005), Vector3(0.6, 0.2, 0.03), Color(0.02, 0.02, 0.02), Vector2(0.3, 0), 0.01)
		"postbox":
			k.lathe(Vector3.ZERO, [Vector2(0.27, 0), Vector2(0.27, 0.12), Vector2(0.23, 0.16), Vector2(0.23, 1.2), Vector2(0.275, 1.22), Vector2(0.27, 1.3), Vector2(0.15, 1.42), Vector2(0, 1.45)], Color(0.62, 0.05, 0.05), Vector2(0.3, 0.1), 20)
			k.box(Vector3(0, 1.05, -0.225), Vector3(0.26, 0.04, 0.03), Color(0.01, 0.01, 0.01))
		"phonebox":
			for sx: int in [-1, 1]:
				for sz: int in [-1, 1]: k.box(Vector3(sx * 0.42, 1.1, sz * 0.42), Vector3(0.1, 2.2, 0.1), Color(0.6, 0.05, 0.05), Vector2(0.35, 0.1), 0.02)
			k.box(Vector3(0, 2.25, 0), Vector3(0.95, 0.28, 0.95), Color(0.6, 0.05, 0.05), Vector2(0.35, 0.1), 0.06)
			k.box(Vector3(0, 2.26, 0), Vector3(0.7, 0.12, 0.97), Color(1, 0.92, 0.75), Vector2(0.3, 1.5))
			for i in 6:
				for a in 3: k.at(Vector3.ZERO, Vector3(0, 90 * (a + 1), 0)).box(Vector3(0, 0.3 + i * 0.35, -0.43), Vector3(0.8, 0.03, 0.03), Color(0.6, 0.05, 0.05))
			k.home().box(Vector3(0, 1.3, 0.36), Vector3(0.3, 0.5, 0.12), DARK, Vector2(0.3, 0.3), 0.03)
		"tree":
			k.loft([[Vector3.ZERO, 0.3, 0.3], [Vector3(0.05, 1.0, 0), 0.2, 0.2], [Vector3(-0.05, 2.8, 0.1), 0.16, 0.16], [Vector3(0.1, 4.6, 0), 0.09, 0.09]], Color(0.3, 0.24, 0.17), Vector2(0.95, 0), 9)
			for q: Array in [[Vector3(0, 5.3, 0), 2.3], [Vector3(1.2, 4.6, 0.6), 1.4], [Vector3(-1.2, 4.8, -0.5), 1.5], [Vector3(0.2, 6.7, 0), 1.35]]:
				k.ball(q[0], Vector3.ONE * q[1], tn, Vector2(1, 0), 14)
		"planter":
			k.box(Vector3(0, 0.25, 0), Vector3(w, 0.5, l), Color(0.42, 0.38, 0.34), Vector2(0.9, 0), 0.04)
			for i in 26:
				var a := i * 2.4
				k.at(Vector3(cos(a) * 0.45 * fmod(i * 0.37, 1.0), 0.65 + fmod(i * 0.21, 0.3), sin(a) * 0.16), Vector3(i * 40, i * 77, i * 23)).box(Vector3.ZERO, Vector3(0.24, 0.02, 0.14), Color(0.16, 0.3, 0.12), Vector2(0.9, 0))
				if i % 4 == 0: k.ball(Vector3(0, 0.12, 0), Vector3.ONE * 0.05, Color(0.8, 0.25, 0.3), Vector2(0.8, 0), 6)
			k.home()
		"cone":
			k.box(Vector3(0, 0.02, 0), Vector3(w, 0.04, l), Color(0.75, 0.24, 0.05), Vector2(0.7, 0), 0.01)
			k.lathe(Vector3.ZERO, [Vector2(0.14, 0.04), Vector2(0.1, 0.25)], Color(0.85, 0.27, 0.05), Vector2(0.6, 0))
			k.lathe(Vector3.ZERO, [Vector2(0.1, 0.25), Vector2(0.07, 0.42)], Color(0.9, 0.9, 0.88), Vector2(0.3, 1.05))
			k.lathe(Vector3.ZERO, [Vector2(0.07, 0.42), Vector2(0.03, 0.68), Vector2(0, 0.7)], Color(0.85, 0.27, 0.05), Vector2(0.6, 0))
		"crate":
			k.box(Vector3(0, h / 2, 0), Vector3(w, h, l) * 0.94, WOOD * 0.8, Vector2(0.9, 0))
			for a in 4:
				k.at(Vector3.ZERO, Vector3(0, a * 90, 0))
				for y: float in [0.06, h - 0.06]: k.box(Vector3(0, y, -l / 2 + 0.02), Vector3(w, 0.12, 0.04), WOOD, Vector2(0.8, 0), 0.01)
				k.box(Vector3(-w / 2 + 0.06, h / 2, -l / 2 + 0.018), Vector3(0.12, h, 0.045), WOOD, Vector2(0.8, 0), 0.01)
				k.at(Vector3(0, h / 2, -l / 2 + 0.025).rotated(Vector3.UP, a * PI / 2), Vector3(0, a * 90, 45)).box(Vector3.ZERO, Vector3(1.0, 0.1, 0.03), WOOD, Vector2(0.8, 0))
			k.home()
		"barrel":
			k.lathe(Vector3.ZERO, [Vector2(0, 0), Vector2(0.25, 0), Vector2(0.25, 0), Vector2(0.3, 0.3), Vector2(0.31, 0.46), Vector2(0.3, 0.62), Vector2(0.25, h), Vector2(0.25, h), Vector2(0.23, h), Vector2(0.23, h - 0.03), Vector2(0, h - 0.03)], WOOD, Vector2(0.8, 0), 18)
			for y: float in [0.12, 0.32, 0.6, 0.8]: k.lathe(Vector3.ZERO, [Vector2(0.283 + 0.03 * (1.0 - absf(y - 0.46) * 2.4), y - 0.025), Vector2(0.283 + 0.03 * (1.0 - absf(y - 0.46) * 2.4), y + 0.025)], iron, Vector2(0.4, 0.8), 18)
		"pallet":
			k.box(Vector3(0, h / 2, 0), Vector3(w, h, l) * 0.985, tn, Vector2(0.55, 0.3))
			for i in 20:
				for sx: int in [-1, 1]: k.box(Vector3(sx * w * 0.495, h / 2, -l * 0.47 + i * l * 0.0495), Vector3(0.05, h * 0.92, l * 0.022), tn, Vector2(0.55, 0.3))
			for sx: int in [-1, 1]: k.box(Vector3(sx * 0.3, h / 2, -l / 2), Vector3(0.05, h * 0.9, 0.06), STEEL, Vector2(0.4, 0.8), 0.01)
		"table":
			k.cyl(Vector3(0, h - 0.02, 0), w / 2, 0.035, Color(0.75, 0.72, 0.66), Vector2(0.25, 0), 28)
			k.cyl(Vector3(0, h / 2, 0), 0.03, h - 0.04, iron, Vector2(0.4, 0.7), 10)
			k.lathe(Vector3.ZERO, [Vector2(0.24, 0), Vector2(0.22, 0.02), Vector2(0.03, 0.05)], iron, Vector2(0.4, 0.7), 18)
		"chair":
			k.box(Vector3(0, 0.45, 0), Vector3(w * 0.95, 0.04, 0.42), WOOD, Vector2(0.5, 0), 0.015)
			for sx: int in [-1, 1]:
				k.at(Vector3(sx * 0.18, 0.22, -0.17), Vector3(4, 0, sx * 3)).cyl(Vector3.ZERO, 0.014, 0.45, iron, Vector2(0.4, 0.7), 8)
				k.at(Vector3(sx * 0.18, 0.44, 0.19), Vector3(-6, 0, 0)).cyl(Vector3.ZERO, 0.014, 0.88, iron, Vector2(0.4, 0.7), 8)
			k.home()
			for i in 3: k.box(Vector3(0, 0.6 + i * 0.11, 0.2 + i * 0.012), Vector3(0.38, 0.06, 0.02), WOOD, Vector2(0.5, 0), 0.008)
		"sofa", "armchair":
			var sw := w
			k.box(Vector3(0, 0.26, 0.02), Vector3(sw * 0.96, 0.26, l * 0.92), tn, Vector2(0.95, 0), 0.05)
			k.box(Vector3(0, 0.56, l * 0.36), Vector3(sw * 0.94, 0.58, l * 0.26), tn, Vector2(0.95, 0), 0.1)
			for sx: int in [-1, 1]:
				k.box(Vector3(sx * (sw / 2 - 0.1), 0.42, 0), Vector3(0.2, 0.46, l * 0.95), tn, Vector2(0.95, 0), 0.085)
				for sz: int in [-1, 1]: k.cyl(Vector3(sx * sw * 0.42, 0.07, sz * l * 0.38), 0.03, 0.14, WOOD * 0.6, Vector2(0.4, 0), 8, 0.02)
			var nc := 3 if kind == "sofa" else 1
			var cw := (sw - 0.42) / nc
			for i in nc:
				var x := -sw / 2 + 0.21 + cw * (i + 0.5)
				k.box(Vector3(x, 0.45, -0.07), Vector3(cw * 0.98, 0.17, l * 0.66), _t(Color(0.88, 0.88, 0.88)), Vector2(0.95, 0), 0.06)
				k.at(Vector3(x, 0.68, l * 0.17), Vector3(-10, 0, 0)).box(Vector3.ZERO, Vector3(cw * 0.95, 0.4, 0.17), _t(Color(0.88, 0.88, 0.88)), Vector2(0.95, 0), 0.07)
				k.home()
		"bed":
			k.box(Vector3(0, 0.2, 0), Vector3(w, 0.2, l), WOOD, Vector2(0.5, 0), 0.03)
			k.box(Vector3(0, 0.4, 0), Vector3(w * 0.96, 0.24, l * 0.96), Color(0.85, 0.83, 0.78), Vector2(0.95, 0), 0.07)
			k.box(Vector3(0, 0.47, -0.25), Vector3(w, 0.2, l * 0.72), tn, Vector2(0.95, 0), 0.08)
			k.box(Vector3(0, 0.55, l / 2 - 0.04), Vector3(w, 1.0, 0.08), WOOD, Vector2(0.5, 0), 0.035)
			for sx: int in [-1, 1]:
				k.box(Vector3(sx * w * 0.24, 0.58, l * 0.32), Vector3(w * 0.4, 0.14, 0.36), Color(0.92, 0.9, 0.86), Vector2(0.95, 0), 0.065)
				for sz: int in [-1, 1]: k.box(Vector3(sx * w * 0.45, 0.06, sz * l * 0.45), Vector3(0.08, 0.12, 0.08), WOOD * 0.6)
		"bathtub":
			var por := Color(0.93, 0.92, 0.89)
			k.at(Vector3.ZERO, Vector3.ZERO, Vector3(w / 1.7, 1, 1))
			k.lathe(Vector3.ZERO, [Vector2(0.0, 0.12), Vector2(0.5, 0.12), Vector2(0.68, 0.22), Vector2(0.77, 0.56), Vector2(0.84, 0.6), Vector2(0.82, 0.62), Vector2(0.75, 0.61), Vector2(0.7, 0.5), Vector2(0.62, 0.25), Vector2(0.45, 0.17), Vector2(0, 0.16)], por, Vector2(0.08, 0), 28)
			k.home()
			for sx: int in [-1, 1]:
				for sz: int in [-1, 1]: k.ball(Vector3(sx * 0.2, 0.07, sz * 0.5), Vector3(0.05, 0.08, 0.06), Color(0.7, 0.55, 0.25), Vector2(0.25, 0.95), 8)
			k.loft([[Vector3(0, 0.5, 0.82), 0.02, 0.02], [Vector3(0, 0.62, 0.8), 0.02, 0.02], [Vector3(0, 0.62, 0.68), 0.018, 0.018]], Color(0.7, 0.55, 0.25), Vector2(0.2, 0.95), 8)
		"desk":
			k.box(Vector3(0, h - 0.025, 0), Vector3(w, 0.05, l), WOOD, Vector2(0.35, 0), 0.012)
			k.box(Vector3(w * 0.33, h * 0.48, 0), Vector3(w * 0.28, h * 0.9, l * 0.9), WOOD * 0.85, Vector2(0.45, 0), 0.01)
			for i in 3: k.box(Vector3(w * 0.33, 0.2 + i * 0.22, -l * 0.455), Vector3(0.14, 0.02, 0.03), STEEL, Vector2(0.2, 0.9))
			for sz: int in [-1, 1]: k.box(Vector3(-w * 0.45, h * 0.47, sz * l * 0.4), Vector3(0.05, h * 0.94, 0.05), WOOD * 0.85)
		"fridge":
			var fw := Color(0.82, 0.85, 0.83)
			k.box(Vector3(0, h / 2 + 0.02, 0.03), Vector3(w, h - 0.06, l - 0.08), fw, Vector2(0.25, 0.1), 0.05)
			k.box(Vector3(0, 0.68, -l / 2 + 0.04), Vector3(w * 0.98, 1.18, 0.07), fw, Vector2(0.22, 0.1), 0.03)
			k.box(Vector3(0, 1.56, -l / 2 + 0.04), Vector3(w * 0.98, 0.52, 0.07), fw, Vector2(0.22, 0.1), 0.03)
			for y: float in [1.0, 1.45]: k.box(Vector3(w * 0.38, y, -l / 2 - 0.005), Vector3(0.03, 0.26, 0.04), STEEL, Vector2(0.15, 0.95), 0.012)
			k.box(Vector3(-0.1, 1.1, -l / 2 + 0.002), Vector3(0.12, 0.15, 0.004), Color(0.95, 0.9, 0.6))
		"piano":
			var pw := Color(0.09, 0.05, 0.035)
			k.box(Vector3(0, h / 2, 0.14), Vector3(w, h, 0.36), pw, Vector2(0.12, 0), 0.02)
			k.box(Vector3(0, 0.68, -0.12), Vector3(w, 0.08, 0.38), pw, Vector2(0.12, 0), 0.015)
			k.box(Vector3(0, 0.73, -0.18), Vector3(w * 0.9, 0.025, 0.17), Color(0.93, 0.91, 0.85), Vector2(0.15, 0))
			for i in 35:
				if i % 7 in [0, 1, 3, 4, 5]: k.box(Vector3(-w * 0.43 + i * w * 0.0252, 0.75, -0.15), Vector3(0.016, 0.03, 0.1), Color(0.02, 0.02, 0.02), Vector2(0.15, 0))
			for sx: int in [-1, 1]: k.box(Vector3(sx * w * 0.47, 0.34, -0.2), Vector3(0.07, 0.68, 0.09), pw, Vector2(0.12, 0), 0.02)
		"arcade":
			_hull(k, [[-l * 0.45, w * 0.48, 0.0, 0.95], [-l * 0.2, w * 0.48, 0.0, 1.05], [-l * 0.1, w * 0.48, 0, h], [l / 2, w * 0.48, 0, h]], Color(0.06, 0.05, 0.12), Vector2(0.3, 0.1))
			k.at(Vector3(0, 1.3, -l * 0.17), Vector3(-14, 0, 0)).box(Vector3.ZERO, Vector3(w * 0.78, 0.5, 0.04), Color(0.2, 0.9, 0.85), Vector2(0.1, 1.8), 0.01)
			k.home().box(Vector3(0, h - 0.13, -l * 0.13), Vector3(w * 0.9, 0.22, 0.06), Color(1.0, 0.25, 0.6), Vector2(0.3, 1.9))
			for i in 4: k.ball(Vector3(-0.05 + i * 0.08, 1.02, -l * 0.33), Vector3(0.022, 0.015, 0.022), Color.from_hsv(i * 0.25, 0.9, 1), Vector2(0.2, 1.8), 8)
			k.cyl(Vector3(-0.2, 1.06, -l * 0.33), 0.008, 0.1, STEEL).ball(Vector3(-0.2, 1.12, -l * 0.33), Vector3.ONE * 0.022, Color(0.9, 0.1, 0.1), Vector2(0.2, 0), 8)
		"wardrobe":
			k.box(Vector3(0, h / 2, 0), Vector3(w, h, l), WOOD * 0.8, Vector2(0.4, 0), 0.03)
			for sx: int in [-1, 1]:
				k.box(Vector3(sx * w * 0.24, h * 0.53, -l / 2 - 0.01), Vector3(w * 0.42, h * 0.84, 0.03), WOOD, Vector2(0.35, 0), 0.012)
				k.ball(Vector3(sx * 0.06, h * 0.5, -l / 2 - 0.05), Vector3.ONE * 0.025, Color(0.7, 0.55, 0.25), Vector2(0.2, 0.9), 8)
		"rug":
			k.box(Vector3(0, h / 2, 0), Vector3(w, h, l), tn, Vector2(1, 0), 0.01)
			k.box(Vector3(0, h * 0.55, 0), Vector3(w * 0.86, h, l * 0.8), Color(0.75, 0.68, 0.52), Vector2(1, 0), 0.01)
			k.box(Vector3(0, h * 0.6, 0), Vector3(w * 0.8, h, l * 0.72), tn, Vector2(1, 0), 0.01)
		"duck", "bigduck":
			var y := Color(0.95, 0.72, 0.06)
			k.at(Vector3.ZERO, Vector3.ZERO, d)
			k.loft([[Vector3(0, 0.3, -0.4), 0.2, 0.12], [Vector3(0, 0.27, -0.25), 0.42, 0.26], [Vector3(0, 0.27, 0.02), 0.5, 0.27], [Vector3(0, 0.33, 0.28), 0.36, 0.2], [Vector3(0, 0.46, 0.44), 0.12, 0.08], [Vector3(0, 0.54, 0.5), 0.02, 0.02]], y, Vector2(0.25, 0), 20)
			k.ball(Vector3(0, 0.72, -0.2), Vector3(0.29, 0.28, 0.25), y, Vector2(0.25, 0), 20)
			k.ball(Vector3(0, 0.67, -0.44), Vector3(0.12, 0.04, 0.09), Color(0.9, 0.3, 0.04), Vector2(0.3, 0), 12)
			for sx: int in [-1, 1]:
				k.ball(Vector3(sx * 0.17, 0.79, -0.37), Vector3(0.035, 0.05, 0.03), Color(0.01, 0.01, 0.01), Vector2(0.05, 0), 10)
				k.at(Vector3(sx * 0.46 * w, 0.33 * h, 0.08 * l), Vector3(0, 0, sx * -8), d).ball(Vector3.ZERO, Vector3(0.07, 0.15, 0.24), y, Vector2(0.25, 0), 12)
				k.at(Vector3.ZERO, Vector3.ZERO, d)
		"sandwich":
			var br := Color(0.78, 0.57, 0.32)
			k.box(Vector3(0, 0.009, 0), Vector3(w * 0.95, 0.018, l * 0.95), br, Vector2(0.9, 0), 0.006)
			k.box(Vector3(0, 0.051, 0), Vector3(w * 0.95, 0.018, l * 0.95), br, Vector2(0.9, 0), 0.006)
			k.box(Vector3(0.002, 0.021, 0), Vector3(w * 0.99, 0.006, l * 0.96), Color(0.85, 0.5, 0.45), Vector2(0.4, 0), 0.002)
			k.box(Vector3(0, 0.0275, 0.002), Vector3(w * 0.96, 0.006, l * 0.99), Color(0.95, 0.75, 0.2), Vector2(0.4, 0), 0.002)
			for i in 9: k.at(Vector3(cos(i * 0.7) * w * 0.4, 0.036, sin(i * 0.7) * l * 0.4), Vector3(8 * sin(i * 3.0), i * 40, 8)).box(Vector3.ZERO, Vector3(0.035, 0.005, 0.035), Color(0.35, 0.55, 0.15), Vector2(0.5, 0), 0.002)
			k.home()
		"hotdog":
			for sx: int in [-1, 1]: k.loft([[Vector3(sx * 0.013, 0.02, -l * 0.46), 0.006, 0.008], [Vector3(sx * 0.015, 0.02, -l * 0.4), 0.013, 0.019], [Vector3(sx * 0.015, 0.02, l * 0.4), 0.013, 0.019], [Vector3(sx * 0.013, 0.02, l * 0.46), 0.006, 0.008]], Color(0.82, 0.58, 0.3), Vector2(0.85, 0))
			k.loft([[Vector3(0, 0.034, -l * 0.5), 0.004, 0.004], [Vector3(0, 0.034, -l * 0.46), 0.012, 0.012], [Vector3(0, 0.034, l * 0.46), 0.012, 0.012], [Vector3(0, 0.034, l * 0.5), 0.004, 0.004]], Color(0.6, 0.2, 0.1), Vector2(0.25, 0))
			var must := []
			for i in 24: must.append([Vector3(sin(i * 1.3) * 0.006, 0.048, -l * 0.42 + l * 0.84 * i / 23.0), 0.0025, 0.0025])
			k.loft(must, Color(0.95, 0.72, 0.05), Vector2(0.2, 0), 6)
		"donut":
			var prof := []
			for i in 13: prof.append(Vector2(0.033 + 0.017 * cos(i * TAU / 12), 0.0175 + 0.0175 * sin(i * TAU / 12)))
			k.lathe(Vector3.ZERO, prof, Color(0.75, 0.48, 0.22), Vector2(0.7, 0), 24)
			prof = []
			for i in 7: prof.append(Vector2(0.033 + 0.0178 * cos(0.1 + i * 2.94 / 6), 0.0178 + 0.0178 * sin(0.1 + i * 2.94 / 6)))
			k.lathe(Vector3.ZERO, prof, Color(0.9, 0.42, 0.55), Vector2(0.15, 0), 24)
			for i in 40: k.at(Vector3(cos(i * 2.4) * (0.024 + fmod(i * 0.37, 0.018)), 0.0355, sin(i * 2.4) * (0.024 + fmod(i * 0.37, 0.018))), Vector3(0, i * 50, 0)).box(Vector3.ZERO, Vector3(0.005, 0.0015, 0.0015), Color.from_hsv(fmod(i * 0.21, 1), 0.7, 0.95), Vector2(0.3, 0))
			k.home()
		"pizza":
			k.lathe(Vector3.ZERO, [Vector2(0, 0), Vector2(0.155, 0), Vector2(0.17, 0.014), Vector2(0.158, 0.028), Vector2(0.145, 0.016)], Color(0.8, 0.55, 0.28), Vector2(0.85, 0), 28)
			k.cyl(Vector3(0, 0.012, 0), 0.148, 0.01, Color(0.93, 0.7, 0.3), Vector2(0.45, 0), 28)
			for i in 14: k.cyl(Vector3(cos(i * 2.4) * 0.035 * sqrt(i), 0.018, sin(i * 2.4) * 0.035 * sqrt(i)), 0.018, 0.005, Color(0.65, 0.12, 0.07), Vector2(0.35, 0), 12)
		"cake":
			var ic := Color(0.95, 0.92, 0.88)
			for i in 3:
				var rr := 0.25 - i * 0.07
				k.lathe(Vector3(0, i * 0.2, 0), [Vector2(rr, 0), Vector2(rr, 0.18), Vector2(rr - 0.015, 0.2), Vector2(0, 0.2)], ic, Vector2(0.45, 0), 28)
				for j in 18 - i * 4: k.ball(Vector3(cos(j * TAU / (18 - i * 4)) * rr, i * 0.2 + 0.015, sin(j * TAU / (18 - i * 4)) * rr), Vector3.ONE * 0.018, Color(0.9, 0.7, 0.72), Vector2(0.4, 0), 6)
			k.cyl(Vector3(-0.025, 0.665, 0), 0.014, 0.1, Color(0.05, 0.05, 0.06), Vector2(0.4, 0), 8).ball(Vector3(-0.025, 0.73, 0), Vector3.ONE * 0.018, Color(0.8, 0.6, 0.48))
			k.cyl(Vector3(0.025, 0.65, 0), 0.03, 0.1, Color(0.97, 0.97, 0.97), Vector2(0.6, 0), 10, 0.01).ball(Vector3(0.025, 0.72, 0), Vector3.ONE * 0.018, Color(0.6, 0.42, 0.3))
			k.box(Vector3(0.08, 0.05, -0.245), Vector3(0.05, 0.09, 0.012), Color(0.35, 0.2, 0.12), Vector2(0.6, 0), 0.004)
			k.box(Vector3(-0.06, 0.1, -0.243), Vector3(0.045, 0.045, 0.012), Color(1, 0.8, 0.4), Vector2(0.3, 1.8))
		"apple":
			k.lathe(Vector3.ZERO, [Vector2(0, 0.006), Vector2(0.018, 0), Vector2(0.034, 0.02), Vector2(0.04, 0.045), Vector2(0.032, 0.066), Vector2(0.014, 0.071), Vector2(0, 0.062)], Color(0.65, 0.07, 0.06), Vector2(0.2, 0), 18)
			k.cyl(Vector3(0, 0.074, 0), 0.0015, 0.022, WOOD * 0.6)
		"cup":
			k.lathe(Vector3.ZERO, [Vector2(0, 0), Vector2(0.028, 0), Vector2(0.028, 0), Vector2(0.04, 0.105)], tn, Vector2(0.8, 0), 18)
			k.lathe(Vector3.ZERO, [Vector2(0.0425, 0.103), Vector2(0.0425, 0.112), Vector2(0.037, 0.12), Vector2(0, 0.118)], Color(0.95, 0.95, 0.93), Vector2(0.35, 0), 18)
		"matchbox":
			k.box(Vector3(0, h / 2, 0), d, Color(0.85, 0.7, 0.25), Vector2(0.8, 0), 0.0005).box(Vector3(0, h * 0.98, 0), Vector3(w * 0.7, 0.001, l * 0.6), Color(0.65, 0.1, 0.08))
			for sz: int in [-1, 1]: k.box(Vector3(0, h / 2, sz * l / 2), Vector3(w, h * 0.7, 0.0006), Color(0.22, 0.12, 0.1), Vector2(1, 0))
		"pigeon":
			var g := Color(0.5, 0.54, 0.62)
			k.at(Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.344)
			k.loft([[Vector3(0, 0.48, 0.78), 0.10, 0.02], [Vector3(0, 0.42, 0.36), 0.15, 0.12], [Vector3(0, 0.40, 0.12), 0.23, 0.2], [Vector3(0, 0.42, -0.12), 0.22, 0.21], [Vector3(0, 0.52, -0.27), 0.14, 0.15], [Vector3(0, 0.78, -0.33), 0.09, 0.09]], g, Vector2(1, 0), 16)
			k.ball(Vector3(0, 0.82, -0.33), Vector3(0.1, 0.1, 0.11), g * 0.9).loft([[Vector3(0, 0.81, -0.42), 0.035, 0.03], [Vector3(0, 0.78, -0.54), 0.004, 0.004]], Color(0.9, 0.6, 0.25), Vector2(1, 0), 8)
			for sx: int in [-1, 1]:
				k.ball(Vector3(sx * 0.075, 0.85, -0.38), Vector3.ONE * 0.04, Color.WHITE).ball(Vector3(sx * 0.09, 0.85, -0.405), Vector3.ONE * 0.018, Color(0.03, 0.03, 0.04))
				k.ball(Vector3(sx * 0.2, 0.46, 0.12), Vector3(0.05, 0.13, 0.36), g * 0.75).cyl(Vector3(sx * 0.08, 0.12, 0.03), 0.018, 0.24, Color(0.9, 0.45, 0.35))
			k.home()
		"paperplane":
			var pp := Color(0.95, 0.95, 0.92)
			for sx: int in [-1, 1]:
				for up: int in [-1, 1]:
					var nn := Vector3(0, up, 0)
					var a := k._vert(Vector3(sx * 0.004, 0.045, -l / 2), nn, pp, Vector2(0.9, 0))
					var b := k._vert(Vector3(sx * w / 2, 0.05, l / 2), nn, pp, Vector2(0.9, 0))
					var c := k._vert(Vector3(sx * 0.006, 0.042, l / 2), nn, pp, Vector2(0.9, 0))
					k._tri(a, b, c)
					var n2 := Vector3(up, 0, 0)
					k._tri(k._vert(Vector3(sx * 0.004, 0.044, -l / 2), n2, pp, Vector2(0.9, 0)), k._vert(Vector3(sx * 0.006, 0.042, l / 2), n2, pp, Vector2(0.9, 0)), k._vert(Vector3(0, 0.0, l / 2), n2, pp, Vector2(0.9, 0)))
		"vacuum":
			k.lathe(Vector3.ZERO, [Vector2(0.15, 0.01), Vector2(0.17, 0.025), Vector2(0.17, 0.07), Vector2(0.155, 0.082), Vector2(0, 0.082)], Color(0.1, 0.1, 0.11), Vector2(0.2, 0.1), 32)
			k.cyl(Vector3(0, 0.084, 0), 0.05, 0.01, STEEL, Vector2(0.2, 0.9), 24)
			k.box(Vector3(0, 0.086, -0.1), Vector3(0.03, 0.004, 0.012), Color(0.2, 0.9, 0.5), Vector2(0.2, 2.2), 0.001)
		"suitcase":
			k.box(Vector3(0, 0.24, 0), Vector3(w, 0.48, l), tn, Vector2(0.55, 0), 0.05)
			for sx: int in [-1, 1]:
				k.box(Vector3(sx * w * 0.28, 0.24, 0), Vector3(0.05, 0.49, l * 1.02), Color(0.35, 0.2, 0.1), Vector2(0.6, 0), 0.01)
				k.box(Vector3(sx * w * 0.28, 0.4, -l / 2), Vector3(0.06, 0.05, 0.02), Color(0.8, 0.62, 0.25), Vector2(0.2, 0.95), 0.008)
				k.cyl(Vector3(sx * 0.09, 0.505, 0), 0.012, 0.05, Color(0.35, 0.2, 0.1))
			k.box(Vector3(0, 0.535, 0), Vector3(0.22, 0.025, 0.035), Color(0.35, 0.2, 0.1), Vector2(0.6, 0), 0.01)
		"shoebox":
			k.box(Vector3(0, 0.05, 0), Vector3(w * 0.96, 0.1, l * 0.95), Color(0.6, 0.45, 0.3), Vector2(0.9, 0))
			k.box(Vector3(0, 0.11, 0), Vector3(w, 0.04, l), Color(0.75, 0.22, 0.15), Vector2(0.8, 0), 0.002)
			k.box(Vector3(0, 0.11, -l / 2), Vector3(0.09, 0.025, 0.003), Color(0.95, 0.93, 0.88))
		"robot":
			var rc := Color(0.55, 0.12, 0.1)
			k.box(Vector3(0, 0.125, 0), Vector3(0.09, 0.085, 0.065), rc, Vector2(0.3, 0.6), 0.008)
			k.box(Vector3(0, 0.2, 0), Vector3(0.06, 0.05, 0.05), Color(0.35, 0.45, 0.5), Vector2(0.3, 0.7), 0.008)
			k.cyl(Vector3(0, 0.232, 0), 0.003, 0.02, STEEL)
			for sx: int in [-1, 1]:
				k.ball(Vector3(sx * 0.014, 0.206, -0.025), Vector3.ONE * 0.008, Color(1, 0.75, 0.2), Vector2(0.2, 2.5), 10)
				k.box(Vector3(sx * 0.022, 0.045, 0), Vector3(0.03, 0.085, 0.045), Color(0.35, 0.45, 0.5), Vector2(0.3, 0.7), 0.005)
				k.box(Vector3(sx * 0.022, 0.01, -0.008), Vector3(0.036, 0.02, 0.07), rc, Vector2(0.3, 0.6), 0.005)
				k.box(Vector3(sx * 0.058, 0.12, 0), Vector3(0.02, 0.085, 0.03), Color(0.35, 0.45, 0.5), Vector2(0.3, 0.7), 0.005)
			k.box(Vector3(0, 0.13, -0.034), Vector3(0.05, 0.035, 0.004), Color(0.2, 0.8, 0.9), Vector2(0.2, 1.8), 0.001)
		"trombone":
			var br := Color(0.85, 0.62, 0.2)
			k.at(Vector3(0, 0.12, -0.36), Vector3(-90, 0, 0)).lathe(Vector3.ZERO, [Vector2(0.011, 0), Vector2(0.018, 0.08), Vector2(0.045, 0.15), Vector2(0.115, 0.2), Vector2(0.11, 0.2), Vector2(0.04, 0.15), Vector2(0.012, 0.06)], br, Vector2(0.15, 1.0), 24)
			k.home().loft([[Vector3(0, 0.12, -0.36), 0.01, 0.01], [Vector3(0, 0.12, 0.35), 0.01, 0.01], [Vector3(0.05, 0.12, 0.42), 0.01, 0.01], [Vector3(0.1, 0.12, 0.35), 0.01, 0.01], [Vector3(0.1, 0.12, -0.5), 0.009, 0.009]], br, Vector2(0.15, 1.0), 10)
			k.loft([[Vector3(0.02, 0.12, -0.5), 0.009, 0.009], [Vector3(0.02, 0.12, 0.1), 0.009, 0.009]], br, Vector2(0.15, 1.0), 10)
		"blower":
			k.box(Vector3(0, 0.15, 0.2), Vector3(0.2, 0.22, 0.32), Color(0.8, 0.35, 0.05), Vector2(0.4, 0), 0.05)
			k.at(Vector3(0, 0.12, -0.2), Vector3(-90, 0, 0)).lathe(Vector3.ZERO, [Vector2(0.07, -0.2), Vector2(0.055, 0.1), Vector2(0.04, 0.27), Vector2(0.034, 0.27), Vector2(0.03, 0)], DARK, Vector2(0.5, 0), 16)
			k.home().loft([[Vector3(0, 0.24, 0.06), 0.02, 0.02], [Vector3(0, 0.32, 0.12), 0.02, 0.02], [Vector3(0, 0.32, 0.28), 0.02, 0.02], [Vector3(0, 0.24, 0.34), 0.02, 0.02]], DARK, Vector2(0.6, 0), 8)
		"umbrella":
			k.lathe(Vector3.ZERO, [Vector2(0.5, 0.58), Vector2(0.4, 0.71), Vector2(0.2, 0.8), Vector2(0, 0.83)], tn, Vector2(0.8, 0), 8)
			k.lathe(Vector3.ZERO, [Vector2(0, 0.815), Vector2(0.2, 0.785), Vector2(0.4, 0.695), Vector2(0.49, 0.58)], tn * Color(0.6, 0.6, 0.6, 1), Vector2(0.8, 0), 8)
			k.cyl(Vector3(0, 0.45, 0), 0.008, 0.8, STEEL, Vector2(0.2, 0.9), 8).loft([[Vector3(0, 0.08, 0), 0.012, 0.012], [Vector3(0, 0.01, 0.02), 0.012, 0.012], [Vector3(0, 0.02, 0.06), 0.012, 0.012]], WOOD, Vector2(0.4, 0), 8)
		"tire": 
			k.at(Vector3(0, h / 2, 0), Vector3(0, 0, 90))
			k.lathe(Vector3.ZERO, [Vector2(0.18, -0.1), Vector2(0.28, -0.11), Vector2(0.31, -0.06), Vector2(0.31, 0.06), Vector2(0.28, 0.11), Vector2(0.18, 0.1)], Color(0.05, 0.05, 0.055), Vector2(0.9, 0), 24).cyl(Vector3.ZERO, 0.185, 0.14, STEEL, Vector2(0.25, 0.9), 16).home()
		"fan":
			k.cyl(Vector3(0, 0.015, 0), 0.1, 0.03, Color(0.3, 0.45, 0.45), Vector2(0.3, 0.1), 18).cyl(Vector3(0, 0.15, 0.02), 0.015, 0.26, STEEL)
			k.at(Vector3(0, 0.32, 0), Vector3(90, 0, 0)).cyl(Vector3(0, 0.05, 0), 0.05, 0.1, Color(0.3, 0.45, 0.45), Vector2(0.3, 0.1))
			for i in 4: k.at(Vector3(0, 0.32, -0.03), Vector3(25, 0, i * 90)).box(Vector3(0, 0.08, 0), Vector3(0.07, 0.13, 0.004), Color(0.8, 0.85, 0.85), Vector2(0.3, 0.2))
			for i in 12: k.at(Vector3(0, 0.32, -0.06), Vector3(0, 0, i * 30)).box(Vector3(0, 0.09, 0), Vector3(0.003, 0.17, 0.003), STEEL, Vector2(0.2, 0.9))
			k.home()
		"spring":
			var co := []
			for i in 49: co.append([Vector3(cos(i * TAU / 12) * 0.05, 0.005 + 0.19 * i / 48.0, sin(i * TAU / 12) * 0.05), 0.005, 0.005])
			k.loft(co, STEEL, Vector2(0.2, 0.95), 6)
		"extinguisher":
			k.lathe(Vector3.ZERO, [Vector2(0, 0), Vector2(0.085, 0), Vector2(0.09, 0.02), Vector2(0.09, 0.36), Vector2(0.05, 0.43), Vector2(0.025, 0.45), Vector2(0.025, 0.48)], Color(0.7, 0.05, 0.04), Vector2(0.25, 0.1), 18)
			k.box(Vector3(0, 0.51, -0.03), Vector3(0.03, 0.05, 0.14), DARK, Vector2(0.4, 0.4), 0.01).box(Vector3(0, 0.22, -0.088), Vector3(0.09, 0.12, 0.01), Color(0.92, 0.9, 0.85))
		"watertank":
			for sx: int in [-1, 1]:
				for sz: int in [-1, 1]: k.box(Vector3(sx, 0.75, sz), Vector3(0.14, 1.5, 0.14), iron, Vector2(0.6, 0.6))
			k.lathe(Vector3(0, 1.5, 0), [Vector2(0, 0), Vector2(1.4, 0), Vector2(1.4, 0), Vector2(1.45, 1.1), Vector2(1.4, 2.2), Vector2(1.5, 2.2), Vector2(1.5, 2.25), Vector2(0, 3.1)], WOOD * 0.7, Vector2(0.95, 0), 20)
			for i in 4: k.lathe(Vector3(0, 1.75 + i * 0.55, 0), [Vector2(1.46, -0.03), Vector2(1.46, 0.03)], iron, Vector2(0.4, 0.8), 20)
		"acunit":
			k.box(Vector3(0, 0.58, 0), Vector3(w, 1.0, l), Color(0.6, 0.61, 0.6), Vector2(0.5, 0.4), 0.03)
			k.cyl(Vector3(-0.35, 1.09, 0), 0.36, 0.03, DARK, Vector2(0.7, 0.2), 20)
			for i in 9: k.box(Vector3(0.42, 0.2 + i * 0.09, -l / 2 - 0.003), Vector3(0.6, 0.03, 0.02), DARK)
			for i in 4: k.at(Vector3(-0.35, 1.11, 0), Vector3(0, i * 45, 0)).box(Vector3.ZERO, Vector3(0.7, 0.01, 0.015), STEEL, Vector2(0.3, 0.8))
			k.home()
		"billboard":
			for sx: int in [-1, 1]: k.box(Vector3(sx * 3, 1.25, 0.1), Vector3(0.25, 2.5, 0.25), iron, Vector2(0.6, 0.6))
			k.box(Vector3(0, 4.4, 0), Vector3(w, 4.2, 0.3), iron, Vector2(0.6, 0.5), 0.04)
			var bc: Color = [Color(0.1, 0.55, 0.75), Color(0.85, 0.3, 0.12), Color(0.55, 0.12, 0.45), Color(0.15, 0.5, 0.3), Color(0.9, 0.65, 0.15)][v % 5]
			k.box(Vector3(0, 4.4, -0.17), Vector3(w * 0.96, 3.9, 0.03), bc, Vector2(0.4, 1.5))
			for i in 3: k.at(Vector3(-2.4 + i * 2.4, 4.4, -0.2)).ball(Vector3.ZERO, Vector3.ONE * Vector3([0.35, 0.75, 1.3][i], [0.35, 0.75, 1.3][i], 0.06), Color(1, 0.95, 0.85), Vector2(0.3, 1.9), 20)
			k.home()
		"stall":
			k.box(Vector3(0, 0.75, 0), Vector3(2.0, 0.8, 1.1), Color(0.7, 0.68, 0.62), Vector2(0.25, 0.7), 0.04)
			k.box(Vector3(0, 0.75, -0.56), Vector3(1.8, 0.6, 0.02), Color(0.65, 0.12, 0.08), Vector2(0.4, 0))
			for sx: int in [-1, 1]:
				k.cyl(Vector3(sx * 0.95, 1.6, 0.0), 0.02, 1.0, STEEL, Vector2(0.2, 0.9), 8)
				k.at(Vector3(sx * 0.9, 0.3, 0), Vector3(0, 0, 90)).cyl(Vector3.ZERO, 0.3, 0.08, Color(0.06, 0.06, 0.06), Vector2(0.8, 0), 18).home()
			for i in 8: k.at(Vector3(-0.96 + i * 0.275, 2.2, 0), Vector3(-10, 0, 0)).box(Vector3.ZERO, Vector3(0.275, 0.05, 1.35), Color(0.9, 0.87, 0.8) if i % 2 else Color(0.7, 0.12, 0.08), Vector2(0.85, 0))
			k.home().box(Vector3(0, 2.02, 0), Vector3(1.4, 0.05, 0.1), Color(1, 0.85, 0.6), Vector2(0.3, 1.9))
		"statue":
			var bz := Color(0.23, 0.36, 0.3)
			var bm := Vector2(0.45, 0.7)
			k.box(Vector3(0, 0.25, 0), Vector3(2.4, 0.5, 2.4), Color(0.55, 0.53, 0.5), Vector2(0.8, 0), 0.05).box(Vector3(0, 1.4, 0), Vector3(1.6, 1.9, 1.6), Color(0.6, 0.58, 0.55), Vector2(0.75, 0), 0.05)
			for sx: int in [-1, 1]:
				k.loft([[Vector3(sx * 0.28, 2.35, 0), 0.24, 0.34], [Vector3(sx * 0.26, 2.6, 0.05), 0.17, 0.17], [Vector3(sx * 0.24, 3.4, 0), 0.22, 0.24], [Vector3(sx * 0.2, 4.3, 0), 0.28, 0.3]], bz, bm, 12)
			k.loft([[Vector3(0, 3.5, 0.02), 0.6, 0.42], [Vector3(0, 4.3, 0), 0.46, 0.34], [Vector3(0, 5.2, 0), 0.62, 0.38], [Vector3(0, 5.65, 0), 0.36, 0.26], [Vector3(0, 5.85, 0), 0.15, 0.15]], bz, bm, 16)
			k.ball(Vector3(0, 6.15, -0.02), Vector3(0.27, 0.34, 0.3), bz, bm, 16).cyl(Vector3(0, 6.42, 0), 0.42, 0.05, bz, bm, 18).cyl(Vector3(0, 6.7, 0), 0.27, 0.56, bz, bm, 18)
			k.loft([[Vector3(0.58, 5.4, 0), 0.2, 0.2], [Vector3(0.85, 4.8, -0.35), 0.15, 0.15], [Vector3(0.6, 5.0, -0.95), 0.1, 0.1]], bz, bm, 10)
			k.loft([[Vector3(-0.58, 5.4, 0), 0.2, 0.2], [Vector3(-0.85, 4.7, 0), 0.15, 0.15], [Vector3(-0.8, 4.0, -0.15), 0.1, 0.1]], bz, bm, 10)
			k.box(Vector3(0.6, 5.05, -1.05), Vector3(0.12, 0.12, 0.5), Color(0.9, 0.7, 0.2), Vector2(0.2, 1.0), 0.03)
		"pin":
			k.lathe(Vector3.ZERO, [Vector2(0, 0), Vector2(0.3, 0), Vector2(0.45, 0.5), Vector2(0.6, 1.3), Vector2(0.5, 2.0), Vector2(0.26, 2.6), Vector2(0.24, 2.9), Vector2(0.33, 3.35), Vector2(0.25, 3.7), Vector2(0, 3.8)], Color(0.94, 0.93, 0.9), Vector2(0.12, 0), 24)
			for y: float in [2.6, 2.85]: k.lathe(Vector3.ZERO, [Vector2(0.27, y - 0.06), Vector2(0.265, y + 0.06)], Color(0.7, 0.05, 0.05), Vector2(0.2, 0), 24)
		"ring":
			var rp := []
			for i in 13: rp.append(Vector2(0.0095 + 0.0014 * cos(i * TAU / 12), 0.0014 * sin(i * TAU / 12)))
			k.at(Vector3(0, 0.011, 0), Vector3(90, 0, 0)).lathe(Vector3.ZERO, rp, Color(1, 0.78, 0.3), Vector2(0.12, 1.0), 32).home()
		"key":
			k.box(Vector3(0, 0.035, 0), Vector3(0.007, 0.07, 0.007), Color(0.8, 0.62, 0.25), Vector2(0.2, 0.95), 0.002).box(Vector3(0.009, 0.012, 0), Vector3(0.014, 0.018, 0.004), Color(0.8, 0.62, 0.25), Vector2(0.2, 0.95))
			k.at(Vector3(0, 0.077, 0), Vector3(90, 0, 0)).lathe(Vector3.ZERO, [Vector2(0.008, -0.003), Vector2(0.013, -0.003), Vector2(0.013, 0.003), Vector2(0.008, 0.003), Vector2(0.008, -0.003)], Color(0.8, 0.62, 0.25), Vector2(0.2, 0.95), 16).home()
		"letter":
			var ink := Color(0.35, 0.3, 0.42)
			k.box(Vector3(0, h / 2, 0), d, Color("fff1d6"), Vector2(0.9, 0), 0.001)
			for i in 6: k.box(Vector3(-0.004 if i < 5 else -0.016, h, -0.021 + i * 0.007), Vector3(0.068 if i < 5 else 0.044, 0.0006, 0.0018), ink, Vector2(0.9, 0))
			k.ball(Vector3(0.03, h, 0.02), Vector3(0.006, 0.0016, 0.006), Color("d9534a"), Vector2(0.8, 0), 12)
		"cheese": k.lathe(Vector3.ZERO, [Vector2(0, 0), Vector2(0.165, 0), Vector2(0.18, 0.02), Vector2(0.18, 0.1), Vector2(0.165, 0.12), Vector2(0, 0.12)], Color(0.9, 0.65, 0.15), Vector2(0.4, 0), 28)
		"stickyball":
			var c1: Color = [Color("ef7f9b"), Color("5bb7c9"), Color("ffc94d"), Color("7fc08a"), Color("b58ad0"), Color("f27a4b"), Color("4f86c6"), Color("fff1d6")][v % 8]
			k.ball(Vector3(0, h / 2, 0), Vector3.ONE * h * 0.46, c1, Vector2(0.8, 0), 24)
			for i in 40:      # Golden-angle knobs.
				var y := 1.0 - (i + 0.5) / 20.0
				var a := i * 2.39996
				var q := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
				k.ball(Vector3(0, h / 2, 0) + q * h * 0.45, Vector3.ONE * h * 0.055, c1.lightened(0.35), Vector2(0.8, 0), 8)
		"marble": k.ball(Vector3(0, h / 2, 0), Vector3.ONE * h / 2, Color(0.15, 0.45, 0.6), Vector2(0.03, 0.3), 16)
		"portal":
			for sx: int in [-1, 1]: k.box(Vector3(sx * 0.46, 1.05, 0), Vector3(0.09, 2.1, 0.12), Color(0.75, 0.5, 0.15), Vector2(0.3, 0.8), 0.015)
			k.box(Vector3(0, 2.05, 0), Vector3(1.0, 0.1, 0.12), Color(0.75, 0.5, 0.15), Vector2(0.3, 0.8), 0.015).box(Vector3(0, 1.0, 0), Vector3(0.84, 2.0, 0.03), Color(0.3, 0.75, 1.0), Vector2(0.1, 1.9))
		"pad":
			k.cyl(Vector3(0, 0.42, 0), 0.95, 0.03, DARK, Vector2(0.6, 0), 28)
			var pr := []
			for i in 9: pr.append(Vector2(1.02 + 0.07 * cos(i * TAU / 8), 0.43 + 0.06 * sin(i * TAU / 8)))
			k.lathe(Vector3.ZERO, pr, Color(0.15, 0.35, 0.7), Vector2(0.6, 0), 28)
			for i in 6: k.cyl(Vector3(cos(i * 1.047) * 1.0, 0.2, sin(i * 1.047) * 1.0), 0.03, 0.4, STEEL, Vector2(0.3, 0.9), 8)
		"tent":
			k.box(Vector3(0, 1.2, 0), Vector3(4.0, 2.4, 4.0), Color(0.35, 0.42, 0.5), Vector2(0.8, 0), 0.05).box(Vector3(0, 2.6, 0), Vector3(4.2, 0.4, 4.2), Color(0.25, 0.2, 0.2), Vector2(0.8, 0), 0.05)
			k.box(Vector3(0.8, 1.05, -2.0), Vector3(0.95, 2.1, 0.08), Color(0.6, 0.2, 0.12), Vector2(0.4, 0), 0.02).box(Vector3(-0.8, 1.4, -2.0), Vector3(1.2, 1.0, 0.06), Color(1, 0.8, 0.5), Vector2(0.2, 1.7), 0.02)
			k.cyl(Vector3(1.2, 3.0, 1.0), 0.18, 0.4, Color(0.4, 0.25, 0.2))
		"scrap":
			for i in 16: k.at(Vector3(cos(i * 2.4) * 0.09 * sqrt(i), 0.06 + 0.2 * fmod(i * 0.37, 1.0), sin(i * 2.4) * 0.09 * sqrt(i)), Vector3(i * 53, i * 31, i * 71)).box(Vector3.ZERO, Vector3(0.36, 0.05, 0.1 + 0.02 * (i % 5)), [WOOD, STEEL, Color(0.4, 0.35, 0.3)][i % 3], Vector2(0.8, 0), 0.008)
			k.home()
		_: k.box(Vector3(0, h / 2, 0), d, Color(0.6, 0.6, 0.6), Vector2(0.7, 0), 0.03)
