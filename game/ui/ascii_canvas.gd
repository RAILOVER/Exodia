class_name AsciiCanvas
extends Control

signal resized_grid

const FONT_PATH := "res://assets/fonts/JetBrainsMono-Bold.ttf"
const FRAME_COLOR := Color(0.45, 0.45, 0.48)
const TEXT_COLOR := Color(0.82, 0.82, 0.82)
const DIM_COLOR := Color(0.45, 0.45, 0.45)
const SELECTION_COLOR := Color.WHITE
const DANGER_COLOR := Color(0.9, 0.12, 0.08)

var grid_size := Vector2i.ZERO
var cell_px := 16.0

var _view: AsciiView
var _font: Font
var _characters := PackedStringArray()
var _colors := PackedColorArray()
var _solid := PackedByteArray()
var _runs: Array[Dictionary] = []
var _run_solid := PackedByteArray()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = load(FONT_PATH)


func bind(view: AsciiView) -> void:
	if _view and _view.grid_changed.is_connected(_on_grid_changed):
		_view.grid_changed.disconnect(_on_grid_changed)
	_view = view
	if not _view.grid_changed.is_connected(_on_grid_changed):
		_view.grid_changed.connect(_on_grid_changed)
	_on_grid_changed(_view.grid_size, _view.cell_px)


func clear() -> void:
	_runs.clear()
	_reset_buffer()
	queue_redraw()


func text_cells(value: String) -> int:
	if _font == null or cell_px <= 0.0 or value.is_empty():
		return 0
	var font_size := maxi(1, int(cell_px * 0.82))
	var advance := _font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	return ceili(advance / cell_px)


func text(col: int, row: int, value: String, color: Color) -> int:
	_remove_run_at(col, row)
	var clipped := _clip_text(col, row, value)
	var clipped_text: String = clipped.text
	if clipped_text.is_empty():
		_rebuild_run_solids()
		queue_redraw()
		return 0
	var draw_col: int = clipped.col
	var cells_used := text_cells(clipped_text)
	_runs.append({
		"origin_col": col,
		"origin_row": row,
		"col": draw_col,
		"row": row,
		"text": clipped_text,
		"color": color,
		"cells": cells_used,
	})
	_rebuild_run_solids()
	queue_redraw()
	return cells_used


func put(col: int, row: int, text: String, color: Color) -> void:
	for offset in text.length():
		_set_cell(col + offset, row, text.substr(offset, 1), color)
	queue_redraw()


func box(rect: Rect2i, color: Color, title := "") -> void:
	if rect.size.x <= 0 or rect.size.y <= 0:
		return
	var retained_runs: Array[Dictionary] = []
	for run in _runs:
		var start := Vector2i(int(run.origin_col), int(run.origin_row))
		if not rect.has_point(start):
			retained_runs.append(run)
	_runs = retained_runs
	_rebuild_run_solids()
	for row in range(rect.position.y, rect.end.y):
		for col in range(rect.position.x, rect.end.x):
			_set_cell(col, row, " ", color, true)
	if rect.size.x == 1 or rect.size.y == 1:
		for col in range(rect.position.x, rect.end.x):
			_set_cell(col, rect.position.y, "+", color, true)
	else:
		_set_cell(rect.position.x, rect.position.y, "+", color, true)
		_set_cell(rect.end.x - 1, rect.position.y, "+", color, true)
		_set_cell(rect.position.x, rect.end.y - 1, "+", color, true)
		_set_cell(rect.end.x - 1, rect.end.y - 1, "+", color, true)
		for col in range(rect.position.x + 1, rect.end.x - 1):
			_set_cell(col, rect.position.y, "-", color, true)
			_set_cell(col, rect.end.y - 1, "-", color, true)
		for row in range(rect.position.y + 1, rect.end.y - 1):
			_set_cell(rect.position.x, row, "|", color, true)
			_set_cell(rect.end.x - 1, row, "|", color, true)
	if not title.is_empty() and rect.size.x > 2:
		var heading := ("- " + title + " -").substr(0, rect.size.x - 2)
		var title_col := rect.position.x + 1
		var cells_used := text(title_col, rect.position.y, heading, color)
		for offset in cells_used:
			_set_cell(title_col + offset, rect.position.y, " ", color, true)
	queue_redraw()


