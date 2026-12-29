class_name GameController
extends Node
## Pure state-machine controller for Buckshot Roulette turns, shells, items, and rounds.

enum PendingAction {
	NONE = 0,
	POST_SHOT = 1,
	RELOAD = 2,
}

signal match_started()
signal round_started(round_number: int, max_hp: int, items_per_load: int, has_sudden_death: bool)
signal shells_loaded(live_count: int, blank_count: int, load_index: int)
signal items_distributed(player_new_items: Array[int], dealer_new_items: Array[int])
signal turn_changed(current_turn: int)
signal turn_skipped_by_cuffs(skipped_owner: int)
signal item_used(actor: int, item_type: int, slot_index: int, details: Dictionary)
signal item_rejected(actor: int, reason: String)
signal shot_initiated(shooter: int, target: int, sawed: bool)
signal shot_resolved(shooter: int, target: int, shell_type: int, damage: int, target_new_hp: int)
signal health_changed(owner: int, new_hp: int, max_hp: int, sudden_death: bool)
signal sudden_death_triggered(owner: int)
signal round_ended(round_number: int, winner: int)
signal match_ended(result: int)

@export var auto_advance: bool = true

var state: GameState = GameState.new()
var chamber: ShellChamber = ShellChamber.new()

var _item_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _pending_action: PendingAction = PendingAction.NONE
var _pending_shooter: GameTypes.TurnOwner = GameTypes.TurnOwner.PLAYER
var _pending_target: GameTypes.ShootTarget = GameTypes.ShootTarget.DEALER
var _pending_shell: int = -1


func _init() -> void:
	_item_rng.randomize()


func start_new_match(seed_value: int = -1) -> void:
	if seed_value >= 0:
		chamber.set_seed(seed_value)
		_item_rng.seed = seed_value + 1013
	else:
		chamber.randomize_rng()
		_item_rng.randomize()

	state = GameState.new()
	_pending_action = PendingAction.NONE
	match_started.emit()
	start_round(1)


func start_round(round_number: int) -> void:
	var config: Dictionary = GameTypes.get_round_config(round_number)
	var max_hp: int = int(config["max_hp"])
	var items_per_load: int = int(config["items_per_load"])
	var has_sudden_death: bool = bool(config["has_sudden_death"])

	state.round_number = round_number
	state.player_max_hp = max_hp
	state.dealer_max_hp = max_hp
	state.player_hp = max_hp
	state.dealer_hp = max_hp
	state.player_sudden_death = false
	state.dealer_sudden_death = false
	state.player_items.clear()
	state.dealer_items.clear()
	state.clear_round_modifiers()
	state.load_index = 0
	state.match_result = GameTypes.MatchResult.NONE
	_pending_action = PendingAction.NONE

	round_started.emit(round_number, max_hp, items_per_load, has_sudden_death)
	health_changed.emit(int(GameTypes.TurnOwner.PLAYER), state.player_hp, state.player_max_hp, false)
	health_changed.emit(int(GameTypes.TurnOwner.DEALER), state.dealer_hp, state.dealer_max_hp, false)
	_reload_chamber_and_deal_items()


func advance_to_next_round() -> void:
	if state.phase != GameTypes.RoundPhase.ROUND_OVER:
		return
	start_round(state.round_number + 1)


func finish_shell_reveal() -> void:
	if state.phase != GameTypes.RoundPhase.SHELL_REVEAL:
		return
	_begin_turn(GameTypes.TurnOwner.PLAYER)


func use_item(actor: GameTypes.TurnOwner, slot_index: int) -> Dictionary:
	var res: Dictionary = ItemEffects.apply_item(state, chamber, actor, slot_index)
	if not bool(res.get("ok", false)):
		item_rejected.emit(int(actor), str(res.get("reason", "Cannot use item.")))
		return res

	var item_type: int = int(res["item"])
	item_used.emit(int(actor), item_type, slot_index, res)

	if item_type == int(GameTypes.ItemType.CIGARETTES):
		health_changed.emit(
			int(actor),
			state.get_hp(actor),
			state.get_max_hp(actor),
			state.is_sudden_death(actor)
		)

	if item_type == int(GameTypes.ItemType.BEER) and bool(res.get("chamber_empty", false)):
		_pending_action = PendingAction.RELOAD
		state.phase = GameTypes.RoundPhase.ACTION_LOCKED
		if auto_advance:
			complete_pending_action()

	return res


