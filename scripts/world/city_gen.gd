class_name CityGen
extends RefCounted
## The whole city as a pure function of the seed. Every peer builds the same one; nothing here is sent over the network.

const CHUNK := 100.0
const HALF := 12            ## The city is 24 x 24 chunks, 2.4 km on a side.
const ROAD := 14.0
const KERB := 0.15
const SEA_Z := 10           ## Chunk rows from here south are harbour water.
const SEA_Y := -1.6

const DISTRICTS := [
	{"name": "Grand Measure", "at": Vector2(0, 0), "h": Vector2(34, 105), "tag": "Offices, ambition, wind."},
	{"name": "Thimble Row", "at": Vector2(-8, -1), "h": Vector2(11, 18), "tag": "Brick, laundry, opinions."},
	{"name": "Lower Quay", "at": Vector2(0, 9), "h": Vector2(8, 15), "tag": "Containers and gulls."},
	{"name": "Voltage", "at": Vector2(6, -7), "h": Vector2(18, 46), "tag": "Open late. Bright later."},
	{"name": "Plumb Gardens", "at": Vector2(-6, -9), "h": Vector2(8, 13), "tag": "Please keep off the grass."},
	{"name": "The Works", "at": Vector2(9, 3), "h": Vector2(9, 20), "tag": "Something is always humming."},
	{"name": "Civic Hill", "at": Vector2(-7, 6), "h": Vector2(14, 26), "tag": "Forms in triplicate."},
]
const LANDMARKS := {
	Vector2i(1, 0): "bank", Vector2i(-1, 1): "court", Vector2i(0, 1): "pizzeria", Vector2i(-7, -2): "chapel",
	Vector2i(-7, 6): "museum", Vector2i(-1, 0): "clock", Vector2i(3, 9): "lighthouse",
	Vector2i(5, -5): "station", Vector2i(5, 0): "station", Vector2i(5, 4): "station",
	Vector2i(-6, 4): "station", Vector2i(-6, 0): "station", Vector2i(-6, -5): "station",
}
const PARKS := [Vector2i(-5, -9), Vector2i(-6, -9), Vector2i(-5, -8), Vector2i(3, 2), Vector2i(-3, 4)]
const PLAZA := Vector2i(0, 0)

var sd: int
var chunks := {}     ## Vector2i -> Array of specs; index in the array is encoded in the id.


func _init(s: int) -> void:
	sd = s


static func district(c: Vector2i) -> int:
	var best := 0
	var bd := 1e9
	for i in DISTRICTS.size():
		var dd := Vector2(c).distance_squared_to(DISTRICTS[i].at)
		if dd < bd:
			bd = dd
			best = i
	return best


static func chunk_of(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CHUNK), floori(p.z / CHUNK))


static func in_city(c: Vector2i) -> bool:
	return c.x >= -HALF and c.y >= -HALF and c.x < HALF and c.y < HALF


static func is_sea(c: Vector2i) -> bool:
	return c.y >= SEA_Z


static func make_id(c: Vector2i, i: int) -> int:
	return ((c.x + 64) << 20) | ((c.y + 64) << 12) | (i + 1)


static func id_chunk(id: int) -> Vector2i:
	return Vector2i(((id >> 20) & 255) - 64, ((id >> 12) & 255) - 64)


static func is_city_id(id: int) -> bool:
	return id > 0 and id < (1 << 28)


func spec(id: int) -> Dictionary:
	var a: Array = chunks.get(id_chunk(id), [])
	var i := (id & 4095) - 1
	return a[i] if i >= 0 and i < a.size() else {}


static func make_spec(id: int, kind: String, v: int, xf: Transform3D, dims := Vector3.ZERO, size := 0) -> Dictionary:
	var d := dims if dims != Vector3.ZERO else PropDefs.dims_of(kind)
	var b := PropDefs.base_mm(d)
	var s := size if size > 0 else b
	return {"id": id, "kind": kind, "v": v, "dims": d, "base": b, "gen": s, "size": s, "xf": xf, "holder": 0, "slot": 0}


static func building_name(v: int) -> String:
	var h := absi(hash(v))
	var a: Array = ["Ashby", "Corwen", "Dovetail", "Ferrule", "Gantry", "Haberdash", "Ingot", "Larch", "Mortimer", "Neap", "Ormolu", "Pewter", "Quillon", "Rivet", "Spindle", "Tallow"]
	var b: Array = ["House", "Court", "Buildings", "Chambers", "Place", "Row", "Mansions", "Exchange"]
	return "%s %s" % [a[h % 16], b[(h / 16) % 8]]


func generate_all() -> void:
	for x in range(-HALF, HALF):
		for z in range(-HALF, HALF):
			chunks[Vector2i(x, z)] = _chunk(Vector2i(x, z))


