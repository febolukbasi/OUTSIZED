class_name HudDraw
extends Control
## The part of the HUD drawn by hand every frame: crosshair, size gauge, pockets, prompts, markers, emote wheel.

var hud: Hud
var _tank := 0.0
var _font: Font
var _fat: Font
var _panel := Ui.box(Ui.DARK, 20)
var _slot := Ui.box(Color(0.17, 0.12, 0.21, 0.66), 16)
var _slot_on := Ui.box(Color(0.24, 0.17, 0.29, 0.92), 16, 4, Ui.ORANGE)
var _cap := Ui.box(Ui.CREAM, 7)
var _tag := Ui.box(Ui.DARK, 12)
var _t := 0.0
var _mark := {}              ## key -> smoothed screen position
var _open := 0.0             ## crosshair, eased
var _sel := 0.0              ## selected pocket, eased
var _punch := 0.0            ## size text bounce
var _was := 0


func _ready() -> void:
	_font = get_theme_default_font()
	_fat = Ui.title_font()
	for s: StyleBoxFlat in [_cap]:
		s.border_color = Color("cdb48a")
		s.border_width_bottom = 3


func _process(d: float) -> void:
	_t += d
	_punch = maxf(_punch - d * 3.0, 0.0)


func _w(t: String, size: float, f: Font = null) -> float:
	return (f if f else _font).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.fs(size)).x


func _text(p: Vector2, t: String, size := 20.0, c := Hud.INK, align := 0, f: Font = null, out := 7) -> void:
	var ff := f if f else _font
	var o := p - Vector2(_w(t, size, ff) * [0.0, 0.5, 1.0][align], 0)
	if out > 0:
		draw_string_outline(ff, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.fs(size), out, Color(Hud.EDGE, 0.8 * c.a))
	draw_string(ff, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.fs(size), c)


func _draw() -> void:
	var p := hud.player
	if p == null or not is_instance_valid(p) or p.cam == null or p.cam.photo:
		return
	var sz := Game.world.sizer
	if sz == null:
		return
	var c := size * 0.5
	if hud.wheel:
		_wheel(c)
	else:
		_cross(c, sz)
	if hud.stats_on:
		_stats()
	if not Game.world.bag.visible:
		_gauge(p)
		_pockets(p, sz)
	if p.zone == "":
		if Game.world.bag.waypoint != Vector3.INF:
			_marker(p, "way", Game.world.bag.waypoint, Ui.ORANGE, "Waypoint")
			if p.global_position.distance_to(Game.world.bag.waypoint * Vector3(1, 0, 1) + Vector3(0, p.global_position.y, 0)) < 6.0 + p.h():
				Game.world.bag.waypoint = Vector3.INF
				Sfx.click("sparkle", -12)
		var sh := Game.world.shows.cur
		var st := Game.world.story.target()
		if st != Vector3.INF and sh == null and (p.global_position.distance_to(st) > 14.0 + p.h() or Quests.stage("post") is int) and hud._first_steps() == "":
			_marker(p, "story", st, Ui.TEAL.lightened(0.3), "Story")
		if sh and sh.target != Vector3.INF:
			_marker(p, "show", sh.target, Ui.YELLOW, "")
	_flow(p.flow)
	_pings(p)
	_clock()
	_friends()
	if hud.help_on:
		_help()


## The chain of moves in progress: quiet, off to the right, gone when you stop.
func _flow(f: Flow) -> void:
	if f == null:
		return
	var at := Vector2(size.x - 60, size.y * 0.5 - 40)
	if f.names.size() >= 2:
		var fs := 46.0 + f.pulse * 12.0
		_text(at, str(f.score), fs, Ui.YELLOW, 2, _fat, 12)
		_text(at + Vector2(0, 32), "x%d" % f.mult, 28, Ui.ORANGE.lightened(0.15), 2, _fat, 9)
		for i in mini(4, f.names.size()):
			_text(at + Vector2(0, 66 + i * 25), f.names[f.names.size() - 1 - i], 21, Color(Hud.INK, 1.0 - i * 0.18), 2)
		if f.calm > 0.0:
			draw_rect(Rect2(at + Vector2(-90 * (1.0 - f.calm / 1.1), 42), Vector2(90 * (1.0 - f.calm / 1.1), 4)), Hud.INK)
	elif not f.done.is_empty():
		var a := clampf(f.done.t * 2.0, 0.0, 1.0)
		var c: Color = Ui.YELLOW if f.done.good else Ui.PINK
		_text(at, f.done.text, 50, Color(c, a), 2, _fat, 12)
		_text(at + Vector2(0, 32), f.done.sub, 24, Color(Hud.INK, a), 2)


