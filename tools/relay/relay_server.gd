extends SceneTree
## Standalone relay for OUTSIZED. It forwards packets between members of a room and stores nothing.
## Run:  godot --headless --script tools/relay/relay_server.gd -- --port=24690
## Put it behind an HTTPS reverse proxy to get a wss:// address.

const ABC := "ABCDEFGHJKMNPQRSTVWXYZ"
const MAX_ROOM := 8
const MAX_ROOMS := 200

var tcp := TCPServer.new()
var clients: Array = []   # {ws, room, id, born}
var rooms := {}           # code -> {id: client}


func _initialize() -> void:
	var port := 24690
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = int(a.get_slice("=", 1))
	if tcp.listen(port) != OK:
		printerr("relay: port %d is busy" % port)
		quit(1)
		return
	print("relay: listening on %d" % port)


func _process(_d: float) -> bool:
	while tcp.is_connection_available():
		var ws := WebSocketPeer.new()
		ws.inbound_buffer_size = 1 << 20
		ws.outbound_buffer_size = 1 << 20
		ws.accept_stream(tcp.take_connection())
		clients.append({"ws": ws, "room": "", "id": 0, "born": Time.get_ticks_msec()})
	for c: Dictionary in clients.duplicate():
		var ws: WebSocketPeer = c.ws
		ws.poll()
		if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
			while ws.get_available_packet_count() > 0:
				_frame(c, ws.get_packet())
		if ws.get_ready_state() == WebSocketPeer.STATE_CLOSED or (c.room == "" and Time.get_ticks_msec() - c.born > 10000):
			_drop(c)
	OS.delay_msec(2)
	return false


func _msg(op: int, id: int, extra := PackedByteArray()) -> PackedByteArray:
	var b := PackedByteArray([op, 0, 0, 0, 0])
	b.encode_s32(1, id)
	return b + extra


func _fail(c: Dictionary, why: String) -> void:
	c.ws.send(PackedByteArray([RelayPeer.OP_ERROR]) + why.to_utf8_buffer())


func _frame(c: Dictionary, b: PackedByteArray) -> void:
	if b.is_empty():
		return
	if c.room == "":
		if b[0] == RelayPeer.OP_HOST:
			if rooms.size() >= MAX_ROOMS:
				return _fail(c, "The relay is full.")
			var code := ""
			while code == "" or rooms.has(code):
				code = ""
				for i in 6:
					code += ABC[randi() % ABC.length()]
			c.room = code
			c.id = 1
			rooms[code] = {1: c}
			c.ws.send(_msg(RelayPeer.OP_WELCOME, 1, code.to_ascii_buffer()))
		elif b[0] == RelayPeer.OP_JOIN:
			var code := b.slice(1).get_string_from_ascii()
			if not rooms.has(code):
				return _fail(c, "No room has that code.")
			if rooms[code].size() >= MAX_ROOM:
				return _fail(c, "That room is full.")
			c.room = code
			c.id = randi_range(2, 0x7ffffff0)
			rooms[code][c.id] = c
			c.ws.send(_msg(RelayPeer.OP_WELCOME, c.id, code.to_ascii_buffer()))
			rooms[code][1].ws.send(_msg(RelayPeer.OP_PEER, c.id))
		return
	var room: Dictionary = rooms.get(c.room, {})
	if b.size() < 5:
		return
	var to := b.decode_s32(1)
	if b[0] == RelayPeer.OP_KICK and c.id == 1 and room.has(to):
		room[to].ws.close()
	elif b[0] == RelayPeer.OP_DATA:
		var out := _msg(RelayPeer.OP_DATA, c.id, b.slice(5))
		if c.id != 1:
			room[1].ws.send(out)  # Clients may only talk to the host.
		else:
			for p: int in room:
				if p != 1 and (to == 0 or to == p or (to < 0 and p != -to)):
					room[p].ws.send(out)


func _drop(c: Dictionary) -> void:
	clients.erase(c)
	c.ws.close()
	var room: Dictionary = rooms.get(c.room, {})
	if room.is_empty():
		return
	room.erase(c.id)
	if c.id == 1:
		for p: int in room:
			room[p].ws.send(_msg(RelayPeer.OP_GONE, 1))
			room[p].room = "closed"
		rooms.erase(c.room)
	elif room.has(1):
		room[1].ws.send(_msg(RelayPeer.OP_GONE, c.id))
