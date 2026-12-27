extends RefCounted


static func restore(scope: Control, preferred_index := 0) -> void:
	if not scope.is_visible_in_tree():
		return
	var focused := scope.get_viewport().gui_get_focus_owner()
	if focused != null and (focused == scope or not scope.is_ancestor_of(focused)):
		return
	var controls: Array[Control] = []
	for node: Node in scope.find_children("*", "Control", true, false):
		var control := node as Control
		if control.is_visible_in_tree() and control.focus_mode == Control.FOCUS_ALL \
				and not (control is BaseButton and control.disabled):
			controls.append(control)
	if focused not in controls and not controls.is_empty():
		controls[clampi(preferred_index, 0, controls.size() - 1)].grab_focus()
