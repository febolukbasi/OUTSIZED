class_name Oddities
## Models for the stranger visitors. Each has pose(d, beast), called every frame by Beast.


## A cartoon hand, back up, fingers curling down, its sleeve vanishing into the clouds. One unit = wrist to fingertips.
class Hand extends Node3D:
	var fingers: Array = []        ## [knuckle, joint]
	var thumb: Node3D
	var curl := 0.2
	var t := 0.0

	func build() -> Hand:
		var skin := Color("f2b48c")
		var m := Vector2(0.9, 0)
		var k := MeshKit.new()
		k.loft([[Vector3(0, 0, 0.3), 0.15, 0.1], [Vector3(0, 0.01, 0.12), 0.2, 0.11], [Vector3(0, 0.01, -0.1), 0.23, 0.1], [Vector3(0, 0, -0.2), 0.215, 0.08]], skin, m, 20)
		k.loft([[Vector3(0, 0, 0.26), 0.145, 0.105], [Vector3(0, 0.1, 0.5), 0.15, 0.13], [Vector3(0, 0.42, 0.8), 0.17, 0.17]], skin, m, 18)
		k.loft([[Vector3(0, 0.28, 0.66), 0.235, 0.235], [Vector3(0, 0.42, 0.79), 0.245, 0.245]], Color("fff6e6"), m, 22)
		var a := Vector3(0, 0.4, 0.77)
		for i in 9:     # A very long striped sleeve.
			var b := a + Vector3(0, 0.62, 0.42)
			k.loft([[a, 0.24 + i * 0.012, 0.24 + i * 0.012], [b, 0.252 + i * 0.012, 0.252 + i * 0.012]], Color("5f8fc9") if i % 2 == 0 else Color("fff6e6"), m, 20)
			a = b
		k.ball(Vector3(0.24, 0.36, 0.72), Vector3.ONE * 0.035, Color("f5c542"), m, 10)
		Critters.Pigeon._add(self, k)
		for i in 5:
			var kn := Node3D.new()
			kn.position = Vector3((i - 1.5) * 0.115, 0.0, -0.17 + absf(i - 1.5) * 0.02) if i < 4 else Vector3(-0.19, -0.01, 0.06)
			if i == 4: kn.rotation.y = 0.9
			add_child(kn)
			var l: float = [0.19, 0.22, 0.2, 0.16, 0.17][i]
			var r: float = 0.056 if i < 4 else 0.064
			k = MeshKit.new()
			k.loft([[Vector3(0, 0, 0.03), r, r], [Vector3(0, 0, -l), r * 0.95, r * 0.95]], skin, m, 14).ball(Vector3.ZERO, Vector3.ONE * r * 1.06, skin, m, 12)
			Critters.Pigeon._add(kn, k)
			var j := Node3D.new()
			j.position = Vector3(0, 0, -l)
			kn.add_child(j)
			k = MeshKit.new()
			k.loft([[Vector3.ZERO, r * 0.95, r * 0.95], [Vector3(0, 0, -l * 0.7), r * 0.86, r * 0.86]], skin, m, 14).ball(Vector3.ZERO, Vector3.ONE * r * 0.98, skin, m, 12).ball(Vector3(0, 0, -l * 0.7), Vector3.ONE * r * 0.87, skin, m, 12)
			k.ball(Vector3(0, r * 0.62, -l * 0.72), Vector3(r * 0.62, r * 0.3, r * 0.7), Color("ffd9c2"), m, 10)
			Critters.Pigeon._add(j, k)
			fingers.append([kn, j])
		return self

	func pose(d: float, b: Beast) -> void:
		t += d
		var want: float = {"grab": 0.92, "open": 0.35, "flat": 0.0, "wiggle": 0.5}.get(b.mode, 0.35)
		curl = lerpf(curl, want, 1.0 - exp(-6.0 * d))
		for i in 5:
			var w := sin(t * 1.7 + i * 0.8) * 0.05 + (sin(t * 16.0 + i * 1.3) * 0.35 if b.mode == "wiggle" else 0.0)
			(fingers[i][0] as Node3D).rotation.x = -(curl * 1.15 + w)
			(fingers[i][1] as Node3D).rotation.x = -(curl * 1.0 + w * 0.6)
		rotation.z = sin(t * 13.0) * 0.09 if b.mode == "wiggle" else sin(t * 0.8) * 0.02


