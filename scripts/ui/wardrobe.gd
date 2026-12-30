class_name Wardrobe
extends RefCounted
## The wardrobe page: a live mirror, colours, faces, and every hat found so far.


static func page(bag: Bag) -> void:
	var left := Ui.col(10)
	left.size_flags_stretch_ratio = 0.7
	bag.body.add_child(left)
	var mirror := Mirror.new()
	left.add_child(mirror)
	left.add_child(Ui.button("Surprise me", func() -> void:
		Settings.data.hue = randf()
		for k: String in ["skin", "legs", "belly", "hair"]: Settings.data.wear[k] = randf()
		Settings.data.wear.face = Hats.FACES.keys().pick_random()
		var have := Collect.found().keys()
		Settings.data.wear.hat = have.pick_random() if not have.is_empty() else ""
		_apply(bag), "Teal"))
	var v := bag._page("Colours", 0.8)
	_dial(v, bag, "Coat", "hue", func(x: float) -> Color: return Color.from_hsv(x, 0.5, 0.85))
	_dial(v, bag, "Trousers", "legs", func(x: float) -> Color: return Color.from_hsv(x, 0.4, 0.55))
	_dial(v, bag, "Skin", "skin", func(x: float) -> Color: return Color.from_hsv(lerpf(0.05, 0.085, x), lerpf(0.62, 0.36, x), lerpf(0.36, 0.97, x)))
	_dial(v, bag, "Hair", "hair", func(x: float) -> Color: return Color.from_hsv(x, 0.55, 0.7))
	_dial(v, bag, "Lunch", "belly", func(x: float) -> Color: return Color("e6d0a4").lerp(Ui.ORANGE, x))
	v.add_child(Ui.title("Face", 24, Ui.TEAL))
	var f := bag._flow(v)
	for k: String in Hats.FACES:
		f.add_child(Ui.button(Hats.FACES[k], func() -> void:
			Settings.data.wear.face = k
			_apply(bag), "TabOn" if Settings.data.wear.get("face", "") == k else "Tab"))
	var h := bag._page("Hats", 1.3)
	var got := Collect.found()
	bag._bar(h, "Found", got.size(), Hats.HATS.size())
	f = bag._flow(h)
	f.add_child(_hat(bag, "", "My own hair", true))
	for id: String in Hats.HATS:
		if got.has(id):
			f.add_child(_hat(bag, id, Hats.HATS[id][0], true))
	bag._text(h, "Still out there", 20, Ui.TEAL)
	for id: String in Hats.HATS:
		if not got.has(id):
			bag._text(h, "•  " + Hats.HATS[id][2], 18, Ui.SOFT)


static func _apply(bag: Bag) -> void:
	Settings.save_file()
	Net.dress()
	bag.refresh.call_deferred()


static func _hat(bag: Bag, id: String, name_: String, _on: bool) -> Button:
	var on: bool = Settings.data.wear.get("hat", "") == id
	var b := bag._tile("", name_, "", func() -> void:
		Settings.data.wear.hat = id
		_apply(bag), on)
	if id != "":
		Icons.fill_hat(b.get_child(0).get_child(0) as TextureRect, id)
	return b


static func _dial(v: Control, bag: Bag, t: String, key: String, tint: Callable) -> void:
	v.add_child(Ui.text(t, 19))
	var r := Ui.row(6)
	v.add_child(r)
	var cur: float = Settings.data.hue if key == "hue" else Settings.data.wear.get(key, -1.0)
	for i in 9:
		var x := (i + 0.5) / 9.0
		var b := Button.new()
		b.custom_minimum_size = Vector2(38, 38)
		b.focus_mode = Control.FOCUS_NONE
		var on := absf(cur - x) < 0.056
		for s: String in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(s, Ui.box(tint.call(x), 19, 4 if on or s == "hover" else 0, Ui.INK if on else Color(Ui.INK, 0.4)))
		Ui.juice(b)
		b.pressed.connect(func() -> void:
			if key == "hue": Settings.data.hue = x
			else: Settings.data.wear[key] = x
			_apply(bag))
		r.add_child(b)


## You, turning slowly.
class Mirror extends Portrait:
	func _ready() -> void:
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(260, 380)
		if DisplayServer.get_name() == "headless":
			return
		var cam := vp.get_camera_3d()
		if cam == null:
			for c in vp.get_children():
				if c is Camera3D: cam = c
		cam.fov = 34
		cam.position = Vector3(0, 1.15, -4.2)
		cam.rotation_degrees = Vector3(0, 180, 0)
		model = Figure.new().build(Player.look_for(Net.me()))
		vp.add_child(model)

	func _process(d: float) -> void:
		super(d)
		if model:
			model.rotation.y = sin(_t * 0.7) * 0.7
