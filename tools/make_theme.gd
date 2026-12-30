extends SceneTree
## Writes assets/ui_theme.tres, the one look every button, slider and card shares.
## Run: godot --headless --path . --script tools/make_theme.gd

const INK := Color("3b2c46")
const CREAM := Color("fff4df")
const PAPER := Color("fffaf0")
const LIP := Color("dfcba6")
const ORANGE := Color("f47b3f")
const TEAL := Color("2f9e97")


static func box(fill: Color, lip: Color, depth := 5, r := 14, side := 20, vert := 9) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = lip
	s.border_width_bottom = depth
	s.set_corner_radius_all(r)
	s.corner_detail = 6
	s.content_margin_left = side
	s.content_margin_right = side
	s.content_margin_top = vert
	s.content_margin_bottom = vert + depth
	s.anti_aliasing_size = 0.8
	return s


func _btn(t: Theme, n: String, fill: Color, lip: Color, text: Color, r := 14, side := 20, vert := 9) -> void:
	if not n in ["Button", "OptionButton"]:
		t.set_type_variation(n, "Button")
	t.set_stylebox("normal", n, box(fill, lip, 5, r, side, vert))
	t.set_stylebox("hover", n, box(fill.lightened(0.18), lip, 7, r, side, vert - 1))
	var p := box(fill.darkened(0.05), lip, 1, r, side, vert)
	p.content_margin_top = vert + 4
	p.expand_margin_top = -4
	t.set_stylebox("pressed", n, p)
	t.set_stylebox("disabled", n, box(Color(fill, 0.4), Color(lip, 0.3), 5, r, side, vert))
	var f := box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, r + 3, side, vert)
	f.border_color = TEAL
	f.set_border_width_all(3)
	f.set_expand_margin_all(3)
	t.set_stylebox("focus", n, f)
	for c: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(c, n, text)
	t.set_color("font_disabled_color", n, Color(text, 0.45))


func _init() -> void:
	var t := Theme.new()
	var body := FontVariation.new()
	body.base_font = load("res://assets/fonts/Fredoka.ttf")
	body.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 500}
	t.default_font = body
	t.default_font_size = 20
	var thick := FontVariation.new()
	thick.base_font = load("res://assets/fonts/TitanOne.ttf")
	t.set_type_variation("Title", "Label")
	t.set_font("font", "Title", thick)
	t.set_color("font_color", "Label", INK)
	t.set_color("font_color", "Title", INK)
	_btn(t, "Button", PAPER, LIP, INK)
	_btn(t, "Primary", ORANGE, Color("b9502a"), Color("fffaf0"))
	_btn(t, "Teal", TEAL, Color("1f6d69"), Color("fffaf0"))
	_btn(t, "Quiet", Color(INK, 0.07), Color(INK, 0.0), INK)
	_btn(t, "Tab", Color("f1dfbd"), Color("d5bd90"), INK, 18, 22, 7)
	_btn(t, "TabOn", ORANGE, Color("b9502a"), Color("fffaf0"), 18, 22, 7)
	_btn(t, "Tile", PAPER, LIP, INK, 14, 10, 8)
	_btn(t, "OptionButton", PAPER, LIP, INK)
	t.set_constant("arrow_margin", "OptionButton", 14)
	t.set_color("font_color", "CheckButton", INK)
	var none := StyleBoxEmpty.new()
	for s: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		t.set_stylebox(s, "CheckButton", none)
	var card := box(CREAM, Color("cdb48a"), 8, 24, 28, 24)
	card.shadow_color = Color(0.1, 0.06, 0.14, 0.28)
	card.shadow_size = 14
	card.shadow_offset = Vector2(0, 6)
	t.set_stylebox("panel", "PanelContainer", card)
	t.set_type_variation("Note", "PanelContainer")
	t.set_stylebox("panel", "Note", box(Color("f8e8c8"), Color("e6d0a4"), 0, 14, 16, 12))
	t.set_type_variation("Pill", "PanelContainer")
	t.set_stylebox("panel", "Pill", box(Color(0.17, 0.12, 0.21, 0.82), Color(0, 0, 0, 0), 0, 18, 20, 9))
	var pop := box(CREAM, LIP, 5, 14, 12, 10)
	t.set_stylebox("panel", "PopupMenu", pop)
	t.set_stylebox("hover", "PopupMenu", box(Color("f7d9a8"), LIP, 0, 8, 8, 4))
	t.set_color("font_color", "PopupMenu", INK)
	t.set_color("font_hover_color", "PopupMenu", INK)
	t.set_stylebox("panel", "TooltipPanel", box(INK, INK, 0, 10, 12, 8))
	t.set_color("font_color", "TooltipLabel", CREAM)
	var le := box(Color("ffffff"), Color("cbb58c"), 0, 12, 16, 10)
	le.set_border_width_all(2)
	t.set_stylebox("normal", "LineEdit", le)
	var lf := le.duplicate() as StyleBoxFlat
	lf.border_color = ORANGE
	lf.set_border_width_all(3)
	t.set_stylebox("focus", "LineEdit", lf)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", Color(INK, 0.4))
	t.set_color("caret_color", "LineEdit", ORANGE)
	t.set_color("selection_color", "LineEdit", Color(ORANGE, 0.35))
	var rail := box(Color("dcc79f"), Color(0, 0, 0, 0), 0, 6, 0, 5)
	t.set_stylebox("slider", "HSlider", rail)
	t.set_stylebox("grabber_area", "HSlider", box(ORANGE, Color(0, 0, 0, 0), 0, 6, 0, 5))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(ORANGE.lightened(0.15), Color(0, 0, 0, 0), 0, 6, 0, 5))
	for b: String in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", b, box(Color(INK, 0.06), Color(0, 0, 0, 0), 0, 6, 5, 5))
		t.set_stylebox("grabber", b, box(Color(INK, 0.28), Color(0, 0, 0, 0), 0, 6, 5, 5))
		t.set_stylebox("grabber_highlight", b, box(Color(INK, 0.45), Color(0, 0, 0, 0), 0, 6, 5, 5))
		t.set_stylebox("grabber_pressed", b, box(ORANGE, Color(0, 0, 0, 0), 0, 6, 5, 5))
	print("theme: ", error_string(ResourceSaver.save(t, "res://assets/ui_theme.tres")))
	quit()
