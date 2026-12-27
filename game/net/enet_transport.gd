class_name ENetTransport
extends NetTransport

const CONNECT_TIMEOUT_MS: int = 10000
const PortMapping = preload("res://net/upnp_port_mapping.gd")

signal upnp_finished(message: String)

var relay_url: String = ""
var _peer: ENetMultiplayerPeer
var _peers: Array[int] = []
var _peer_events: Array[Vector2i] = []
var _disconnecting: Dictionary = {}
var _deadline: int = 0
var _port: int = NetProtocol.DEFAULT_PORT
var _public_host: String = ""
var _mapping: PortMapping
var _upnp_status: PortMapping.Status = PortMapping.Status.IDLE


func _init() -> void:
	mode = MODE_ENET


func create_lobby(options: Dictionary = {}) -> Error:
	if _peer != null:
		return ERR_ALREADY_IN_USE
	var port: int = int(options.get("port", NetProtocol.DEFAULT_PORT))
	if port < 1 or port > 65535:
		return ERR_INVALID_PARAMETER
	_peer = ENetMultiplayerPeer.new()
	var error: Error = _peer.create_server(port, NetProtocol.MAX_PLAYERS - 1)
	if error != OK:
		leave_lobby()
		return error
	_is_host = true
	_port = port
	_public_host = str(options.get("public_host", ""))
	relay_url = str(options.get("relay_url", ""))
	_code = NetProtocol.generate_lobby_code()
	_wire_peer()
	if options.get("enable_upnp", false):
		_mapping = PortMapping.new()
		_upnp_status = PortMapping.Status.CHECKING
		_mapping.start(_port, _upnp_discovery())
	lobby_created.emit(_code)
	return OK


func join_lobby(address: String, options: Dictionary = {}) -> Error:
	if _peer != null:
		return ERR_ALREADY_IN_USE
	var parts: PackedStringArray = address.strip_edges().split("@")
	if parts.size() > 2:
		return ERR_INVALID_PARAMETER
	var code: String = parts[0].to_upper() if parts.size() == 2 else str(options.get("code", "")).to_upper()
	if not code.is_empty() and not NetProtocol.is_valid_lobby_code(code):
		return ERR_INVALID_PARAMETER
	var endpoint: String = parts[-1]
	var host: String = endpoint
	var port: int = NetProtocol.DEFAULT_PORT
	var colon: int = endpoint.rfind(":")
	if endpoint.begins_with("["):
		var bracket: int = endpoint.find("]")
		if bracket < 0 or (bracket != endpoint.length() - 1 and colon != bracket + 1):
			return ERR_INVALID_PARAMETER
		host = endpoint.substr(1, bracket - 1)
		colon = -1 if bracket == endpoint.length() - 1 else colon
	elif endpoint.count(":") > 1:
		return ERR_INVALID_PARAMETER
	elif colon >= 0:
		host = endpoint.left(colon)
	if colon >= 0:
		var port_text: String = endpoint.substr(colon + 1)
		if not port_text.is_valid_int():
			return ERR_INVALID_PARAMETER
		port = port_text.to_int()
	if host.is_empty() or port < 1 or port > 65535:
		return ERR_INVALID_PARAMETER

	_peer = ENetMultiplayerPeer.new()
	var error: Error = _peer.create_client(host, port)
	if error != OK:
		leave_lobby()
		return error
	_code = code
	relay_url = str(options.get("relay_url", ""))
	_deadline = Time.get_ticks_msec() + CONNECT_TIMEOUT_MS
	_wire_peer()
	return OK


func leave_lobby() -> void:
	_upnp_status = PortMapping.Status.IDLE
	if _mapping != null:
		_mapping.close()
		_mapping = null
	var peer: ENetMultiplayerPeer = _peer
	_peer = null
	if peer != null:
		peer.close()
	_peers.clear()
	_peer_events.clear()
	_disconnecting.clear()
	_deadline = 0
	relay_url = ""
	_public_host = ""
	super.leave_lobby()


