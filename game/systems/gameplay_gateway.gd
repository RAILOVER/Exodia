extends RefCounted

const Session = preload("res://systems/session.gd")

var _session: Session

func _init(session: Session) -> void:
	_session = session

func apply_command(slot: int, command: Dictionary) -> Dictionary:
	if slot < 0 or slot >= 3 or command.get("type") == "start":
		return {"accepted": false}
	var request: Dictionary = command.duplicate(true)
	request.actor = request.get("actor", slot)
	if not _session.dispatch(request, slot):
		return {"accepted": false}
	return {"accepted": true, "revision": int(request.revision) + 1}

func snapshot(viewer_slot: int, see_all: bool = false) -> Dictionary:
	return _session.snapshot() if see_all else _session.view_for(viewer_slot)

func event_view(event: Dictionary, viewer_slot: int, see_all: bool = false) -> Dictionary:
	if not see_all and event.has("visible_to") and viewer_slot not in event.visible_to:
		return {}
	var view: Dictionary = event.duplicate(true)
	view.erase("visible_to")
	return view
