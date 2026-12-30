class_name SkyLife
extends Node3D
## Things that live above the roofs: an airship carrying the headlines, four balloons, and a whale that nobody mentions.
## Their places depend only on the shared clock, so every player sees, and can ride, the same ones.

const SHIP_R := 210.0
const BALLOONS := [Vector3(120, 46, -60), Vector3(-90, 62, 130), Vector3(260, 54, 180), Vector3(-260, 74, -120)]

var ship: AnimatableBody3D
var whale: AnimatableBody3D
var balloons: Array[AnimatableBody3D] = []
var _tail: Node3D
var _fins: Array[Node3D] = []
var _prop: Node3D
var _text: Array[Label3D] = []
var _news := 0.0
var _song := 20.0
var ship_y := 112.0
var whale_y := 140.0
var lift: Array[float] = [60.0, 60.0, 60.0, 60.0]


func _ready() -> void:
	ship = _body([[Vector3(0, 0, 0), Vector3(9, 8.4, 34)], [Vector3(0, -8.0, 1), Vector3(3.4, 0.4, 9)], [Vector3(-1.7, -7.4, 1), Vector3(0.2, 1.0, 9)], [Vector3(1.7, -7.4, 1), Vector3(0.2, 1.0, 9)]])
	whale = _body([[Vector3(0, 0, 0), Vector3(9, 7, 22)], [Vector3(0, 0.6, 14), Vector3(4, 3.4, 12)]])
	for i in BALLOONS.size():
		balloons.append(_body([[Vector3(0, 0, 0), Vector3(2.6, 0.2, 2.6)], [Vector3(-1.3, 0.55, 0), Vector3(0.15, 1.1, 2.6)], [Vector3(1.3, 0.55, 0), Vector3(0.15, 1.1, 2.6)],
			[Vector3(0, 0.55, 1.3), Vector3(2.6, 1.1, 0.15)], [Vector3(0, 11.4, 0), Vector3(7.4, 8.4, 7.4)]]))
	Game.world.city.ready_all.connect(_clear)
	if DisplayServer.get_name() == "headless":
		return
	_ship()
	_whale()
	for i in balloons.size(): _balloon(balloons[i], i)


## Everything flies clear of the tallest roof on its way. The city is the same on every machine, so this is too.
func _clear() -> void:
	ship_y = 0.0
	whale_y = 0.0
	for i in 4: lift[i] = 0.0
	for c: Vector2i in Game.world.city.gen.chunks:
		for sp: Dictionary in Game.world.city.gen.chunks[c]:
			if not PropDefs.is_building(sp.kind):
				continue
			var p: Vector3 = sp.xf.origin
			var roof: float = p.y + sp.dims.y * 0.5 + 6.0     # Room for a water tank or a mast.
			var e := Vector2((p.x - 40.0) / SHIP_R, (p.z - 40.0) / (SHIP_R * 0.8)).length()
			if e > 0.78 and e < 1.25: ship_y = maxf(ship_y, roof + 13.0)
			e = Vector2(p.x / 330.0, p.z / 270.0).length()
			if e > 0.85 and e < 1.17: whale_y = maxf(whale_y, roof + 16.0)
			for i in 4:
				if Vector2(p.x - BALLOONS[i].x, p.z - BALLOONS[i].z).length() < 52.0: lift[i] = maxf(lift[i], roof + 9.0)
	if absf(whale_y - ship_y) < 26.0: whale_y = ship_y + 26.0


func _body(boxes: Array) -> AnimatableBody3D:
	var b := AnimatableBody3D.new()
	b.collision_layer = 8
	b.collision_mask = 0
	b.sync_to_physics = false
	for q: Array in boxes:
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = q[1]
		c.shape = s
		c.position = q[0]
		b.add_child(c)
	add_child(b)
	return b


func _put(p: Node3D, k: MeshKit) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = k.mesh()
	p.add_child(mi)


