class_name Folk
extends Node3D
## The crowd, with opinions. Where people walk is a function of the clock (Traffic.ped_state), so it costs no bandwidth.
## Moods, glances and remarks are each player's own. Being bowled over or resized is shared, through the host.

const BASE := 1000000             ## Interaction ids of passers-by start here.
const MIN := 60
const MAX := 12000
const WAVE := 1
const ALARM := 2
const PHOTO := 3
const CHEER := 4
const POINT := 5
const BROLLY := 6
const DANCE := 7
const STILL := 9

var live := {}                    ## key -> {pos, h, yaw}: people near enough to matter this frame
var st := {}                      ## key -> mood: {lag, pose, left, face, fall, dir, wait, up}
var _mm := {}
var _t := 0.0
var _idle := 6.0
var _bumped := 0.0
var _greets := 0.0


func _ready() -> void:
	Events.resized.connect(_on_resized)
	if DisplayServer.get_name() == "headless":
		return
	for q: Array in [["dog", _dog(), 90], ["brolly", PropDefs.mesh("umbrella", 0, PropDefs.dims_of("umbrella")), 160]]:
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_custom_data = true
		m.mesh = q[1]
		m.instance_count = q[2]
		m.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = m
		mi.custom_aabb = AABB(Vector3(-1300, -5, -1300), Vector3(2600, 60, 2600))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_mm[q[0]] = m


## A small dog for the crowd shader: front legs are "arms" so opposite corners swing together.
func _dog() -> Mesh:
	var k := MeshKit.new()
	k.detail = 0.6
	var fur := Color(1, 1, 1, 0.0)
	var dark := Color(0.15, 0.11, 0.1)
	var limb := func(id: float, piv: float, from: int) -> void:
		for j in range(from, k.uv.size()): k.uv[j] = Vector2(id, piv)
	k.loft([[Vector3(0, 0.36, 0.3), 0.08, 0.08], [Vector3(0, 0.37, 0.18), 0.13, 0.13], [Vector3(0, 0.38, -0.16), 0.14, 0.14], [Vector3(0, 0.42, -0.28), 0.09, 0.1]], fur, Vector2.ZERO, 10)
	k.ball(Vector3(0, 0.56, -0.34), Vector3(0.13, 0.12, 0.13), fur, Vector2.ZERO, 10).ball(Vector3(0, 0.52, -0.47), Vector3(0.06, 0.05, 0.09), Color(0.95, 0.9, 0.84), Vector2.ZERO, 8).ball(Vector3(0, 0.55, -0.55), Vector3.ONE * 0.028, dark, Vector2.ZERO, 6)
	for sx: int in [-1, 1]:
		k.ball(Vector3(sx * 0.12, 0.56, -0.31), Vector3(0.035, 0.1, 0.06), Color(1, 1, 1, 0.5), Vector2.ZERO, 8)
		k.ball(Vector3(sx * 0.06, 0.61, -0.44), Vector3.ONE * 0.038, Color.WHITE, Vector2.ZERO, 8).ball(Vector3(sx * 0.055, 0.61, -0.475), Vector3.ONE * 0.017, dark, Vector2.ZERO, 6)
	k.loft([[Vector3(0, 0.4, 0.3), 0.03, 0.03], [Vector3(0, 0.58, 0.42), 0.018, 0.018]], fur, Vector2.ZERO, 6)
	k.box(Vector3(0, 0.46, -0.27), Vector3(0.2, 0.04, 0.16), Color(0.85, 0.3, 0.28), Vector2.ZERO, 0.015)
	limb.call(0.0, 0.0, 0)
	for q: Array in [[1.0, -0.08, 0.2], [2.0, 0.08, 0.2], [3.0, -0.08, -0.17], [4.0, 0.08, -0.17]]:
		var f := k.uv.size()
		k.loft([[Vector3(q[1], 0.32, q[2]), 0.045, 0.05], [Vector3(q[1], 0.03, q[2]), 0.035, 0.04]], fur, Vector2.ZERO, 6)
		limb.call(q[0], 0.3, f)
	return k.mesh(Mats.sh("crowd"))


# --- Who is who ------------------------------------------------------------------------------------

static func id_of(k: Vector3i) -> int:
	return BASE + ((k.x + 64) * 128 + (k.y + 64)) * 64 + k.z


static func key_of(id: int) -> Vector3i:
	var n := id - BASE
	return Vector3i(n / 8192 - 64, (n / 64) % 128 - 64, n % 64)


