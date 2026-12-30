extends Node
## Player settings, input map and quality presets. Saved to user://settings.cfg.

signal changed

const PATH := "user://settings.cfg"
const QUALITY := ["Low", "Medium", "High", "Ultra"]

var data := {
	"name": "", "hue": -1.0, "token": "",
	"quality": 2, "fullscreen": false, "vsync": true, "render_scale": 1.0, "auto_res": true, "fov": 72.0,
	"sens": 0.25, "invert_y": false, "toggle_sprint": false,
	"shake": 0.4, "flashes": 0.4, "motion": 0.6, "subtitles": true, "text_scale": 1.0,
	"master": 0.9, "music": 0.6, "sfx": 0.9,
	"relay": "", "seen_intro": false,
	"binds": {}, "tips": {}, "show_tips": true, "hat": -1, "wear": {},
}

const KEYS := {
	"fwd": KEY_W, "back": KEY_S, "left": KEY_A, "right": KEY_D, "jump": KEY_SPACE, "sprint": KEY_SHIFT,
	"crouch": KEY_CTRL, "interact": KEY_E, "pocket": KEY_F, "grapple": KEY_Q, "gadget": KEY_G,
	"shrink_self": KEY_Z, "grow_self": KEY_X, "throw": KEY_C, "ragdoll": KEY_R, "chat": KEY_T,
	"ping": KEY_V, "emote": KEY_B, "bag": KEY_TAB, "journal": KEY_J, "map": KEY_M, "photo": KEY_P,
	"replay": KEY_O, "yes": KEY_Y, "no": KEY_N, "horn": KEY_H, "menu": KEY_ESCAPE, "hint": KEY_F1, "stats": KEY_F3,
}
const MOUSE := {"steal": MOUSE_BUTTON_LEFT, "give": MOUSE_BUTTON_RIGHT, "tether": MOUSE_BUTTON_MIDDLE,
	"next": MOUSE_BUTTON_WHEEL_DOWN, "prev": MOUSE_BUTTON_WHEEL_UP}
const PAD := {"jump": JOY_BUTTON_A, "crouch": JOY_BUTTON_B, "interact": JOY_BUTTON_X, "pocket": JOY_BUTTON_Y,
	"grapple": JOY_BUTTON_LEFT_SHOULDER, "gadget": JOY_BUTTON_RIGHT_SHOULDER, "sprint": JOY_BUTTON_LEFT_STICK,
	"ragdoll": JOY_BUTTON_RIGHT_STICK, "shrink_self": JOY_BUTTON_DPAD_DOWN, "grow_self": JOY_BUTTON_DPAD_UP,
	"prev": JOY_BUTTON_DPAD_LEFT, "next": JOY_BUTTON_DPAD_RIGHT, "bag": JOY_BUTTON_BACK, "menu": JOY_BUTTON_START}

var pad := false        ## True while the last input came from a controller.
var transient := false  ## Tests set this so they never write the real settings file.


func _enter_tree() -> void:
	for a: String in KEYS:
		var e := InputEventKey.new()
		e.physical_keycode = KEYS[a]
		_bind(a, e)
	for a: String in MOUSE:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE[a]
		_bind(a, e)
	for a: String in PAD:
		var e := InputEventJoypadButton.new()
		e.button_index = PAD[a]
		_bind(a, e)
	for ax: Array in [["left", JOY_AXIS_LEFT_X, -1], ["right", JOY_AXIS_LEFT_X, 1], ["fwd", JOY_AXIS_LEFT_Y, -1], ["back", JOY_AXIS_LEFT_Y, 1],
			["steal", JOY_AXIS_TRIGGER_LEFT, 1], ["give", JOY_AXIS_TRIGGER_RIGHT, 1]]:
		var e := InputEventJoypadMotion.new()
		e.axis = ax[1]
		e.axis_value = ax[2]
		_bind(ax[0], e)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--test") or a.begins_with("--shot"):
			transient = true
	load_file()
	for a: String in data.binds:
		if KEYS.has(a):
			_swap_key(a, data.binds[a])


func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.5):
		pad = true
	elif e is InputEventKey or e is InputEventMouseButton:
		pad = false


func _swap_key(a: String, code: int) -> void:
	for e in InputMap.action_get_events(a):
		if e is InputEventKey:
			InputMap.action_erase_event(a, e)
	var k := InputEventKey.new()
	k.physical_keycode = code
	InputMap.action_add_event(a, k)


func key_of(a: String) -> int:
	return data.binds.get(a, KEYS.get(a, 0))


## Gives an action a new key. Whatever used that key takes the old one, so nothing is left unreachable.
func rebind(a: String, code: int) -> void:
	var old := key_of(a)
	for b: String in KEYS:
		if b != a and key_of(b) == code:
			data.binds[b] = old
			_swap_key(b, old)
	data.binds[a] = code
	_swap_key(a, code)
	put("binds", data.binds)


