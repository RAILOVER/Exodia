extends Control

const MODES: Array[String] = [NetTransport.MODE_SOLO, NetTransport.MODE_ENET, NetTransport.MODE_STEAM]
const ACCENT: Color = Color("#e7ae79")
const MUTED: Color = Color("#b7a8a1")
const BACKGROUND: Color = Color("#141113")
const GATES = preload("res://gameplay/gates.tscn")

@onready var _session: CoopSession = $CoopSession

var _mode: OptionButton
var _name_input: LineEdit
var _public_host: LineEdit
var _port: SpinBox
var _address: LineEdit
var _code_input: LineEdit
var _share: LineEdit
var _status: Label
var _log: RichTextLabel
var _host_row: HBoxContainer
var _join_row: HBoxContainer
var _share_row: HBoxContainer
var _create: Button
var _join: Button
var _invite: Button
var _ready_button: Button
var _start: Button
var _load_camp: Button
var _leave: Button
var _roster: Array[Label] = []
var _join_key: String = ""
var _active_address: String = ""
var _reconnect_tokens: Dictionary = {}
var _lobby_panels: Array[Control] = []
var _game_view: Control


func _ready() -> void:
	_build_screen()
	_session.connected.connect(_on_connected)
	_session.connection_failed.connect(_on_connection_failed)
	_session.session_ended.connect(_on_session_ended)
	_session.lobby_updated.connect(_on_roster_updated)
	_session.state_updated.connect(_on_state_updated)
	_session.game_started.connect(_on_game_started)
	_session.event_received.connect(_on_event)
	_session.steam_invite_received.connect(_on_steam_invite)
	_on_mode_changed(0)
	var args: PackedStringArray = OS.get_cmdline_args() + OS.get_cmdline_user_args()
	var invite_argument: int = args.find("+connect_lobby")
	if invite_argument >= 0 and invite_argument + 1 < args.size():
		_mode.select(2)
		_on_mode_changed(2)
		_on_steam_invite(args[invite_argument + 1], 0)