static func is_folk(id: int) -> bool:
	return id >= BASE and id < BASE + 128 * 128 * 64


static func child(h: int) -> bool:
	return (h / 13) % 8 == 3


## True height in mm. Everybody's own, and theirs to complain about.
static func natural(h: int) -> int:
	return roundi(1890.0 * (0.92 + (h % 13) * 0.012) * (0.62 if child(h) else 1.0))


static func hash_of(k: Vector3i) -> int:
	return absi(hash(k))


static func size_of(k: Vector3i) -> int:
	return Game.flags.get("folk", {}).get(id_of(k), natural(hash_of(k)))


func audit() -> int:
	var sum := 0
	var f: Dictionary = Game.flags.get("folk", {})
	for id: int in f:
		sum += int(f[id]) - natural(hash_of(key_of(id)))
	return sum


func where(k: Vector3i) -> Vector3:
	return live[k].pos if live.has(k) else Game.world.traffic.ped_state(Vector2i(k.x, k.y), k.z, Game.time)[0]


## The person nearest a line of sight, for the Sizer and the E key.
func pick(from: Vector3, dir: Vector3, end: Vector3) -> int:
	var far := from.distance_to(end) + 0.6
	var best := 0
	var bd := 1e9
	for k: Vector3i in live:
		var l: Dictionary = live[k]
		var h: float = l.h
		var mid: Vector3 = l.pos + Vector3.UP * h * 0.5
		var along := (mid - from).dot(dir)
		if along < 0.2 or along > far + h * 0.5:
			continue
		var at := from + dir * along
		var off := Vector2(at.x - mid.x, at.z - mid.z).length()
		if off < h * 0.2 + 0.1 and absf(at.y - mid.y) < h * 0.56 and along < bd:
			bd = along
			best = id_of(k)
	return best


# --- Every frame -------------------------------------------------------------------------------------

func _mood(k: Vector3i) -> Dictionary:
	if not st.has(k):
		st[k] = {"lag": 0.0, "pose": 0, "left": 0.0, "wait": 0.0, "face": Vector3.INF, "fall": -1.0, "dir": Vector3.ZERO, "up": 1.0, "cool": 0.0, "bend": 0.0}
	return st[k]


## After `wait` seconds, stop, turn to look and strike a pose.
func react(k: Vector3i, pose: int, secs: float, face: Vector3, wait := 0.0) -> void:
	var m := _mood(k)
	if m.fall >= 0.0:
		return
	m.pose = pose
	m.left = secs
	m.face = face
	m.wait = wait


