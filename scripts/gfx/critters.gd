class_name Critters
extends RefCounted
## Animated animals and toys, one unit tall at the head. Scale the node to taste.


class Pigeon extends Node3D:
	var wing: Array[Node3D] = []
	var tip: Array[Node3D] = []
	var head: Node3D
	var legs: Array[Node3D] = []
	var hat: Node3D
	var t := 0.0
	var flying := 0.0

	func build(v: int, fancy := "") -> Pigeon:
		var r := RandomNumberGenerator.new()
		r.seed = v
		var g := Color(0.36, 0.39, 0.44) * r.randf_range(0.8, 1.15)
		g.a = 1.0
		var m := Vector2(0.7, 0.0)
		var k := MeshKit.new()
		k.loft([[Vector3(0, 0.48, 0.78), 0.10, 0.02], [Vector3(0, 0.46, 0.55), 0.12, 0.035], [Vector3(0, 0.42, 0.36), 0.15, 0.12], [Vector3(0, 0.40, 0.12), 0.21, 0.2], [Vector3(0, 0.42, -0.12), 0.2, 0.21], [Vector3(0, 0.52, -0.27), 0.14, 0.15], [Vector3(0, 0.66, -0.31), 0.1, 0.1]], g, m, 20)
		k.loft([[Vector3(0, 0.5, -0.262), 0.147, 0.155], [Vector3(0, 0.6, -0.31), 0.118, 0.122], [Vector3(0, 0.72, -0.32), 0.092, 0.095]], Color(0.12, 0.36, 0.3), Vector2(0.28, 0.75), 20)
		_add(self, k)
		head = Node3D.new()
		head.position = Vector3(0, 0.78, -0.33)
		add_child(head)
		k = MeshKit.new()
		k.ball(Vector3(0, 0.04, 0), Vector3(0.09, 0.1, 0.11), g * 0.85, m)
		k.loft([[Vector3(0, 0.03, -0.09), 0.035, 0.03], [Vector3(0, 0.01, -0.17), 0.02, 0.018], [Vector3(0, -0.01, -0.21), 0.004, 0.004]], Color(0.18, 0.16, 0.16), Vector2(0.4, 0), 10)
		k.ball(Vector3(0, 0.055, -0.1), Vector3(0.03, 0.02, 0.025), Color(0.9, 0.9, 0.88), Vector2(0.6, 0), 8)
		for sx: int in [-1, 1]:
			k.ball(Vector3(sx * 0.075, 0.06, -0.045), Vector3(0.018, 0.025, 0.025), Color(0.95, 0.4, 0.08), Vector2(0.08, 0), 12)
			k.ball(Vector3(sx * 0.088, 0.06, -0.048), Vector3(0.008, 0.013, 0.013), Color(0.01, 0.01, 0.01), Vector2(0.04, 0), 8)
		if fancy == "boss" or fancy == "mafia":
			var hc := Color(0.07, 0.07, 0.09) if fancy == "mafia" else Color(0.35, 0.06, 0.08)
			k.cyl(Vector3(0, 0.125, 0.01), 0.17, 0.012, hc, Vector2(0.85, 0), 20).cyl(Vector3(0, 0.19, 0.02), 0.095, 0.12, hc, Vector2(0.85, 0), 20, 0.085).cyl(Vector3(0, 0.145, 0.02), 0.099, 0.03, Color(0.75, 0.6, 0.3), Vector2(0.6, 0), 20)
		elif fancy == "judge":
			for i in 14: k.ball(Vector3(cos(i * 1.2) * 0.09, 0.1 - (i % 5) * 0.05, 0.03 + sin(i * 1.2) * 0.07), Vector3.ONE * 0.045, Color(0.92, 0.9, 0.85), Vector2(0.95, 0), 8)
		_add(head, k)
		for sx: int in [-1, 1]:
			var w := Node3D.new()
			w.position = Vector3(sx * 0.16, 0.5, -0.05)
			add_child(w)
			k = MeshKit.new()
			for i in 7: k.at(Vector3(sx * (0.06 + i * 0.075), 0, 0.12 + 0.012 * i), Vector3(4, sx * -4, 0)).box(Vector3.ZERO, Vector3(0.085, 0.018, 0.42 - i * 0.012), g * (0.62 if i % 2 else 0.78), m, 0.006)
			k.home().loft([[Vector3(0, 0, -0.08), 0.03, 0.03], [Vector3(sx * 0.55, 0, -0.1), 0.02, 0.02]], g, m, 8)
			_add(w, k)
			var o := Node3D.new()
			o.position = Vector3(sx * 0.56, 0, 0)
			w.add_child(o)
			k = MeshKit.new()
			for i in 8: k.at(Vector3(sx * (0.03 + i * 0.07), 0, 0.12 - i * 0.012), Vector3(4, sx * (-6 - i * 5), 0)).box(Vector3.ZERO, Vector3(0.075, 0.012, 0.42 - i * 0.022), g * (0.5 if i % 2 else 0.35), m, 0.004)
			_add(o, k)
			wing.append(w)
			tip.append(o)
			var l := Node3D.new()
			l.position = Vector3(sx * 0.08, 0.24, 0.02)
			add_child(l)
			k = MeshKit.new()
			var pk := Color(0.85, 0.35, 0.3)
			k.loft([[Vector3(0, 0, 0), 0.025, 0.025], [Vector3(0, -0.22, 0.01), 0.016, 0.016]], pk, m, 8)
			for a: float in [-0.5, 0.0, 0.5, 3.14]: k.loft([[Vector3(0, -0.225, 0), 0.014, 0.012], [Vector3(sin(a) * 0.13, -0.232, -cos(a) * 0.13), 0.007, 0.006]], pk, m, 6)
			_add(l, k)
			legs.append(l)
		return self

	static func _add(p: Node3D, k: MeshKit) -> void:
		if DisplayServer.get_name() == "headless":
			return
		var mi := MeshInstance3D.new()
		mi.mesh = k.mesh()
		p.add_child(mi)

	## rate slows with size, so giant pigeons beat their wings like weather.
	func animate(d: float, fly: bool, speed: float, rate := 1.0) -> void:
		t += d * rate
		flying = move_toward(flying, 1.0 if fly else 0.0, d * 4.0 * rate)
		var beat := sin(t * 13.0)
		for i in 2:
			var s := -1.0 if i == 0 else 1.0
			wing[i].rotation = Vector3(0, lerpf(s * -1.42, 0.0, flying), lerpf(s * -0.25, s * (beat * 0.85 + 0.15), flying))
			wing[i].scale.x = lerpf(0.5, 1.0, flying)
			tip[i].rotation.z = lerpf(0.0, s * sin(t * 13.0 - 0.9) * 0.7, flying)
			tip[i].rotation.y = lerpf(s * -0.12, 0.0, flying)
			tip[i].visible = flying > 0.05
			legs[i].rotation.x = lerpf(sin(t * 16.0 + i * PI) * 0.6 * clampf(speed, 0, 1), -1.3, flying)
		head.position.z = -0.33 + (0.0 if fly else sin(t * 16.0) * 0.045 * clampf(speed, 0, 1))
		head.rotation.y = 0.0 if fly else (sin(t * 0.9) * 0.6 if speed < 0.1 else 0.0)


