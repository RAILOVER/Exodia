class_name SoloTransport
extends NetTransport


func _init() -> void:
	mode = MODE_SOLO


func create_lobby(_options: Dictionary = {}) -> Error:
	if _is_host:
		return ERR_ALREADY_IN_USE
	_is_host = true
	lobby_created.emit("")
	return OK


func send_to_peer(peer_id: int, message: Dictionary) -> Error:
	if not _is_host or peer_id != NetProtocol.HOST_PEER_ID:
		return ERR_UNAVAILABLE
	message_received.emit(peer_id, message.duplicate(true))
	return OK


func get_local_peer_id() -> int:
	return NetProtocol.HOST_PEER_ID if _is_host else 0
