class_name NetProtocol
extends RefCounted

const VERSION: int = 1
const MAX_PLAYERS: int = 3
const HOST_PEER_ID: int = 1
const DEFAULT_PORT: int = 7777
const TETHER_RADIUS: int = 8
const HOVER_RATE_LIMIT_HZ: float = 10.0
const MAX_PACKET_BYTES: int = 16384
const CODE_LENGTH: int = 6
const CODE_ALPHABET: String = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

const REQUEST_MOVE: String = "request_move"
const REQUEST_ACTION: String = "request_action"
const REQUEST_INTERACT: String = "request_interact"
const REQUEST_PASS_LEADER: String = "request_pass_leader"
const REQUEST_LEADER: String = "request_leader"
const VOTE: String = "vote"
const CALLOUT_HOVER: String = "callout_hover"
const CALLOUT_CHOOSE: String = "callout_choose"
const CALLOUT_ADVICE: String = "callout_advice"
const CALLOUT_WHISPER_BONUS: String = "callout_whisper_bonus"
const CALLOUT_RESTRAINT: String = "callout_restraint"
const CALLOUT_INTERPOSE: String = "callout_interpose"
const PING: String = "ping"
const STATE_SNAPSHOT: String = "state_snapshot"
const LEADER_CHANGED: String = "leader_changed"
const CALLOUT_STARTED: String = "callout_started"
const CALLOUT_NODE: String = "callout_node"
const DICE_ROLLED: String = "dice_rolled"
const CALLOUT_ENDED: String = "callout_ended"
const TURN_STARTED: String = "turn_started"
const ACTION_RESOLVED: String = "action_resolved"
const COMBAT_ENDED: String = "combat_ended"
const PARTY_DEFEATED: String = "party_defeated"
const LOBBY_STATE: String = "lobby_state"
const PLAYER_READY: String = "player_ready"
const START_GAME: String = "start_game"
const HELLO: String = "hello"
const WELCOME: String = "welcome"
const JOIN_REJECTED: String = "join_rejected"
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
