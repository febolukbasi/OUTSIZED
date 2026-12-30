class_name Bubbles
extends Control
## Speech bubbles over people's heads. A few at a time, short, and gone before you mind.

const MOST := 4
static var one: Bubbles

var all: Array[Dictionary] = []        ## {who, at: Callable, text, t, life, lines, box, seen}
var _st := Ui.box(Color("fffaf0"), 16)
var _font: Font
var _look := 0.0


func _ready() -> void:
	one = self
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = get_theme_default_font()
	_st.border_color = Color(0.17, 0.12, 0.21, 0.9)
	_st.set_border_width_all(3)


func _exit_tree() -> void:
	if one == self:
		one = null


## `at` returns where the tail points, or INF when the speaker has gone.
static func pop(who: String, at: Callable, text: String, voice := 1.0) -> void:
	if one == null or text == "":
		return
	var p := Game.me()
	var w: Vector3 = at.call()
	if p == null or w == Vector3.INF or w.distance_to(p.global_position) > 26.0 + p.h() * 5.0:
		return
	for b: Dictionary in one.all:
		if b.who == who:
			one.all.erase(b)
			break
	while one.all.size() >= MOST:
		one.all.pop_front()
	one.all.append({"who": who, "at": at, "text": text, "t": 0.0, "life": 1.9 + text.length() * 0.055, "seen": true, "a": 0.0})
	for i in clampi(text.length() / 11, 1, 4):
		one.get_tree().create_timer(i * 0.11, false).timeout.connect(func() -> void:
			var q: Vector3 = at.call()
			if q != Vector3.INF: Sfx.play("blip", q, -13, voice + randf() * 0.12, 9))


func _process(d: float) -> void:
	if all.is_empty():
		if visible:
			visible = false
		return
	visible = not Game.world.hud.hidden and not Game.world.bag.visible and not (Game.me() and Game.me().cam and Game.me().cam.photo)
	_look -= d
	var check := _look < 0.0
	if check: _look = 0.25
	var cam := get_viewport().get_camera_3d()
	for b: Dictionary in all.duplicate():
		b.t += d
		var w: Vector3 = b.at.call()
		if b.t > b.life or w == Vector3.INF:
			all.erase(b)
			continue
		if check and cam:
			var q := PhysicsRayQueryParameters3D.create(cam.global_position, w, 1)
			b.seen = Game.world.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
		b.a = move_toward(b.a, 1.0 if b.seen else 0.0, d * 5.0)
	queue_redraw()


func _draw() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for b: Dictionary in all:
		var w: Vector3 = b.at.call()
		if w == Vector3.INF or cam.is_position_behind(w) or b.a <= 0.01:
			continue
		var at := cam.unproject_position(w) * size / Vector2(get_viewport().get_visible_rect().size)
		if at.x < -60 or at.x > size.x + 60 or at.y < 0 or at.y > size.y + 40:
			continue
		var fs := Ui.fs(19)
		var wide := minf(_font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 4.0, 290.0)
		var box := _font.get_multiline_string_size(b.text, HORIZONTAL_ALIGNMENT_CENTER, wide, fs)
		var away: float = w.distance_to(cam.global_position) / maxf(Game.me().h(), 0.3)
		var k := clampf(1.25 - away * 0.03, 0.62, 1.0)
		var pop_ := clampf(b.t / 0.16, 0.0, 1.0)
		k *= pop_ * (1.0 + sin(pop_ * PI) * 0.12)
		var fade: float = clampf((b.life - b.t) * 4.0, 0.0, 1.0) * b.a
		draw_set_transform(at, sin(b.t * 2.0) * 0.012, Vector2.ONE * k)
		var r := Rect2(Vector2(-box.x * 0.5 - 15, -box.y - 34), Vector2(box.x + 30, box.y + 18))
		_st.bg_color.a = fade
		_st.border_color.a = fade * 0.9
		draw_style_box(_st, r)
		var ink := Color(0.17, 0.12, 0.21, fade)
		draw_colored_polygon(PackedVector2Array([Vector2(-11, -18), Vector2(11, -18), Vector2(2, 0)]), ink)
		draw_colored_polygon(PackedVector2Array([Vector2(-7, -20), Vector2(7, -20), Vector2(1.6, -6)]), Color(1, 0.98, 0.94, fade))
		draw_multiline_string(_font, r.position + Vector2(15, 7 + _font.get_ascent(fs)), b.text, HORIZONTAL_ALIGNMENT_CENTER, box.x + 0.5, fs, -1, ink)
	draw_set_transform(Vector2.ZERO)