# --- Crosshair -------------------------------------------------------------------------------------

func _cross(c: Vector2, sz: Sizer) -> void:
	var on: bool = sz.aim.get("type", "") != ""
	var out := sz.outlook()
	_open = lerpf(_open, 1.0 if on else 0.0, 1.0 - exp(-18.0 * get_process_delta_time()))
	var r := lerpf(4.0, 13.0, _open)
	draw_circle(c, r + 2.5, Color(Hud.EDGE, 0.35 * (1.0 - _open * 0.6)))
	if _open > 0.3:
		for i in 4:   # Four friendly corners that open round the target.
			var a := i * PI / 2 + PI / 4
			draw_arc(c, r, a - 0.42, a + 0.42, 10, Color(Hud.EDGE, 0.7), 7.0, true)
			draw_arc(c, r, a - 0.36, a + 0.36, 10, Ui.YELLOW, 3.5, true)
	else:
		draw_circle(c, 3.6, Hud.INK)
	if out.is_empty():
		if on:
			var t := str(sz.aim.get("title", ""))
			_text(c + Vector2(30, 1), t.left(1).to_upper() + t.substr(1), 22)
			if sz.aim.type == "prop":
				_text(c + Vector2(30, 25), Game.size_text(sz.aim.sp.size), 17, Ui.YELLOW)
	else:
		var up: bool = out.to > out.now
		var hue := Ui.TEAL.lightened(0.25) if up else Ui.ORANGE
		var rr := 34.0 + sin(_t * 30.0) * 1.2 * sz.charge
		draw_arc(c, rr, 0, TAU, 48, Color(Hud.EDGE, 0.55), 12.0, true)
		draw_arc(c, rr, -PI / 2, -PI / 2 + TAU * maxf(sz.charge, 0.02), 48, hue, 8.0, true)
		_text(c + Vector2(58, 2), "%s   →   %s" % [Game.size_text(out.now), Game.size_text(out.to)], 26)
		var dl: int = out.to - out.now
		_text(c + Vector2(58, 28), "%s %s" % ["Uses" if dl > 0 else "Stores", Game.size_text(absi(dl))], 18, hue.lightened(0.25))
	var h := sz.hint()
	if h != "":
		prompt(Vector2(c.x, size.y - 148), h)


## Draws "[E] Ride   [F] Pocket" with proper key caps, using the player's own bindings.
func prompt(at: Vector2, t: String, s := 21.0) -> void:
	var parts := caps(t)
	var w := 0.0
	for q: Array in parts:
		w += (_w(q[1], s) + 22.0) if q[0] else _w(q[1], s) + 10.0
	var x := at.x - w * 0.5
	draw_style_box(_tag, Rect2(x - 16, at.y - 30, w + 28, 44))
	for q: Array in parts:
		var tw := _w(q[1], s)
		if q[0]:
			draw_style_box(_cap, Rect2(x, at.y - 23, tw + 16, 31))
			_text(Vector2(x + 8, at.y), q[1], s, Ui.INK, 0, null, 0)
			x += tw + 22.0
		else:
			_text(Vector2(x + 2, at.y), q[1], s, Hud.INK, 0, null, 0)
			x += tw + 10.0


static func caps(t: String) -> Array:
	var out := []
	var rest := t
	while rest != "":
		var a := rest.find("[")
		var b := rest.find("]", a)
		if a < 0 or b < 0:
			out.append([false, rest.strip_edges() + " "])
			break
		if rest.substr(0, a).strip_edges() != "":
			out.append([false, rest.substr(0, a).strip_edges() + "  "])
		var k := rest.substr(a + 1, b - a - 1)
		for act: String in Settings.KEYS:
			if OS.get_keycode_string(Settings.KEYS[act]) == k:
				k = Settings.key_name(act)
				break
		out.append([true, k])
		rest = rest.substr(b + 1)
	return out


# --- Bottom left: how big you are and how much you are carrying ------------------------------------

