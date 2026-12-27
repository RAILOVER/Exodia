extends Control

const LoadingScreen = preload("res://ui/loading/loading_screen.gd")
const Settings = preload("res://ui/menus/settings_store.gd")
const Hud = preload("res://ui/hud_icons.gd")
const UpnpStatus = ENetTransport.PortMapping.Status
const MODES: Array[String] = [NetTransport.MODE_SOLO, NetTransport.MODE_ENET, NetTransport.MODE_STEAM]
const ACCENT: Color = Hud.BONE
const MUTED: Color = Hud.GREY
const ACTIVE: Color = Color("#a8cf66")
const BACKGROUND: Color = Color("#141113")
const GATES = preload("res://gameplay/gates.tscn")

@onready var _session: CoopSession = $CoopSession

var _mode: OptionButton
var _name_input: LineEdit
var _public_host: LineEdit
var _port: SpinBox
var _address: LineEdit
var _share: LineEdit
var _copy: Button
var _copy_feedback: Timer
var _upnp_badge: Label
var _status: Label
var _party: VBoxContainer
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
	Settings.ensure_menu_gamepad_bindings()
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
	_mode.grab_focus()


func _build_screen() -> void:
	theme = _lobby_theme()
	var background: ColorRect = ColorRect.new()
	background.color = BACKGROUND
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	_lobby_panels.append(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.follow_focus = true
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

	var heading: Label = _label(layout, "SALON DE LA CORDÉE", ACCENT)
	heading.add_theme_font_size_override("font_size", 30)

	var identity: HBoxContainer = HBoxContainer.new()
	layout.add_child(identity)
	_mode = OptionButton.new()
	for title: String in ["Solo / hors ligne", "Co-op ENet / itch.io", "Co-op Steam"]:
		_mode.add_item(title)
	identity.add_child(_mode)
	_mode.item_selected.connect(_on_mode_changed)
	_name_input = _line(identity, "Nom du joueur")
	_name_input.max_length = 32
	_name_input.text = "Joueur"

	_host_row = HBoxContainer.new()
	layout.add_child(_host_row)
	_label(_host_row, "Hôte")
	_public_host = _line(_host_row, "IP publique, IP locale ou nom VPN")
	_public_host.text = "127.0.0.1"
	_label(_host_row, "UDP")
	_port = SpinBox.new()
	_port.min_value = 1
	_port.max_value = 65535
	_port.value = NetProtocol.DEFAULT_PORT
	_host_row.add_child(_port)

	_create = _button(identity, "Créer", _on_create)
	_leave = _button(identity, "Quitter", _session.leave_lobby)
	_button(identity, "Titre", _return_to_title)

	_join_row = HBoxContainer.new()
	layout.add_child(_join_row)
	_address = _line(_join_row, "")
	_address.text_submitted.connect(_on_join_entered)
	_join = _button(_join_row, "Rejoindre", _on_join)

	_share_row = HBoxContainer.new()
	layout.add_child(_share_row)
	_share = _line(_share_row, "")
	_share.editable = false
	_share.tooltip_text = "Invitation"
	_copy = _button(_share_row, "Copier", _copy_address)
	_copy.custom_minimum_size.x = 104
	_copy_feedback = Timer.new()
	_copy_feedback.one_shot = true
	_copy_feedback.wait_time = 1.4
	_copy_feedback.timeout.connect(_reset_copy_feedback)
	add_child(_copy_feedback)
	_upnp_badge = _label(_share_row, "")
	_upnp_badge.custom_minimum_size.x = 36
	_upnp_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_upnp_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_upnp_badge.mouse_filter = Control.MOUSE_FILTER_STOP

	_party = VBoxContainer.new()
	layout.add_child(_party)
	_party.add_child(HSeparator.new())
	for slot: int in range(NetProtocol.MAX_PLAYERS):
		_roster.append(_label(_party, ""))
	var party_buttons: HBoxContainer = HBoxContainer.new()
	_party.add_child(party_buttons)
	_invite = _button(party_buttons, "Inviter", _on_invite)
	_ready_button = _button(party_buttons, "Prêt", _on_ready_pressed)
	_ready_button.toggle_mode = true
	_start = _button(party_buttons, "Jouer", _session.start_game)
	_load_camp = _button(party_buttons, "Charger", _on_load_camp)

	_status = _label(layout, "", ACCENT)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _lobby_theme() -> Theme:
	var result := ExodiaTheme.load_theme().duplicate() as Theme
	result.default_font_size = 15
	for kind: String in ["Button", "OptionButton", "LineEdit"]:
		result.set_stylebox("normal", kind, _style(Color("#231c20"), Color("#54434b")))
		result.set_stylebox("focus", kind, _style(Color.TRANSPARENT, ACCENT))
		result.set_stylebox("disabled", kind, _style(Color("#1a1518"), Color("#342a30")))
		result.set_color("font_color", kind, ACCENT)
	result.set_color("font_uneditable_color", "LineEdit", ACCENT)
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


func _label(parent: Container, value: String, color: Color = ACCENT) -> Label:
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
	Hud.button(button, {"Créer": "map", "Quitter": "quit", "Rejoindre": "interpose", "Inviter": "talk",
		"Prêt": "guard", "Jouer": "attack", "Charger": "save", "Copier": "journal"}.get(title, "item"), title, 24)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _selected_mode() -> String:
	return MODES[_mode.selected]


func _on_mode_changed(index: int) -> void:
	_address.clear()
	_write_status("")
	match MODES[index]:
		NetTransport.MODE_ENET:
			_address.placeholder_text = "CODE@hôte:port"
		NetTransport.MODE_STEAM:
			_address.placeholder_text = "Identifiant du salon Steam"
			if not Engine.has_singleton("Steam"):
				_write_status("GodotSteam absent.", true)
			else:
				var error: Error = _session.listen_for_steam_invites()
				if error != OK:
					_show_error("Initialisation de Steam", error)
	_refresh()


func _on_create() -> void:
	var mode: String = _selected_mode()
	var options: Dictionary = {}
	if mode == NetTransport.MODE_ENET:
		var host: String = _public_host.text.strip_edges()
		if host.is_empty() or host.contains("@") or host.contains(" "):
			_write_status("Adresse d’hôte invalide.", true)
			return
		if host.begins_with("[") and host.ends_with("]"):
			host = host.substr(1, host.length() - 2)
		if host.is_empty() or "/" in host or "[" in host or "]" in host or (":" in host and not host.is_valid_ip_address()):
			_write_status("Adresse d’hôte invalide.", true)
			return
		options = {"public_host": host, "port": int(_port.value), "enable_upnp": true}
	_join_key = ""
	_active_address = ""
	_write_status("Création du salon…")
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
		var code: String = fields[0].strip_edges().to_upper()
		var endpoint: String = fields[-1].strip_edges()
		if fields.size() != 2 or not NetProtocol.is_valid_lobby_code(code) or endpoint.is_empty() or endpoint.contains("@"):
			_write_status("Invitation invalide : CODE@hôte:port.", true)
			return
		address = "%s@%s" % [code, endpoint]
		key = mode + "/" + address.to_lower()
	elif mode == NetTransport.MODE_STEAM:
		if not address.is_valid_int() or address.to_int() <= 0:
			_write_status("Identifiant Steam invalide.", true)
			return
		key = mode + "/" + address
	else:
		return

	_join_key = key
	if mode == NetTransport.MODE_STEAM:
		_active_address = address
	var token: String = str(_reconnect_tokens.get(key, ""))
	_write_status("Reconnexion…" if not token.is_empty() else "Connexion au salon…")
	_session.join_lobby(mode, address, _name_input.text, token)
	_refresh()


func _on_connected() -> void:
	if not _join_key.is_empty():
		_reconnect_tokens[_join_key] = _session.player_token
	if _session.transport.is_host() and _selected_mode() != NetTransport.MODE_SOLO:
		_active_address = _session.transport.get_join_address()
		if _session.transport is ENetTransport:
			_session.transport.upnp_finished.connect(_on_upnp_finished)
	_write_status("")
	_refresh()


func _on_upnp_finished(_message: String) -> void:
	_active_address = _session.transport.get_join_address()
	_reset_copy_feedback()
	_refresh()


func _on_connection_failed(error: Error) -> void:
	if not _session.connection_error_message.is_empty():
		_write_status(_session.connection_error_message, true)
	elif error == ERR_UNAUTHORIZED and _reconnect_tokens.has(_join_key):
		_reconnect_tokens.erase(_join_key)
		_write_status("Reprise refusée. Rejoignez à nouveau le salon.", true)
	else:
		_show_error("Connexion", error)
	_refresh()


func _on_session_ended() -> void:
	_active_address = ""
	_reset_copy_feedback()
	if is_instance_valid(_game_view):
		_game_view.hide()
		_game_view.queue_free()
		_game_view = null
		for panel: Control in _lobby_panels:
			panel.show()
		LoadingScreen.flash(get_tree())
		_mode.grab_focus()
	_write_status("Salon fermé.")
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
		_write_status("Sauvegarde introuvable ou incompatible.", true)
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
	LoadingScreen.flash(get_tree())


func _on_event(event: Dictionary) -> void:
	match event["type"]:
		NetProtocol.PLAYER_DISCONNECTED:
			_write_status("L’hôte contrôle l’envoyé %d." % (int(event["slot"]) + 1))
		NetProtocol.PLAYER_RECONNECTED:
			_write_status("Le joueur a repris le contrôle de l’envoyé %d." % (int(event["slot"]) + 1))


func _on_invite() -> void:
	if _session.transport != null:
		var error: Error = _session.transport.invite_friend()
		if error != OK:
			_show_error("Invitation Steam", error)


func _on_steam_invite(lobby_id: String, _friend_id: int) -> void:
	if _selected_mode() == NetTransport.MODE_STEAM:
		if _session.transport == null:
			_address.text = lobby_id
			_write_status("Invitation Steam reçue.")
		else:
			_write_status("Quittez le salon pour rejoindre %s." % lobby_id)


func _copy_address() -> void:
	if not _active_address.is_empty():
		DisplayServer.clipboard_set(_active_address)
		_copy.text = "Copié"
		_copy_feedback.start()


func _reset_copy_feedback() -> void:
	_copy_feedback.stop()
	_copy.text = "Copier"


func _render_upnp(status: ENetTransport.PortMapping.Status) -> void:
	var color: Color = MUTED
	match status:
		UpnpStatus.CHECKING:
			color = ACCENT
			_upnp_badge.text = "…"
			_upnp_badge.tooltip_text = "UPnP : vérification du routeur"
		UpnpStatus.MAPPED:
			color = ACTIVE
			_upnp_badge.text = "+"
			_upnp_badge.tooltip_text = "UPnP : port mappé ; accès Internet non vérifié"
		UpnpStatus.MAPPED_NO_PUBLIC_IP:
			color = ACTIVE
			_upnp_badge.text = "!"
			_upnp_badge.tooltip_text = "UPnP : port mappé, sans IPv4 publique"
		UpnpStatus.UNAVAILABLE:
			color = Hud.RED
			_upnp_badge.text = "×"
			_upnp_badge.tooltip_text = "UPnP : indisponible ; utilisez l’adresse saisie"
		_:
			_upnp_badge.text = "–"
			_upnp_badge.tooltip_text = "UPnP : inactif"
	_upnp_badge.add_theme_color_override("font_color", color)
	_upnp_badge.add_theme_stylebox_override("normal", _style(Color("#231c20"), color))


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
	_create.tooltip_text = "Créer une cordée solo" if is_solo else "Créer un salon"
	_create.visible = not occupied
	_create.disabled = occupied or not available
	_leave.visible = occupied
	_join_row.visible = not is_solo and not occupied
	_join.disabled = occupied or not available
	_share_row.visible = online and (is_enet and is_host or mode == NetTransport.MODE_STEAM) and not _active_address.is_empty()
	_share.text = _active_address if _share_row.visible else ""
	_upnp_badge.visible = _share_row.visible and is_enet
	if _upnp_badge.visible:
		_render_upnp(_session.transport.get_upnp_status())
	_party.visible = online
	_invite.visible = online and mode == NetTransport.MODE_STEAM
	_ready_button.disabled = not online or _session.started
	var leader: int = int(_session.state.get("leader", 0))
	var local_ready: bool = false
	var all_ready: bool = online
	for slot: int in range(NetProtocol.MAX_PLAYERS):
		var seat: Dictionary = _session.players[slot] if slot < _session.players.size() else {}
		var connected: bool = bool(seat.get("online", false))
		var pending: bool = bool(seat.get("pending", false))
		var ready: bool = bool(seat.get("ready", false))
		var player_name: String = str(seat.get("name", "")) if connected else "—"
		if is_solo and online:
			player_name = _name_input.text if slot == 0 else "Contrôle partagé"
		var detail: String = " · Meneur" if slot == leader else ""
		if not is_solo and connected:
			detail += " · En attente" if pending else (" · Prêt" if ready else " · Pas prêt")
		_roster[slot].text = "[%d]  %s%s" % [slot + 1, player_name, detail]
		_roster[slot].add_theme_color_override("font_color", ACCENT if connected or is_solo else MUTED)
		if connected and not ready:
			all_ready = false
		if slot == _session.local_slot:
			local_ready = ready
	_ready_button.set_pressed_no_signal(local_ready)
	_start.visible = is_host
	_start.disabled = not is_host or not all_ready or _session.started
	_load_camp.visible = is_enet and is_host and not _session.started and _session.has_camp_save()
	_load_camp.disabled = _start.disabled
	var focused := get_viewport().gui_get_focus_owner()
	if not is_instance_valid(_game_view) and (focused == null or not focused.is_visible_in_tree() \
			or (focused is BaseButton and focused.disabled)):
		(_ready_button if online else _mode).grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(_game_view) and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_return_to_title()


func _return_to_title() -> void:
	_session.leave_lobby()
	LoadingScreen.change_scene(get_tree(), "res://ui/title/title_screen.tscn")


func _show_error(operation: String, error: Error) -> void:
	_write_status("%s : %s" % [operation, error_string(error)], true)


func _write_status(message: String, is_error: bool = false) -> void:
	_status.text = message
	_status.visible = not message.is_empty()
	_status.add_theme_color_override("font_color", Hud.RED if is_error else ACCENT)
