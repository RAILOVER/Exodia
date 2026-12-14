class_name SteamTransport
extends NetTransport

signal invite_received(lobby_id: String, friend_id: int)

const FRIEND_FLAG_IMMEDIATE: int = 4
const LOBBY_TYPE_FRIENDS_ONLY: int = 1
const P2P_SEND_RELIABLE: int = 2
const P2P_CHANNEL: int = 0
const CONNECT_TIMEOUT_MS: int = 15000

var _steam: Object
var _steam_id: int = 0
var _owner_id: int = 0
var _lobby_id: int = 0
var _requested_lobby: int = 0
var _cancelled_join: int = 0
var _deadline: int = 0
var _creating: bool = false
var _members: Array[int] = []
var _blocked: Array[int] = []


func _init() -> void:
	mode = MODE_STEAM


func initialize(app_id: int = 0) -> Error:
	if _steam != null:
		return OK
	if not Engine.has_singleton("Steam"):
		return ERR_UNAVAILABLE
	var steam: Object = Engine.get_singleton("Steam")
	if not steam.has_method("steamInitEx") or not steam.has_method("allowP2PPacketRelay"):
		return ERR_UNAVAILABLE
	var result: Dictionary = steam.call("steamInitEx", app_id, false)
	if int(result.get("status", -1)) != 0:
		return ERR_CANT_CONNECT
	_steam = steam
	_steam_id = int(_steam.call("getSteamID"))
	_steam.call("allowP2PPacketRelay", true)
	_steam.connect("lobby_created", _on_lobby_created)
	_steam.connect("lobby_joined", _on_lobby_joined)
	_steam.connect("p2p_session_request", _on_p2p_session_request)
	_steam.connect("join_requested", _on_join_requested)
	return OK


func create_lobby(options: Dictionary = {}) -> Error:
	if _lobby_id != 0 or _deadline != 0:
		return ERR_ALREADY_IN_USE
	var error: Error = initialize(int(options.get("app_id", 0)))
	if error != OK:
		return error
	_creating = true
	_deadline = Time.get_ticks_msec() + CONNECT_TIMEOUT_MS
	_steam.call("createLobby", LOBBY_TYPE_FRIENDS_ONLY, NetProtocol.MAX_PLAYERS)
	return OK


func join_lobby(address: String, options: Dictionary = {}) -> Error:
	if _lobby_id != 0 or _deadline != 0:
		return ERR_ALREADY_IN_USE
	if not address.is_valid_int() or address.to_int() <= 0:
		return ERR_INVALID_PARAMETER
	var error: Error = initialize(int(options.get("app_id", 0)))
	if error != OK:
		return error
	_requested_lobby = address.to_int()
	if _cancelled_join == _requested_lobby:
		_cancelled_join = 0
	_deadline = Time.get_ticks_msec() + CONNECT_TIMEOUT_MS
	_steam.call("joinLobby", _requested_lobby)
	return OK


func leave_lobby() -> void:
	if _steam != null:
		for member: int in _members:
			_steam.call("closeP2PSessionWithUser", member)
		if _lobby_id != 0:
			_steam.call("leaveLobby", _lobby_id)
	_members.clear()
	_blocked.clear()
	_lobby_id = 0
	_owner_id = 0
	_deadline = 0
	_creating = false
	if _requested_lobby != 0:
		_cancelled_join = _requested_lobby
		_requested_lobby = 0
	super.leave_lobby()


func poll() -> void:
	if _steam == null:
		return
	_steam.call("run_callbacks")
	if _deadline != 0 and Time.get_ticks_msec() >= _deadline:
		leave_lobby()
		lobby_join_failed.emit(ERR_TIMEOUT)
	if _lobby_id == 0:
		return
	if int(_steam.call("getLobbyOwner", _lobby_id)) != _owner_id:
		leave_lobby()
		peer_disconnected.emit(NetProtocol.HOST_PEER_ID)
		return
	_refresh_members()
	while _lobby_id != 0:
		var size: int = int(_steam.call("getAvailableP2PPacketSize", P2P_CHANNEL))
		if size == 0:
			break
		var packet: Dictionary = _steam.call("readP2PPacket", size, P2P_CHANNEL)
		if packet.is_empty():
			break
		var sender: int = int(packet.get("remote_steam_id", 0))
		if not _members.has(sender) or _blocked.has(sender):
			continue
		var message: Dictionary = NetProtocol.decode_packet(packet.get("data", PackedByteArray()))
		if not message.is_empty():
			message_received.emit(_to_peer_id(sender), message)


