class_name TransportEnet
extends Transport
## Direct UDP. The room code is just the host's IPv4 address and port in base 32, so no server is needed.
## Works on a LAN, over a VPN such as Tailscale, or with a forwarded port.

const ABC := "ABCDEFGHJKMNPQRSTVWXYZ0123456789"
const PORT := 24680


func host(max_players: int) -> bool:
	var e := ENetMultiplayerPeer.new()
	var port := PORT
	while e.create_server(port, max_players) != OK:
		port += 1
		if port > PORT + 8:
			error = "No free UDP port near %d." % PORT
			return false
	peer = e
	code = encode(local_ip(), port)
	return true


func join(c: String) -> bool:
	var a := decode(c)
	if a.is_empty():
		error = "That is not a valid room code."
		return false
	var e := ENetMultiplayerPeer.new()
	if e.create_client(a[0], a[1]) != OK:
		error = "Could not open a connection."
		return false
	peer = e
	return true


static func local_ip() -> String:
	return pick_ip(IP.get_local_addresses())


## The address friends should use. A Tailscale one (100.64.0.0/10) wins: anybody running it wants to play over it.
static func pick_ip(all: PackedStringArray) -> String:
	for ip in all:
		var p := ip.split(".")
		if p.size() == 4 and p[0] == "100" and int(p[1]) >= 64 and int(p[1]) < 128:
			return ip
	var best := "127.0.0.1"
	for ip in all:
		if ip.count(".") != 3 or ip.begins_with("127.") or ip.begins_with("169.254."):
			continue
		if ip.begins_with("192.168.") or ip.begins_with("10."):
			return ip
		best = ip
	return best


static func encode(ip: String, port: int) -> String:
	var n := 0
	for part in ip.split("."):
		n = (n << 8) | int(part)
	n = (n << 16) | port
	var s := ""
	for i in 10:
		s = ABC[n & 31] + s
		n >>= 5
	return s.substr(0, 5) + "-" + s.substr(5)


static func decode(c: String) -> Array:
	c = Transport.clean(c)
	if c.length() != 10:
		return []
	var n := 0
	for ch in c:
		var i := ABC.find(ch)
		if i < 0:
			return []
		n = (n << 5) | i
	var port := n & 0xffff
	n >>= 16
	return ["%d.%d.%d.%d" % [(n >> 24) & 255, (n >> 16) & 255, (n >> 8) & 255, n & 255], port]
