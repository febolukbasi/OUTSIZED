class_name RelayPeer
extends MultiplayerPeerExtension
## A MultiplayerPeer that tunnels through a small WebSocket relay (tools/relay/relay_server.gd),
## so friends only make outgoing connections and nobody forwards a port.
## Wire format: first byte is an opcode; data frames are [2, peer:int32, packet...].

signal room_ready(code: String)
signal failed(why: String)

const OP_HOST := 0
const OP_JOIN := 1
const OP_DATA := 2
const OP_WELCOME := 3
const OP_PEER := 4
const OP_GONE := 5
const OP_ERROR := 6
const OP_KICK := 7

var ws := WebSocketPeer.new()
var id := 0
var target := 0
var mode := MultiplayerPeer.TRANSFER_MODE_RELIABLE
var channel := 0
var hello := PackedByteArray()
var inbox: Array = []
var peers := {}
var status := MultiplayerPeer.CONNECTION_CONNECTING


func start(url: String, code: String) -> Error:
	ws.inbound_buffer_size = 1 << 20
	ws.outbound_buffer_size = 1 << 20
	hello = PackedByteArray([OP_HOST if code == "" else OP_JOIN]) + code.to_ascii_buffer()
	return ws.connect_to_url(url)


func _poll() -> void:
	ws.poll()
	match ws.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			if not hello.is_empty():
				ws.send(hello)
				hello = PackedByteArray()
			while ws.get_available_packet_count() > 0:
				_frame(ws.get_packet())
		WebSocketPeer.STATE_CLOSED:
			if status != MultiplayerPeer.CONNECTION_DISCONNECTED:
				var was := status
				status = MultiplayerPeer.CONNECTION_DISCONNECTED
				if was == MultiplayerPeer.CONNECTION_CONNECTING:
					failed.emit("The relay did not answer.")
				elif id != 1:
					peer_disconnected.emit(1)


func _frame(b: PackedByteArray) -> void:
	match b[0]:
		OP_WELCOME:
			id = b.decode_s32(1)
			status = MultiplayerPeer.CONNECTION_CONNECTED
			room_ready.emit(b.slice(5).get_string_from_ascii())
			if id != 1:
				peers[1] = true
				peer_connected.emit(1)
		OP_PEER:
			peers[b.decode_s32(1)] = true
			peer_connected.emit(b.decode_s32(1))
		OP_GONE:
			var p := b.decode_s32(1)
			if peers.erase(p):
				peer_disconnected.emit(p)
			if p == 1:
				_close()
		OP_DATA:
			inbox.append([b.decode_s32(1), b.slice(5)])
		OP_ERROR:
			failed.emit(b.slice(1).get_string_from_utf8())
			_close()


func _put_packet_script(p: PackedByteArray) -> Error:
	if status != MultiplayerPeer.CONNECTION_CONNECTED:
		return ERR_UNCONFIGURED
	# Drop stale movement packets instead of queueing them when the line is slow.
	if mode != MultiplayerPeer.TRANSFER_MODE_RELIABLE and ws.get_current_outbound_buffered_amount() > 65536:
		return OK
	var h := PackedByteArray([OP_DATA, 0, 0, 0, 0])
	h.encode_s32(1, target)
	return ws.send(h + p)


func _get_packet_script() -> PackedByteArray:
	return inbox.pop_front()[1]


func _get_packet_peer() -> int:
	return inbox[0][0] if not inbox.is_empty() else 0


func _get_available_packet_count() -> int:
	return inbox.size()


func _get_max_packet_size() -> int:
	return 1 << 19


func _get_packet_channel() -> int:
	return 0


func _get_packet_mode() -> MultiplayerPeer.TransferMode:
	return MultiplayerPeer.TRANSFER_MODE_RELIABLE


func _get_transfer_channel() -> int:
	return channel


func _get_transfer_mode() -> MultiplayerPeer.TransferMode:
	return mode


func _set_transfer_channel(c: int) -> void:
	channel = c


func _set_transfer_mode(m: MultiplayerPeer.TransferMode) -> void:
	mode = m


func _set_target_peer(p: int) -> void:
	target = p


func _get_unique_id() -> int:
	return id


func _get_connection_status() -> MultiplayerPeer.ConnectionStatus:
	return status


func _is_server() -> bool:
	return id == 1


func _is_server_relay_supported() -> bool:
	return true


func _is_refusing_new_connections() -> bool:
	return false


func _set_refuse_new_connections(_e: bool) -> void:
	pass


func _disconnect_peer(p: int, _force: bool) -> void:
	var h := PackedByteArray([OP_KICK, 0, 0, 0, 0])
	h.encode_s32(1, p)
	ws.send(h)


func _close() -> void:
	status = MultiplayerPeer.CONNECTION_DISCONNECTED
	ws.close()
