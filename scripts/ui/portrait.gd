class_name Portrait
extends SubViewportContainer
## A live head-and-shoulders view of a resident, for conversations. They blink at you a bit and nod while talking.

var vp: SubViewport
var model: Node3D
var talk := 0.0
var _t := 0.0


func show_person(id: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if model:
		model.queue_free()
	var c: Dictionary = Cast.ALL.get(id, {})
	if c.get("model", "person") == "pigeon":
		model = Critters.Pigeon.new().build(c.look, c.fancy)
		model.scale = Vector3.ONE * 1.5
		model.position = Vector3(0, 0.32, 0.2)
	else:
		model = Figure.new().build(Figure.look_from(c.get("look", hash(id) % 90)))
	model.rotation.y = 0.35
	vp.add_child(model)
	talk = 1.2


func _init() -> void:
	stretch = true
	custom_minimum_size = Vector2(168, 188)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	add_child(vp)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.86, 0.84, 1.0)
	e.ambient_light_energy = 0.75
	we.environment = e
	vp.add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-35, 150, 0)
	l.light_energy = 1.2
	vp.add_child(l)
	var cam := Camera3D.new()
	cam.fov = 26
	vp.add_child(cam)
	cam.position = Vector3(0, 1.72, -2.1)
	cam.rotation_degrees = Vector3(-3, 180, 0)


func _process(d: float) -> void:
	if model == null or not is_visible_in_tree():
		return
	_t += d
	talk = maxf(talk - d, 0.0)
	var k := minf(talk * 3.0, 1.0)
	if model is Figure:
		var f := model as Figure
		f.animate(d, 0.0, "walk", _t, 0.0)
		f.head.rotation += Vector3(sin(_t * 11.0) * 0.07 * k, sin(_t * 1.3) * 0.12, sin(_t * 5.0) * 0.06 * k)
	else:
		(model as Critters.Pigeon).animate(d, false, 0.6 * k)