## Not a moon so much as a lamp. One unit = its width.
class Moon extends Node3D:
	func build() -> Moon:
		var k := MeshKit.new()
		k.ball(Vector3.ZERO, Vector3.ONE * 0.5, Color("f3ecd2"), Vector2(0.9, 1.75), 48)
		var r := RandomNumberGenerator.new()
		r.seed = 5
		for i in 16:
			var v := Vector3(r.randfn(), r.randfn() * 0.8, r.randfn()).normalized()
			if v.y > 0.86: continue
			var s := r.randf_range(0.03, 0.085)
			var b := Basis(Quaternion(Vector3.UP, v))
			k.xf = Transform3D(b, v * (0.5 - s * 0.12))
			k.ball(Vector3.ZERO, Vector3(s, s * 0.2, s), Color("cfc39c"), Vector2(0.9, 1.5), 14)
		k.home()
		k.lathe(Vector3.ZERO, [Vector2(0.09, 0.488), Vector2(0.09, 0.515), Vector2(0.0, 0.52)], Color("c9973f"), Vector2(0.5, 0), 18)
		k.loft([[Vector3(0, 0.51, 0), 0.0035, 0.0035], [Vector3(0, 9.0, 0), 0.0035, 0.0035]], Color("e8dcc0"), Vector2(1, 0), 6)
		# The pull cord, with a knob a person can grab.
		k.loft([[Vector3(0.05, 0.512, 0), 0.0012, 0.0012], [Vector3(0.05, 0.56, 0), 0.0012, 0.0012]], Color("fff6e6"), Vector2(1, 0), 5).ball(Vector3(0.05, 0.545, 0), Vector3(0.006, 0.009, 0.006), Color("e2574c"), Vector2(0.8, 0), 10)
		Critters.Pigeon._add(self, k)
		var l := Label3D.new()
		l.text = "NIGHT LIGHT\nDo not cover"
		l.pixel_size = 0.00022
		l.font_size = 60
		l.modulate = Color("5a4a3a")
		l.outline_size = 0
		l.position = Vector3(0, 0.5215, 0.035)
		l.rotation_degrees = Vector3(-90, 0, 0)
		add_child(l)
		return self

	func pose(_d: float, _b: Beast) -> void:
		pass


## A garden gnome with a plan. One unit = its height, hat included.
class Gnome extends Node3D:
	func build(i: int) -> Gnome:
		var m := Vector2(0.85, 0)
		var coat: Color = [Color("4f86c6"), Color("66a06a"), Color("c98a3c"), Color("9a6ab0"), Color("3f9a94"), Color("b0583f")][i % 6]
		var k := MeshKit.new()
		for sx: int in [-1, 1]:
			k.ball(Vector3(sx * 0.09, 0.05, -0.04), Vector3(0.075, 0.055, 0.12), Color("5a3f2c"), m, 12)
			k.loft([[Vector3(sx * 0.17, 0.36, 0), 0.05, 0.05], [Vector3(sx * 0.2, 0.25, -0.12), 0.045, 0.045]], coat, m, 10).ball(Vector3(sx * 0.19, 0.24, -0.15), Vector3.ONE * 0.045, Color("f2b48c"), m, 10)
			k.ball(Vector3(sx * 0.055, 0.535, -0.125), Vector3.ONE * 0.032, Color.WHITE, m, 12).ball(Vector3(sx * 0.053, 0.533, -0.152), Vector3.ONE * 0.014, Color("2a2230"), m, 8)
		k.loft([[Vector3(0, 0.07, 0), 0.17, 0.15], [Vector3(0, 0.2, 0), 0.2, 0.18], [Vector3(0, 0.42, 0), 0.13, 0.12]], coat, m, 18)
		k.lathe(Vector3(0, 0.22, 0), [Vector2(0.2, -0.02), Vector2(0.205, 0.02)], Color("4a3526"), m, 18)
		k.ball(Vector3(0, 0.52, 0), Vector3(0.14, 0.13, 0.13), Color("f2b48c"), m, 16).ball(Vector3(0, 0.49, -0.145), Vector3.ONE * 0.036, Color("e88a72"), m, 10)
		k.loft([[Vector3(0, 0.48, -0.06), 0.13, 0.08], [Vector3(0, 0.36, -0.13), 0.1, 0.05], [Vector3(0, 0.22, -0.17), 0.01, 0.01]], Color("fffaf0"), m, 14)
		k.loft([[Vector3(0, 0.58, 0), 0.165, 0.155], [Vector3(0, 0.75, 0.01), 0.095, 0.09], [Vector3(0, 0.92, 0.04), 0.035, 0.035], [Vector3(0, 1.0, 0.08), 0.006, 0.006]], Color("d9483c"), m, 16)
		Critters.Pigeon._add(self, k)
		return self

	func pose(d: float, b: Beast) -> void:
		rotation.x = lerpf(rotation.x, -1.5 if b.mode == "sit" else 0.0, 1.0 - exp(-7.0 * d))
