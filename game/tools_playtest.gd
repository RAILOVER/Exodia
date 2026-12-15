extends SceneTree
## Test de jouabilite end-to-end : pilote une vraie Session et le vrai ecran de
## combat par clics simules sur les boutons (comme un joueur a la souris), de
## la creation des trois envoyes jusqu'a l'issue du combat de la Sentinelle.
## Verifie que chaque clic produit une commande acceptee (revision qui avance),
## que le combat se termine et que la partie continue ensuite.
## Usage (fenetre) : godot --path game --script res://tools_playtest.gd

const Session = preload("res://systems/session.gd")
const BattleScreen = preload("res://ui/battle_screen.gd")

var _session: Session
var _catalog: Dictionary
var _screen: Control
var _failures: Array[String] = []
var _clicks := 0


func _initialize() -> void:
	root.size = Vector2i(920, 790)
	_session = Session.new(true, 39)
	_session._save_path = ""
	_catalog = _session.catalog()
	for slot in range(3):
		var sheet: Dictionary = _catalog.characters.presets[slot].duplicate(true)
		sheet.bond = (slot + 1) % 3
		_session.dispatch({"type": "create", "actor": slot, "revision": _session.snapshot().revision, "sheet": sheet})
	_session.dispatch({"type": "start", "actor": 0, "revision": _session.snapshot().revision})
	# marche vers le contact, comme un joueur qui choisit « nord » a chaque pas
	for step in range(30):
		var snap: Dictionary = _session.snapshot()
		if snap.mode == "combat":
			break
		_session.dispatch({"type": "move", "actor": snap.leader, "revision": snap.revision, "option": "north"})
	_viewport_setup()
	# la suite en coroutine : l'ecran a besoin d'une frame pour son _ready
	_run.call_deferred()


func _run() -> void:
	await process_frame
	await process_frame
	_play_combat()
	_report()
	quit()


func _viewport_setup() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1842, 1580)
	root.add_child(viewport)
	_screen = BattleScreen.new()
	viewport.add_child(_screen)
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.size = Vector2(1842, 1580)
	# meme branchement que gates.gd : le signal de l'ecran part en dispatch
	_screen.command_requested.connect(_on_command)


func _on_command(kind: String, actor: int, fields: Dictionary) -> void:
	var command: Dictionary = fields.duplicate(true)
	command.merge({"type": kind, "actor": actor, "revision": _session.snapshot().revision}, true)
	var before: int = int(_session.snapshot().revision)
	var accepted: bool = _session.dispatch(command)
	if not accepted:
		_failures.append("commande refusee : %s acteur %d champs %s" % [kind, actor, str(fields)])
	elif int(_session.snapshot().revision) == before:
		_failures.append("commande acceptee mais revision figee : %s" % str(fields))


func _click_cmd(label: String) -> bool:
	for row: Dictionary in _screen._cmd_rows:
		if row.entry.label == label:
			row.button.pressed.emit()
			_clicks += 1
			return true
	return false


func _click_target_zone(zone: String) -> bool:
	for row: Dictionary in _screen._target_rows:
		if row.entry.get("zone", "") == zone:
			row.button.pressed.emit()
			_clicks += 1
			return true
	return false


func _click_target_label(label: String) -> bool:
	for row: Dictionary in _screen._target_rows:
		if row.entry.get("label", "") == label:
			row.button.pressed.emit()
			_clicks += 1
			return true
	return false


func _play_combat() -> void:
	var snap: Dictionary = _session.snapshot()
	if snap.mode != "combat":
		_failures.append("jamais entre en combat en marchant nord (mode=%s)" % snap.mode)
		return
	print("entree en combat : ", snap.context.id)
	var rounds := 0
	for iteration in range(80):
		snap = _session.snapshot()
		if snap.mode != "combat":
			break
		_screen.show_snapshot(snap, _catalog)
		# pas de frames necessaires : menu, ciblage et dispatch sont synchrones
		var actor: int = int(snap.context.order[snap.context.index])
		var hero: Dictionary = snap.party[actor]
		rounds += 1
		if hero.hp <= 0:
			# un envoye a terre ne joue pas ; le systeme doit sauter son tour —
			# si on boucle ici, c'est un blocage de jouabilite
			_failures.append("tour d'un envoye a terre (blocage)")
			break
		if hero.rank == "back":
			# comme un joueur prudent : on avance d'abord (Garde > Changer de rang)
			if not _click_cmd("Garde"):
				_failures.append("entree de menu Garde introuvable")
				break
			if not _click_target_label("Changer de rang"):
				if not _click_target_label("Se protéger"):
					_failures.append("options de Garde introuvables")
					break
		else:
			if not _click_cmd("Attaquer"):
				_failures.append("entree de menu Attaquer introuvable")
				break
			if not _click_target_zone("torso"):
				_failures.append("zone torse introuvable dans le panneau cible")
				break
	snap = _session.snapshot()
	print("combat termine apres ~%d actions de heros, mode final : %s" % [rounds, snap.mode])
	if snap.mode == "combat":
		_failures.append("combat interminable (80 iterations)")
	elif snap.mode == "defeat":
		print("defaite des trois — issue possible, flux verifie")
	else:
		print("victoire ou suite : mode ", snap.mode)
		# la partie doit pouvoir continuer : un pas supplementaire est accepte
		if snap.mode == "map":
			var before: int = int(snap.revision)
			_session.dispatch({"type": "move", "actor": snap.leader, "revision": snap.revision, "option": "north"})
			if int(_session.snapshot().revision) == before:
				_failures.append("deplacement refuse apres le combat")


func _report() -> void:
	print("clics simules : ", _clicks)
	if _failures.is_empty():
		print("PLAYTEST OK — creation, marche, combat cliquable et issue de combat verifies")
	else:
		print("PLAYTEST ECHECS :")
		for failure in _failures:
			print("  - ", failure)