var _out: Array
var _c: Vector2i
var _r: RandomNumberGenerator


func _add(kind: String, x: float, y: float, z: float, yaw := 0.0, dims := Vector3.ZERO, v := -1, size := 0) -> Dictionary:
	var sp := make_spec(make_id(_c, _out.size()), kind, _r.randi() & 0xffff if v < 0 else v, Transform3D.IDENTITY, dims, size)
	var s := PropDefs.scale_of(sp)
	sp.xf = Transform3D(Basis(Vector3.UP, yaw), Vector3(_c.x * CHUNK + x, y + sp.dims.y * s * 0.5, _c.y * CHUNK + z))
	_out.append(sp)
	return sp


func _chunk(c: Vector2i) -> Array:
	_out = []
	_c = c
	_r = RandomNumberGenerator.new()
	_r.seed = hash([sd, c.x, c.y])
	var ds := district(c)
	if is_sea(c):
		_sea(c)
		return _out
	if c == PLAZA:
		_plaza()
	elif c in PARKS:
		_park()
	elif LANDMARKS.has(c):
		_landmark(LANDMARKS[c], ds)
	elif ds == 2 or (ds == 5 and _r.randf() < 0.45):
		_yard(ds)
	else:
		_block(ds)
	_street(ds)
	if c == PLAZA:
		_picnic()     # Last, so nothing that came before it is renumbered.
	return _out


func _building(x: float, z: float, w: float, l: float, ds: int, hmul := 1.0) -> void:
	var hr: Vector2 = DISTRICTS[ds].h
	var h := lerpf(hr.x, hr.y, pow(_r.randf(), 1.6)) * hmul
	if ds == 0:
		h *= clampf(1.25 - Vector2(_c).length() * 0.12, 0.5, 1.2)
	h = maxf(snappedf(h, 0.5), 8.0)
	var style: int = [0, 1, 2, 3, 4, 5, 6][ds]
	if ds == 0 and _r.randf() < 0.35:
		style = 7
	var v := (_r.randi() & 0xfff) * 10 + style
	var yaw := [0.0, PI][_r.randi() % 2] as float
	_add("building", x, KERB, z, yaw, Vector3(w, h, l), v)
	var roof := KERB + h
	# Things on roofs, because rooftops are places too.
	var n := _r.randi_range(1, 3)
	for i in n:
		var rx := x + _r.randf_range(-0.3, 0.3) * w * 0.7
		var rz := z + _r.randf_range(-0.3, 0.3) * l * 0.7
		if h > 25.0:
			continue
		var roll := _r.randf()
		if roll < 0.35: _add("watertank", rx, roof - 1.0, rz, _r.randf() * TAU)
		elif roll < 0.75: _add("acunit", rx, roof - 1.0, rz, _r.randi() % 4 * PI / 2)
		elif roll < 0.83: _add("billboard", rx, roof - 1.0, rz, _r.randi() % 4 * PI / 2)
		elif roll < 0.92: _add(["sofa", "armchair", "umbrella", "chair", "bathtub", "piano"][_r.randi() % 6], rx, roof - 1.0, rz, _r.randf() * TAU)
	# Something strange is visible from almost anywhere.
	if _r.randf() < 0.05 and h < 60.0:
		var odd: Array = [["donut", 9000], ["duck", 6000], ["umbrella", 11000], ["cup", 7000], ["trombone", 9000], ["apple", 5000], ["fan", 8000], ["chair", 9000], ["hotdog", 8000]][_r.randi() % 9]
		_add(odd[0], x, roof - (1.0 if h < 25.0 else 4.0) + 0.3, z, _r.randf() * TAU, Vector3.ZERO, -1, odd[1])


func _block(ds: int) -> void:
	var a := 18.5
	var span := 77.0
	var alley := _r.randf_range(3.0, 5.0)
	var cols := 1 if ds == 0 and _r.randf() < 0.3 else (2 if ds in [0, 3, 6] else 3)
	var rows := cols if cols < 3 else 2 + _r.randi() % 2
	var cw := (span - alley * (cols - 1)) / cols
	var rl := (span - alley * (rows - 1)) / rows
	for i in cols:
		for j in rows:
			var x := a + cw * (i + 0.5) + alley * i
			var z := a + rl * (j + 0.5) + alley * j
			if cols == 3 and i == 1 and j == 1:
				_courtyard(x, z)
				continue
			_building(x, z, cw - _r.randf_range(0, 2.0), rl - _r.randf_range(0, 2.0), ds)
	if cols > 1:
		for q in _r.randi_range(5, 10):
			var along := _r.randf_range(a + 4, a + span - 4)
			var g := a + cw + alley * 0.5 + _r.randf_range(-0.8, 0.8)
			var k: String = ["crate", "bin", "barrel", "crate", "pallet", "bin", "sofa", "tire", "fridge", "matchbox", "spring", "fan", "extinguisher", "chair"][_r.randi() % 14]
			if k == "pallet" and ds != 5:
				k = "bin"
			if _r.randf() < 0.5: _add(k, g, KERB, along, _r.randf() * TAU)
			else: _add(k, along, KERB, a + rl + alley * 0.5, _r.randf() * TAU)


