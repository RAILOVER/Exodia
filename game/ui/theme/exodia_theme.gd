extends RefCounted
class_name ExodiaTheme

const FONT_PATH := "res://assets/fonts/JetBrainsMono-Bold.ttf"
const THEME_PATH := "res://ui/theme/exodia_theme.tres"
const BONE := Color(0.886, 0.831, 0.706)
const GREY := Color(0.47, 0.455, 0.424)
const DIM := Color(0.28, 0.27, 0.25)
const RED := Color(0.784, 0.157, 0.141)
const SEL := Color(0.43, 0.078, 0.071)
const BLOOD_DARK := Color(0.24, 0.045, 0.045)
const PANEL_BG := Color(0.03, 0.03, 0.03, 0.92)
const SHADE_BG := Color(0.0, 0.0, 0.0, 0.84)
const TOXIC_GREEN := Color(0.29, 0.68, 0.35)
const REDUCED_FLICKER_META := &"exodia_reduced_flicker"


static func load_theme() -> Theme:
	return load(THEME_PATH) as Theme


static func panel_style(border_color := GREY, bg_color := PANEL_BG, border_width := 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.set_border_width_all(border_width)
	return style


static func button_style(bg_color: Color, border_color := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var style := panel_style(border_color, bg_color)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	return style


static func play_cue(node: Node, cue: String) -> void:
	if DisplayServer.get_name() == "headless" or not node.is_inside_tree():
		return
	var audio := node.get_tree().root.get_node_or_null("AudioDirector")
	if audio != null and audio.has_method("play_cue"):
		audio.call("play_cue", cue)


static func fade_in(control: CanvasItem, duration := 0.16) -> void:
	if not control.is_inside_tree() or DisplayServer.get_name() == "headless" \
			or control.get_tree().root.get_meta(REDUCED_FLICKER_META, false):
		return
	var target_alpha := control.modulate.a
	control.modulate.a = 0.0
	var tween := control.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(control, "modulate:a", target_alpha, duration)