class Cat extends Node3D:
	var legs: Array = []
	var tail: Array[Node3D] = []
	var head: Node3D
	var torso: Node3D
	var eyes: MeshInstance3D
	var t := 0.0
	var phase := 0.0

	func build(col := Color(0.78, 0.45, 0.2)) -> Cat:
		var m := Vector2(0.92, 0.0)
		torso = Node3D.new()
		add_child(torso)
		var k := MeshKit.new()
		k.loft([[Vector3(0, 0.6, 0.62), 0.07, 0.08], [Vector3(0, 0.58, 0.5), 0.155, 0.17], [Vector3(0, 0.56, 0.2), 0.165, 0.185], [Vector3(0, 0.56, -0.1), 0.15, 0.18], [Vector3(0, 0.6, -0.4), 0.155, 0.2], [Vector3(0, 0.7, -0.55), 0.11, 0.13], [Vector3(0, 0.8, -0.62), 0.09, 0.1]], col, m, 24)
		for i in 7:
			var z := 0.45 - i * 0.14
			k.loft([[Vector3(-0.165, 0.6, z), 0.012, 0.025], [Vector3(-0.1, 0.735, z), 0.012, 0.025], [Vector3(0, 0.765, z), 0.012, 0.025], [Vector3(0.1, 0.735, z), 0.012, 0.025], [Vector3(0.165, 0.6, z), 0.012, 0.025]], col * 0.45, m, 8)
		k.ball(Vector3(0, 0.6, -0.52), Vector3(0.11, 0.15, 0.09), Color(0.95, 0.9, 0.84), m)
		k.lathe(Vector3(0, 0.72, -0.575), [Vector2(0.105, -0.02), Vector2(0.115, 0), Vector2(0.105, 0.02)], Color(0.65, 0.08, 0.07), Vector2(0.4, 0), 18).ball(Vector3(0, 0.66, -0.69), Vector3.ONE * 0.03, Color(0.95, 0.72, 0.2), Vector2(0.2, 1.0), 12)
		Pigeon._add(torso, k)
		head = Node3D.new()
		head.position = Vector3(0, 0.86, -0.66)
		torso.add_child(head)
		k = MeshKit.new()
		k.ball(Vector3.ZERO, Vector3(0.155, 0.135, 0.14), col, m, 24)
		k.ball(Vector3(0, -0.04, -0.105), Vector3(0.075, 0.05, 0.06), Color(0.95, 0.9, 0.84), m, 16).ball(Vector3(0, -0.012, -0.16), Vector3(0.018, 0.013, 0.012), Color(0.85, 0.4, 0.42), Vector2(0.3, 0), 10)
		for sx: int in [-1, 1]:
			k.at(Vector3(sx * 0.095, 0.12, 0.01), Vector3(0, 0, sx * -18)).lathe(Vector3.ZERO, [Vector2(0.06, -0.03), Vector2(0.035, 0.05), Vector2(0.002, 0.115)], col, m, 10).lathe(Vector3(0, -0.005, -0.016), [Vector2(0.042, -0.02), Vector2(0.002, 0.085)], Color(0.85, 0.55, 0.5), m, 8)
			k.home()
			for w in 3: k.loft([[Vector3(sx * 0.05, -0.04 - w * 0.01, -0.14), 0.0016, 0.0016], [Vector3(sx * 0.24, -0.03 - w * 0.03, -0.12), 0.0006, 0.0006]], Color(0.95, 0.95, 0.95), m, 4)
		for i in 3: k.box(Vector3((i - 1) * 0.04, 0.105, -0.085), Vector3(0.014, 0.012, 0.08), col * 0.45, m, 0.004)
		Pigeon._add(head, k)
		k = MeshKit.new()
		for sx: int in [-1, 1]:
			k.ball(Vector3(sx * 0.062, 0.03, -0.112), Vector3(0.034, 0.034, 0.025), Color(0.55, 0.85, 0.2), Vector2(0.05, 1.25), 16)
			k.ball(Vector3(sx * 0.064, 0.03, -0.134), Vector3(0.011, 0.028, 0.006), Color(0.01, 0.01, 0.01), Vector2(0.05, 0), 10)
		Pigeon._add(head, k)
		for i in 4:
			var fr := i < 2
			var sx := -1.0 if i % 2 == 0 else 1.0
			var hip := Node3D.new()
			hip.position = Vector3(sx * 0.1, 0.5, -0.4 if fr else 0.42)
			add_child(hip)
			var kn := Node3D.new()
			kn.position = Vector3(0, -0.26, 0.0 if fr else 0.05)
			hip.add_child(kn)
			k = MeshKit.new()
			k.loft([[Vector3(0, 0.1, 0), 0.075, 0.1 if fr else 0.13], [Vector3(0, -0.1, 0.0), 0.058, 0.07 if fr else 0.09], [Vector3(0, -0.27, 0.0 if fr else 0.05), 0.045, 0.048]], col, m, 14)
			Pigeon._add(hip, k)
			k = MeshKit.new()
			k.loft([[Vector3(0, 0.02, 0), 0.045, 0.048], [Vector3(0, -0.17, -0.01), 0.04, 0.042]], col, m, 12).ball(Vector3(0, -0.2, -0.035), Vector3(0.055, 0.042, 0.075), Color(0.95, 0.9, 0.84), m, 12)
			Pigeon._add(kn, k)
			legs.append([hip, kn])
		var par: Node3D = torso
		for i in 9:
			var n := Node3D.new()
			n.position = Vector3(0, 0.66, 0.6) if i == 0 else Vector3(0, 0, 0.1)
			par.add_child(n)
			k = MeshKit.new()
			k.loft([[Vector3.ZERO, 0.036 - i * 0.0012, 0.036 - i * 0.0012], [Vector3(0, 0, 0.105), 0.035 - i * 0.0012, 0.035 - i * 0.0012]], col * 0.45 if i % 2 or i == 8 else col, m, 10)
			Pigeon._add(n, k)
			tail.append(n)
			par = n
		return self

	## mode: walk, crouch, pounce, sit
	func animate(d: float, speed: float, mode: String, look_at := Vector2.ZERO, rate := 1.0) -> void:
		t += d * rate
		phase += speed * d * rate * 6.0
		var cr := 1.0 if mode == "crouch" else 0.0
		torso.position.y = lerpf(torso.position.y, -0.2 * cr, 1.0 - exp(-6.0 * d))
		torso.rotation.x = lerpf(torso.rotation.x, 0.09 * cr if mode != "pounce" else 0.35, 1.0 - exp(-6.0 * d))
		torso.rotation.y = sin(t * 9.0) * 0.05 * cr
		head.rotation = Vector3(clampf(look_at.y, -0.8, 0.8), clampf(look_at.x, -1.1, 1.1), 0)
		for i in 4:
			var ph: float = phase + [0.0, PI, PI, 0.0][i] + (0.4 if i > 1 else 0.0)
			var sw := sin(ph) * 0.55 * clampf(speed, 0, 1)
			var lift := maxf(0.0, cos(ph)) * 0.75 * clampf(speed, 0, 1)
			if mode == "pounce":
				sw = 1.2 if i < 2 else -1.0
			(legs[i][0] as Node3D).rotation.x = sw + cr * (0.75 if i < 2 else -0.55)
			(legs[i][1] as Node3D).rotation.x = -lift - cr * (1.5 if i < 2 else -1.1)
			(legs[i][0] as Node3D).position.y = 0.5 - 0.17 * cr
		for i in tail.size():
			tail[i].rotation = Vector3(-0.32 if i in [1, 2, 3] else (0.2 if i > 5 else 0.0), sin(t * 2.4 - i * 0.55) * (0.16 + 0.1 * cr), 0)