func _courtyard(x: float, z: float) -> void:
	_add("tree", x, KERB, z, _r.randf() * TAU)
	for i in 3:
		var an := i * 2.1 + _r.randf()
		_add(["bench", "table", "bathtub", "wardrobe", "planter", "piano"][_r.randi() % 6], x + cos(an) * 6.5, KERB, z + sin(an) * 6.5, -an + PI / 2)


func _yard(ds: int) -> void:
	for i in 2:
		_building(18.5 + 19 + i * 39.0, 34, 36, 30, ds)
	for i in 5:
		for j in 2:
			if _r.randf() < 0.75:
				_add("pallet", 24 + i * 14.0, KERB, 62 + j * 14.0, _r.randf_range(-0.05, 0.05))
				if _r.randf() < 0.45: _add("pallet", 24 + i * 14.0, KERB + 2.6, 62 + j * 14.0, _r.randf_range(-0.1, 0.1))
	for i in 8: _add(["crate", "barrel", "crate", "tire", "extinguisher"][_r.randi() % 5], _r.randf_range(20, 94), KERB, _r.randf_range(82, 92), _r.randf() * TAU)


func _park() -> void:
	for i in 22:
		var x := _r.randf_range(20, 94)
		var z := _r.randf_range(20, 94)
		if Vector2(x - 57, z - 57).length() > 13.0:
			_add("tree", x, KERB, z, _r.randf() * TAU, Vector3.ZERO, -1, _r.randi_range(6500, 11000))
	for i in 8:
		var an := i * TAU / 8
		_add("bench", 57 + cos(an) * 11, KERB, 57 + sin(an) * 11, -an - PI / 2)
	_add("bathtub", 57, KERB, 57, 0.4)
	_add("duck", 57, KERB + 0.4, 57, 1.0)
	_add("sandwich", 57 + 9.0, KERB, 59, 1.0)
	_add("stall", 40, KERB, 24, 0)


func _plaza() -> void:
	_add("statue", 57, KERB, 57, 0.0)
	for i in 10:
		var an := i * TAU / 10 + 0.31
		_add("bench" if i % 2 else "planter", 57 + cos(an) * 15, KERB, 57 + sin(an) * 15, -an - PI / 2)
	for i in 8:
		var an := i * TAU / 8 + 0.4
		_add("tree", 57 + cos(an) * 30, KERB, 57 + sin(an) * 30, _r.randf() * TAU)
	for i in 6:
		var x := 26.0 + (i % 3) * 3.4
		var z := 84.0 + (i / 3) * 3.4
		_add("table", x, KERB, z)
		_add("chair", x + 0.8, KERB, z, PI / 2)
		_add("chair", x - 0.8, KERB, z, -PI / 2)
		_add(["sandwich", "cup", "donut", "apple", "hotdog", "cup"][i], x, KERB + 0.75, z, _r.randf() * TAU)
	_add("stall", 44, KERB, 26, PI)
	for i in 3: _add("hotdog", 43.4 + i * 0.5, KERB + 1.16, 26, 0.3 * i)
	_add("phonebox", 74, KERB, 24, PI)
	_add("vending", 82, KERB, 24, PI)
	_add("arcade", 84.5, KERB, 24, PI)
	_add("sofa", 30, KERB, 34, 0.6)
	_add("duck", 57, KERB, 47, 0.5)
	_add("piano", 88, KERB, 60, PI / 2)
	_add("fridge", 88, KERB, 66, PI / 2)
	_add("rug", 84, KERB, 63, PI / 2)
	_add("vacuum", 80, KERB, 70, 0.2)
	_add("paperplane", 60, KERB, 45, 0.4)
	_add("trombone", 52, KERB, 44.5, 0.4)
	_add("blower", 33, KERB, 60, 1.4)
	_add("shoebox", 70, KERB, 80, 0.3)
	for i in 9: _add("pigeon", 57 + cos(i * 0.7) * (7.0 + i % 3), KERB, 57 + sin(i * 0.7) * (7.0 + i % 3), i * 2.0)
	for i in 6: _add(["tire", "spring", "fan", "extinguisher", "umbrella", "suitcase"][i], 24 + i * 1.5, KERB, 46, i)


