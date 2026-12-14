class_name NetProtocol
extends RefCounted

const VERSION: int = 3
const MAX_PLAYERS: int = 3
const HOST_PEER_ID: int = 1
const DEFAULT_PORT: int = 7777
const MAX_PACKET_BYTES: int = 16384
const CODE_LENGTH: int = 6
const CODE_ALPHABET: String = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

const GAMEPLAY_COMMAND: String = "gameplay_command"
const STATE_SNAPSHOT: String = "state_snapshot"
const LOBBY_STATE: String = "lobby_state"
const PLAYER_READY: String = "player_ready"
const START_GAME: String = "start_game"
const HELLO: String = "hello"
const WELCOME: String = "welcome"
const JOIN_REJECTED: String = "join_rejected"
const HEARTBEAT: String = "heartbeat"
const PLAYER_DISCONNECTED: String = "player_disconnected"
const PLAYER_RECONNECTED: String = "player_reconnected"


static func generate_lobby_code() -> String:
	var code: String = ""
	for value: int in Crypto.new().generate_random_bytes(CODE_LENGTH):
		code += CODE_ALPHABET[value % CODE_ALPHABET.length()]
	return code


static func is_valid_lobby_code(code: String) -> bool:
	if code.length() != CODE_LENGTH:
		return false
	for index: int in range(code.length()):
		if not CODE_ALPHABET.contains(code[index]):
			return false
	return true


static func decode_packet(packet: PackedByteArray) -> Dictionary:
	if packet.is_empty() or packet.size() > MAX_PACKET_BYTES:
		return {}
	var decoded: Variant = bytes_to_var(packet)
	if decoded is Dictionary and decoded.get("type") is String:
		return decoded
	return {}