## Called by Traffic with its person meshes; draws everybody and lets them notice things.
func walk(cp: Vector3, t: float, p: Player, peds: Array[MultiMesh]) -> void:
	var d := get_process_delta_time()
	_t += d
	var head := peds.is_empty()
	var tr := Game.world.traffic
	var c0 := CityGen.chunk_of(cp)
	var n := [0, 0, 0, 0, 0, 0]
	var dogs := 0
	var brollies := 0
	var close: float = 16.0 * [0.6, 1.0, 1.5, 2.5][Settings.q()]
	var far: float = (110.0 + p.h() * 6.0) * [0.6, 0.85, 1.0, 1.4][Settings.q()]
	var hr := Game.hour()
	var wet := Game.world.sky.rainy > 0.35
	var busy := clampf(1.0 - absf(hr - 14.5) / 11.0, 0.12, 1.0) * (0.5 if wet else 1.0)
	var none := Game.world.flood > 0.2 or p.zone != ""
	var sized: Dictionary = Game.flags.get("folk", {})
	live.clear()
	var crowd := int(Traffic.PEDS * busy * ([0.6, 0.8, 1.0, 1.0][Settings.q()] as float))
	var out := maxf(far, 45.0 + p.h() * 2.0)
	_greets -= d
	_bumped = maxf(_bumped - d, 0.0)
	for x in range(-1, 2):
		for z in range(-1, 2):
			var c := c0 + Vector2i(x, z)
			if none or not CityGen.in_city(c) or CityGen.is_sea(c):
				continue
			var mid := Vector3(c.x * 100.0 + 57.0, 0, c.y * 100.0 + 57.0)
			if Vector2(maxf(absf(cp.x - mid.x) - 42.0, 0.0), maxf(absf(cp.z - mid.z) - 42.0, 0.0)).length() > out:
				continue     # Nobody on this block is close enough to see.
			for i in Traffic.PEDS:
				var k := Vector3i(c.x, c.y, i)
				if i >= crowd and not (not sized.is_empty() and sized.has(id_of(k))):
					continue
				var m: Dictionary = st.get(k, {})
				var s := tr.ped_state(c, i, t - (m.lag if m else 0.0))
				var pos: Vector3 = s[0]
				var hh: int = s[3]
				var h := size_of(k) / 1000.0
				if m:
					if m.up != h:
						m.up = h if absf(m.up - h) < 0.004 * h else lerpf(m.up, h, 1.0 - exp(-9.0 * d))
					h = m.up
				var to_me := pos.distance_to(p.global_position)
				var is_near := to_me < 45.0 + p.h() * 2.0
				var yaw: float = s[1]
				var pace: float = s[2]
				var pose := BROLLY if wet and hh % 3 != 0 else 0
				var tip := Vector3.ZERO
				if is_near:
					_notice(k, hh, pos, h, to_me, p)
					m = st.get(k, {})
				if m:
					var o := _act(m, d, pos, yaw, pace, pose, h)
					pos = o[0]
					yaw = o[1]
					pace = o[2]
					pose = o[3]
					tip = o[4]
				var hop := 0.0
				if p.sc() > 3.0 and h < p.h() * 0.5:
					var dd := pos.distance_to(p.global_position)
					# People step briskly out from under giants, without making a fuss.
					if dd < p.h() * 0.7:
						var away := (pos - p.global_position) * Vector3(1, 0, 1)
						pos += away.normalized() * (p.h() * 0.7 - dd)
						hop = absf(sin(t * 9.0 + i)) * 0.25
						if pose == 0: pose = ALARM
				if is_near:
					live[k] = {"pos": pos, "h": h, "yaw": yaw, "hh": hh}
				if head:
					continue
				var away_ := pos.distance_to(tr._eye)
				if away_ > far * maxf(1.0, h * 0.5) or not tr._seen(pos, 3.0 + h):
					continue
				var g: int = hh % 3
				if away_ > close * maxf(1.0, h * 0.5):
					g += 3
				if n[g] >= 340:
					continue
				var b := Basis(Vector3.UP, yaw)
				if tip != Vector3.ZERO:
					b = b * Basis.from_euler(tip)
				var sc := h / 1.89
				peds[g].set_instance_transform(n[g], Transform3D(b.scaled(Vector3.ONE * sc), pos + Vector3.UP * hop))
				var col := Color.from_hsv((hh % 97) / 97.0, 0.5, 0.45 + (hh % 31) * 0.01)
				col.a = clampf(pace / maxf(sqrt(sc), 0.35), 0.02, 3.0) + pose * 10.0
				peds[g].set_instance_custom_data(n[g], col)
				n[g] += 1
				if pose == BROLLY and brollies < 160 and away_ < far * 0.6:
					var ub := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc * 1.25)
					_mm.brolly.set_instance_transform(brollies, Transform3D(ub, pos + Basis(Vector3.UP, yaw) * Vector3(0.22, 1.98, -0.3) * sc))
					_mm.brolly.set_instance_custom_data(brollies, Color.from_hsv((hh % 89) / 89.0, 0.45, 0.75))
					brollies += 1
				if (hh / 17) % 6 == 0 and not child(hh) and dogs < 90 and away_ < far * 0.5 and tip == Vector3.ZERO:
					# The dog keeps its own opinion about how far ahead to be.
					var side := Basis(Vector3.UP, yaw) * Vector3(-0.55, 0, -0.5 - 0.35 * sin(t * 0.7 + hh)) * maxf(sc, 0.4)
					_mm.dog.set_instance_transform(dogs, Transform3D(Basis(Vector3.UP, yaw + sin(t * 1.3 + hh) * 0.25).scaled(Vector3.ONE * 0.95), pos + side))
					var fur: Color = [Color("c98d52"), Color("6e4c36"), Color("e8dccb"), Color("4a4650")][hh % 4]
					fur.a = clampf(pace * 1.5, 0.02, 3.0)
					_mm.dog.set_instance_custom_data(dogs, fur)
					dogs += 1
	for g in peds.size():
		peds[g].visible_instance_count = n[g]
	if not head:
		_mm.dog.visible_instance_count = dogs
		_mm.brolly.visible_instance_count = brollies
	_idle_talk(d, p, busy)
	if st.size() > 400:
		for k: Vector3i in st.keys():
			if not live.has(k) and st[k].lag < 0.5: st.erase(k)


