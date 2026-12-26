extends RefCounted
## Joueur automatique pour les tests de bout en bout et l'équilibrage :
## relève, soigne puis frappe le torse, sans fuir.

const Combat = preload("res://systems/combat.gd")

static func send(session: RefCounted, actor: int, kind: String, fields: Dictionary) -> bool:
	var payload := fields.duplicate(true)
	payload.merge({"type": kind, "actor": actor, "revision": session.snapshot().revision}, true)
	return session.dispatch(payload)

static func play_turn(session: RefCounted) -> bool:
	var state: Dictionary = session.snapshot()
	var context: Dictionary = state.context
	var actor: int = context.order[context.index]
	var hero: Dictionary = state.party[actor]
	for ally: Dictionary in state.party:
		if ally.slot == actor or ally.rank != hero.rank:
			continue
		if ally.hp == 0 and send(session, actor, "combat", {"option": "aid", "target": ally.slot}):
			return true
		if ally.hp > 0 and ally.hp * 3 <= ally.hp_max \
				and send(session, actor, "combat", {"option": "heal", "target": ally.slot}):
			return true
	var weapons: Dictionary = session.catalog().characters.weapons
	for attempt in range(2):
		for secondary: bool in [false, true]:
			if Combat.can_attack_with(hero, weapons, context.foe, secondary) and send(session, actor, "combat",
					{"option": "attack", "target": "torso", "secondary": secondary}):
				return true
		if attempt == 0 and hero.rank == "back" and not context.swapped:
			if not send(session, actor, "combat", {"option": "swap"}):
				break
			state = session.snapshot()
			if state.mode != "combat" or state.context.order[state.context.index] != actor:
				return true
			context = state.context
			hero = state.party[actor]
	return send(session, actor, "combat", {"option": "guard"})

## Joue le combat en cours et renvoie vrai s'il ne finit pas en défaite.
static func fight(session: RefCounted, max_turns: int = 400) -> bool:
	for _turn in range(max_turns):
		if session.snapshot().mode != "combat":
			break
		if not play_turn(session):
			return false
	return session.snapshot().mode not in ["combat", "defeat"]

## Ne tente que la fuite et renvoie vrai si la cordée s'échappe entière.
static func flee(session: RefCounted, max_turns: int = 400) -> bool:
	for _turn in range(max_turns):
		var state: Dictionary = session.snapshot()
		if state.mode != "combat":
			break
		var context: Dictionary = state.context
		var actor: int = context.order[context.index]
		if not send(session, actor, "combat", {"option": "flee"}) \
				and not send(session, actor, "combat", {"option": "guard"}):
			return false
	return session.snapshot().mode not in ["combat", "defeat"]
