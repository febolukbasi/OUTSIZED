class_name FounderModel
extends Node3D
## The Founder, off his plinth. One unit = his full height, hat included. He tiptoes, because he was brought up properly.

const HIP := 0.42
const STEP := 4.0              ## Seconds per step.
const STRIDE := 0.15           ## Length of a step, in heights.

var legs: Array[Node3D] = []
var boots: Array[Node3D] = []
var torso: Node3D
var arms: Array[Node3D] = []
var head: Node3D
var pupils: Array[Node3D] = []
var valves: Array[Node3D] = []
var phase := 0.0               ## Set by the show: time spent walking, in steps.
var walking := false
var _t := 0.0


func build() -> FounderModel:
	var bz := Color("5f9a84")
	var dk := Color("41705f")
	var gold := Color("e9b84a")
	var m := Vector2(0.8, 0)
	for i in 2:
		var leg := _node(self, Vector3((i * 2 - 1) * 0.034, HIP, 0))
		var k := MeshKit.new()
		k.loft([[Vector3(0, 0.03, 0), 0.05, 0.055], [Vector3(0, -0.2, 0), 0.038, 0.042], [Vector3(0, -HIP + 0.03, 0), 0.03, 0.034]], dk, m, 14)
		_add(leg, k)
		legs.append(leg)
		var boot := _node(self, Vector3((i * 2 - 1) * 0.034, 0, 0))
		k = MeshKit.new()
		k.loft([[Vector3(0, 0.02, 0.035), 0.028, 0.02], [Vector3(0, 0.02, -0.01), 0.032, 0.022], [Vector3(0, 0.017, -0.06), 0.03, 0.017]], Color("4a3b34"), m, 14)
		k.loft([[Vector3(0, 0.02, 0.01), 0.033, 0.034], [Vector3(0, 0.075, 0.01), 0.036, 0.038]], Color("4a3b34"), m, 14)
		k.box(Vector3(0, 0.032, -0.052), Vector3(0.03, 0.02, 0.012), gold, m, 0.003)
		_add(boot, k)
		boots.append(boot)
	torso = _node(self, Vector3(0, HIP, 0))
	var k := MeshKit.new()
	k.loft([[Vector3(0, -0.07, 0.01), 0.125, 0.095], [Vector3(0, 0.03, 0), 0.105, 0.08], [Vector3(0, 0.17, 0), 0.13, 0.092], [Vector3(0, 0.27, 0), 0.125, 0.08], [Vector3(0, 0.305, 0), 0.05, 0.045], [Vector3(0, 0.34, 0), 0.036, 0.036]], bz, m, 22)
	for y: float in [0.1, 0.16, 0.22]: k.ball(Vector3(0, y, -0.088), Vector3.ONE * 0.011, gold, m, 10)
	k.box(Vector3(0, 0.035, 0), Vector3(0.216, 0.026, 0.168), Color("4a3b34"), m, 0.008)
	for sx: int in [-1, 1]: k.at(Vector3(sx * 0.03, 0.262, -0.075), Vector3(20, sx * 14, sx * -28)).box(Vector3.ZERO, Vector3(0.05, 0.09, 0.012), dk, m, 0.004).home()
	_add(torso, k)
	for i in 2:
		var arm := _node(torso, Vector3((i * 2 - 1) * 0.135, 0.255, 0))
		k = MeshKit.new()
		k.ball(Vector3.ZERO, Vector3.ONE * 0.042, bz, m, 14).loft([[Vector3.ZERO, 0.036, 0.036], [Vector3((i * 2 - 1) * 0.02, -0.12, -0.01), 0.03, 0.03], [Vector3((i * 2 - 1) * 0.016, -0.23, -0.035), 0.026, 0.026]], bz, m, 14)
		k.ball(Vector3((i * 2 - 1) * 0.016, -0.252, -0.04), Vector3(0.03, 0.034, 0.03), Color("7fbfa6"), m, 14)
		if i == 1:       # A ruler. It is why he was important.
			k.box(Vector3(0.02, -0.25, -0.13), Vector3(0.012, 0.034, 0.3), Color("ffd15c"), m, 0.002)
			for q in 9: k.box(Vector3(0.02, -0.24, -0.02 - q * 0.03), Vector3(0.0135, 0.014 if q % 2 else 0.022, 0.003), Color(0.2, 0.16, 0.24), m)
		_add(arm, k)
		arms.append(arm)
	head = _node(torso, Vector3(0, 0.38, 0))
	k = MeshKit.new()
	var skin := Color("7fbfa6")
	k.ball(Vector3(0, 0.0, 0), Vector3(0.062, 0.07, 0.064), skin, m, 24).ball(Vector3(0, -0.008, -0.068), Vector3(0.014, 0.017, 0.018), skin, m, 12)
	for sx: int in [-1, 1]:
		k.ball(Vector3(sx * 0.062, 0, 0), Vector3(0.012, 0.018, 0.014), skin, m, 10)
		k.ball(Vector3(sx * 0.025, 0.018, -0.052), Vector3.ONE * 0.021, Color("fff8ea"), m, 16)
		k.at(Vector3(sx * 0.02, -0.028, -0.063), Vector3(0, 0, sx * -18)).loft([[Vector3(-0.022, 0, 0), 0.004, 0.004], [Vector3.ZERO, 0.012, 0.009], [Vector3(0.022, 0, 0), 0.004, 0.004]], dk, m, 10).home()
		k.at(Vector3(sx * 0.026, 0.047, -0.058), Vector3(0, 0, sx * 10)).box(Vector3.ZERO, Vector3(0.036, 0.008, 0.012), dk, m, 0.003).home()
		var pu := _node(head, Vector3(sx * 0.025, 0.018, -0.052))
		var kk := MeshKit.new()
		kk.ball(Vector3(0, 0, -0.0165), Vector3(0.009, 0.009, 0.007), Color(0.1, 0.08, 0.12), m, 10)
		_add(pu, kk)
		pupils.append(pu)
	k.cyl(Vector3(0, 0.062, 0), 0.105, 0.012, dk, m, 32).cyl(Vector3(0, 0.13, 0), 0.066, 0.13, dk, m, 28).cyl(Vector3(0, 0.083, 0), 0.068, 0.022, gold, m, 28)
	# Somebody lives up here. They have a deckchair.
	k.box(Vector3(0.03, 0.204, 0.02), Vector3(0.026, 0.018, 0.022), Color("f7e3b0"), m, 0.001).at(Vector3(0.03, 0.219, 0.02), Vector3(0, 0, 45)).box(Vector3.ZERO, Vector3(0.021, 0.021, 0.026), Color("d9654f"), m).home()
	k.box(Vector3(0.03, 0.2, 0.0085), Vector3(0.006, 0.011, 0.002), Color("3fb6a8"), m)
	k.cyl(Vector3(-0.035, 0.205, 0.02), 0.0012, 0.02, Color("fff1d6"), m, 6).cyl(Vector3(-0.035, 0.216, 0.02), 0.013, 0.003, Color("f27a4b"), m, 12)
	k.at(Vector3(-0.035, 0.1985, 0.012), Vector3(-25, 0, 0)).box(Vector3.ZERO, Vector3(0.006, 0.0015, 0.013), Color("3fb6a8"), m).home()
	_add(head, k)
	valves = [_valve(boots[1], Vector3(0, 0.05, -0.072), true), _valve(torso, Vector3(0, 0.035, -0.092), true), _valve(head, Vector3(0, 0.203, -0.03), false)]
	return self