func bar(
	col: int,
	row: int,
	width: int,
	value: int,
	maximum: int,
	color: Color,
	empty_color: Color
) -> void:
	if width <= 0:
		return
	_set_cell(col, row, "[", color)
	if width > 1:
		var inner_width := width - 2
		var filled := 0
		if maximum > 0:
			filled = clampi(roundi(inner_width * value / float(maximum)), 0, inner_width)
		for index in inner_width:
			_set_cell(
				col + index + 1,
				row,
				"#" if index < filled else ".",
				color if index < filled else empty_color
			)
		_set_cell(col + width - 1, row, "]", color)
	queue_redraw()


func _on_grid_changed(new_size: Vector2i, new_cell_px: float) -> void:
	grid_size = new_size
	cell_px = new_cell_px
	_runs.clear()
	_reset_buffer()
	queue_redraw()
	resized_grid.emit()


func _reset_buffer() -> void:
	var count := maxi(grid_size.x * grid_size.y, 0)
	_characters.resize(count)
	_colors.resize(count)
	_solid.resize(count)
	_run_solid.resize(count)
	for index in count:
		_characters[index] = " "
		_colors[index] = TEXT_COLOR
		_solid[index] = 0
		_run_solid[index] = 0


func _remove_run_at(col: int, row: int) -> void:
	var retained_runs: Array[Dictionary] = []
	for run in _runs:
		if int(run.origin_col) == col and int(run.origin_row) == row:
			continue
		retained_runs.append(run)
	_runs = retained_runs


func _clip_text(col: int, row: int, value: String) -> Dictionary:
	var result := {"text": "", "col": 0}
	if (
		_font == null
		or cell_px <= 0.0
		or row < 0
		or row >= grid_size.y
		or col >= grid_size.x
		or value.is_empty()
	):
		return result
	var draw_col := maxi(col, 0)
	var left_clip := maxi(-col, 0) * cell_px
	var available_width := (grid_size.x - draw_col) * cell_px
	var font_size := maxi(1, int(cell_px * 0.82))
	var offset := 0
	var skipped_width := 0.0
	while offset < value.length():
		var character := value.substr(offset, 1)
		var character_width := _font.get_string_size(
			character,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size
		).x
		if skipped_width + character_width > left_clip:
			break
		skipped_width += character_width
		offset += 1
	var visible_text := ""
	var visible_width := 0.0
	while offset < value.length():
		var character := value.substr(offset, 1)
		var character_width := _font.get_string_size(
			character,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size
		).x
		if visible_width + character_width > available_width:
			break
		visible_text += character
		visible_width += character_width
		offset += 1
	result.text = visible_text
	result.col = draw_col
	return result


func _rebuild_run_solids() -> void:
	for index in _run_solid.size():
		_run_solid[index] = 0
	for run in _runs:
		var col := int(run.col)
		var row := int(run.row)
		var cells := int(run.cells)
		for offset in cells:
			var cell_col := col + offset
			if cell_col < 0 or cell_col >= grid_size.x or row < 0 or row >= grid_size.y:
				continue
			_run_solid[row * grid_size.x + cell_col] = 1


func _set_cell(col: int, row: int, character: String, color: Color, solid := false) -> void:
	if col < 0 or row < 0 or col >= grid_size.x or row >= grid_size.y:
		return
	var index := row * grid_size.x + col
	_characters[index] = character
	_colors[index] = color
	if solid:
		_solid[index] = 1


func _draw() -> void:
	if _font == null or grid_size.x <= 0 or grid_size.y <= 0:
		return
	var font_size := maxi(1, int(cell_px * 0.82))
	var ascent := _font.get_ascent(font_size)
	var descent := _font.get_descent(font_size)
	var glyph_height := ascent + descent
	for row in grid_size.y:
		for col in grid_size.x:
			var index := row * grid_size.x + col
			var origin := Vector2(col, row) * cell_px
			if _solid[index] != 0 or _run_solid[index] != 0:
				draw_rect(Rect2(origin, Vector2.ONE * cell_px), Color.BLACK)
			var character := _characters[index]
			if character == " " or character.is_empty():
				continue
			var glyph_width := _font.get_string_size(
				character,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				font_size
			).x
			var baseline := (cell_px - glyph_height) * 0.5 + ascent
			draw_char(
				_font,
				Vector2(origin.x + (cell_px - glyph_width) * 0.5, origin.y + baseline),
				character,
				font_size,
				_colors[index]
			)
	for run in _runs:
		draw_string(
			_font,
			Vector2(float(run.col) * cell_px, float(run.row) * cell_px + (cell_px - glyph_height) * 0.5 + ascent),
			str(run.text),
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size,
			run.color
		)