func send_to_peer(peer_id: int, message: Dictionary) -> Error:
	var member: int = _owner_id if peer_id == NetProtocol.HOST_PEER_ID else peer_id
	if _lobby_id == 0 or not _members.has(member) or _blocked.has(member):
		return ERR_UNAVAILABLE
	var data: PackedByteArray = var_to_bytes(message)
	if data.size() > NetProtocol.MAX_PACKET_BYTES:
		return ERR_INVALID_DATA
	return OK if bool(_steam.call("sendP2PPacket", member, data, P2P_SEND_RELIABLE, P2P_CHANNEL)) else FAILED


func disconnect_peer(peer_id: int) -> void:
	if _is_host and _members.has(peer_id) and not _blocked.has(peer_id):
		_blocked.append(peer_id)
		_steam.call("closeP2PSessionWithUser", peer_id)
		peer_disconnected.emit(peer_id)


func invite_friend(friend_id: int = 0) -> Error:
	if _lobby_id == 0:
		return ERR_UNAVAILABLE
	if friend_id == 0:
		_steam.call("activateGameOverlayInviteDialog", _lobby_id)
		return OK
	return OK if bool(_steam.call("inviteUserToLobby", _lobby_id, friend_id)) else FAILED


func get_friends() -> Array[Dictionary]:
	var friends: Array[Dictionary] = []
	if _steam == null:
		return friends
	for index: int in range(int(_steam.call("getFriendCount", FRIEND_FLAG_IMMEDIATE))):
		var id: int = int(_steam.call("getFriendByIndex", index, FRIEND_FLAG_IMMEDIATE))
		friends.append({"id": id, "name": str(_steam.call("getFriendPersonaName", id))})
	return friends


func get_local_peer_id() -> int:
	return _to_peer_id(_steam_id) if _lobby_id != 0 else 0


func get_connected_peer_ids() -> Array[int]:
	var ids: Array[int] = []
	for member: int in _members:
		if not _blocked.has(member):
			ids.append(_to_peer_id(member))
	return ids


func _to_peer_id(steam_id: int) -> int:
	return NetProtocol.HOST_PEER_ID if steam_id == _owner_id else steam_id


func _refresh_members() -> void:
	var current: Array[int] = []
	for index: int in range(int(_steam.call("getNumLobbyMembers", _lobby_id))):
		var member: int = int(_steam.call("getLobbyMemberByIndex", _lobby_id, index))
		if member > 0 and member != _steam_id and (_is_host or member == _owner_id):
			current.append(member)
	var previous: Array[int] = _members
	_members = current
	for member: int in previous:
		if not current.has(member):
			_steam.call("closeP2PSessionWithUser", member)
			if _blocked.has(member):
				_blocked.erase(member)
			else:
				peer_disconnected.emit(_to_peer_id(member))
	for member: int in current:
		if not previous.has(member):
			peer_connected.emit(_to_peer_id(member))


func _on_lobby_created(result: int, lobby_id: int) -> void:
	if not _creating:
		return
	_creating = false
	_deadline = 0
	if result != 1:
		lobby_join_failed.emit(ERR_CANT_CREATE)
		return
	_lobby_id = lobby_id
	_owner_id = _steam_id
	_is_host = true
	_code = str(lobby_id)
	lobby_created.emit(_code)


func _on_lobby_joined(lobby_id: int, _permissions: int, _locked: bool, response: int) -> void:
	if _creating or lobby_id == _lobby_id:
		return
	if _requested_lobby != lobby_id:
		if lobby_id == _cancelled_join:
			_cancelled_join = 0
			if response == 1:
				_steam.call("leaveLobby", lobby_id)
		return
	_requested_lobby = 0
	_deadline = 0
	if response != 1:
		lobby_join_failed.emit(ERR_CANT_CONNECT)
		return
	_lobby_id = lobby_id
	_owner_id = int(_steam.call("getLobbyOwner", lobby_id))
	if _owner_id == _steam_id or _owner_id == 0:
		leave_lobby()
		lobby_join_failed.emit(ERR_CANT_CONNECT)
		return
	_code = str(lobby_id)
	_members.append(_owner_id)
	peer_connected.emit(NetProtocol.HOST_PEER_ID)
	lobby_joined.emit(_code)


func _on_p2p_session_request(steam_id: int) -> void:
	if _lobby_id == 0:
		return
	_refresh_members()
	if _members.has(steam_id) and not _blocked.has(steam_id):
		_steam.call("acceptP2PSessionWithUser", steam_id)


func _on_join_requested(lobby_id: int, friend_id: int) -> void:
	invite_received.emit(str(lobby_id), friend_id)
