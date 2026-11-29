class_name RelayRooms
extends RefCounted
## The relay server's bookkeeping (P3-15): rooms by a short code, who sits
## where, and the last batch each player sent (for a computer takeover when
## someone leaves mid-match). NetSession does the networking around it.
##
## The first player in a room is player 1 and starts the match; others get
## the lowest free seat up to MAX_SEATS. A room closes when its last player
## leaves.

const MAX_SEATS: int = 4
const CODE_LETTERS: String = "ABCDEFGHJKLMNPQRSTUVWXYZ"   ## no I or O (they look like 1 and 0)
const CODE_LENGTH: int = 4

var _rooms: Dictionary[String, Dictionary] = {}   ## code -> {"seats": {peer: player}, "last": {player: tick}, "started": bool}
var _room_of: Dictionary[int, String] = {}        ## peer -> code
var _next: int = 0


## Opens a room for `peer` (as player 1). Returns its code.
func create(peer: int) -> String:
	leave(peer)
	var code: String = _new_code()
	_rooms[code] = {"seats": {peer: 1}, "last": {}, "started": false}
	_room_of[peer] = code
	return code


## Seats `peer` in the room. Returns its player number, or 0 if the room is
## missing, full or already playing.
func join(code: String, peer: int) -> int:
	code = code.strip_edges().to_upper()
	if not _rooms.has(code) or _rooms[code]["started"]:
		return 0
	var seats: Dictionary = _rooms[code]["seats"]
	if seats.size() >= MAX_SEATS:
		return 0
	leave(peer)
	var taken: Array = seats.values()
	for pid: int in range(1, MAX_SEATS + 1):
		if not taken.has(pid):
			seats[peer] = pid
			_room_of[peer] = code
			return pid
	return 0


## Takes `peer` out of its room. Returns [code, player, from_tick]: from_tick
## is the tick a computer takes over from (the one after the player's last
## batch), or -1 when the match hadn't started. [] if the peer had no room.
func leave(peer: int) -> Array:
	if not _room_of.has(peer):
		return []
	var code: String = _room_of[peer]
	_room_of.erase(peer)
	var room: Dictionary = _rooms[code]
	var pid: int = room["seats"][peer]
	room["seats"].erase(peer)
	var from_tick: int = int(room["last"].get(pid, -1)) + 1 if room["started"] else -1
	if (room["seats"] as Dictionary).is_empty():
		_rooms.erase(code)
	return [code, pid, from_tick]


func mark_started(code: String) -> void:
	if _rooms.has(code):
		_rooms[code]["started"] = true


func note_batch(peer: int, player: int, tick: int) -> void:
	var code: String = _room_of.get(peer, "")
	if code != "":
		var last: Dictionary = _rooms[code]["last"]
		last[player] = maxi(int(last.get(player, -1)), tick)


func room_of(peer: int) -> String:
	return _room_of.get(peer, "")


func player_of(peer: int) -> int:
	var code: String = room_of(peer)
	return int(_rooms[code]["seats"].get(peer, 0)) if code != "" else 0


## Everyone else in `peer`'s room.
func others(peer: int) -> Array[int]:
	var out: Array[int] = []
	var code: String = room_of(peer)
	if code == "":
		return out
	for p: int in _rooms[code]["seats"]:
		if p != peer:
			out.append(p)
	return out


## The peers in a room, and the player numbers taken there (sorted).
func peers(code: String) -> Array[int]:
	var out: Array[int] = []
	if _rooms.has(code):
		for p: int in _rooms[code]["seats"]:
			out.append(p)
	return out


func players(code: String) -> Array[int]:
	var out: Array[int] = []
	if _rooms.has(code):
		for pid: int in _rooms[code]["seats"].values():
			out.append(pid)
	out.sort()
	return out


## Every room's seats: peer id -> player number (NetPing measures each room).
func seat_maps() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for code: String in _rooms:
		out.append(_rooms[code]["seats"])
	return out


func room_count() -> int:
	return _rooms.size()


## A code no open room uses. Codes come from a counter mixed into the letters
## (no randomness needed: they only have to be unique and short).
func _new_code() -> String:
	while true:
		_next += 1
		var n: int = (_next * 7919 + 104729) % int(pow(CODE_LETTERS.length(), CODE_LENGTH))
		var code: String = ""
		for i: int in CODE_LENGTH:
			code += CODE_LETTERS[n % CODE_LETTERS.length()]
			n /= CODE_LETTERS.length()
		if not _rooms.has(code):
			return code
	return ""
