class_name Monster
extends PartyMember
## The pale thing on the map: creeps towards the party when it sees it.

const SIGHT := 7
const STEP_EVERY := 0.55

var map: Exploration
var _think := 0.0


func setup_monster(owner_map: Exploration, start: Vector2i) -> void:
	map = owner_map
	setup("monster_map", start)
	facing = Vector2i.DOWN
	var eyes := PointLight2D.new()
	eyes.texture = SpriteBank.radial(64, Color.WHITE, Color(1, 1, 1, 0))
	eyes.texture_scale = 0.5
	eyes.color = Color(1.0, 0.08, 0.04)
	eyes.energy = 2.5
	eyes.height = 20.0
	eyes.position = Vector2(0, -52)
	add_child(eyes)


func _glyph_class() -> AsciiView.GlyphClass:
	return AsciiView.GlyphClass.MONSTER


func _process(delta: float) -> void:
	super(delta)
	if map == null or map.input_locked:
		return
	_think -= delta
	if _think > 0.0:
		return
	_think = STEP_EVERY
	var leader := map.party[0]
	var to := leader.cell - cell
	if absi(to.x) + absi(to.y) > SIGHT:
		return
	if absi(to.x) + absi(to.y) == 1:
		facing = to
		map.encounter.emit(self)
		return
	var dir := Vector2i(signi(to.x), 0) if absi(to.x) > absi(to.y) else Vector2i(0, signi(to.y))
	var alt := Vector2i(0, signi(to.y)) if dir.x != 0 else Vector2i(signi(to.x), 0)
	for d in [dir, alt]:
		if d != Vector2i.ZERO and map.is_free(cell + d):
			map.blocked.erase(cell)
			walk_to(cell + d, STEP_EVERY * 0.9)
			map.blocked[cell] = true
			return
	facing = dir
