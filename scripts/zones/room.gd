class_name Room
extends Node3D
## Toolkit for tiny worlds. A room is one mesh plus one static body, with movers, wind, water, people and things to use.
## Everything that moves is a function of Game.time, so all peers agree without any network traffic.

var zone := ""
var entry := Vector3(0, 1, 0)
var bg := Color(0.5, 0.6, 0.7)
var amb := Color(0.8, 0.85, 0.95)
var amb_e := 0.7
var fog := 0.004
var water := -INF
var flow := Vector3.ZERO
var kit := MeshKit.new()
var body: StaticBody3D
var movers: Array = []         ## [AnimatableBody3D, Callable(t) -> Transform3D]
var winds: Array = []          ## [AABB, Callable(t) -> Vector3]
var pads: Array = []           ## [AABB, launch velocity]
var glims: Array = []          ## Node3D or null, in order
var folk: Array = []           ## [Figure, seed]
var ticks: Array = []          ## Callable(t, dt)
var keys: Array = []           ## Registered interaction ids.
var rng := RandomNumberGenerator.new()
var _head := DisplayServer.get_name() == "headless"

const SOFT := Vector2(1, 0)


func begin(z: String) -> void:
	zone = z
	position = Zones.ALL[z].at
	rng.seed = hash(z)
	body = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)


func finish() -> void:
	if not _head and kit.v.size() > 0:
		var mi := MeshInstance3D.new()
		mi.mesh = kit.mesh()
		add_child(mi)


func _exit_tree() -> void:
	for k: int in keys:
		Game.world.interiors.things.erase(k)


func _hit(sh: Shape3D, xf: Transform3D) -> void:
	var c := CollisionShape3D.new()
	c.shape = sh
	c.transform = xf
	body.add_child(c)


## Solid box; p is its centre.
func box(p: Vector3, s: Vector3, col: Color, m := SOFT, rot := Vector3.ZERO, bevel := 0.0) -> void:
	kit.at(p, rot).box(Vector3.ZERO, s, col, m, bevel).home()
	var sh := BoxShape3D.new()
	sh.size = s
	_hit(sh, Transform3D(Basis.from_euler(rot * PI / 180.0), p))


## Solid box standing on y.
func slab(x: float, y: float, z: float, s: Vector3, col: Color, m := SOFT, yaw := 0.0) -> void:
	box(Vector3(x, y + s.y * 0.5, z), s, col, m, Vector3(0, yaw, 0), minf(0.25, s.y * 0.2))


func pillar(p: Vector3, r: float, h: float, col: Color, m := SOFT, r2 := -1.0) -> void:
	kit.home().cyl(p + Vector3.UP * h * 0.5, r, h, col, m, 16, r2)
	var sh := CylinderShape3D.new()
	sh.radius = maxf(r, r2)
	sh.height = h
	_hit(sh, Transform3D(Basis(), p + Vector3.UP * h * 0.5))


func boulder(p: Vector3, r: Vector3, col: Color, m := SOFT) -> void:
	kit.home().ball(p, r, col, m, 18)
	var sh := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for i in 6:
		for j in 10:
			var a := -PI / 2 + PI * (i + 0.5) / 6
			pts.append(Vector3(cos(a) * cos(j * TAU / 10), sin(a), cos(a) * sin(j * TAU / 10)) * r)
	pts.append(Vector3.UP * r.y)
	pts.append(Vector3.DOWN * r.y)
	sh.points = pts
	_hit(sh, Transform3D(Basis(), p))


func walls(w: float, l: float, h: float, col: Color, m := SOFT, lid := true) -> void:
	box(Vector3(0, -1, 0), Vector3(w + 4, 2, l + 4), col, m)
	for s: int in [-1, 1]:
		box(Vector3(s * (w * 0.5 + 1), h * 0.5, 0), Vector3(2, h, l + 4), col, m)
		box(Vector3(0, h * 0.5, s * (l * 0.5 + 1)), Vector3(w, h, 2), col, m)
	if lid:
		box(Vector3(0, h + 1, 0), Vector3(w + 4, 2, l + 4), col, m)


