class_name VehicleKit
extends RefCounted
## Any furniture can become a vehicle. `mods` on a spec is a list of bolted-on parts.

const PARTS := {
	"wheels": "Four wheels: fast and grippy", "wings": "Wings: hold jump to climb", "rockets": "Rockets: hold sprint to burn",
	"legs": "Legs: walks over nearly anything", "balloon": "Balloons: hold jump to rise, crouch to sink",
}
const NATURAL := {"car": "wheels", "taxi": "wheels", "van": "wheels", "bus": "wheels", "duck": "boat", "bigduck": "boat",
	"bathtub": "boat", "stickyball": "ball", "vacuum": "vacuum", "paperplane": "plane", "pigeon": "bird"}


static func rideable(sp: Dictionary) -> bool:
	return NATURAL.has(sp.kind) or not sp.get("mods", []).is_empty()


## Handling numbers at base size; speeds scale with the square root of size.
static func stats(sp: Dictionary) -> Dictionary:
	var m: Array = sp.get("mods", [])
	var nat: String = NATURAL.get(sp.kind, "")
	var o := {"speed": 6.0, "accel": 9.0, "turn": 1.9, "grip": 5.0, "fly": false, "boat": nat == "boat", "rocket": "rockets" in m, "legs": "legs" in m, "hop": 5.0}
	if nat == "wheels":
		o.merge({"speed": {"car": 27.0, "taxi": 25.0, "van": 21.0, "bus": 19.0}[sp.kind], "accel": 13.0, "turn": 2.0, "grip": 4.2}, true)
	if "wheels" in m:
		o.speed += 13.0
		o.accel += 6.0
		o.grip = 2.8
	if nat == "boat":
		o.speed = maxf(o.speed, 13.0)
		o.grip = 1.5
	if nat == "vacuum":
		o.merge({"speed": 7.0, "turn": 3.4, "accel": 6.0}, true)
	if nat == "plane" or "wings" in m:
		o.fly = true
		o.speed = maxf(o.speed, 20.0)
		o.accel = maxf(o.accel, 10.0)
	if "balloon" in m:
		o.merge({"fly": true, "hover": true, "speed": maxf(o.speed * 0.8, 7.0), "turn": 1.6}, true)
	if nat == "ball":
		o.merge({"speed": 11.0, "accel": 11.0, "turn": 2.7, "grip": 3.0, "hop": 5.5}, true)
	if nat == "bird":
		o.merge({"fly": true, "hover": true, "speed": 9.0, "accel": 9.0, "turn": 2.6}, true)
	if o.legs:
		o.speed = maxf(o.speed, 11.0)
		o.hop = 9.0
		o.grip = 8.0
	if o.rocket:
		o.speed += 6.0
	return o


static func can_ride(p: Player, sp: Dictionary) -> bool:
	var r := float(sp.size) * Zones.mag(sp.xf.origin) / 1000.0 / p.h()
	return rideable(sp) and r > 0.55 and r < 25.0


static func seat(sp: Dictionary) -> Vector3:
	var d: Vector3 = sp.dims
	match sp.kind:
		"car", "taxi": return Vector3(-0.38, 0.12, 0.1)
		"van": return Vector3(-0.45, 0.55, -1.3)
		"bus": return Vector3(-0.7, 0.75, -4.6)
		"sofa", "armchair": return Vector3(0, 0.5, -0.12)
		"bed": return Vector3(0, 0.6, 0.1)
		"bathtub": return Vector3(0, 0.15, 0.1)
		"duck", "bigduck": return Vector3(0, 0.52, 0.12) * d
		"bench", "chair": return Vector3(0, 0.46, 0)
		"pigeon": return Vector3(0, 0.2, 0.0)
		"paperplane": return Vector3(0, 0.045, 0.03)
	return Vector3(0, d.y, 0)