func shoot(shooter: GameTypes.TurnOwner, target: GameTypes.ShootTarget) -> Dictionary:
	var expected_phase: GameTypes.RoundPhase = (
		GameTypes.RoundPhase.PLAYER_TURN if shooter == GameTypes.TurnOwner.PLAYER
		else GameTypes.RoundPhase.DEALER_TURN
	)
	if state.phase != expected_phase:
		return {"ok": false, "reason": "Not shooter's turn."}
	if chamber.is_empty():
		return {"ok": false, "reason": "Chamber is empty."}

	var was_sawed: bool = state.sawed_active
	state.sawed_active = false
	state.clear_peek()
	state.phase = GameTypes.RoundPhase.ACTION_LOCKED

	shot_initiated.emit(int(shooter), int(target), was_sawed)

	var shell: int = chamber.pop_next()
	var counts: Dictionary = chamber.get_counts()
	state.chamber_live_remaining = int(counts["live"])
	state.chamber_blank_remaining = int(counts["blank"])

	var target_owner: GameTypes.TurnOwner = GameTypes.target_to_owner(target)
	var damage: int = 0
	if shell == int(GameTypes.ShellType.LIVE):
		damage = 2 if was_sawed else 1
		var config: Dictionary = GameTypes.get_round_config(state.round_number)
		var has_sudden_death: bool = bool(config["has_sudden_death"])
		var was_sudden: bool = state.is_sudden_death(target_owner)
		var new_hp: int = 0 if was_sudden else maxi(0, state.get_hp(target_owner) - damage)
		state.set_hp(target_owner, new_hp)

		if has_sudden_death and not was_sudden and new_hp > 0 and new_hp <= GameTypes.SUDDEN_DEATH_THRESHOLD:
			state.set_sudden_death(target_owner, true)
			sudden_death_triggered.emit(int(target_owner))

		health_changed.emit(
			int(target_owner),
			new_hp,
			state.get_max_hp(target_owner),
			state.is_sudden_death(target_owner)
		)

	_pending_action = PendingAction.POST_SHOT
	_pending_shooter = shooter
	_pending_target = target
	_pending_shell = shell

	shot_resolved.emit(int(shooter), int(target), shell, damage, state.get_hp(target_owner))

	if auto_advance:
		complete_pending_action()

	return {
		"ok": true,
		"shell": shell,
		"damage": damage,
		"sawed": was_sawed,
		"target_hp": state.get_hp(target_owner),
	}


func complete_pending_action() -> void:
	if _pending_action == PendingAction.RELOAD:
		_pending_action = PendingAction.NONE
		_reload_chamber_and_deal_items()
		return

	if _pending_action != PendingAction.POST_SHOT:
		return

	_pending_action = PendingAction.NONE

	if state.player_hp <= 0 or state.dealer_hp <= 0:
		var winner: GameTypes.TurnOwner = (
			GameTypes.TurnOwner.DEALER if state.player_hp <= 0 else GameTypes.TurnOwner.PLAYER
		)
		_handle_round_ended(winner)
		return

	if chamber.is_empty():
		_reload_chamber_and_deal_items()
		return

	var shot_self: bool = GameTypes.target_to_owner(_pending_target) == _pending_shooter
	var was_blank: bool = _pending_shell == int(GameTypes.ShellType.BLANK)
	if shot_self and was_blank:
		_begin_turn(_pending_shooter)
	else:
		_begin_turn(GameTypes.other_owner(_pending_shooter))


