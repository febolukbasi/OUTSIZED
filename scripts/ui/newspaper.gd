class_name Newspaper
extends PanelContainer
## The Daily Measure. Slides in each morning with what players really did, and a photograph if anyone took one.

var photo: Texture2D          ## A small picture grabbed the last time you changed size dramatically.
var _cool := 0.0
var _left := 0.0


func _ready() -> void:
	var st := Ui.box(Color("f4ecd8"), 4)
	st.set_content_margin_all(26)
	st.shadow_color = Color(0.1, 0.06, 0.14, 0.4)
	st.shadow_size = 16
	add_theme_stylebox_override("panel", st)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, 46)
	grow_vertical = Control.GROW_DIRECTION_BOTH
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## Keeps one small screenshot of your own adventures for tomorrow's front page.
func snap() -> void:
	if _cool > 0.0 or DisplayServer.get_name() == "headless" or Game.world.opening:
		return
	_cool = 45.0
	await get_tree().create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img and not img.is_empty():
		var h := int(img.get_width() * 0.5)
		img = img.get_region(Rect2i(0, (img.get_height() - h) / 2, img.get_width(), h))
		img.resize(480, 240, Image.INTERPOLATE_BILINEAR)
		img.convert(Image.FORMAT_L8)
		photo = ImageTexture.create_from_image(img)


func _process(d: float) -> void:
	_cool -= d
	if visible:
		_left -= d
		if _left <= 0.0:
			visible = false


func _line(v: Control, t: String, size: int, fat := false, col := Color("2b2622")) -> Label:
	var l := Ui.title(t, size, col) if fat else Ui.text(t, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 500
	v.add_child(l)
	return l


func _rule(v: Control, px: float) -> void:
	var r := ColorRect.new()
	r.color = Color("2b2622")
	r.custom_minimum_size.y = px
	v.add_child(r)


func show_items(items: Array) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var v := Ui.col(8)
	v.custom_minimum_size.x = 500
	add_child(v)
	_line(v, "The Daily Measure", 44, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rule(v, 4)
	_line(v, "Day %d     Size: conserved     Price: one coin, unless shrunk" % Game.day(), 15).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rule(v, 2)
	for i in items.size():
		_line(v, String(items[i][0]).capitalize() if i > 0 else items[i][0], 30 if i == 0 else 22, i == 0)
		if i == 0 and photo:
			var t := TextureRect.new()
			t.texture = photo
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			t.custom_minimum_size.y = 240
			t.modulate = Color(1.0, 0.95, 0.85)
			v.add_child(t)
			_line(v, "Picture: a passer-by, running", 14)
		if items[i][1] != "":
			_line(v, items[i][1], 18, false, Color("5c534a"))
	reset_size()
	visible = true
	_left = 16.0
	Sfx.click("ping", -12, 0.8)
	rotation = -0.02
	if Settings.f("motion") > 0.05:
		pivot_offset = Vector2(0, 400)
		scale = Vector2(0.1, 0.1)
		var tw := create_tween().set_parallel()
		tw.tween_property(self, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "rotation", -0.02, 0.5).from(-2.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
