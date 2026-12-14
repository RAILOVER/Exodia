class_name PartyMember
extends Node2D
## One hero on the map: a baked 4-direction sprite sheet (rows: down, left,
## right, up; columns: 8 walk frames then 4 idle frames) moving tile by tile.

const WALK_FRAMES := 8
const IDLE_FRAMES := 4
const ROW_OF := {Vector2i.DOWN: 0, Vector2i.LEFT: 1, Vector2i.RIGHT: 2, Vector2i.UP: 3}

var cell := Vector2i.ZERO
var facing := Vector2i.UP
var sprite: Sprite2D
var _walking := 0.0
var _anim_time := 0.0
var _tween: Tween


static func add_blob_shadow(parent: Node2D, width: float) -> void:
	var shadow := Sprite2D.new()
	shadow.texture = SpriteBank.radial(64, Color(0, 0, 0, 0.85), Color(0, 0, 0, 0))
	shadow.scale = Vector2(width / 64.0, width * 0.42 / 64.0)
	shadow.position = Vector2(0, 9)
	shadow.z_index = -1
	shadow.z_as_relative = true
	parent.add_child(shadow)
	parent.move_child(shadow, 0)


func setup(sheet_name: String, start: Vector2i) -> void:
	cell = start
	position = Vector2(cell * SpriteBank.TILE) + Vector2.ONE * SpriteBank.TILE * 0.5
	sprite = Sprite2D.new()
	sprite.texture = SpriteBank.sheet(sheet_name)
	sprite.hframes = WALK_FRAMES + IDLE_FRAMES
	sprite.vframes = 4
	sprite.offset = Vector2(0, -sprite.texture.get_height() / 8.0 + 12.0)
	add_child(sprite)
	AsciiView.tag(sprite, _glyph_class())
	add_blob_shadow(self, 26.0)


func _glyph_class() -> AsciiView.GlyphClass:
	return AsciiView.GlyphClass.CHARACTER


func face(dir: Vector2i) -> void:
	facing = dir


func walk_to(target: Vector2i, duration: float) -> void:
	facing = target - cell if target != cell else facing
	cell = target
	_walking = duration
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "position", Vector2(cell * SpriteBank.TILE) + Vector2.ONE * SpriteBank.TILE * 0.5, duration)


func idle() -> void:
	pass


func _process(delta: float) -> void:
	_walking -= delta
	_anim_time += delta
	var row: int = ROW_OF.get(facing, 0) * sprite.hframes
	if _walking > -0.05:
		sprite.frame = row + int(_anim_time * 14.0) % WALK_FRAMES
	else:
		sprite.frame = row + WALK_FRAMES + int(_anim_time * 3.0) % IDLE_FRAMES