func _gauge(p: Player) -> void:
	var o := Vector2(34, size.y - 154)
	draw_style_box(_panel, Rect2(o, Vector2(372, 120)))
	# The jar.
	_tank = lerpf(_tank, float(p.tank_mm), 0.16)
	var f := clampf(_tank / maxf(p.cap_mm, 1), 0, 1)
	var j := Rect2(o + Vector2(20, 22), Vector2(54, 80))
	draw_style_box(Ui.box(Color(1, 1, 1, 0.13), 15), j)
	if f > 0.005:
		var top := j.end.y - 6 - (j.size.y - 12) * f
		var pts := PackedVector2Array()
		for i in 9:
			var x := j.position.x + 6 + (j.size.x - 12) * i / 8.0
			pts.append(Vector2(x, clampf(top + sin(_t * 3.0 + i * 0.9) * 2.0 * minf(f * 6.0, 1.0), j.position.y + 6, j.end.y - 15)))
		pts.append(j.end - Vector2(6, 12))
		pts.append(j.end - Vector2(12, 6))
		pts.append(Vector2(j.position.x + 12, j.end.y - 6))
		pts.append(Vector2(j.position.x + 6, j.end.y - 12))
		if f > 0.16:
			draw_colored_polygon(pts, Ui.ORANGE)
			draw_polyline(pts.slice(0, 9), Ui.YELLOW, 3.0, true)
		else:
			draw_rect(Rect2(j.position.x + 12, j.end.y - 6 - maxf(66 * f, 3), j.size.x - 24, maxf(66 * f, 3)), Ui.ORANGE)
		for i in 3:
			var b := fmod(_t * (0.25 + i * 0.09) + i * 0.37, 1.0)
			if b < f - 0.12:
				draw_circle(Vector2(j.position.x + 16 + i * 11, j.end.y - 10 - 62 * b), 2.6, Color(1, 0.95, 0.8, 0.6))
	draw_style_box(Ui.box(Color(1, 1, 1, 0.8), 5), Rect2(j.position + Vector2(9, -7), Vector2(j.size.x - 18, 8)))
	draw_line(j.position + Vector2(10, 14), j.position + Vector2(10, 40), Color(1, 1, 1, 0.35), 4.0, true)
	# The numbers.
	if p.size_mm != _was:
		_was = p.size_mm
		_punch = 1.0
	var tx := o + Vector2(94, 52)
	_text(tx, Game.size_text(p.size_mm), 38.0 + 10.0 * _punch * Settings.f("motion"), Hud.INK, 0, _fat, 0)
	_text(tx + Vector2(0, 24), "about as tall as " + Ui.like(p.size_mm), 16, Color(Hud.INK, 0.72), 0, null, 0)
	_text(tx + Vector2(0, 52), "%s in the jar" % Game.size_text(p.tank_mm), 18, Ui.YELLOW, 0, null, 0)
	_text(o + Vector2(354, 104), "max %s" % Game.size_text(p.cap_mm), 14, Color(Hud.INK, 0.5), 2, null, 0)
	if p.gadget != "":
		var gt := "[G] " + Gadgets.title(p.gadget)
		var w := 0.0
		for q: Array in caps(gt): w += _w(q[1], 18.0) + 16.0
		prompt(o + Vector2(w * 0.5 + 10, -22), gt, 18.0)
	var y := o.y - (70.0 if p.gadget != "" else 22.0)
	for fl: Dictionary in hud.floats:
		var k: float = fl.t / 1.8
		_text(Vector2(o.x + 20, y - 46.0 * (1.0 - k)), fl.s, 26, Color(fl.c, clampf(k * 3.0, 0, 1)), 0, _fat)


func _pockets(p: Player, sz: Sizer) -> void:
	var pk := sz.pocket()
	if pk.is_empty():
		return
	var w := 92.0
	_sel = lerpf(_sel, sz.pocket_i, 0.35)
	var x := size.x * 0.5 - w * pk.size() * 0.5
	for i in pk.size():
		var sp := Game.world.props.spec(pk[i])
		var up := clampf(1.0 - absf(_sel - i), 0.0, 1.0)
		var r := Rect2(x + i * w + 5, size.y - 106 - 8 * up, w - 10, 78)
		draw_style_box(_slot_on if i == sz.pocket_i else _slot, r)
		var ic := Icons.tex(sp.kind, sp.v)
		if ic:
			var s: Vector2 = ic.get_size() * (52.0 / maxf(ic.get_size().x, ic.get_size().y)) * (1.0 + 0.12 * up)
			draw_texture_rect(ic, Rect2(r.position + Vector2(r.size.x * 0.5, 33) - s * 0.5, s), false)
		else:
			_text(r.position + Vector2(r.size.x * 0.5, 38), PropDefs.title(sp).left(9), 13, Hud.INK, 1, null, 0)
		_text(r.position + Vector2(r.size.x * 0.5, 72), Game.size_text(sp.size), 14, Hud.INK if i != sz.pocket_i else Ui.YELLOW, 1, null, 4)
	if sz.pocket_i < pk.size():
		var t := PropDefs.title(Game.world.props.spec(pk[sz.pocket_i]))
		_text(Vector2(size.x * 0.5, size.y - 10), t.left(1).to_upper() + t.substr(1), 16, Hud.INK, 1)