class Robot extends Node3D:
	var limbs: Array[Node3D] = []
	var t := 0.0

	func build(col: Color) -> Robot:
		var st := Color(0.4, 0.5, 0.55)
		var k := MeshKit.new()
		var m := Vector2(0.28, 0.6)
		k.box(Vector3(0, 0.53, 0), Vector3(0.38, 0.35, 0.27), col, m, 0.03).box(Vector3(0, 0.83, 0), Vector3(0.26, 0.21, 0.21), st, m, 0.03).cyl(Vector3(0, 0.98, 0), 0.012, 0.09, st)
		k.ball(Vector3(0, 1.03, 0), Vector3.ONE * 0.025, Color(1, 0.2, 0.1), Vector2(0.2, 3.0), 10)
		for sx: int in [-1, 1]: k.cyl(Vector3(sx * 0.15, 0.83, 0), 0.03, 0.02, col).ball(Vector3(sx * 0.06, 0.86, -0.105), Vector3.ONE * 0.033, Color(1, 0.75, 0.2), Vector2(0.2, 3.0), 14)
		k.box(Vector3(0, 0.77, -0.107), Vector3(0.14, 0.03, 0.01), Color(0.05, 0.05, 0.05)).box(Vector3(0, 0.55, -0.14), Vector3(0.2, 0.14, 0.015), Color(0.2, 0.8, 0.9), Vector2(0.2, 1.8), 0.005)
		for i in 3: k.ball(Vector3(-0.06 + i * 0.06, 0.41, -0.137), Vector3.ONE * 0.018, Color.from_hsv(i * 0.3, 0.8, 1), Vector2(0.2, 2.0), 8)
		k.at(Vector3(0.0, 0.55, 0.15), Vector3(90, 0, 0)).cyl(Vector3.ZERO, 0.015, 0.08, Color(0.8, 0.65, 0.25), Vector2(0.2, 0.95)).home().box(Vector3(0, 0.55, 0.2), Vector3(0.14, 0.06, 0.02), Color(0.8, 0.65, 0.25), Vector2(0.2, 0.95), 0.01)
		Pigeon._add(self, k)
		for i in 4:
			var sx := -1.0 if i % 2 == 0 else 1.0
			var n := Node3D.new()
			n.position = Vector3(sx * 0.095, 0.36, 0) if i < 2 else Vector3(sx * 0.24, 0.66, 0)
			add_child(n)
			k = MeshKit.new()
			if i < 2: k.box(Vector3(0, -0.16, 0), Vector3(0.12, 0.3, 0.16), st, m, 0.02).box(Vector3(0, -0.325, -0.03), Vector3(0.15, 0.07, 0.28), col, m, 0.02)
			else: k.box(Vector3(0, -0.12, 0), Vector3(0.08, 0.32, 0.1), st, m, 0.02).box(Vector3(0, -0.32, 0), Vector3(0.1, 0.1, 0.12), col, m, 0.03)
			Pigeon._add(n, k)
			limbs.append(n)
		return self

	func animate(d: float, speed: float, frozen := false, rate := 1.0) -> void:
		if frozen:
			return
		t += d * rate
		# Wind-up toys move in steps, not curves.
		var q := roundf(sin(t * 6.0) * 2.0) / 2.0 * clampf(speed, 0, 1)
		limbs[0].rotation.x = q * 0.5
		limbs[1].rotation.x = -q * 0.5
		limbs[2].rotation.x = -q * 0.9
		limbs[3].rotation.x = q * 0.9
		rotation.z = q * 0.05
