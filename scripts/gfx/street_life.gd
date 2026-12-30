class_name StreetLife
extends Node3D
## Steam from street vents, pigeons that scatter, and windows that rattle when somebody big walks past.

var vents: Array[GPUParticles3D] = []
var _t := 0.0
var _flock: Array = []        ## {node, from, vel, t}
var _cd := 0.0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.gradient = Gradient.new()
	tex.gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	for i in 5:
		var p := GPUParticles3D.new()
		p.amount = 14
		p.lifetime = 4.0
		p.preprocess = 3.0
		p.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 9, 8))
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3.UP
		pm.spread = 8.0
		pm.initial_velocity_min = 0.8
		pm.initial_velocity_max = 1.3
		pm.gravity = Vector3(0.12, 0.05, 0)
		pm.scale_min = 0.9
		pm.scale_max = 1.6
		var g := GradientTexture1D.new()
		g.gradient = Gradient.new()
		g.gradient.offsets = PackedFloat32Array([0, 0.25, 1])
		g.gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0)])
		pm.color_ramp = g
		p.process_material = pm
		var q := QuadMesh.new()
		q.size = Vector2(1.5, 1.5)
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = tex
		m.albedo_color = Color(0.92, 0.93, 0.95, 0.8)
		m.proximity_fade_enabled = true
		q.material = m
		p.draw_pass_1 = q
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		vents.append(p)


## Vents sit at fixed places on the street grid.
static func vent(c: Vector2i) -> Vector3:
	return Vector3(c.x * 100 + 9.5, 0.05, c.y * 100 + 30 + absi(hash(c)) % 50)


func _process(d: float) -> void:
	var p := Game.me()
	if p == null:
		return
	_t -= d
	_cd -= d
	if _t < 0.0:
		_t = 1.0
		var c := CityGen.chunk_of(p.global_position)
		var near := []
		for x in range(-1, 2):
			for y in range(-1, 2):
				near.append(vent(c + Vector2i(x, y)))
		near.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(p.global_position) < b.distance_squared_to(p.global_position))
		for i in vents.size():
			vents[i].global_position = near[i]
			vents[i].visible = p.zone == ""
	if _cd <= 0.0 and p.zone == "" and p.size_mm > 1000 and p.velocity.length() > 4.0 * p.spd() and p.is_on_floor():
		for id: int in Game.world.city.dormant_in(AABB(p.global_position - Vector3.ONE * p.h() * 2.5, Vector3.ONE * p.h() * 5.0), 50):
			var sp := Game.world.props.spec(id)
			if sp.kind == "pigeon" and _flock.size() < 14:
				_scatter(id, sp, p)
				_cd = 0.4
	for f: Dictionary in _flock.duplicate():
		f.t += d
		var n: Critters.Pigeon = f.node
		f.vel = (f.vel as Vector3) + Vector3.UP * 3.0 * d
		n.position += f.vel * d
		n.rotation.y = atan2(-f.vel.x, -f.vel.z)
		n.animate(d, true, 1.0, 1.6)
		if f.t > 6.0:
			n.queue_free()
			_flock.erase(f)
			Game.world.city.show_dormant(f.id)


func _scatter(id: int, sp: Dictionary, p: Player) -> void:
	for f: Dictionary in _flock:
		if f.id == id:
			return
	Game.world.city.hide_dormant(id)
	var n := Critters.Pigeon.new().build(sp.v)
	n.scale = Vector3.ONE * sp.size / 1000.0 * 0.8
	add_child(n)
	n.global_position = sp.xf.origin
	var away: Vector3 = (sp.xf.origin - p.global_position) * Vector3(1, 0, 1)
	_flock.append({"node": n, "id": id, "t": 0.0, "vel": away.normalized().rotated(Vector3.UP, randf_range(-0.7, 0.7)) * 5.0 + Vector3.UP * 3.0})
	Sfx.play("flap", sp.xf.origin, -6, randf_range(0.9, 1.3), 18)