# --- Corners ---------------------------------------------------------------------------------------

func _clock() -> void:
	var t := Game.clock()
	var o := Vector2(size.x - 214, 26)
	draw_style_box(_tag, Rect2(o, Vector2(184, 44)))
	var c := o + Vector2(26, 22)
	var h := Game.hour()
	if h > 6.0 and h < 19.5:
		for i in 8:
			var a := i * PI / 4 + _t * 0.2
			draw_line(c + Vector2.from_angle(a) * 10, c + Vector2.from_angle(a) * 14, Ui.YELLOW, 3.0, true)
		draw_circle(c, 7.5, Ui.YELLOW)
	else:
		draw_circle(c, 10, Color("dfe4f5"))
		draw_circle(c + Vector2(5, -3), 8.5, Color(0.2, 0.15, 0.25))
	_text(o + Vector2(48, 30), t, 22, Hud.INK, 0, null, 0)
	_text(o + Vector2(170, 29), "Day %d" % Game.day(), 16, Color(Hud.INK, 0.65), 2, null, 0)


func _friends() -> void:
	if Net.roster.size() < 2:
		return
	var y := 30.0
	for id: int in Net.roster:
		var col := Color.from_hsv(Net.roster[id].get("hue", 0.1), 0.45, 1.0)
		draw_style_box(_tag, Rect2(30, y, 240, 38))
		draw_circle(Vector2(50, y + 19), 8, col)
		_text(Vector2(68, y + 26), Net.name_of(id), 18, Hud.INK, 0, null, 0)
		var q := Game.world.players.get_player(id)
		if q:
			_text(Vector2(256, y + 26), Game.size_text(q.size_mm), 16, Ui.YELLOW, 2, null, 0)
			if not q.is_local and q.zone == hud.player.zone:
				_marker(hud.player, "f%d" % id, q.global_position + Vector3.UP * q.h() * 0.7, col, Net.name_of(id), true)
		y += 44