## Somebody's abandoned lunch, exactly where the tram drops you. The first thing a very small person sees.
func _picnic() -> void:
	_add("rug", 50, KERB, 31.95, 0.12)
	var y := KERB + 0.03
	_add("sandwich", 49.62, y, 32.50, 0.5)
	_add("donut", 50.05, y, 32.65, 0.0)
	_add("apple", 50.4, y, 32.35)
	_add("cup", 50.62, y, 32.70, 0.8)
	_add("marble", 49.8, y, 32.90)
	_add("cheese", 49.35, y, 32.00, 0.6)
	_add("matchbox", 50.85, y, 32.10, 0.3)
	_add("paperplane", 49.2, y, 32.85, 2.6)
	_add("duck", 51.1, y, 32.60, 0.5)


func _landmark(kind: String, ds: int) -> void:
	var d := PropDefs.dims_of(kind)
	if kind == "station":
		_add("station", 15.7, KERB, 57, 0.0)
		_building(68, 36, 48, 32, ds)
		_building(68, 76, 48, 32, ds)
		return
	_add(kind, 57, KERB, 24.0 + d.z * 0.5, 0.0)
	for sx: int in [-1, 1]:
		if d.x < 26: _building(57 + sx * 28, 38, 18, 34, ds)
	_building(37, 80, 34, 28, ds)
	_building(77, 80, 34, 28, ds)
	if kind == "pizzeria":
		for i in 4:
			_add("table", 50 + i * 3.4, KERB, 20.5)
			_add("pizza", 50 + i * 3.4, KERB + 0.75, 20.5)
			_add("chair", 50.9 + i * 3.4, KERB, 20.5, PI / 2)
	if kind == "museum":
		for i in 4: _add(["bigduck", "cheese", "phonebox", "robot"][i] if i else "statue", 30 + i * 18.0, KERB, 19.5, PI, Vector3.ZERO, -1, [3000, 1, 2200, 2400][i] if i != 1 else 1800)


func _sea(c: Vector2i) -> void:
	if c.y == SEA_Z and absi(c.x) % 3 == 0:
		for i in 6:
			_add(["crate", "barrel", "bench", "lamp", "pallet", "crate"][i], 50 + _r.randf_range(-3, 3), 0.0, 6 + i * 11.0, _r.randf() * TAU)
	if c == Vector2i(0, SEA_Z):
		_add("bigduck", 24, SEA_Y - 1.0, 45, 0.6)
	elif _r.randf() < 0.3:
		_add(["duck", "bathtub", "barrel", "pallet"][_r.randi() % 4], _r.randf_range(10, 90), SEA_Y - 0.4, _r.randf_range(20, 90), _r.randf() * TAU, Vector3.ZERO, -1, [2500, 0, 0, 0][_r.randi() % 4])


func _street(ds: int) -> void:
	# x runs along the north road, z along the west road.
	for i in 5:
		var q := 20.0 + i * 18.0
		_add("lamp", q, KERB, 14.9, 0.0)
		if LANDMARKS.get(_c) != "station": _add("lamp", 14.9, KERB, q, PI / 2)
	_add("signal", 15.0, KERB, 15.0, 0.0)
	for i in 5:
		var q := 28.0 + i * 15.0 + _r.randf_range(-3, 3)
		var kind: String = ["bin", "hydrant", "postbox", "bench", "planter", "tree", "vending", "tree", "cone", "phonebox"][_r.randi() % 10]
		if _r.randf() < 0.5: _add(kind, q, KERB, 16.0, 0.0 if kind != "bench" else 0.0)
		elif LANDMARKS.get(_c) != "station": _add(kind, 16.0, KERB, q, PI / 2)
	var cars := 5 if ds in [0, 1, 6] else 3
	for i in cars:
		if _r.randf() < 0.6: _add(["car", "car", "car", "taxi", "van"][_r.randi() % 5], 22 + i * 15.0 + _r.randf_range(-2, 2), 0.0, 12.4, PI / 2)
		if _r.randf() < 0.6 and LANDMARKS.get(_c) != "station": _add(["car", "car", "car", "taxi", "van"][_r.randi() % 5], 12.4, 0.0, 22 + i * 15.0 + _r.randf_range(-2, 2), PI)
	if _r.randf() < 0.35:
		var x := _r.randf_range(30, 85)
		_add("stall", x, KERB, 17.4, PI)
		_add("hotdog", x - 0.3, KERB + 1.16, 17.4)
		_add("donut", x + 0.3, KERB + 1.16, 17.4)
	if _r.randf() < 0.4: _add(["sandwich", "cup", "apple", "paperplane", "marble", "matchbox", "duck"][_r.randi() % 7], _r.randf_range(20, 90), KERB, 17.0, _r.randf() * TAU)
	if _r.randf() < 0.5:
		for i in _r.randi_range(1, 4): _add("pigeon", _r.randf_range(24, 90), KERB, _r.randf_range(15.6, 17.4), _r.randf() * TAU)