func _ship() -> void:
	var m := Vector2(0.9, 0)
	var k := MeshKit.new()
	k.loft([[Vector3(0, 0, -19), 0.3, 0.3], [Vector3(0, 0, -17), 2.4, 2.4], [Vector3(0, 0, -11), 4.3, 4.3], [Vector3(0, 0, 0), 4.9, 4.9], [Vector3(0, 0, 9), 4.0, 4.0], [Vector3(0, 0, 17), 1.7, 1.7], [Vector3(0, 0, 19.5), 0.3, 0.3]], Color("f0e0bf"), m, 22)
	k.loft([[Vector3(0, 0, -3.4), 4.98, 4.98], [Vector3(0, 0, 3.4), 4.86, 4.86]], Color("e07a5f"), m, 22)
	for i in 4:
		k.at(Vector3.ZERO, Vector3(0, 0, 45 + i * 90)).box(Vector3(0, 3.4, 15.5), Vector3(0.25, 4.6, 5.0), Color("e07a5f"), m, 0.1)
	k.home().box(Vector3(0, -8.0, 1), Vector3(3.5, 0.4, 9), Color("8a5f3c"), m, 0.08)
	for sx: int in [-1, 1]:
		k.box(Vector3(sx * 1.7, -7.4, 1), Vector3(0.18, 0.9, 9), Color("a8764a"), m, 0.05)
		for z: float in [-3.0, 5.0]: k.cyl(Vector3(sx * 1.6, -5.9, z), 0.07, 4.2, Color("5a4a3a"), m, 6)
	_put(ship, k)
	_prop = Node3D.new()
	_prop.position = Vector3(0, -7.4, 6.4)
	ship.add_child(_prop)
	k = MeshKit.new()
	for i in 3: k.at(Vector3.ZERO, Vector3(0, 0, i * 120)).box(Vector3(0, 0.9, 0), Vector3(0.34, 1.6, 0.08), Color("5a4a3a"), m, 0.03)
	_put(_prop, k)
	for sx: int in [-1, 1]:
		var l := Label3D.new()
		l.font = Ui.title_font()
		l.font_size = 110
		l.pixel_size = 0.0145
		l.outline_size = 16
		l.modulate = Color("fff6e6")
		l.outline_modulate = Color("3b2a4a")
		l.width = 1500
		l.double_sided = false
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.position = Vector3(sx * 5.3, 0.3, 0)
		l.rotation.y = sx * PI / 2
		ship.add_child(l)
		_text.append(l)


func _whale() -> void:
	var m := Vector2(0.9, 0)
	var c := Color("5f7fa8")
	var k := MeshKit.new()
	k.loft([[Vector3(0, 0.2, -13.5), 1.6, 1.2], [Vector3(0, 0.2, -11), 3.7, 2.9], [Vector3(0, 0, -4), 4.7, 3.7], [Vector3(0, 0, 3), 4.1, 3.4], [Vector3(0, 0.4, 11), 2.1, 1.9]], c, m, 24)
	k.loft([[Vector3(0, -0.9, -13.2), 1.5, 0.7], [Vector3(0, -1.5, -8), 3.6, 2.2], [Vector3(0, -1.3, 0), 3.7, 2.7], [Vector3(0, -0.3, 8), 1.7, 1.6]], Color("dfe8ea"), m, 20)
	for sx: int in [-1, 1]:
		k.ball(Vector3(sx * 3.9, 0.3, -9.2), Vector3(0.4, 0.55, 0.55), Color.WHITE, m, 12).ball(Vector3(sx * 4.2, 0.25, -9.4), Vector3(0.18, 0.28, 0.28), Color("2a2230"), m, 10)
	# There is a small garden on its back, which raises questions.
	k.cyl(Vector3(0, 3.62, -2), 1.9, 0.2, Color("8fc27a"), m, 16).cyl(Vector3(0.5, 4.5, -2.4), 0.12, 1.8, Color("7a5638"), m, 8).ball(Vector3(0.5, 5.9, -2.4), Vector3(1.1, 1.0, 1.1), Color("7ab567"), m, 12)
	_put(whale, k)
	_tail = Node3D.new()
	_tail.position = Vector3(0, 0.4, 10.5)
	whale.add_child(_tail)
	k = MeshKit.new()
	k.loft([[Vector3(0, 0, 0), 2.15, 1.9], [Vector3(0, 0.3, 6), 0.9, 0.7], [Vector3(0, 0.4, 8), 0.6, 0.3]], c, m, 16)
	for sx: int in [-1, 1]: k.loft([[Vector3(0, 0.4, 7.4), 0.4, 0.9], [Vector3(sx * 2.4, 0.4, 8.6), 0.25, 0.9], [Vector3(sx * 4.2, 0.4, 10.2), 0.08, 0.3]], c, m, 10)
	_put(_tail, k)
	for sx: int in [-1, 1]:
		var f := Node3D.new()
		f.position = Vector3(sx * 4.0, -1.4, -5)
		whale.add_child(f)
		k = MeshKit.new()
		k.loft([[Vector3.ZERO, 0.4, 1.2], [Vector3(sx * 3.6, -0.6, 1.6), 0.25, 0.9], [Vector3(sx * 6.0, -1.2, 3.2), 0.06, 0.3]], c.darkened(0.1), m, 10)
		_put(f, k)
		_fins.append(f)


