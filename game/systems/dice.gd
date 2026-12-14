extends RefCounted

var _random := RandomNumberGenerator.new()

func _init(seed_value: int = -1) -> void:
	if seed_value == -1:
		_random.randomize()
	else:
		_random.seed = seed_value

func die(sides: int) -> int:
	assert(sides > 0)
	return _random.randi_range(1, sides)

func check(dc: int, bonuses: Dictionary, edge: int = 0, lucky: bool = false, retry: bool = false) -> Dictionary:
	var faces: Array[int] = [die(20)]
	var rerolls: Array[int] = []
	if edge != 0:
		faces.append(die(20))
	if lucky:
		for index in faces.size():
			if faces[index] == 1:
				var replacement: int = die(20)
				rerolls.append(replacement)
				faces[index] = replacement
	var selected: int = faces[0]
	if edge != 0:
		selected = maxi(faces[0], faces[1]) if edge > 0 else mini(faces[0], faces[1])
	var total: int = selected
	for bonus: int in bonuses.values():
		total += bonus
	var retried: bool = retry and selected != 20 and (selected == 1 or total < dc)
	if retried:
		var replacement: int = die(20)
		rerolls.append(replacement)
		total += replacement - selected
		selected = replacement
	return {
		"faces": faces, "rerolls": rerolls, "edge": signi(edge), "natural": selected,
		"bonuses": bonuses.duplicate(), "total": total, "dc": dc,
		"success": selected == 20 or (selected != 1 and total >= dc),
		"retried": retried
	}

func damage(sides: int, count: int, bonus: int) -> Dictionary:
	var faces: Array[int] = []
	var total: int = bonus
	for index in count:
		var face: int = die(sides)
		total += face
		faces.append(face)
	return {"faces": faces, "bonus": bonus, "total": maxi(0, total)}