func light(p: Vector3, col: Color, r: float, e := 2.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = col
	l.omni_range = r
	l.light_energy = e
	l.omni_attenuation = 0.8
	add_child(l)
	return l


## path returns the local transform at shared time t.
func mover(s: Vector3, col: Color, path: Callable, m := SOFT, shape := "box") -> AnimatableBody3D:
	var b := AnimatableBody3D.new()
	b.collision_layer = 8
	b.collision_mask = 0
	b.sync_to_physics = false
	var c := CollisionShape3D.new()
	var k := MeshKit.new()
	if shape == "cyl":
		var cy := CylinderShape3D.new()
		cy.radius = s.x * 0.5
		cy.height = s.y
		c.shape = cy
		k.cyl(Vector3.ZERO, s.x * 0.5, s.y, col, m, 20)
	else:
		var bx := BoxShape3D.new()
		bx.size = s
		c.shape = bx
		k.box(Vector3.ZERO, s, col, m, 0.1)
	b.add_child(c)
	if not _head:
		var mi := MeshInstance3D.new()
		mi.mesh = k.mesh()
		b.add_child(mi)
	add_child(b)
	b.transform = path.call(Game.time)
	movers.append([b, path])
	return b


func glim(p: Vector3) -> void:
	var i := glims.size()
	if i in Game.flags.get("found", {}).get(zone, []):
		glims.append(null)
		return
	var n := Node3D.new()
	n.position = p
	var k := MeshKit.new()
	k.lathe(Vector3.ZERO, [Vector2(0, -0.5), Vector2(0.32, 0), Vector2(0.32, 0), Vector2(0, 0.5)], Color(1.0, 0.72, 0.25), Vector2(1, 1.9), 6)
	if not _head:
		var mi := MeshInstance3D.new()
		mi.mesh = k.mesh()
		n.add_child(mi)
	add_child(n)
	glims.append(n)


## A thing you can press E on. The host raises a "use" event with this key.
func thing(key: String, title: String, hint: String, p: Vector3, s := Vector3(1, 1, 1), col := Color(0, 0, 0, 0), m := SOFT) -> void:
	if col.a > 0.0:
		kit.home().box(p, s, col, m, minf(s.x, minf(s.y, s.z)) * 0.2)
	keys.append(Game.world.interiors.register(self, key, title, hint, p, s, []))


func person(key: String, title: String, p: Vector3, sd: int, lines: Array, face := 0.0, k := 1.0) -> void:
	var f := Figure.new().build(Figure.look_from(sd))
	f.position = p
	f.rotation.y = face
	f.scale = Vector3.ONE * k
	add_child(f)
	folk.append([f, sd])
	keys.append(Game.world.interiors.register(self, key, title, "Talk", p + Vector3.UP * 0.9 * k, Vector3(0.7, 1.8, 0.7) * k, lines))


func done(key: String) -> bool:
	return Game.flags.get("used", {}).has(key)


func _physics_process(d: float) -> void:
	var t := Game.time
	for m: Array in movers:
		var b: AnimatableBody3D = m[0]
		b.transform = m[1].call(t)
	var p := Game.me()
	if p == null or p.zone != zone:
		return
	var at := p.global_position - position
	for w: Array in winds:
		if (w[0] as AABB).has_point(at) and p.mode != Player.M.CLIMB:
			p.velocity += (w[1].call(t) as Vector3) * d
	for q: Array in pads:
		if (q[0] as AABB).has_point(at) and p.velocity.y <= 0.5 and p.mode != Player.M.RAG:
			p.velocity.y = q[1]
			p.air_t = 0.0
			Sfx.play("squeak", p.global_position, -4, 0.6)
	for i in glims.size():
		if glims[i] and (glims[i] as Node3D).position.distance_to(at + Vector3.UP * p.h() * 0.5) < 1.0 + p.h() * 0.5:
			(glims[i] as Node3D).queue_free()
			glims[i] = null
			Game.world.interiors.req_glim.rpc_id(1, zone, i)


func _process(d: float) -> void:
	var t := Game.time
	for g: Variant in glims:
		if g:
			(g as Node3D).rotation.y = t * 2.0
			(g as Node3D).scale = Vector3.ONE * (1.0 + 0.12 * sin(t * 3.0 + (g as Node3D).position.x))
	for f: Array in folk:
		(f[0] as Figure).animate(d, 0.0, "walk", t + f[1])
	for c: Callable in ticks:
		c.call(t, d)