func _stats() -> void:
	var rs := RenderingServer
	var fps := maxf(Engine.get_frames_per_second(), 1)
	_text(Vector2(30, 24), "%d FPS   %.1f ms   script %.1f ms   %d draws   %.2fM triangles   %d MB video   scale %d%%   %d awake   ping %.0f ms" % [fps, 1000.0 / fps, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6,
		rs.get_rendering_info(rs.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, int(get_viewport().scaling_3d_scale * 100), Game.world.props.nodes.size(), Net.ping_ms], 15)


# --- Things out in the world -----------------------------------------------------------------------

func _pings(p: Player) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for g: Dictionary in hud.pings:
		if cam.is_position_behind(g.at):
			continue
		var s := cam.unproject_position(g.at)
		var k := fmod(_t * 1.4, 1.0)
		draw_arc(s, 10 + 22 * k, 0, TAU, 28, Color(Ui.YELLOW, 1.0 - k), 4.0, true)
		draw_circle(s, 7, Ui.YELLOW)
		_text(s + Vector2(0, -24), g.who + ("  ·  " + g.what if g.what != "" else ""), 18, Hud.INK, 1)
		_text(s + Vector2(0, 38), "%d m" % p.global_position.distance_to(g.at), 15, Ui.YELLOW, 1)


## A map pin over a goal. It slides to the screen edge with an arrow when the goal is out of view.
func _marker(p: Player, key: String, at: Vector3, col: Color, name_: String, only_edge := false) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var s := cam.unproject_position(at + Vector3.UP * (0.0 if only_edge else 3.0))
	var c := size * 0.5
	if cam.is_position_behind(at):
		s = c - (s - c).normalized() * size.length()
	var lim := Rect2(Vector2(70, 100), size - Vector2(140, 330))
	var inside := lim.has_point(s)
	if only_edge and inside:
		return
	if not inside:
		var v := s - c
		var k := minf((lim.size.x * 0.5) / maxf(absf(v.x), 0.01), (lim.size.y * 0.5) / maxf(absf(v.y), 0.01))
		s = lim.get_center() + v * minf(k, 1.0)
	var old: Vector2 = _mark.get(key, s)
	s = old.lerp(s, 0.35) if old.distance_to(s) < 400.0 else s
	_mark[key] = s
	var y := s + Vector2(0, sin(_t * 3.0) * 4.0 - 8.0)
	if inside:
		draw_colored_polygon(PackedVector2Array([y + Vector2(-13, 8), y + Vector2(13, 8), y + Vector2(0, 30)]), Hud.EDGE)
		draw_colored_polygon(PackedVector2Array([y + Vector2(-9, 8), y + Vector2(9, 8), y + Vector2(0, 24)]), col)
	else:
		var a := (s - c).angle()
		var n := Vector2.from_angle(a)
		var m := n.orthogonal()
		draw_colored_polygon(PackedVector2Array([y + n * 34, y + n * 14 + m * 13, y + n * 14 - m * 13]), Hud.EDGE)
		draw_colored_polygon(PackedVector2Array([y + n * 29, y + n * 14 + m * 8, y + n * 14 - m * 8]), col)
	draw_circle(y, 17, Hud.EDGE)
	draw_circle(y, 13, col)
	draw_circle(y, 5, Hud.INK)
	_text(y + Vector2(0, -26), "%s%d m" % [name_ + "  " if name_ != "" else "", p.global_position.distance_to(at)], 17, Hud.INK, 1)


# --- Emotes and help -------------------------------------------------------------------------------

func _wheel(c: Vector2) -> void:
	var n := Hud.EMOTES.size()
	draw_circle(c, 214, Color(0.17, 0.12, 0.21, 0.6))
	for i in n:
		var a := TAU * i / n - PI / 2
		var on := hud.wheel_pick == i
		var q := c + Vector2.from_angle(a) * 146
		if on:
			var pts := PackedVector2Array([c + Vector2.from_angle(a) * 60])
			for k in 9:
				pts.append(c + Vector2.from_angle(a + (k / 8.0 - 0.5) * TAU / n) * 210)
			draw_colored_polygon(pts, Color(Ui.ORANGE, 0.9))
		_text(q + Vector2(0, 0), Hud.EMOTES[i].capitalize(), 24 if on else 21, Hud.INK, 1, _fat if on else null)
		_text(q + Vector2(0, 24), str(i + 1), 15, Color(Hud.INK, 0.6), 1, null, 0)
	draw_circle(c, 56, Hud.EDGE)
	_text(c + Vector2(0, 7), "Emote", 20, Hud.INK, 1, null, 0)


const HELP := [["steal", "Steal size (hold)"], ["give", "Give size (hold)"], ["shrink_self", "Shrink yourself"], ["grow_self", "Grow yourself"], ["tether", "Tether two things"], ["interact", "Ride, enter, talk"],
	["pocket", "Pocket"], ["throw", "Throw"], ["grapple", "Grapple"], ["gadget", "Use gadget"], ["jump", "Jump, hold to glide"], ["crouch", "Slide, slam in mid-air"], ["ragdoll", "Go limp"],
	["emote", "Emotes"], ["ping", "Ping"], ["chat", "Chat"], ["bag", "Bag"], ["journal", "Journal"], ["map", "Map"], ["photo", "Photo mode"], ["replay", "Slow-motion replay"], ["stats", "Performance"]]


func _help() -> void:
	var rows := ceili(HELP.size() / 2.0)
	var o := Vector2(size.x * 0.5 - 440, size.y * 0.5 - rows * 21 - 30)
	draw_style_box(Ui.box(Color(0.17, 0.12, 0.21, 0.94), 26), Rect2(o, Vector2(880, rows * 42 + 90)))
	_text(o + Vector2(34, 50), "Controls", 32, Ui.YELLOW, 0, _fat, 0)
	for i in HELP.size():
		var q := o + Vector2(34 + 430 * (i / rows), 98 + (i % rows) * 42)
		var k := Settings.key_name(HELP[i][0])
		draw_style_box(_cap, Rect2(q.x, q.y - 23, maxf(_w(k, 18) + 18, 40), 31))
		_text(q + Vector2(maxf(_w(k, 18) + 18, 40) * 0.5, -1), k, 18, Ui.INK, 1, null, 0)
		_text(q + Vector2(150, 0), HELP[i][1], 20, Hud.INK, 0, null, 0)