## Runs one person's mood: [position, yaw, pace, pose, tilt].
func _act(m: Dictionary, d: float, pos: Vector3, yaw: float, pace: float, pose: int, h: float) -> Array:
	m.cool = maxf(m.cool - d, 0.0)
	var tip := Vector3.ZERO
	if m.fall >= 0.0:
		m.fall += d
		m.lag += d
		var f: float = m.fall
		var push: Vector3 = m.dir
		var out := clampf(f / 0.45, 0.0, 1.0)
		var home := clampf((f - 2.3) / 1.2, 0.0, 1.0)
		pos += push * (1.0 - (1.0 - out) * (1.0 - out)) * (1.0 - home)
		pos.y += sin(minf(f / 0.45, 1.0) * PI) * push.length() * 0.3
		var lie := clampf(f / 0.3, 0.0, 1.0) * (1.0 - clampf((f - 1.5) / 0.6, 0.0, 1.0))
		yaw = atan2(push.x, push.z)     # Falls away from whoever did it, still looking at them.
		tip.x = 1.5 * lie
		pos.y += 0.16 * h * lie
		if f > 2.3 and home < 1.0:
			yaw = atan2(push.x, push.z) + PI * home
			pace = 1.0
		if f > 3.5:
			m.fall = -1.0
		return [pos, yaw, pace if f > 2.3 else 0.0, 0 if f > 0.5 else ALARM, tip]
	if m.wait > 0.0:
		m.wait -= d
		return [pos, yaw, pace, pose, tip]
	if m.left > 0.0:
		m.left -= d
		m.lag += d
		m.bend = lerpf(m.bend, 1.0, 1.0 - exp(-8.0 * d))
		pace = 0.0
		pose = m.pose
	else:
		m.bend = lerpf(m.bend, 0.0, 1.0 - exp(-8.0 * d))
		if m.lag > 0.0:                 # Late now. Hurries.
			m.lag = maxf(m.lag - d * 0.45, 0.0)
			pace *= 1.45
		if m.bend < 0.02:
			m.face = Vector3.INF
	if m.face != Vector3.INF:
		var to: Vector3 = m.face - pos
		yaw = lerp_angle(yaw, atan2(-to.x, -to.z), m.bend)
		# Look down at the small, up at the large.
		tip.x = clampf((to.y - h * 0.8) / maxf(Vector2(to.x, to.z).length(), 0.8) * 0.35, -0.55, 0.4) * m.bend
	return [pos, yaw, pace, pose, tip]


## What a person makes of the player beside them.
func _notice(k: Vector3i, hh: int, pos: Vector3, h: float, gap: float, p: Player) -> void:
	var m: Dictionary = st.get(k, {})
	if not m.is_empty() and (m.fall >= 0.0 or m.cool > 0.0):
		return
	var flat := Vector2(p.velocity.x, p.velocity.z).length()
	var wide := p.h() * 0.2 + h * 0.2
	var riding: bool = p.mode == Player.M.DRIVE and p.ride_id != 0
	if riding:
		var sp := p.ride()
		wide = sp.dims.x * PropDefs.scale_of(sp) * 0.5 + h * 0.2
		if gap > wide + sp.dims.z * PropDefs.scale_of(sp) * 0.35: wide = 0.0
	if gap < wide and absf(p.global_position.y - pos.y) < h * 0.8 and (p.h() > h * 0.45 or riding) and flat > 5.2 * p.spd() and _bumped <= 0.0:
		_bumped = 0.25
		req_bump.rpc_id(1, id_of(k), p.velocity * Vector3(1, 0, 1))
		return
	if _greets > 0.0 or p.zone != "":
		return
	var reach := 2.6 + p.h() * 1.1 + h * 0.4
	if gap > reach:
		return
	m = _mood(k)
	m.cool = 25.0 + hh % 20
	var kind := ""
	if p.mode == Player.M.DRIVE: kind = "ride"
	elif p.h() < h * 0.3: kind = "tiny"
	elif p.h() > h * 3.0: kind = "giant"
	elif hh % 3 == 0 and flat < 6.0: kind = "hello"
	if kind == "":
		return
	_greets = 1.6
	react(k, {"ride": 0, "tiny": 0, "giant": [PHOTO, POINT, ALARM][hh % 3], "hello": WAVE}[kind], 1.8 + (hh % 5) * 0.25, p.eye())
	if randf() < (0.35 if kind == "hello" else 0.6):
		speak(k, kind)


