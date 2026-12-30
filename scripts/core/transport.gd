class_name Transport
extends RefCounted
## Replaceable connection layer. The game only ever sees a MultiplayerPeer and a room code.
## To add Steam: subclass this, return a SteamMultiplayerPeer, and use the lobby id as the code.

var peer: MultiplayerPeer
var code := ""
var error := ""


func host(_max_players: int) -> bool:
	return false


func join(_code: String) -> bool:
	return false


## Picks a transport from the shape of a room code.
static func for_code(c: String) -> Transport:
	c = clean(c)
	return TransportRelay.new() if c.length() == 6 else TransportEnet.new()


static func clean(c: String) -> String:
	return c.strip_edges().to_upper().replace("-", "").replace(" ", "")
