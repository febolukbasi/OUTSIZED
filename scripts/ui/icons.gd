class_name Icons
extends Node
## Photographs props for the interface: one small off-screen studio, one picture per frame, each kept for good.

const PX := 144

static var _tex := {}
static var _want: Array = []
static var _wait := {}          ## key -> controls to fill
static var _me: Icons

var vp: SubViewport
var cam: Camera3D
var mi: MeshInstance3D
var _busy := ""


static func _key(kind: String, v: int) -> String:
	return "%s%d" % [kind, v % 7]


## The picture if it is ready; otherwise null, and it will be soon.
static func tex(kind: String, v := 0) -> Texture2D:
	var k := _key(kind, v)
	if _tex.has(k):
		return _tex[k]
	if DisplayServer.get_name() == "headless" or not PropDefs.K.has(kind):
		return null
	if not _wait.has(k):
		_wait[k] = []
		_want.append([k, kind, v % 7])
	if _me == null or not is_instance_valid(_me):
		_me = Icons.new()
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_me)
	return null


static func fill(t: TextureRect, kind: String, v := 0) -> void:
	t.texture = tex(kind, v)
	if t.texture == null and _wait.has(_key(kind, v)):
		_wait[_key(kind, v)].append(weakref(t))


static func fill_hat(t: TextureRect, id: String) -> void:
	var k := "hat:" + id
	if _tex.has(k):
		t.texture = _tex[k]
		return
	if DisplayServer.get_name() == "headless":
		return
	if not _wait.has(k):
		_wait[k] = []
		_want.append([k, k, 0])
	_wait[k].append(weakref(t))
	if _me == null or not is_instance_valid(_me):
		_me = Icons.new()
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_me)


func _ready() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(PX, PX)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.85, 0.85, 1.0)
	e.ambient_light_energy = 0.75
	we.environment = e
	vp.add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-42, 28, 0)
	l.light_energy = 1.25
	vp.add_child(l)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	mi = MeshInstance3D.new()
	vp.add_child(mi)


func _process(_d: float) -> void:
	if _busy != "" or _want.is_empty() or not RenderingServer.render_loop_enabled:
		return
	var w: Array = _want.pop_front()
	_busy = w[0]
	var r := 0.42
	if String(w[1]).begins_with("hat:"):
		var k := MeshKit.new()
		Hats.hat(k, String(w[1]).substr(4))
		mi.mesh = k.mesh()
		r = mi.mesh.get_aabb().size.length() * 0.5
		mi.position = -mi.mesh.get_aabb().get_center()
		mi.set_instance_shader_parameter("tint", Color(0, 0, 0, 0))
	else:
		var dims := PropDefs.dims_of(w[1])
		mi.mesh = PropDefs.mesh(w[1], w[2], dims)
		mi.position = Vector3.ZERO
		mi.set_instance_shader_parameter("tint", PropDefs.tint_of(w[1], w[2]))
		r = dims.length() * 0.5
	var dir := Vector3(0.75, 0.5, -1.0).normalized()   # Models face -Z.
	cam.look_at_from_position(dir * r * 3.0, Vector3.ZERO)
	cam.size = r * 1.75
	cam.near = r * 0.05
	cam.far = r * 8.0
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	if img and not img.is_empty():
		var rect := img.get_used_rect()
		if rect.size.x > 4:
			img = img.get_region(rect.grow(2).intersection(Rect2i(0, 0, PX, PX)))
		img.generate_mipmaps()
		var t := ImageTexture.create_from_image(img)
		_tex[_busy] = t
		for ref: WeakRef in _wait.get(_busy, []):
			var c: TextureRect = ref.get_ref()
			if c:
				c.texture = t
	_wait.erase(_busy)
	_busy = ""