func _idle_talk(d: float, p: Player, busy: float) -> void:
	_idle -= d
	if _idle > 0.0 or busy <= 0.0 or p.zone != "" or live.is_empty():
		return
	_idle = randf_range(5.0, 11.0)
	var near: Array[Vector3i] = []
	for k: Vector3i in live:
		if live[k].pos.distance_to(p.global_position) < 11.0 + p.h() * 1.5 and _mood(k).fall < 0.0: near.append(k)
	if near.is_empty():
		return
	var a: Vector3i = near.pick_random()
	# Two people close together have a conversation; one person has a thought.
	for b: Vector3i in near:
		if b != a and live[a].pos.distance_to(live[b].pos) < 3.2 and randf() < 0.8:
			var x: Array = FolkLines.PAIRS.pick_random()
			react(a, 0, 6.0, live[b].pos + Vector3.UP * 1.5)
			react(b, 0, 6.0, live[a].pos + Vector3.UP * 1.5)
			speak_text(a, x[0])
			await get_tree().create_timer(2.3, false).timeout
			if is_inside_tree() and live.has(b): speak_text(b, x[1])
			return
	speak(a, "idle")


# --- Talking -----------------------------------------------------------------------------------------

func speak(k: Vector3i, kind: String) -> void:
	speak_text(k, FolkLines.pick(kind, k))


func speak_text(k: Vector3i, text: String) -> void:
	if text == "" or not live.has(k):
		return
	Bubbles.pop("folk%d" % id_of(k), func() -> Vector3:
		if not live.has(k): return Vector3.INF
		return live[k].pos + Vector3.UP * (live[k].h * 1.06 + 0.08), text, 0.75 + (hash_of(k) % 70) * 0.01)


# --- Things worth stopping for ------------------------------------------------------------------------

func _on_resized(e: Dictionary) -> void:
	var big: float = maxi(e.from, e.to) / 1000.0
	var ratio := float(e.to) / maxf(e.from, 1.0)
	if absf(log(ratio)) < 0.25 or big < 0.25:
		return
	stir(e.pos, 9.0 + big * 3.0, "grew" if ratio > 1.0 else "shrank", big)


## Something happened at `at`; everyone within `reach` has a view on it.
func stir(at: Vector3, reach: float, kind: String, big := 1.0) -> void:
	var said := 0
	var near: Array = live.keys()
	near.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return live[a].pos.distance_to(at) < live[b].pos.distance_to(at))
	for k: Vector3i in near:
		var gap: float = live[k].pos.distance_to(at)
		if gap > reach:
			break
		var h: int = live[k].hh
		var pose := 0
		match kind:
			"grew": pose = [ALARM, PHOTO, POINT, PHOTO, CHEER][h % 5] if big > 3.0 else [0, PHOTO, WAVE][h % 3]
			"shrank": pose = [0, POINT, PHOTO][h % 3]
			"cheer": pose = CHEER
			"noise": pose = [ALARM, POINT, 0][h % 3]
			"party": pose = DANCE
		react(k, pose, 2.4 + (h % 7) * 0.3, at + Vector3.UP * big * 0.5, gap * 0.03 + (h % 5) * 0.06)
		_mood(k).cool = 8.0
		if said < 2 and h % 2 == 0:
			said += 1
			get_tree().create_timer(0.5 + said * 0.8 + gap * 0.03, false).timeout.connect(speak.bind(k, kind))


## People copy a friendly gesture. It is contagious, and slightly embarrassing.
func on_emote(p: Player, e: String) -> void:
	var pose: int = {"wave": WAVE, "dance": DANCE, "bow": 0, "point": POINT, "panic": ALARM, "flex": CHEER, "spin": CHEER}.get(e, 0)
	var said := false
	for k: Vector3i in live:
		var gap: float = live[k].pos.distance_to(p.global_position)
		if gap < 8.0 + p.h() * 2.5:
			react(k, pose, 4.5 if e == "dance" else 2.6, p.eye(), 0.25 + gap * 0.07)
			_mood(k).cool = 6.0
			if not said and randf() < 0.7:
				said = true
				get_tree().create_timer(0.9, false).timeout.connect(speak.bind(k, "wave" if e != "panic" else "noise"))


