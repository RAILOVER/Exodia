class_name NetTransport
extends RefCounted

signal lobby_created(code: String)
signal lobby_joined(code: String)
signal lobby_join_failed(error: Error)
signal peer_connected(peer_id: int)
signal peer_disconnected(peer_id: int)
signal message_received(peer_id: int, message: Dictionary)

const MODE_SOLO: String = "solo"
const MODE_ENET: String = "enet"
const MODE_STEAM: String = "steam"

var mode: String
var _is_host: bool = false
var _code: String = ""


func create_lobby(_options: Dictionary = {}) -> Error:
	return ERR_UNAVAILABLE


func join_lobby(_address: String, _options: Dictionary = {}) -> Error:
	return ERR_UNAVAILABLE


func leave_lobby() -> void:
	_is_host = false
	_code = ""


func poll() -> void:
	pass


func send_to_host(message: Dictionary) -> Error:
	return send_to_peer(NetProtocol.HOST_PEER_ID, message)


func send_to_peer(_peer_id: int, _message: Dictionary) -> Error:
	return ERR_UNAVAILABLE


func broadcast(message: Dictionary) -> void:
	for peer_id: int in get_connected_peer_ids():
		send_to_peer(peer_id, message)


func disconnect_peer(_peer_id: int) -> void:
	pass


func invite_friend(_friend_id: int = 0) -> Error:
	return ERR_UNAVAILABLE


func get_friends() -> Array[Dictionary]:
	return []


func get_lobby_code() -> String:
	return _code


func get_join_address() -> String:
	return _code


func verify_join_code(code: String) -> bool:
	return code == _code


func is_host() -> bool:
	return _is_host


func get_local_peer_id() -> int:
	return 0


func get_connected_peer_ids() -> Array[int]:
	return []
