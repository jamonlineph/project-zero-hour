class_name RelayRooms
extends RefCounted
## The relay server's bookkeeping (P3-15): rooms by a short code, who sits
## where, and the last batch each player sent (for a computer takeover when
## someone leaves mid-match). NetSession does the networking around it.
##
## The first player in a room is player 1 and starts the match; others get
## the lowest free seat up to MAX_SEATS. A room closes when its last player
## leaves. A seat left during a match stays free for its player to come back
## to (rejoin, P3-15) while anyone is still in the room.
##
## Watchers (P4-24b): up to MAX_WATCHERS a room, before or during its match.
## They have no seat (player 0), get everything the players send, and send
## nothing; when the last player leaves, the room closes and `leave` names
## the watchers left behind so the relay can tell them.

const MAX_SEATS: int = 6        ## a 3v3 or a six-player free-for-all (P4-24b)
const MAX_WATCHERS: int = 4
const CODE_LETTERS: String = "ABCDEFGHJKLMNPQRSTUVWXYZ"   ## no I or O (they look like 1 and 0)
const CODE_LENGTH: int = 4

var _rooms: Dictionary[String, Dictionary] = {}   ## code -> {"seats": {peer: player}, "last": {player: tick}, "started": bool, "gone": {player: true}, "watchers": {peer: true}}
var _room_of: Dictionary[int, String] = {}        ## peer -> code
var _next: int = 0


## Opens a room for `peer` (as player 1). Returns its code.
func create(peer: int) -> String:
	leave(peer)
	var code: String = _new_code()
	_rooms[code] = {"seats": {peer: 1}, "last": {}, "started": false, "gone": {}, "watchers": {}}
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


## Lets `peer` watch the room (P4-24b). False if the room is missing or
## already has MAX_WATCHERS.
func watch(code: String, peer: int) -> bool:
	code = code.strip_edges().to_upper()
	if not _rooms.has(code) or (_rooms[code]["watchers"] as Dictionary).size() >= MAX_WATCHERS:
		return false
	leave(peer)
	_rooms[code]["watchers"][peer] = true
	_room_of[peer] = code
	return true


func is_watcher(peer: int) -> bool:
	var code: String = room_of(peer)
	return code != "" and (_rooms[code]["watchers"] as Dictionary).has(peer)


## Takes `peer` out of its room. Returns [code, player, from_tick, watchers]:
## from_tick is the tick a computer takes over from (the one after the
## player's last batch), or -1 when the match hadn't started or the peer was
## a watcher (player 0); watchers are the ones left behind if the room
## closed, else empty. [] if the peer had no room.
func leave(peer: int) -> Array:
	if not _room_of.has(peer):
		return []
	var code: String = _room_of[peer]
	_room_of.erase(peer)
	var room: Dictionary = _rooms[code]
	if (room["watchers"] as Dictionary).has(peer):
		room["watchers"].erase(peer)
		return [code, 0, -1, []]
	var pid: int = room["seats"][peer]
	room["seats"].erase(peer)
	var from_tick: int = int(room["last"].get(pid, -1)) + 1 if room["started"] else -1
	if room["started"]:
		room["gone"][pid] = true
	var orphans: Array[int] = []
	if (room["seats"] as Dictionary).is_empty():
		for w: int in room["watchers"]:
			orphans.append(w)
			_room_of.erase(w)
		_rooms.erase(code)
	return [code, pid, from_tick, orphans]


## Seats `peer` again as `player`, who left this room's match. False if the
## room is gone, isn't playing, or that seat isn't free.
func rejoin(code: String, player: int, peer: int) -> bool:
	code = code.strip_edges().to_upper()
	if not _rooms.has(code) or not _rooms[code]["started"] or not _rooms[code]["gone"].has(player):
		return false
	leave(peer)
	_rooms[code]["gone"].erase(player)
	_rooms[code]["seats"][peer] = player
	_room_of[peer] = code
	return true


## Who in the room sends a returning player the match so far: the lowest
## player number other than `except_peer`. 0 if nobody.
func keeper(code: String, except_peer: int) -> int:
	var best: int = 0
	var best_player: int = MAX_SEATS + 1
	for p: int in peers(code):
		var pid: int = int(_rooms[code]["seats"][p])
		if p != except_peer and pid < best_player:
			best = p
			best_player = pid
	return best


## The peer seated as `player` in the room, or 0.
func peer_of(code: String, player: int) -> int:
	for p: int in peers(code):
		if int(_rooms[code]["seats"][p]) == player:
			return p
	return 0


## The latest tick anyone in the room has sent a batch for.
func latest_tick(code: String) -> int:
	var latest: int = 0
	if _rooms.has(code):
		for t: Variant in _rooms[code]["last"].values():
			latest = maxi(latest, int(t))
	return latest


func started(code: String) -> bool:
	return _rooms.has(code) and bool(_rooms[code]["started"])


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


## Everyone else in `peer`'s room, watchers too: they get what the players send.
func others(peer: int) -> Array[int]:
	var out: Array[int] = everyone(room_of(peer))
	out.erase(peer)
	return out


## Every peer in a room: the players, then the watchers.
func everyone(code: String) -> Array[int]:
	var out: Array[int] = peers(code)
	if _rooms.has(code):
		for w: int in _rooms[code]["watchers"]:
			out.append(w)
	return out


## The seated peers in a room, and the player numbers taken there (sorted).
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
