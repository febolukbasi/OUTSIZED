class_name Loading
extends CanvasLayer
## Covers the city while it is being built, then opens like an iris. Always says something worth reading.

const LINES := ["Measuring the city. It says it is fine.", "Unfolding seventeen thousand small objects.", "Asking the pigeons to look normal.", "Winding the clock tower.", "Hiding the hats.",
	"Putting the toys back in the gutter.", "Telling residents nothing is wrong.", "Ironing the park."]
const TIPS := ["A stolen building fits in your pocket. The people inside will not mention it.", "Anything can be a vehicle if you bolt enough wheels to it.", "Tiny? Look for doors in fridges, pianos and vending machines.",
	"Giants can step over traffic. Traffic would prefer notice.", "Hold the emote key and flick the mouse. Bowing is always appropriate.", "Tether two things to move size straight from one to the other.",
	"Every resident remembers what you did. Most of them bring it up.", "If something looks odd on a rooftop, it is probably worth the climb.", "Resizing a friend needs their permission. Throwing one does not.", "Press the photo key at sunset at least once."]

var hole := 0.0
var bar := 0.0
var wall: ColorRect
var ruler: Control
var line: Label
var _t := 0.0
var _open := false
var _i := randi()


func _ready() -> void:
	layer = 20
	wall = ColorRect.new()
	wall.set_anchors_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/iris.gdshader")
	wall.material = m
	add_child(wall)
	ruler = Control.new()
	ruler.set_anchors_preset(Control.PRESET_FULL_RECT)
	ruler.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ruler.draw.connect(_draw_ruler)
	add_child(ruler)


func _process(d: float) -> void:
	_t += d
	var w := Game.world
	var ready_ := false
	if w:
		var want := 0.15
		if w.started: want = 0.55
		if Game.me():
			want = 0.8
			if w.city.is_loaded_at(Game.me().city_pos()) and w.city.pending.is_empty():
				ready_ = true
		bar = move_toward(bar, 1.0 if ready_ else want, d * (2.5 if ready_ else 0.35))
	if (ready_ and bar >= 1.0 or _t > 40.0) and not _open:
		_open = true
		Sfx.click("sparkle", -12)
	if _open:
		hole += d * 1.5
		ruler.modulate.a = maxf(1.0 - hole * 5.0, 0.0)
		if hole >= 1.25:
			queue_free()
	(wall.material as ShaderMaterial).set_shader_parameter("hole", hole)
	(wall.material as ShaderMaterial).set_shader_parameter("aspect", wall.size.x / maxf(wall.size.y, 1.0))
	ruler.queue_redraw()


## Progress is a tape measure.
func _draw_ruler() -> void:
	var s := ruler.size
	var f := Ui.title_font()
	var bf := ruler.get_theme_default_font()
	var c := s * 0.5
	var t := "One moment"
	ruler.draw_string(f, Vector2(c.x - f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * 0.5, c.y - 90), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 64, Ui.CREAM)
	var w := 760.0
	var o := Vector2(c.x - w * 0.5, c.y - 40)
	ruler.draw_style_box(Ui.box(Color(1, 1, 1, 0.12), 12), Rect2(o, Vector2(w, 62)))
	var fill := w * bar
	if fill > 24:
		ruler.draw_style_box(Ui.box(Ui.YELLOW, 12), Rect2(o, Vector2(fill, 62)))
		for i in int(fill / 15.2):
			var x := o.x + 12 + i * 15.2
			if x < o.x + fill - 8:
				ruler.draw_line(Vector2(x, o.y), Vector2(x, o.y + (28 if i % 5 == 0 else 15)), Ui.INK, 2.5)
				if i % 5 == 0 and x < o.x + fill - 30:
					ruler.draw_string(bf, Vector2(x + 4, o.y + 48), str(i * 2), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Ui.INK)
		ruler.draw_style_box(Ui.box(Ui.ORANGE, 6), Rect2(o + Vector2(fill - 12, -8), Vector2(16, 78)))
	for a: Array in [[LINES[(_i + int(_t / 1.8)) % LINES.size()], 70, 24, Ui.YELLOW], [TIPS[_i % TIPS.size()], 190, 22, Color(Ui.CREAM, 0.75)]]:
		var tw := bf.get_string_size(a[0], HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.fs(a[2])).x
		ruler.draw_string(bf, Vector2(c.x - tw * 0.5, c.y + a[1]), a[0], HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.fs(a[2]), a[3])
