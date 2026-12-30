class_name Ui
extends RefCounted
## The interface kit: colours, buttons, cards and the little animations they share.
## Cards are warm paper with dark ink; anything drawn straight over the world is cream with a dark outline.

const INK := Color("3b2c46")
const SOFT := Color("7a6a80")
const CREAM := Color("fff4df")
const ORANGE := Color("f47b3f")
const TEAL := Color("2f9e97")
const YELLOW := Color("ffc94d")
const PINK := Color("ef7f9b")
const DARK := Color(0.17, 0.12, 0.21, 0.82)

static var _title: Font


static func title_font() -> Font:
	if _title == null:
		_title = load("res://assets/fonts/TitanOne.ttf")
	return _title


static func fs(size: float) -> int:
	return int(size * Settings.f("text_scale"))


## Text on a card.
static func text(t: String, size := 20, col := INK, wrap := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", fs(size))
	l.add_theme_color_override("font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## Fat headline text.
static func title(t: String, size := 34, col := INK) -> Label:
	var l := text(t, size, col)
	l.theme_type_variation = "Title"
	return l


static func button(t: String, cb: Callable, kind := "Button", w := 0.0) -> Button:
	var b := Button.new()
	b.text = t
	b.theme_type_variation = kind
	b.add_theme_font_size_override("font_size", fs(22))
	b.custom_minimum_size.x = w
	juice(b)
	b.pressed.connect(cb)
	return b


## Hover and press feedback for any button.
static func juice(b: BaseButton) -> void:
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			Sfx.click("hover", -16, randf_range(0.95, 1.05))
			nudge(b, 1.03))
	b.focus_entered.connect(func() -> void: nudge(b, 1.03))
	b.mouse_exited.connect(func() -> void: nudge(b, 1.0))
	b.focus_exited.connect(func() -> void: nudge(b, 1.0))
	b.pressed.connect(func() -> void: Sfx.click("pop", -10))


static func nudge(c: Control, s: float) -> void:
	if not c.is_inside_tree() or Settings.f("motion") < 0.05:
		return
	c.pivot_offset = c.size * 0.5
	c.create_tween().tween_property(c, "scale", Vector2.ONE * s, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Cards bounce in instead of appearing.
static func pop_in(c: Control, from := 0.92) -> void:
	c.modulate.a = 0.0
	var tw := c.create_tween().set_parallel()
	tw.tween_property(c, "modulate:a", 1.0, 0.14)
	if Settings.f("motion") > 0.05:
		await c.get_tree().process_frame
		if not is_instance_valid(c):
			return
		c.pivot_offset = c.size * 0.5
		c.scale = Vector2.ONE * from
		c.create_tween().tween_property(c, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func card(kind := "") -> PanelContainer:
	var p := PanelContainer.new()
	if kind != "":
		p.theme_type_variation = kind
	return p


static func col(gap := 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v


static func row(gap := 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	return h


static func gap(px: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(px, px)
	return c


## Soft dark veil behind a menu.
static func veil(a := 0.45) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(0.12, 0.08, 0.16, a)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	return r


## Picture of a thing, filled in as soon as it has been drawn.
static func icon(kind: String, px := 56.0, v := 0) -> TextureRect:
	var t := TextureRect.new()
	t.custom_minimum_size = Vector2(px, px)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Icons.fill(t, kind, v)
	return t


static func box(fill: Color, r := 14, border := 0, line := Color.WHITE) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.set_corner_radius_all(r)
	s.corner_detail = 5
	if border > 0:
		s.set_border_width_all(border)
		s.border_color = line
	return s


## How big a thing is, in terms anyone can picture.
const LIKE := [[20, "a sugar cube"], [60, "a hot dog"], [110, "a rubber duck"], [160, "a coffee cup"], [260, "a toy robot"], [420, "a pigeon"], [650, "a traffic cone"],
	[950, "a fire hydrant"], [1300, "a postbox"], [1650, "most hats"], [2050, "a person"], [2700, "a phone box"], [3600, "a bus"], [5200, "a traffic light"], [7000, "a lamppost"],
	[10500, "the Founder's statue"], [15000, "a small house"], [24000, "a block of flats"], [36000, "the clock tower"], [52000, "a skyscraper"], [999999, "weather"]]


static func like(mm: int) -> String:
	for a: Array in LIKE:
		if mm < a[0]:
			return a[1]
	return ""