## E on a passer-by: a word about whatever is on their mind.
func use(id: int) -> void:
	var k := key_of(id)
	var p := Game.me()
	if p == null or not live.has(k):
		return
	react(k, WAVE if hash_of(k) % 2 else 0, 4.0, p.eye())
	var n := size_of(k)
	var nat := natural(hash_of(k))
	speak(k, "am_big" if n > nat * 1.4 else ("am_small" if n < nat * 0.7 else "chat"))


# --- Shared: knocked over, and resized -----------------------------------------------------------------

func _near_enough(p: Player, k: Vector3i, slack: float) -> bool:
	# People stop to look at things, so the host allows for a few seconds' walk.
	return k.z >= 0 and k.z < Traffic.PEDS and p.global_position.distance_to(where(k)) < slack


@rpc("any_peer", "call_local", "reliable")
func req_bump(id: int, v: Vector3) -> void:
	var p := Game.world.players._me()
	if p == null or not is_folk(id) or not v.is_finite() or not _near_enough(p, key_of(id), 22.0 + p.h() * 2.0):
		return
	_fall.rpc(id, v.limit_length(18.0))
	Events.emit_event("bump", {"peer": p.peer, "title": "passer-by", "pos": where(key_of(id)), "ride": p.ride_id != 0})


@rpc("authority", "call_local", "reliable")
func _fall(id: int, v: Vector3) -> void:
	var k := key_of(id)
	var m := _mood(k)
	if m.fall >= 0.0 and m.fall < 1.5:
		return
	m.fall = 0.0
	m.left = 0.0
	m.dir = v * 0.28
	m.cool = 12.0
	var at := where(k)
	Sfx.play("squeak", at, -4, randf_range(0.7, 1.0), 20)
	Game.world.fx.burst("dust", at + Vector3.UP * 0.3, 0.5)
	get_tree().create_timer(1.7, false).timeout.connect(speak.bind(k, "bump"))


@rpc("any_peer", "call_local", "reliable")
func req_zap(id: int, give: bool, c: float) -> void:
	var p := Game.world.players._me()
	if p == null or not is_folk(id):
		return
	var k := key_of(id)
	var now := size_of(k)
	if not _near_enough(p, k, p.reach() * 1.6 + 16.0 + now / 1000.0):
		return
	c = clampf(c, 0.0, 1.0)
	var to := now
	if give:
		to = roundi(now * pow(float(mini(MAX, now + p.tank_mm)) / now, c))
	else:
		to = maxi(roundi(now * pow(float(MIN) / now, c)), now - (p.cap_mm - p.tank_mm))
	if to == now or give != (to > now):
		p.host_tell("Your jar is empty." if give and p.tank_mm <= 0 else ("Your jar is full." if not give and p.tank_mm >= p.cap_mm else "That is as far as they go."))
		return
	set_size(k, to)
	p.host_tank(now - to)
	_zapped.rpc(id, now, to, p.eye(), p.peer)
	Events.emit_event("folk", {"peer": p.peer, "title": "passer-by", "from": now, "to": to, "pos": where(k)})


## Host.
func set_size(k: Vector3i, mm: int) -> void:
	var f: Dictionary = Game.flags.get("folk", {})
	if mm == natural(hash_of(k)): f.erase(id_of(k))
	else: f[id_of(k)] = mm
	Game.world.set_flag("folk", f)


@rpc("authority", "call_local", "reliable")
func _zapped(id: int, before: int, after: int, src: Vector3, by: int) -> void:
	var k := key_of(id)
	var big := maxi(before, after) / 1000.0
	var m := _mood(k)
	m.up = before / 1000.0
	var at := where(k) + Vector3.UP * big * 0.45
	react(k, ALARM, 1.2, src)
	Game.world.fx.resize_begin(at, src, big, after > before, by)
	await get_tree().create_timer(Props.WHOMP, false).timeout
	if not is_inside_tree():
		return
	Game.world.fx.resize_land(at, big, Vector3(0.35, 1, 0.35), after > before)
	Events.resized.emit({"id": 0, "from": before, "to": after, "pos": at, "peer": by, "folk": id})
	react(k, 0, 3.0, src)
	m.cool = 10.0
	await get_tree().create_timer(0.7, false).timeout
	if is_inside_tree(): speak(k, "am_big" if after > before else "am_small")