## Builds the bolted-on parts. Rebuilds only when the list changes.
static func dress(root: Node3D, sp: Dictionary) -> void:
	var m: Array = sp.get("mods", [])
	if root.get_meta("mods", []) == m:
		return
	root.set_meta("mods", m.duplicate())
	for c in root.get_children():
		c.queue_free()
	if DisplayServer.get_name() == "headless":
		return
	var d: Vector3 = sp.dims
	var k := MeshKit.new()
	var r := clampf(minf(d.x, d.z) * 0.24, 0.02, 0.5)
	var y := -d.y * 0.5
	var steel := PropDefs.STEEL
	if "wheels" in m:
		for z: float in [-d.z * 0.36, d.z * 0.36]:
			for sx: int in [-1, 1]:
				k.at(Vector3(sx * (d.x * 0.5 + r * 0.2), y + r * 0.55, z), Vector3(0, 0, 90))
				k.lathe(Vector3.ZERO, [Vector2(0, -r * 0.3), Vector2(r * 0.85, -r * 0.3), Vector2(r, 0), Vector2(r * 0.85, r * 0.3), Vector2(0, r * 0.3)], Color(0.05, 0.05, 0.05), Vector2(0.9, 0), 18)
				k.lathe(Vector3.ZERO, [Vector2(r * 0.55, -r * 0.33), Vector2(0, -r * 0.36)], steel, Vector2(0.2, 0.9), 12)
				k.lathe(Vector3.ZERO, [Vector2(0, r * 0.36), Vector2(r * 0.55, r * 0.33)], steel, Vector2(0.2, 0.9), 12)
	if "legs" in m:
		for z: float in [-d.z * 0.36, d.z * 0.36]:
			for sx: int in [-1, 1]:
				k.home().loft([[Vector3(sx * d.x * 0.45, y + r * 0.5, z), r * 0.3, r * 0.3], [Vector3(sx * d.x * 0.62, y + r * 0.9, z), r * 0.24, r * 0.24], [Vector3(sx * d.x * 0.6, y - r * 0.2, z), r * 0.15, r * 0.15]], Color(0.85, 0.5, 0.2), Vector2(0.6, 0), 10)
				k.ball(Vector3(sx * d.x * 0.6, y - r * 0.2, z - r * 0.2), Vector3(r * 0.25, r * 0.13, r * 0.42), Color(0.85, 0.5, 0.2), Vector2(0.6, 0), 10)
	if "wings" in m:
		for sx: int in [-1, 1]:
			k.at(Vector3(sx * (d.x * 0.5 + d.x * 0.62), 0, 0), Vector3(0, sx * -10, sx * 6)).box(Vector3.ZERO, Vector3(d.x * 1.3, d.y * 0.05, minf(d.z, d.x) * 0.55), Color(0.85, 0.8, 0.68), Vector2(0.7, 0), d.y * 0.02)
		k.home()
	if "rockets" in m:
		for sx: int in [-1, 1]:
			k.at(Vector3(sx * d.x * 0.33, 0, d.z * 0.5 + r * 0.6), Vector3(90, 0, 0)).lathe(Vector3.ZERO, [Vector2(0, -r * 1.6), Vector2(r * 0.4, -r), Vector2(r * 0.42, r * 0.5), Vector2(r * 0.3, r * 0.6), Vector2(r * 0.5, r)], Color(0.7, 0.12, 0.08), Vector2(0.3, 0.4), 16)
			k.cyl(Vector3(0, r * 0.75, 0), r * 0.28, 0.02, Color(1, 0.6, 0.2), Vector2(0.3, 2.6))
		k.home()
	if "balloon" in m:
		var big := maxf(minf(d.x, d.z), d.y * 0.35) * 0.5
		var cols := [Color("ef6f6c"), Color("ffc94d"), Color("5bb7c9"), Color("b58ad0"), Color("7fc08a")]
		for i in 5:
			var q := Vector3(cos(i * 2.4) * big * 0.75 * sqrt(i * 0.45), d.y * 0.5 + big * (2.6 + (i % 3) * 0.45), sin(i * 2.4) * big * 0.75 * sqrt(i * 0.45))
			k.home().ball(q, Vector3(0.62, 0.74, 0.62) * big, cols[i], Vector2(0.6, 0), 14).loft([[Vector3(0, d.y * 0.5, 0), big * 0.018, big * 0.018], [q - Vector3(0, big * 0.7, 0), big * 0.018, big * 0.018]], Color("fff6e6"), Vector2(1, 0), 5)
	if k.v.size() > 0:
		var mi := MeshInstance3D.new()
		mi.mesh = k.mesh()
		root.add_child(mi)