func poll() -> void:
	if _peer == null:
		return
	if _mapping != null:
		var result: Dictionary = _mapping.take_result()
		if not result.is_empty():
			_upnp_status = result.status
			if result.address.is_empty():
				upnp_finished.emit(result.message + " L’adresse saisie reste utilisable. Pour jouer par Internet, redirigez le port UDP manuellement si nécessaire.")
			else:
				_public_host = result.address
				upnp_finished.emit(result.message)
			if _peer == null:
				return
	var active_peer: ENetMultiplayerPeer = _peer
	active_peer.poll()
	var peer_events: Array[Vector2i] = _peer_events
	_peer_events = []
	for event: Vector2i in peer_events:
		if event.y == 1:
			_on_peer_connected(event.x)
		else:
			_on_peer_disconnected(event.x)
		if _peer != active_peer:
			return
	if not _is_host and _deadline > 0:
		match _peer.get_connection_status():
			MultiplayerPeer.CONNECTION_CONNECTED:
				_deadline = 0
				if not _peers.has(NetProtocol.HOST_PEER_ID):
					_on_peer_connected(NetProtocol.HOST_PEER_ID)
				lobby_joined.emit(_code)
			MultiplayerPeer.CONNECTION_DISCONNECTED:
				leave_lobby()
				lobby_join_failed.emit(ERR_CANT_CONNECT)
				return
			_:
				if Time.get_ticks_msec() >= _deadline:
					leave_lobby()
					lobby_join_failed.emit(ERR_TIMEOUT)
					return
	while _peer != null and _peer.get_available_packet_count() > 0:
		var sender: int = _peer.get_packet_peer()
		var packet: Dictionary = NetProtocol.decode_packet(_peer.get_packet())
		if not packet.is_empty() and (_is_host or sender == NetProtocol.HOST_PEER_ID):
			message_received.emit(sender, packet)


func send_to_peer(peer_id: int, message: Dictionary) -> Error:
	if _peer == null or not _peers.has(peer_id) or _disconnecting.has(peer_id):
		return ERR_UNAVAILABLE
	var packet: PackedByteArray = var_to_bytes(message)
	if packet.size() > NetProtocol.MAX_PACKET_BYTES:
		return ERR_INVALID_DATA
	_peer.set_target_peer(peer_id)
	_peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE
	return _peer.put_packet(packet)


func disconnect_peer(peer_id: int) -> void:
	if _peer != null and _is_host:
		_peer.disconnect_peer(peer_id)
		_on_peer_disconnected(peer_id)


func get_join_address() -> String:
	if not _is_host or _public_host.is_empty():
		return ""
	var host: String = "[%s]" % _public_host if _public_host.contains(":") else _public_host
	return "%s@%s:%d" % [_code, host, _port]


func get_upnp_status() -> PortMapping.Status:
	return _upnp_status


func _upnp_discovery() -> Callable:
	return func(upnp: UPNP) -> int: return upnp.discover(PortMapping.DISCOVERY_MS)


func get_local_peer_id() -> int:
	if _peer != null and _peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		return _peer.get_unique_id()
	return 0


func get_connected_peer_ids() -> Array[int]:
	return _peers.duplicate()


func _wire_peer() -> void:
	_peer.peer_connected.connect(_queue_peer_event.bind(1))
	_peer.peer_disconnected.connect(_queue_peer_event.bind(0))


func _queue_peer_event(peer_id: int, connected: int) -> void:
	if connected == 0:
		_disconnecting[peer_id] = true
	_peer_events.append(Vector2i(peer_id, connected))


func _on_peer_connected(peer_id: int) -> void:
	if _peer != null and not _peers.has(peer_id):
		_peers.append(peer_id)
		peer_connected.emit(peer_id)


func _on_peer_disconnected(peer_id: int) -> void:
	_disconnecting.erase(peer_id)
	if _peer != null and _peers.has(peer_id):
		_peers.erase(peer_id)
		peer_disconnected.emit(peer_id)