func _balloon(b: Node3D, i: int) -> void:
	var m := Vector2(0.9, 0)
	var a: Color = [Color("ef8354"), Color("5bb7a9"), Color("e9b949"), Color("b07bb8")][i]
	var k := MeshKit.new()
	var prof := [Vector2(1.0, 6.6), Vector2(3.0, 8.6), Vector2(4.2, 11.4), Vector2(4.0, 13.8), Vector2(2.6, 15.6), Vector2(0.0, 16.4)]
	for s in prof.size() - 1:
		k.lathe(Vector3.ZERO, [prof[s], prof[s + 1]], a if s % 2 == 0 else Color("fff3dc"), m, 22)
	k.box(Vector3.ZERO, Vector3(2.7, 0.22, 2.7), Color("8a5f3c"), m, 0.05)
	for sx: int in [-1, 1]:
		k.box(Vector3(sx * 1.3, 0.55, 0), Vector3(0.18, 1.1, 2.7), Color("b98a52"), m, 0.05)
		for z: float in [-1.25, 1.25]: k.loft([[Vector3(sx * 1.25, 1.1, z), 0.04, 0.04], [Vector3(sx * 0.8, 6.7, z * 0.65), 0.04, 0.04]], Color("5a4a3a"), m, 5)
	k.box(Vector3(0, 0.55, 1.3), Vector3(2.7, 1.1, 0.18), Color("b98a52"), m, 0.05)
	k.ball(Vector3(0, 6.2, 0), Vector3(0.3, 0.6, 0.3), Color("ffb84d"), Vector2(0.5, 2.0), 8)
	_put(b, k)


func ship_xf(t: float) -> Transform3D:
	var a := t * 0.024
	return Transform3D(Basis(Vector3.UP, -a + PI), Vector3(cos(a) * SHIP_R + 40.0, ship_y + sin(t * 0.21) * 2.5, sin(a) * SHIP_R * 0.8 + 40.0))


func whale_xf(t: float) -> Transform3D:
	var a := -t * 0.0155 + 2.0
	return Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, cos(t * 0.23) * 0.09), Vector3(cos(a) * 330.0, whale_y + sin(t * 0.23) * 9.0, sin(a) * 270.0))


func balloon_xf(i: int, t: float) -> Transform3D:
	var o: Vector3 = BALLOONS[i]
	return Transform3D(Basis(Vector3.UP, t * 0.05 + i), Vector3(o.x, lift[i], o.z) + Vector3(sin(t * 0.043 + i) * 24.0, sin(t * 0.17 + i * 2.0) * 7.0, cos(t * 0.037 + i) * 24.0))


func _physics_process(d: float) -> void:
	var t := Game.time
	ship.transform = ship_xf(t)
	whale.transform = whale_xf(t)
	for i in balloons.size(): balloons[i].transform = balloon_xf(i, t)
	if _tail == null:
		return
	_tail.rotation.x = sin(t * 1.1) * 0.24
	for i in 2: _fins[i].rotation.z = sin(t * 0.8) * 0.28 * (1 if i == 0 else -1)
	_prop.rotation.z += d * 9.0
	var p := Game.me()
	visible = p == null or p.zone == ""
	_news -= d
	if _news <= 0.0:
		_news = 6.0
		for l in _text: l.text = headline()
	_song -= d
	if _song <= 0.0:
		_song = randf_range(26.0, 48.0)
		Sfx.play("whale", whale.global_position, -4, randf_range(0.9, 1.08), 260)


## What the airship says: the latest edition, or something reassuring.
static func headline() -> String:
	var n: String = Game.flags.get("headline", "")
	if Game.world and Game.world.shows.cur:
		n = "NOW: " + Shows.ALL[Game.world.shows.cur.key][0]
	return n if n != "" else ["ALL SIZES NORMAL", "MIND THE STEP, WHATEVER ITS HEIGHT", "BUY A RULER"][int(Game.time / 60.0) % 3]
