class_name Prop
extends RigidBody3D
## One real object. The body node is never scaled: the mesh child and the collision shape are resized separately.

var id := 0
var spec: Dictionary
var vis: MeshInstance3D
var col: CollisionShape3D
var extras: Node3D              ## Wheels, wings and other bolted-on parts.
var shown := 0.0                ## Displayed size in mm, animated towards spec.size.
var net_to := Transform3D()
var mag := 1.0
var _from := 0.0
var _anim := -1.0
var _last_hit := 0.0


func setup(sp: Dictionary) -> void:
	spec = sp
	id = sp.id
	name = "P%d" % id
	mag = Zones.mag(sp.xf.origin)
	collision_layer = 2
	collision_mask = 1 | 2 | 4 | 8
	vis = MeshInstance3D.new()
	if DisplayServer.get_name() != "headless":
		vis.mesh = PropDefs.mesh(sp.kind, sp.v, sp.dims)
		vis.set_instance_shader_parameter("tint", PropDefs.tint_of(sp.kind, sp.v))
	add_child(vis)
	extras = Node3D.new()
	add_child(extras)
	col = CollisionShape3D.new()
	add_child(col)
	transform = sp.xf
	net_to = transform
	shown = sp.size
	contact_monitor = Net.is_host()
	max_contacts_reported = 3 if Net.is_host() else 0
	body_entered.connect(_on_hit)
	refresh()
	set_shown(shown)


func s() -> float:
	return float(spec.size) / spec.base


func extents() -> Vector3:
	return spec.dims * s() * mag


## Applies spec to physics. Visual size is animated on its own.
func refresh() -> void:
	mag = Zones.mag(spec.xf.origin)
	col.shape = PropDefs.shape(spec.kind, spec.dims, s() * mag)
	mass = PropDefs.mass_of(spec) * minf(mag, 8.0)
	var e := extents()
	continuous_cd = minf(e.x, minf(e.y, e.z)) < 0.15
	var fixed: bool = spec.get("fixed", false) or (PropDefs.is_building(spec.kind) and spec.size > 6000)
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC if fixed else RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = fixed or not Net.is_host()
	collision_layer = 1 if fixed else 2
	linear_damp = 0.05
	angular_damp = 0.4 if not spec.kind in ["marble", "tire", "apple", "barrel"] else 0.05
	if physics_material_override == null:
		physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = 0.7
	physics_material_override.bounce = 0.35 if spec.kind in ["duck", "bigduck", "tire", "marble"] else 0.08
	VehicleKit.dress(extras, spec)
	_vis_range()


func _vis_range() -> void:
	if vis:
		vis.visibility_range_end = 0.0 if spec.size > 1500 else maxf(spec.size * mag * 0.16, 14.0)


func set_shown(mm: float) -> void:
	shown = mm
	var k := maxf(mm / spec.base, 0.0001) * mag
	vis.scale = Vector3.ONE * k
	extras.scale = Vector3.ONE * k


## Called at the WHOMP: overshoot like a struck spring, then settle.
func pop(from_mm: float) -> void:
	set_process(true)
	_from = from_mm
	_anim = 0.0


func highlight(on: float) -> void:
	vis.set_instance_shader_parameter("highlight", on)


func _process(d: float) -> void:
	if _anim >= 0.0:
		_anim += d
		var t := _anim / 0.55
		if t >= 1.0:
			_anim = -1.0
			set_process(not Net.is_host())   # The host moves props with physics, so idle ones cost nothing.
			vis.scale = Vector3.ONE
			set_shown(spec.size)
		else:
			var e := 1.0 - exp(-7.0 * t) * cos(t * 17.0)
			# Interpolate in log space so growing and shrinking feel equally strong.
			set_shown(exp(lerpf(log(maxf(_from, 1.0)), log(float(spec.size)), clampf(e, -0.2, 1.35))))
			var sq := exp(-6.0 * t) * sin(t * 24.0) * 0.16
			vis.scale *= Vector3(1.0 - sq, 1.0 + sq * 1.4, 1.0 - sq)
	if not Net.is_host() and not freeze_mode == RigidBody3D.FREEZE_MODE_STATIC:
		var w := 1.0 - exp(-14.0 * d)
		if position.distance_to(net_to.origin) > 12.0 * maxf(1.0, s()):
			transform = net_to
		else:
			transform = transform.interpolate_with(net_to, w)


func _on_hit(other: Node) -> void:
	if not Net.is_host():
		return
	var sp := linear_velocity.length()
	var now := Time.get_ticks_msec() * 0.001
	if sp < 2.5 or now - _last_hit < 0.15:
		return
	_last_hit = now
	Game.world.props.impact(self, sp, other)