func _build_screen() -> void:
	theme = _lobby_theme()
	var background: ColorRect = ColorRect.new()
	background.color = BACKGROUND
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	_lobby_panels.append(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var scroll: ScrollContainer = ScrollContainer.new()
	add_child(scroll)
	_lobby_panels.append(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var padding: MarginContainer = MarginContainer.new()
	for edge: String in ["left", "right", "top", "bottom"]:
		padding.add_theme_constant_override("margin_" + edge, 20)
	padding.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(padding)
	var center: CenterContainer = CenterContainer.new()
	padding.add_child(center)
	var layout: VBoxContainer = VBoxContainer.new()
	layout.custom_minimum_size.x = 720
	layout.add_theme_constant_override("separation", 10)
	center.add_child(layout)

	var heading: Label = _label(layout, "EXODIA // PARTY TERMINAL", ACCENT)
	heading.add_theme_font_size_override("font_size", 30)
	_label(layout, "Connect up to three players. Keep all three heroes alive.", MUTED)

	var identity: HBoxContainer = HBoxContainer.new()
	layout.add_child(identity)
	_mode = OptionButton.new()
	for title: String in ["Solo / offline", "Co-op ENet / itch.io", "Co-op Steam"]:
		_mode.add_item(title)
	identity.add_child(_mode)
	_mode.item_selected.connect(_on_mode_changed)
	_name_input = _line(identity, "Player name")
	_name_input.max_length = 32
	_name_input.text = "Player"

	_host_row = HBoxContainer.new()
	layout.add_child(_host_row)
	_label(_host_row, "Advertised host", MUTED)
	_public_host = _line(_host_row, "Public IP, LAN IP, or VPN name")
	_public_host.text = "127.0.0.1"
	_label(_host_row, "UDP port", MUTED)
	_port = SpinBox.new()
	_port.min_value = 1
	_port.max_value = 65535
	_port.value = NetProtocol.DEFAULT_PORT
	_host_row.add_child(_port)

	var actions: HBoxContainer = HBoxContainer.new()
	layout.add_child(actions)
	_create = _button(actions, "Create lobby", _on_create)
	_leave = _button(actions, "Leave", _session.leave_lobby)

	_join_row = HBoxContainer.new()
	layout.add_child(_join_row)
	_address = _line(_join_row, "")
	_address.text_submitted.connect(_on_join_entered)
	_code_input = _line(_join_row, "Separate code")
	_code_input.max_length = NetProtocol.CODE_LENGTH
	_code_input.size_flags_horizontal = Control.SIZE_FILL
	_join = _button(_join_row, "Join", _on_join)

	_share_row = HBoxContainer.new()
	layout.add_child(_share_row)
	_label(_share_row, "Invite address", MUTED)
	_share = _line(_share_row, "")
	_share.editable = false
	_button(_share_row, "Copy", _copy_address)

	layout.add_child(HSeparator.new())
	_label(layout, "PARTY // 3 HEROES", ACCENT)
	for slot: int in range(NetProtocol.MAX_PLAYERS):
		_roster.append(_label(layout, ""))
	var party_buttons: HBoxContainer = HBoxContainer.new()
	layout.add_child(party_buttons)
	_invite = _button(party_buttons, "Invite", _on_invite)
	_ready_button = _button(party_buttons, "Ready", _on_ready_pressed)
	_ready_button.toggle_mode = true
	_start = _button(party_buttons, "Start game", _session.start_game)
	_load_camp = _button(party_buttons, "Charger le dernier feu", _on_load_camp)

	layout.add_child(HSeparator.new())
	_status = _label(layout, "", ACCENT)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log = RichTextLabel.new()
	_log.custom_minimum_size.y = 100
	_log.scroll_following = true
	_log.add_theme_color_override("default_color", MUTED)
	layout.add_child(_log)


func _lobby_theme() -> Theme:
	var result: Theme = Theme.new()
	var monospace: SystemFont = SystemFont.new()
	monospace.font_names = PackedStringArray(["DejaVu Sans Mono", "Consolas", "Liberation Mono"])
	result.default_font = monospace
	result.default_font_size = 15
	for kind: String in ["Button", "OptionButton", "LineEdit"]:
		result.set_stylebox("normal", kind, _style(Color("#231c20"), Color("#54434b")))
		result.set_stylebox("focus", kind, _style(Color.TRANSPARENT, ACCENT))
		result.set_stylebox("disabled", kind, _style(Color("#1a1518"), Color("#342a30")))
		result.set_color("font_color", kind, Color("#efe2da"))
	for kind: String in ["Button", "OptionButton"]:
		result.set_stylebox("hover", kind, _style(Color("#382a2e"), ACCENT))
		result.set_stylebox("pressed", kind, _style(Color("#4b3437"), ACCENT))
	result.set_stylebox("read_only", "LineEdit", _style(Color("#231c20"), Color("#54434b")))
	return result


func _style(fill: Color, border: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.content_margin_left = 10.0
	box.content_margin_right = 10.0
	box.content_margin_top = 5.0
	box.content_margin_bottom = 5.0
	return box


func _label(parent: Container, value: String, color: Color = Color("#efe2da")) -> Label:
	var label: Label = Label.new()
	label.text = value
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _line(parent: Container, placeholder: String) -> LineEdit:
	var line: LineEdit = LineEdit.new()
	line.placeholder_text = placeholder
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(line)
	return line


func _button(parent: Container, title: String, callback: Callable) -> Button:
	var button: Button = Button.new()
	button.text = title
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _selected_mode() -> String:
	return MODES[_mode.selected]


func _on_mode_changed(index: int) -> void:
	_address.clear()
	_code_input.clear()
	match MODES[index]:
		NetTransport.MODE_SOLO:
			_write_status("SOLO // No network connection.")
		NetTransport.MODE_ENET:
			_address.placeholder_text = "CODE@host:port or host:port"
			_write_status("ENET // Use 127.0.0.1 for local testing; use a reachable host for remote guests.")
		NetTransport.MODE_STEAM:
			_address.placeholder_text = "Steam lobby ID"
			if not Engine.has_singleton("Steam"):
				_write_status("STEAM UNAVAILABLE // GodotSteam is not installed in this build.")
			else:
				var error: Error = _session.listen_for_steam_invites()
				if error == OK:
					_write_status("STEAM // Create or join a lobby, or accept a friend's invitation.")
				else:
					_show_error("Steam initialization", error)
	_refresh()


func _on_create() -> void:
	var mode: String = _selected_mode()
	var options: Dictionary = {}
	if mode == NetTransport.MODE_ENET:
		var host: String = _public_host.text.strip_edges()
		if host.is_empty() or host.contains("@") or host.contains(" "):
			_write_status("ERROR // Enter a valid advertised host without a port.")
			return
		if host.begins_with("[") and host.ends_with("]"):
			host = host.substr(1, host.length() - 2)
		if host.is_empty() or "/" in host or "[" in host or "]" in host or (":" in host and not host.is_valid_ip_address()):
			_write_status("ERROR // Enter the advertised host without a port.")
			return
		options = {"public_host": host, "port": int(_port.value), "enable_upnp": true}
	_join_key = ""
	_active_address = ""
	_write_status("Creating lobby…")
	_session.create_lobby(mode, _name_input.text, options)
	_refresh()


func _on_join_entered(_text: String) -> void:
	if not _join.disabled:
		_on_join()


func _on_join() -> void:
	var key: String
	var address: String = _address.text.strip_edges()
	var mode: String = _selected_mode()
	if mode == NetTransport.MODE_ENET:
		var fields: PackedStringArray = address.split("@", true, 1)
		var code: String = (fields[0] if fields.size() == 2 else _code_input.text).strip_edges().to_upper()
		var endpoint: String = fields[-1].strip_edges()
		if not NetProtocol.is_valid_lobby_code(code) or endpoint.is_empty() or endpoint.contains("@"):
			_write_status("ERROR // Enter CODE@host:port, or host:port plus its six-character code.")
			return
		address = "%s@%s" % [code, endpoint]
		key = mode + "/" + address.to_lower()
	elif mode == NetTransport.MODE_STEAM:
		if not address.is_valid_int() or address.to_int() <= 0:
			_write_status("ERROR // Enter a valid Steam lobby ID.")
			return
		key = mode + "/" + address
	else:
		return

	_join_key = key
	_active_address = address
	var token: String = str(_reconnect_tokens.get(key, ""))
	_write_status("Reconnecting…" if not token.is_empty() else "Joining lobby…")
	_session.join_lobby(mode, address, _name_input.text, token)
	_refresh()


func _on_connected() -> void:
	if not _join_key.is_empty():
		_reconnect_tokens[_join_key] = _session.player_token
	if _session.transport.is_host() and _selected_mode() != NetTransport.MODE_SOLO:
		_active_address = _session.transport.get_join_address()
	if _selected_mode() == NetTransport.MODE_ENET and not _active_address.is_empty():
		_write_status("CONNECTED // Salon code: " + _active_address.get_slice("@", 0))
		if _session.transport is ENetTransport and _session.transport.is_host():
			var enet: ENetTransport = _session.transport
			enet.upnp_finished.connect(_on_upnp_finished)
			_write_status("UPnP: checking the router; the entered address is available now.")
	else:
		_write_status("CONNECTED // Hero slot %d." % (_session.local_slot + 1))
	_refresh()


func _on_upnp_finished(message: String) -> void:
	_active_address = _session.transport.get_join_address()
	_write_status(message)
	_refresh()


func _on_connection_failed(error: Error) -> void:
	if not _session.connection_error_message.is_empty():
		_write_status("ERROR // " + _session.connection_error_message)
	elif error == ERR_UNAUTHORIZED and _reconnect_tokens.has(_join_key):
		_reconnect_tokens.erase(_join_key)
		_write_status("ERROR // Previous seat could not be reclaimed. Join again to request a free seat.")
	else:
		_show_error("Connection", error)
	_refresh()


func _on_session_ended() -> void:
	if is_instance_valid(_game_view):
		_game_view.hide()
		_game_view.queue_free()
		_game_view = null
		for panel: Control in _lobby_panels:
			panel.show()
	_write_status("DISCONNECTED // Session closed.")
	_refresh()


func _on_roster_updated(_players: Array[Dictionary]) -> void:
	_refresh()


func _on_state_updated(_state: Dictionary) -> void:
	_refresh()


func _on_game_started() -> void:
	_open_game_view.call_deferred()


func _on_load_camp() -> void:
	var error: Error = _session.load_last_campfire()
	if error == ERR_INVALID_DATA:
		_write_status("ERROR // Le dernier feu est introuvable ou sa sauvegarde est incompatible.")
	elif error != OK:
		_show_error("Charger le dernier feu", error)


func _open_game_view() -> void:
	if not _session.started or is_instance_valid(_game_view):
		return
	_game_view = GATES.instantiate()
	_game_view.bind_coop(_session)
	for panel: Control in _lobby_panels:
		panel.hide()
	add_child(_game_view)


func _on_event(event: Dictionary) -> void:
	match event["type"]:
		NetProtocol.PLAYER_DISCONNECTED:
			_write_status("The host is controlling hero %d." % (int(event["slot"]) + 1))
		NetProtocol.PLAYER_RECONNECTED:
			_write_status("Hero %d returned to player control." % (int(event["slot"]) + 1))


func _on_invite() -> void:
	if _selected_mode() == NetTransport.MODE_ENET:
		_copy_address()
	elif _session.transport != null:
		var error: Error = _session.transport.invite_friend()
		if error == OK:
			_write_status("STEAM // Opened the friends invitation overlay.")
		else:
			_show_error("Steam invitation", error)


func _on_steam_invite(lobby_id: String, _friend_id: int) -> void:
	if _selected_mode() == NetTransport.MODE_STEAM:
		if _session.transport == null:
			_address.text = lobby_id
			_write_status("STEAM INVITE // Lobby ID received. Select Join to accept.")
		else:
			_write_status("STEAM INVITE // Leave the current lobby before joining %s." % lobby_id)


func _copy_address() -> void:
	if not _active_address.is_empty():
		DisplayServer.clipboard_set(_active_address)
		_write_status("Invite address copied.")


func _on_ready_pressed() -> void:
	_session.set_ready(_ready_button.button_pressed)


func _refresh() -> void:
	var occupied: bool = _session.transport != null
	var online: bool = occupied and _session.local_slot >= 0
	var mode: String = _selected_mode()
	var is_host: bool = online and _session.transport.is_host()
	var is_enet: bool = mode == NetTransport.MODE_ENET
	var is_solo: bool = mode == NetTransport.MODE_SOLO
	var available: bool = mode != NetTransport.MODE_STEAM or Engine.has_singleton("Steam")
	_mode.disabled = occupied
	_name_input.editable = not occupied
	_host_row.visible = is_enet and not occupied
	_create.text = "Create solo party" if is_solo else "Create lobby"
	_create.disabled = occupied or not available
	_leave.disabled = not occupied
	_join_row.visible = not is_solo and not occupied
	_code_input.visible = is_enet
	_join.disabled = occupied or not available
	_share_row.visible = online and not is_solo and not _active_address.is_empty()
	_share.text = _active_address if _share_row.visible else ""
	_invite.disabled = not online or is_solo
	_ready_button.disabled = not online or _session.started
	var leader: int = int(_session.state.get("leader", 0))
	var local_ready: bool = false
	var all_ready: bool = online
	for slot: int in range(NetProtocol.MAX_PLAYERS):
		var seat: Dictionary = _session.players[slot] if slot < _session.players.size() else {}
		var connected: bool = bool(seat.get("online", false))
		var pending: bool = bool(seat.get("pending", false))
		var ready: bool = bool(seat.get("ready", false))
		var role: String = "Leader" if slot == leader else "Follower"
		var player_name: String = str(seat.get("name", "")) if connected else "-"
		var control: String = "Human" if connected and not pending else "Host"
		if is_solo and online:
			control = "Human"
			player_name = _name_input.text if slot == 0 else "(shared control)"
		var readiness: String = "Pending" if pending else ("Ready" if ready else ("Not ready" if connected else "-"))
		_roster[slot].text = "[%d]  %-8s  %-5s  %-11s  %s" % [slot + 1, role, control, readiness, player_name]
		if connected and not ready:
			all_ready = false
		if slot == _session.local_slot:
			local_ready = ready
	_ready_button.set_pressed_no_signal(local_ready)
	_start.disabled = not is_host or not all_ready or _session.started
	_load_camp.visible = is_enet and is_host and not _session.started and _session.has_camp_save()
	_load_camp.disabled = _start.disabled


func _show_error(operation: String, error: Error) -> void:
	_write_status("ERROR // %s: %s" % [operation, error_string(error)])


func _write_status(message: String) -> void:
	_status.text = message
	_log.add_text(message + "\n")
