class_name HudDraw
extends Control
## Immediate-mode part of the HUD: crosshair, charge ring, tank, height ruler, pockets, pings.

var hud: Hud
var _tank := 0.0
var _font: Font


func _ready() -> void:
	_font = get_theme_default_font()


func _text(p: Vector2, t: String, size := 18, c := Hud.INK, align := 0) -> void:
	var fs := int(size * Settings.f("text_scale"))
	var w := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var o := p - Vector2(w * (0.0 if align == 0 else (0.5 if align == 1 else 1.0)), 0)
	draw_string_outline(_font, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.45 * c.a))
	draw_string(_font, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)


func _draw() -> void:
	var p := hud.player
	if p == null or not is_instance_valid(p) or p.cam == null or p.cam.photo:
		return
	var sz := Game.world.sizer
	if sz == null:
		return
	var c := size * 0.5
	var out := sz.outlook()
	var on: bool = sz.aim.get("type", "") != ""
	# Crosshair: a ring that opens over things you can resize.
	draw_arc(c, 9.0 if on else 3.0, 0, TAU, 32, Color(Hud.ACCENT if on else Hud.INK, 0.9), 2.0, true)
	if on and out.is_empty():
		_text(c + Vector2(26, 0), sz.aim.get("title", ""), 20)
		if sz.aim.type == "prop":
			_text(c + Vector2(26, 22), Game.size_text(sz.aim.sp.size), 16, Hud.ACCENT)
	if not out.is_empty():
		draw_arc(c, 30, -PI / 2, -PI / 2 + TAU * sz.charge, 48, Hud.ACCENT, 5.0, true)
		draw_arc(c, 30, 0, TAU, 48, Color(1, 1, 1, 0.16), 2.0, true)
		_text(c + Vector2(48, -4), "%s  →  %s" % [Game.size_text(out.now), Game.size_text(out.to)], 22)
		var dl: int = out.to - out.now
		_text(c + Vector2(48, 20), "%s %s" % ["uses" if dl > 0 else "stores", Game.size_text(absi(dl))], 16, Hud.ACCENT)
	var h := sz.hint()
	if h != "":
		_text(Vector2(c.x, size.y - 96), h, 20, Hud.INK, 1)
	if hud.emoting > 0.0:
		_text(Vector2(c.x, size.y - 140), "1 Wave   2 Dance   3 Bow   4 Point   5 Sit   6 Panic", 22, Hud.ACCENT, 1)
	if hud.stats_on:
		var rs := RenderingServer
		_text(Vector2(20, 30), "%d FPS   %.1f ms   %d draws   %.1fM triangles   %d MB video   %d awake props   ping %.0f ms" % [Engine.get_frames_per_second(), 1000.0 / maxf(Engine.get_frames_per_second(), 1),
			rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6,
			rs.get_rendering_info(rs.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, Game.world.props.nodes.size(), Net.ping_ms], 15, Hud.INK, 0)
	if hud.help_on:
		_help()
	_left(p)
	_pockets(p, sz)
	if Game.world.bag.waypoint != Vector3.INF and p.zone == "":
		_marker(p, Game.world.bag.waypoint)
	_pings(p)
	var sh := Game.world.shows.cur
	if sh and sh.target != Vector3.INF and p.zone == "":
		_marker(p, sh.target)
	_text(Vector2(size.x - 40, size.y - 40), "%s   Day %d" % [Game.clock(), Game.day()], 18, Color(Hud.INK, 0.75), 2)
	if Net.roster.size() > 1:
		var y := 60.0
		for id: int in Net.roster:
			_text(Vector2(40, y), Net.name_of(id), 18, Color.from_hsv(Net.roster[id].get("hue", 0.1), 0.4, 1.0))
			var q := Game.world.players.get_player(id)
			if q:
				_text(Vector2(190, y), Game.size_text(q.size_mm), 16, Color(Hud.INK, 0.6))
			y += 26


func _left(p: Player) -> void:
	var b := Vector2(40, size.y - 60)
	_tank = lerpf(_tank, float(p.tank_mm), 0.18)
	var frac := clampf(_tank / p.cap_mm, 0, 1)
	draw_rect(Rect2(b, Vector2(260, 6)), Color(1, 1, 1, 0.16))
	draw_rect(Rect2(b, Vector2(260 * frac, 6)), Hud.ACCENT)
	_text(b + Vector2(0, -12), "%s stored" % Game.size_text(p.tank_mm), 20)
	_text(b + Vector2(260, -12), Game.size_text(p.cap_mm), 14, Color(Hud.INK, 0.5), 2)
	_text(b + Vector2(0, 28), "You are %s tall" % Game.size_text(p.size_mm), 16, Color(Hud.INK, 0.75))
	if p.gadget != "":
		_text(b + Vector2(0, -42), "[G] " + Gadgets.title(p.gadget), 16, Color(Hud.INK, 0.8))


func _pockets(p: Player, sz: Sizer) -> void:
	var pk := sz.pocket()
	if pk.is_empty():
		return
	var w := 128.0
	var x := size.x * 0.5 - w * pk.size() * 0.5
	for i in pk.size():
		var sp := Game.world.props.spec(pk[i])
		var sel := i == sz.pocket_i
		var r := Rect2(x + i * w + 4, size.y - 74, w - 8, 44)
		draw_rect(r, Color(0.05, 0.05, 0.06, 0.7 if sel else 0.4))
		if sel:
			draw_rect(Rect2(r.position + Vector2(0, 42), Vector2(r.size.x, 2)), Hud.ACCENT)
		_text(r.position + Vector2(8, 19), PropDefs.title(sp).left(14), 14)
		_text(r.position + Vector2(8, 36), Game.size_text(sp.size), 12, Hud.ACCENT)


func _pings(p: Player) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for g: Dictionary in hud.pings:
		if cam.is_position_behind(g.at):
			continue
		var s := cam.unproject_position(g.at)
		draw_arc(s, 12 + 5 * sin(g.t * 6.0), 0, TAU, 24, Hud.ACCENT, 2.0, true)
		_text(s + Vector2(0, -22), "%s %s" % [g.who, ("· " + g.what) if g.what != "" else ""], 16, Hud.INK, 1)
		_text(s + Vector2(0, 32), "%d m" % p.global_position.distance_to(g.at), 14, Hud.ACCENT, 1)


## Small diamond over the current goal, held at the screen edge when it is out of view.
func _marker(p: Player, at: Vector3) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var s := cam.unproject_position(at + Vector3.UP * 3.0)
	if cam.is_position_behind(at):
		s = Vector2(size.x - s.x, size.y - 80)
	s = s.clamp(Vector2(60, 60), size - Vector2(60, 130))
	draw_colored_polygon(PackedVector2Array([s + Vector2(0, -9), s + Vector2(9, 0), s + Vector2(0, 9), s + Vector2(-9, 0)]), Hud.ACCENT)
	_text(s + Vector2(0, 28), "%d m" % p.global_position.distance_to(at), 14, Hud.ACCENT, 1)


const HELP := ["Left / right mouse     Steal / give size (hold)", "Z / X     Shrink / grow yourself", "Middle mouse     Tether", "WASD, Shift, Space, Ctrl     Move, sprint, jump and glide, slide",
	"Q     Grapple", "R     Ragdoll", "E     Ride, enter, talk", "F, C     Pocket, throw", "G     Gadget", "Tab, J, M     Bag, journal, map", "B     Emotes", "V, T     Ping, chat", "P, O     Photo, replay", "F3     Performance"]


func _help() -> void:
	var o := Vector2(size.x * 0.5 - 300, size.y * 0.5 - 210)
	draw_rect(Rect2(o, Vector2(600, 40 + HELP.size() * 27)), Color(0.08, 0.08, 0.09, 0.88))
	for i in HELP.size():
		_text(o + Vector2(24, 40 + i * 27), HELP[i], 18, Hud.INK, 0)
