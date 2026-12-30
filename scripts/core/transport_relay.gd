class_name TransportRelay
extends Transport
## Online play by six-letter code through a self-hosted relay. Set its address in Settings.

signal code_ready(code: String)
signal failed(why: String)


func _open(c: String) -> bool:
	var url: String = Settings.data.relay
	if url == "":
		error = "Six-letter codes need a relay. Add its address in Settings."
		return false
	var p := RelayPeer.new()
	p.room_ready.connect(func(k: String) -> void:
		code = k
		code_ready.emit(k))
	p.failed.connect(func(w: String) -> void: failed.emit(w))
	if p.start(url, c) != OK:
		error = "The relay address is not valid."
		return false
	peer = p
	return true


func host(_max_players: int) -> bool:
	return _open("")


func join(c: String) -> bool:
	return _open(Transport.clean(c))
