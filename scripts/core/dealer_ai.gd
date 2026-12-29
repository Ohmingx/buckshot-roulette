class_name DealerAI
extends RefCounted
## Probability-optimal decision engine for the Dealer using only public counts + private peeks.


static func choose_action(state: GameState) -> Dictionary:
	var items: Array[GameTypes.ItemType] = state.dealer_items

	# 1. Heal immediately if damaged and Cigarettes are legal.
	if not state.dealer_sudden_death and state.dealer_hp < state.dealer_max_hp:
		var cig_slot: int = _find_item(items, GameTypes.ItemType.CIGARETTES)
		if cig_slot != -1:
			return _use_item_action(cig_slot, GameTypes.ItemType.CIGARETTES)

	var total: int = state.chamber_live_remaining + state.chamber_blank_remaining
	if total <= 0:
		return _shoot_action(GameTypes.ShootTarget.PLAYER)

	var known_next: int = -1
	if state.last_peeked_owner == int(GameTypes.TurnOwner.DEALER):
		known_next = state.last_peeked_shell

	var p_live: float = _compute_live_probability(state, known_next, total)

	# 2. Guaranteed BLANK -> shoot self for an extra turn without wasting items.
	if is_zero_approx(p_live):
		return _shoot_action(GameTypes.ShootTarget.DEALER)

	# 3. Uncertain shell -> use Magnifying Glass first if available.
	if known_next == -1 and p_live > 0.0 and p_live < 1.0:
		var mag_slot: int = _find_item(items, GameTypes.ItemType.MAGNIFYING_GLASS)
		if mag_slot != -1:
			return _use_item_action(mag_slot, GameTypes.ItemType.MAGNIFYING_GLASS)

		# Use Beer to cycle uncertain low/even odds when >1 shell remains.
		if p_live <= 0.5 and total > 1:
			var beer_slot: int = _find_item(items, GameTypes.ItemType.BEER)
			if beer_slot != -1:
				return _use_item_action(beer_slot, GameTypes.ItemType.BEER)

	# 4. Guaranteed LIVE or high-odds LIVE (>= 50%) -> consider Handcuffs & Hand Saw.
	if p_live >= 0.5:
		var has_saw_item: bool = _find_item(items, GameTypes.ItemType.HAND_SAW) != -1
		var potential_dmg: int = 2 if (state.sawed_active or has_saw_item) else 1
		var player_survives_shot: bool = (not state.player_sudden_death) and (state.player_hp > potential_dmg)

		if state.cuffed_owner == -1 and total > 1 and (not is_equal_approx(p_live, 1.0) or player_survives_shot):
			var cuff_slot: int = _find_item(items, GameTypes.ItemType.HANDCUFFS)
			if cuff_slot != -1:
				return _use_item_action(cuff_slot, GameTypes.ItemType.HANDCUFFS)

		if not state.sawed_active and not state.player_sudden_death and state.player_hp > 1:
			var saw_slot: int = _find_item(items, GameTypes.ItemType.HAND_SAW)
			if saw_slot != -1:
				return _use_item_action(saw_slot, GameTypes.ItemType.HAND_SAW)

		return _shoot_action(GameTypes.ShootTarget.PLAYER)

	# 5. Probable BLANK (< 50% live) with no Magnifier/Beer left -> shoot self.
	return _shoot_action(GameTypes.ShootTarget.DEALER)


static func _compute_live_probability(state: GameState, known_next: int, total: int) -> float:
	if known_next == int(GameTypes.ShellType.LIVE):
		return 1.0
	if known_next == int(GameTypes.ShellType.BLANK):
		return 0.0
	if state.chamber_blank_remaining == 0 and state.chamber_live_remaining > 0:
		return 1.0
	if state.chamber_live_remaining == 0 and state.chamber_blank_remaining > 0:
		return 0.0
	return float(state.chamber_live_remaining) / float(maxi(1, total))


static func _find_item(items: Array[GameTypes.ItemType], target: GameTypes.ItemType) -> int:
	for i in items.size():
		if items[i] == target:
			return i
	return -1


static func _use_item_action(slot_index: int, item: GameTypes.ItemType) -> Dictionary:
	return {
		"action": "use_item",
		"slot_index": slot_index,
		"item": int(item),
	}


static func _shoot_action(target: GameTypes.ShootTarget) -> Dictionary:
	return {
		"action": "shoot",
		"target": int(target),
	}