func reset_binds() -> void:
	data.binds = {}
	for a: String in KEYS:
		_swap_key(a, KEYS[a])
	put("binds", {})


const PAD_NAMES := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_LEFT_STICK: "LS", JOY_BUTTON_RIGHT_STICK: "RS", JOY_BUTTON_DPAD_DOWN: "Down", JOY_BUTTON_DPAD_UP: "Up", JOY_BUTTON_DPAD_LEFT: "Left", JOY_BUTTON_DPAD_RIGHT: "Right",
	JOY_BUTTON_BACK: "View", JOY_BUTTON_START: "Menu"}


## What to print on a key cap for an action, for whatever device is in use.
func key_name(a: String) -> String:
	if a == "steal": return "LT" if pad else "Left mouse"
	if a == "give": return "RT" if pad else "Right mouse"
	if a == "tether" : return "Middle mouse"
	if pad and PAD.has(a):
		return PAD_NAMES[PAD[a]]
	return OS.get_keycode_string(key_of(a))


func _bind(a: String, e: InputEvent) -> void:
	if not InputMap.has_action(a):
		InputMap.add_action(a, 0.3)
	InputMap.action_add_event(a, e)


func load_file() -> void:
	var f := ConfigFile.new()
	if not transient and f.load(PATH) == OK:
		for k: String in data:
			data[k] = f.get_value("s", k, data[k])
	else:
		_guess()
	if data.name == "":
		data.name = ["Pip", "Marrow", "Doily", "Ladle", "Bunting", "Gusset", "Trellis", "Crumpet"].pick_random()
	if float(data.hue) < 0.0:
		data.hue = randf()
	if data.token == "":
		data.token = Crypto.new().generate_random_bytes(12).hex_encode()
	save_file()


func save_file() -> void:
	if transient:
		return
	var f := ConfigFile.new()
	for k: String in data:
		f.set_value("s", k, data[k])
	f.save(PATH)


func put(k: String, val: Variant) -> void:
	data[k] = val
	save_file()
	apply()
	changed.emit()


func apply() -> void:
	var th := ThemeDB.get_project_theme()
	if th:
		th.default_font_size = int(20 * data.text_scale)
	for b: Array in [["Master", "master"], ["Music", "music"], ["Sfx", "sfx"]]:
		var i := AudioServer.get_bus_index(b[0])
		if i >= 0:
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(data[b[1]], 0.0001)))
	if DisplayServer.get_name() == "headless":
		return
	if not transient:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if data.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if data.vsync else DisplayServer.VSYNC_DISABLED)
	var q: int = data.quality
	var vp := get_viewport()
	_scale()
	# Flat colours and crisp shapes want MSAA; temporal blending only smears the crowds.
	vp.use_taa = false
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_8X][q]
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.mesh_lod_threshold = [5.0, 3.0, 1.5, 0.8][q]
	vp.positional_shadow_atlas_size = [1024, 2048, 4096, 8192][q]
	RenderingServer.directional_shadow_atlas_set_size([2048, 2048, 4096, 8192][q], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([1, 2, 3, 4][q])


func _scale() -> void:
	var vp := get_viewport()
	vp.scaling_3d_scale = clampf(data.render_scale * [0.75, 0.9, 1.0, 1.0][data.quality] * (_auto if data.auto_res else 1.0), 0.4, 1.0)
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if vp.scaling_3d_scale < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR


var _auto := 1.0
var _slow := 0.0
var _quick := 0.0


## Automatic resolution: trades a little sharpness for smoothness when the graphics card falls behind.
func _process(d: float) -> void:
	if transient or not data.auto_res or DisplayServer.get_name() == "headless" or Game.world == null or not DisplayServer.window_is_focused():
		return
	var fps := Engine.get_frames_per_second()
	_slow = _slow + d if fps < 52 and fps > 1 else 0.0
	_quick = _quick + d if fps >= 58 else 0.0
	if _slow > 2.0 and _auto > 0.61:
		_auto -= 0.1
	elif _quick > 25.0 and _auto < 0.99:
		_auto += 0.1
	else:
		return
	_slow = 0.0
	_quick = -20.0 if _auto < 0.99 else 0.0   # Climb back slowly, so it never flickers between two sizes.
	_scale()


## First run only: start at a level the graphics card is likely to manage.
func _guess() -> void:
	if DisplayServer.get_name() == "headless":
		return
	match RenderingServer.get_video_adapter_type():
		RenderingDevice.DEVICE_TYPE_DISCRETE_GPU: data.quality = 2
		RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU: data.quality = 0
		_: data.quality = 1


func q() -> int:
	return data.quality


func f(k: String) -> float:
	return data[k]
