class_name ItemEffects
extends RefCounted
## Pure validation and execution of Classic 5 tabletop items against GameState and ShellChamber.


static func can_use_item(
	state: GameState,
	chamber: ShellChamber,
	actor: GameTypes.TurnOwner,
	slot_index: int
) -> Dictionary:
	var expected_phase: GameTypes.RoundPhase = (
		GameTypes.RoundPhase.PLAYER_TURN if actor == GameTypes.TurnOwner.PLAYER
		else GameTypes.RoundPhase.DEALER_TURN
	)
	if state.phase != expected_phase:
		return {"ok": false, "reason": "Not actor's turn."}

	var items: Array[GameTypes.ItemType] = state.get_items(actor)
	if slot_index < 0 or slot_index >= items.size():
		return {"ok": false, "reason": "Invalid item slot."}

	var item_type: GameTypes.ItemType = items[slot_index]
	match item_type:
		GameTypes.ItemType.MAGNIFYING_GLASS:
			if chamber.is_empty():
				return {"ok": false, "reason": "Chamber is empty."}
			if state.last_peeked_owner == int(actor) and state.last_peeked_shell != -1:
				return {"ok": false, "reason": "Current shell already peeked."}
		GameTypes.ItemType.HANDCUFFS:
			if state.cuffed_owner != -1:
				return {"ok": false, "reason": "Handcuffs are already active."}
		GameTypes.ItemType.HAND_SAW:
			if chamber.is_empty():
				return {"ok": false, "reason": "Chamber is empty."}
			if state.sawed_active:
				return {"ok": false, "reason": "Shotgun barrel is already sawed."}
		GameTypes.ItemType.BEER:
			if chamber.is_empty():
				return {"ok": false, "reason": "Chamber is empty."}
		GameTypes.ItemType.CIGARETTES:
			if state.is_sudden_death(actor):
				return {"ok": false, "reason": "Defibrillator wires cut; cannot heal."}
			if state.get_hp(actor) >= state.get_max_hp(actor):
				return {"ok": false, "reason": "Already at full charges."}

	return {"ok": true, "reason": ""}


static func apply_item(
	state: GameState,
	chamber: ShellChamber,
	actor: GameTypes.TurnOwner,
	slot_index: int
) -> Dictionary:
	var check: Dictionary = can_use_item(state, chamber, actor, slot_index)
	if not bool(check.get("ok", false)):
		return check

	var items: Array[GameTypes.ItemType] = state.get_items(actor)
	var item_type: GameTypes.ItemType = items[slot_index]
	items.remove_at(slot_index)

	var result: Dictionary = {
		"ok": true,
		"item": int(item_type),
		"slot_index": slot_index,
	}

	match item_type:
		GameTypes.ItemType.MAGNIFYING_GLASS:
			var peeked: int = chamber.peek_next()
			state.last_peeked_owner = int(actor)
			state.last_peeked_shell = peeked
			result["peeked_shell"] = peeked
		GameTypes.ItemType.HANDCUFFS:
			var opponent: GameTypes.TurnOwner = GameTypes.other_owner(actor)
			state.cuffed_owner = int(opponent)
			result["cuffed_owner"] = int(opponent)
		GameTypes.ItemType.HAND_SAW:
			state.sawed_active = true
			result["sawed_active"] = true
		GameTypes.ItemType.BEER:
			var ejected: int = chamber.pop_next()
			state.clear_peek()
			var counts: Dictionary = chamber.get_counts()
			state.chamber_live_remaining = int(counts["live"])
			state.chamber_blank_remaining = int(counts["blank"])
			result["ejected_shell"] = ejected
			result["chamber_empty"] = chamber.is_empty()
		GameTypes.ItemType.CIGARETTES:
			var new_hp: int = mini(state.get_hp(actor) + 1, state.get_max_hp(actor))
			state.set_hp(actor, new_hp)
			result["new_hp"] = new_hp
			result["max_hp"] = state.get_max_hp(actor)

	return result