func step_dealer_ai() -> Dictionary:
	if state.phase != GameTypes.RoundPhase.DEALER_TURN:
		return {"ok": false, "reason": "Not Dealer's turn."}
	var decision: Dictionary = DealerAI.choose_action(state)
	var action: String = str(decision.get("action", "shoot"))
	if action == "use_item":
		var slot: int = int(decision.get("slot_index", -1))
		var res: Dictionary = use_item(GameTypes.TurnOwner.DEALER, slot)
		return {"ok": bool(res.get("ok", false)), "decision": decision, "result": res}
	var target: GameTypes.ShootTarget = int(decision.get("target", int(GameTypes.ShootTarget.PLAYER))) as GameTypes.ShootTarget
	var shot_res: Dictionary = shoot(GameTypes.TurnOwner.DEALER, target)
	return {"ok": bool(shot_res.get("ok", false)), "decision": decision, "result": shot_res}


func load_explicit_shells_for_test(shells: Array[GameTypes.ShellType]) -> void:
	var counts: Dictionary = chamber.load_explicit(shells)
	state.chamber_live_remaining = int(counts["live"])
	state.chamber_blank_remaining = int(counts["blank"])
	state.initial_live_count = int(counts["live"])
	state.initial_blank_count = int(counts["blank"])
	state.clear_peek()


func _reload_chamber_and_deal_items() -> void:
	state.load_index += 1
	state.sawed_active = false
	state.clear_peek()

	var counts: Dictionary = chamber.generate_load(state.round_number, state.load_index)
	state.chamber_live_remaining = int(counts["live"])
	state.chamber_blank_remaining = int(counts["blank"])
	state.initial_live_count = int(counts["live"])
	state.initial_blank_count = int(counts["blank"])

	var config: Dictionary = GameTypes.get_round_config(state.round_number)
	var items_per_load: int = int(config["items_per_load"])
	var p_new: Array[int] = _deal_items_to(GameTypes.TurnOwner.PLAYER, items_per_load)
	var d_new: Array[int] = _deal_items_to(GameTypes.TurnOwner.DEALER, items_per_load)

	state.phase = GameTypes.RoundPhase.SHELL_REVEAL
	shells_loaded.emit(state.initial_live_count, state.initial_blank_count, state.load_index)
	if items_per_load > 0:
		items_distributed.emit(p_new, d_new)

	if auto_advance:
		finish_shell_reveal()


func _deal_items_to(actor: GameTypes.TurnOwner, count: int) -> Array[int]:
	var added: Array[int] = []
	if count <= 0:
		return added
	var inv: Array[GameTypes.ItemType] = state.get_items(actor)
	var all_items: Array[GameTypes.ItemType] = GameTypes.all_item_types()
	for i in count:
		if inv.size() >= GameTypes.MAX_ITEMS_PER_SIDE:
			break
		var picked: GameTypes.ItemType = all_items[_item_rng.randi_range(0, all_items.size() - 1)]
		inv.append(picked)
		added.append(int(picked))
	return added


func _begin_turn(candidate: GameTypes.TurnOwner) -> void:
	var active: GameTypes.TurnOwner = candidate
	if state.cuffed_owner == int(active):
		state.cuffed_owner = -1
		turn_skipped_by_cuffs.emit(int(active))
		active = GameTypes.other_owner(active)

	state.current_turn = active
	state.phase = (
		GameTypes.RoundPhase.PLAYER_TURN if active == GameTypes.TurnOwner.PLAYER
		else GameTypes.RoundPhase.DEALER_TURN
	)
	turn_changed.emit(int(active))


func _handle_round_ended(winner: GameTypes.TurnOwner) -> void:
	state.clear_round_modifiers()

	if winner == GameTypes.TurnOwner.DEALER:
		state.phase = GameTypes.RoundPhase.MATCH_OVER
		state.match_result = GameTypes.MatchResult.PLAYER_LOSS
		round_ended.emit(state.round_number, int(winner))
		match_ended.emit(int(state.match_result))
		return

	if state.round_number >= GameTypes.TOTAL_ROUNDS:
		state.phase = GameTypes.RoundPhase.MATCH_OVER
		state.match_result = GameTypes.MatchResult.PLAYER_WIN
		round_ended.emit(state.round_number, int(winner))
		match_ended.emit(int(state.match_result))
		return

	state.phase = GameTypes.RoundPhase.ROUND_OVER
	round_ended.emit(state.round_number, int(winner))
	if auto_advance:
		advance_to_next_round()