func _node(p: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	p.add_child(n)
	return n


func _add(p: Node3D, k: MeshKit) -> void:
	Critters.Pigeon._add(p, k)


func _valve(p: Node3D, at: Vector3, front: bool) -> Node3D:
	var n := _node(p, at)
	if front: n.rotation.x = -PI / 2
	var k := MeshKit.new()
	var red := Color("ff4d3d")
	var glow := Vector2(0.8, 1.35)
	var ring := []
	for i in 9: ring.append(Vector2(0.016 + 0.0032 * cos(i * TAU / 8), 0.008 + 0.0032 * sin(i * TAU / 8)))
	k.lathe(Vector3.ZERO, ring, red, glow, 24).cyl(Vector3(0, 0.004, 0), 0.004, 0.01, Color("ffd15c"), glow, 10)
	for i in 3: k.at(Vector3(0, 0.008, 0), Vector3(0, i * 60, 0)).box(Vector3.ZERO, Vector3(0.032, 0.003, 0.004), red, glow).home()
	_add(n, k)
	return n


## Where each foot is for a given walk phase: [forward offset, lift], in heights. Pure, so every peer agrees.
static func foot(i: int, ph: float) -> Vector2:
	var n := floori(ph)
	var e := smoothstep(0.0, 0.6, ph - n)
	if n % 2 == i:
		return Vector2(lerpf(-0.5, 0.5, e) * STRIDE, sin(clampf((ph - n) / 0.6, 0.0, 1.0) * PI) * 0.045)
	return Vector2(lerpf(0.5, -0.5, e) * STRIDE, 0.0)


## Steps walked so far, eased so the body stops while the feet are down.
static func gone(ph: float) -> float:
	var n := floori(ph)
	return n + smoothstep(0.0, 0.6, ph - n)


func pose(d: float, b: Beast) -> void:
	_t += d
	for v in valves: v.rotate_object_local(Vector3.UP, d * 1.4)
	var w := 1.0 - exp(-5.0 * d)
	for i in 2:
		var f := foot(i, phase) if walking else Vector2.ZERO
		boots[i].position.z = lerpf(boots[i].position.z, -f.x, 1.0 if walking else w)
		boots[i].position.y = lerpf(boots[i].position.y, f.y, 1.0 if walking else w)
		var to := boots[i].position - legs[i].position + Vector3(0, 0.03, 0)
		legs[i].rotation.x = atan2(-to.z, -to.y)
		legs[i].scale.y = to.length() / (HIP - 0.03)
		# The solid boots and legs follow the drawn ones.
		if b.parts.size() > 3:
			b.parts[2 + i][1] = Vector3(boots[i].position.x, boots[i].position.y + 0.02, boots[i].position.z - 0.01)
			b.parts[i][1] = Vector3(boots[i].position.x, 0.23, boots[i].position.z * 0.45)
	if walking: b._fit()
	var hic := exp(-5.0 * fposmod(_t, 6.0)) if b.mode == "hiccup" else 0.0
	torso.position.y = HIP + sin(_t * 1.3) * 0.002 + hic * 0.02
	torso.rotation.z = sin(phase * PI) * 0.03 if walking else sin(_t * 0.7) * 0.015
	var up := 1.0 if b.mode == "stretch" else 0.0
	for i in 2:
		var sx := i * 2 - 1
		arms[i].rotation.x = lerpf(arms[i].rotation.x, (cos(phase * PI + i * PI) * 0.35 if walking else sin(_t * 0.9 + i) * 0.05) + up * 2.6 + (1.3 if b.mode == "look" and i == 0 else 0.0), w)
		arms[i].rotation.z = lerpf(arms[i].rotation.z, sx * (0.12 + 0.35 * float(walking)), w)
	head.rotation.y = lerpf(head.rotation.y, sin(_t * 0.45) * 0.5 if b.mode != "hiccup" else 0.0, w)
	for i in 2:
		pupils[i].rotation = Vector3(sin(_t * 0.8) * 0.3 - 0.2, sin(_t * 0.6 + i * 0.4) * 0.5, 0)
