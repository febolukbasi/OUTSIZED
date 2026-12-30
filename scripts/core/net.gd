extends Node
## Session management on top of a Transport: hosting, joining, names, shared clock, reconnecting.

signal session_started
signal session_failed(why: String)
signal session_ended(why: String)
signal roster_changed
signal peer_ready(id: int)
signal peer_gone(id: int)
signal chat(who: String, text: String)

const VERSION := 1
const MAX_PLAYERS := 8

var transport: Transport
var code := ""
var last_code := ""
var active := false
var roster := {}    ## peer id -> {name, hue, token}; tokens never leave the host.
var ping_ms := 0.0
var _ping_t := 0.0


func _ready() -> void:
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func() -> void: _fail("Could not reach that room."))
	multiplayer.server_disconnected.connect(func() -> void: end("The host left. Your progress is saved on their side."))
	multiplayer.peer_disconnected.connect(_on_peer_gone)


func is_host() -> bool:
	return not active or multiplayer.is_server()


func me() -> int:
	return multiplayer.get_unique_id() if active else 1


func _identity() -> Dictionary:
	return {"name": Settings.data.name, "hue": Settings.data.hue, "token": Settings.data.token, "wear": Settings.data.wear}


func solo() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	roster = {1: _identity()}
	code = ""
	active = true
	session_started.emit()


func host(online := false) -> bool:
	transport = TransportRelay.new() if online else TransportEnet.new()
	if not transport.host(MAX_PLAYERS - 1):
		_fail(transport.error)
		return false
	if transport is TransportRelay:
		(transport as TransportRelay).failed.connect(_fail)
		(transport as TransportRelay).code_ready.connect(func(c: String) -> void:
			code = c
			_begin_host())
		multiplayer.multiplayer_peer = transport.peer
	else:
		multiplayer.multiplayer_peer = transport.peer
		code = transport.code
		_begin_host()
	return true


func _begin_host() -> void:
	roster = {1: _identity()}
	active = true
	session_started.emit()


func join(c: String) -> bool:
	transport = Transport.for_code(c)
	if transport is TransportRelay:
		(transport as TransportRelay).failed.connect(_fail)
	if not transport.join(c):
		_fail(transport.error)
		return false
	last_code = c
	code = c
	multiplayer.multiplayer_peer = transport.peer
	return true


func _fail(why: String) -> void:
	multiplayer.multiplayer_peer = null
	active = false
	session_failed.emit(why)


func end(why := "") -> void:
	if not active:
		return
	active = false
	multiplayer.multiplayer_peer = null
	roster = {}
	session_ended.emit(why)


func _on_connected() -> void:
	_hello.rpc_id(1, VERSION, _identity())


@rpc("any_peer", "call_remote", "reliable")
func _hello(version: int, who: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	if version != VERSION:
		_refuse.rpc_id(id, "The host runs a different version of the game.")
		return
	var nm := str(who.get("name", "Guest")).strip_escapes().left(18)
	roster[id] = {"name": nm if nm != "" else "Guest", "hue": clampf(float(who.get("hue", 0.5)), 0, 1), "token": str(who.get("token", "")).left(64), "wear": _tidy(who.get("wear", {}))}
	# A reconnecting player may still have a ghost connection; the newest one wins.
	for p: int in roster.keys():
		if p != id and p != 1 and roster[p].token == roster[id].token and roster[id].token != "":
			multiplayer.multiplayer_peer.disconnect_peer(p)
			_on_peer_gone(p)
	_welcome.rpc_id(id, Game.seed_value, Game.time)


@rpc("authority", "call_remote", "reliable")
func _refuse(why: String) -> void:
	_fail(why)


@rpc("authority", "call_remote", "reliable")
func _welcome(sd: int, time: float) -> void:
	Game.seed_value = sd
	Game.time = time
	active = true
	session_started.emit()


## Client: the world scene is loaded, send me everything.
func announce_ready() -> void:
	if multiplayer.is_server():
		peer_ready.emit(1)
	else:
		_client_ready.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _client_ready() -> void:
	var id := multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and roster.has(id):
		_send_roster()
		peer_ready.emit(id)


## Only known clothes, only sensible numbers.
func _tidy(w: Variant) -> Dictionary:
	var out := {}
	if w is Dictionary:
		for k: String in ["skin", "legs", "belly", "hair"]:
			if w.has(k): out[k] = clampf(float(w[k]), 0, 1)
		if Hats.HATS.has(str(w.get("hat", ""))): out.hat = str(w.hat)
		if w.has("face") and Hats.FACES.has(str(w.face)): out.face = str(w.face)
	return out


## Tell everyone what I am wearing now.
func dress() -> void:
	_dress.rpc_id(1, Settings.data.hue, Settings.data.wear)


@rpc("any_peer", "call_local", "reliable")
func _dress(hue: float, w: Dictionary) -> void:
	var id := sender()
	if multiplayer.is_server() and roster.has(id):
		roster[id].hue = clampf(hue, 0, 1)
		roster[id].wear = _tidy(w)
		_send_roster()


func _send_roster() -> void:
	var pub := {}
	for p: int in roster:
		pub[p] = {"name": roster[p].name, "hue": roster[p].hue, "wear": roster[p].get("wear", {})}
	_roster.rpc(pub)
	roster_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _roster(r: Dictionary) -> void:
	roster = r
	roster_changed.emit()


func _on_peer_gone(id: int) -> void:
	if active and multiplayer.is_server() and roster.has(id):
		peer_gone.emit(id)
		roster.erase(id)
		_send_roster()


func name_of(id: int) -> String:
	return roster.get(id, {}).get("name", "Someone")



func say(text: String) -> void:
	text = text.strip_edges().left(200)
	if text != "":
		_chat_up.rpc_id(1, text)


@rpc("any_peer", "call_local", "reliable")
func _chat_up(text: String) -> void:
	if multiplayer.is_server():
		_chat_down.rpc(sender(), text.strip_escapes().left(200))


@rpc("authority", "call_local", "reliable")
func _chat_down(id: int, text: String) -> void:
	chat.emit(name_of(id), text)


## Sender id that also works for the host calling its own RPC.
func sender() -> int:
	var s := multiplayer.get_remote_sender_id()
	return s if s != 0 else multiplayer.get_unique_id()


func _process(d: float) -> void:
	if not active or multiplayer.is_server():
		return
	_ping_t -= d
	if _ping_t <= 0.0:
		_ping_t = 1.0
		_time_up.rpc_id(1, Time.get_ticks_msec())


@rpc("authority", "call_remote", "reliable")
func _set_clock(t: float) -> void:
	Game.time = t


## Host: jump the shared clock.
func push_clock() -> void:
	_set_clock.rpc(Game.time)


@rpc("any_peer", "call_remote", "unreliable")
func _time_up(ms: int) -> void:
	_time_down.rpc_id(multiplayer.get_remote_sender_id(), ms, Game.time)


@rpc("authority", "call_remote", "unreliable")
func _time_down(ms: int, host_time: float) -> void:
	var rtt := Time.get_ticks_msec() - ms
	ping_ms = lerpf(ping_ms, rtt, 0.3)
	var want := host_time + rtt * 0.0005
	# Slide gently so shared-time traffic never jumps; snap only when far off.
	Game.time = want if absf(want - Game.time) > 1.0 else lerpf(Game.time, want, 0.15)
