extends Node
## Headless/runtime unit tests for Milestone 1 pure core rules.

var _failures: int = 0
var _checks: int = 0


func _ready() -> void:
	run_all()


func run_all() -> void:
	_failures = 0
	_checks = 0

	_test_shell_chamber_bounds()
	_test_self_blank_extra_turn_and_saw_reset()
	_test_handcuffs_skip_and_no_stack()
	_test_magnifying_glass_and_beer_reload()
	_test_cigarettes_and_round3_sudden_death()
	_test_item_cap_eight_and_manual_advance()

	if _failures == 0:
		print("[TEST PASS] Milestone 1 core rules: %d assertions passed." % _checks)
	else:
		push_error("[TEST FAIL] Milestone 1 core rules: %d failures out of %d assertions." % [_failures, _checks])


func _assert(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		push_error("ASSERT FAILED: %s" % msg)


func _make_controller() -> GameController:
	var ctrl: GameController = GameController.new()
	ctrl.auto_advance = true
	return ctrl


func _test_shell_chamber_bounds() -> void:
	var chamber: ShellChamber = ShellChamber.new()
	for seed_val in range(1, 21):
		chamber.set_seed(seed_val)
		var counts: Dictionary = chamber.generate_load(2, 1)
		_assert(int(counts["live"]) >= 1, "Load must have >= 1 live shell")
		_assert(int(counts["blank"]) >= 1, "Load must have >= 1 blank shell")
		_assert(int(counts["total"]) == chamber.remaining_count(), "Total matches remaining_count")


func _test_self_blank_extra_turn_and_saw_reset() -> void:
	var ctrl: GameController = _make_controller()
	ctrl.start_new_match(42)
	_assert(ctrl.state.round_number == 1, "Starts in Round 1")
	_assert(ctrl.state.player_hp == 2 and ctrl.state.dealer_hp == 2, "R1 HP is 2")
	_assert(ctrl.state.player_items.is_empty(), "R1 deals 0 items")

	ctrl.load_explicit_shells_for_test([
		GameTypes.ShellType.BLANK,
		GameTypes.ShellType.BLANK,
		GameTypes.ShellType.LIVE,
	])
	ctrl.state.player_items.append(GameTypes.ItemType.HAND_SAW)

	var saw_res: Dictionary = ctrl.use_item(GameTypes.TurnOwner.PLAYER, 0)
	_assert(bool(saw_res["ok"]), "Hand Saw usable")
	_assert(ctrl.state.sawed_active, "Sawed flag active")

	var shot1: Dictionary = ctrl.shoot(GameTypes.TurnOwner.PLAYER, GameTypes.ShootTarget.PLAYER)
	_assert(bool(shot1["ok"]) and int(shot1["shell"]) == int(GameTypes.ShellType.BLANK), "Shot 1 is blank")
	_assert(not ctrl.state.sawed_active, "Sawed flag resets after blank shot")
	_assert(ctrl.state.phase == GameTypes.RoundPhase.PLAYER_TURN, "Self-blank keeps player turn")

	var shot2: Dictionary = ctrl.shoot(GameTypes.TurnOwner.PLAYER, GameTypes.ShootTarget.DEALER)
	_assert(bool(shot2["ok"]), "Shot 2 blank at dealer succeeds")
	_assert(ctrl.state.phase == GameTypes.RoundPhase.DEALER_TURN, "Shooting dealer with blank passes turn")


func _test_handcuffs_skip_and_no_stack() -> void:
	var ctrl: GameController = _make_controller()
	ctrl.start_new_match(7)
	ctrl.load_explicit_shells_for_test([
		GameTypes.ShellType.LIVE,
		GameTypes.ShellType.BLANK,
	])
	ctrl.state.player_items.append(GameTypes.ItemType.HANDCUFFS)
	ctrl.state.player_items.append(GameTypes.ItemType.HANDCUFFS)

	var cuff1: Dictionary = ctrl.use_item(GameTypes.TurnOwner.PLAYER, 0)
	_assert(bool(cuff1["ok"]), "First handcuffs succeed")
	var cuff2: Dictionary = ctrl.use_item(GameTypes.TurnOwner.PLAYER, 0)
	_assert(not bool(cuff2["ok"]), "Cannot stack handcuffs")

	ctrl.shoot(GameTypes.TurnOwner.PLAYER, GameTypes.ShootTarget.DEALER)
	_assert(ctrl.state.dealer_hp == 1, "Dealer took 1 damage")
	_assert(ctrl.state.phase == GameTypes.RoundPhase.PLAYER_TURN, "Cuffed dealer skipped; player keeps turn")
	_assert(ctrl.state.cuffed_owner == -1, "Cuffs cleared after skip")


func _test_magnifying_glass_and_beer_reload() -> void:
	var ctrl: GameController = _make_controller()
	ctrl.start_new_match(99)
	ctrl.load_explicit_shells_for_test([
		GameTypes.ShellType.LIVE,
		GameTypes.ShellType.BLANK,
	])
	ctrl.state.player_items.append(GameTypes.ItemType.MAGNIFYING_GLASS)
	ctrl.state.player_items.append(GameTypes.ItemType.MAGNIFYING_GLASS)
	ctrl.state.player_items.append(GameTypes.ItemType.BEER)
	ctrl.state.player_items.append(GameTypes.ItemType.BEER)

	var peek1: Dictionary = ctrl.use_item(GameTypes.TurnOwner.PLAYER, 0)
	_assert(bool(peek1["ok"]) and int(peek1["peeked_shell"]) == int(GameTypes.ShellType.LIVE), "Magnifier peeks LIVE")
	var peek2: Dictionary = ctrl.use_item(GameTypes.TurnOwner.PLAYER, 0)
	_assert(not bool(peek2["ok"]), "Cannot double-peek same shell")

	var beer1: Dictionary = ctrl.use_item(GameTypes.TurnOwner.PLAYER, 1)
	_assert(bool(beer1["ok"]) and int(beer1["ejected_shell"]) == int(GameTypes.ShellType.LIVE), "Beer ejects LIVE")
	_assert(ctrl.state.last_peeked_shell == -1, "Beer clears stale peek")
	_assert(ctrl.state.chamber_live_remaining == 0 and ctrl.state.chamber_blank_remaining == 1, "Remaining counts updated")

	var load_before: int = ctrl.state.load_index
	var beer2: Dictionary = ctrl.use_item(GameTypes.TurnOwner.PLAYER, 1)
	_assert(bool(beer2["ok"]) and bool(beer2["chamber_empty"]), "Second beer empties chamber")
	_assert(ctrl.state.load_index == load_before + 1, "Empty chamber via beer triggers reload")


func _test_cigarettes_and_round3_sudden_death() -> void:
	var ctrl: GameController = _make_controller()
	ctrl.start_new_match(12)
	ctrl.start_round(3)
	_assert(ctrl.state.player_max_hp == 6 and ctrl.state.dealer_max_hp == 6, "R3 max HP is 6")
	_assert(ctrl.state.player_items.size() == 4, "R3 deals 4 items initially")

	ctrl.state.player_items.clear()
	ctrl.state.player_items.append(GameTypes.ItemType.CIGARETTES)
	var full_heal: Dictionary = ctrl.use_item(GameTypes.TurnOwner.PLAYER, 0)
	_assert(not bool(full_heal["ok"]), "Cigarettes rejected at full HP")

	ctrl.state.player_hp = 4
	var heal_ok: Dictionary = ctrl.use_item(GameTypes.TurnOwner.PLAYER, 0)
	_assert(bool(heal_ok["ok"]) and ctrl.state.player_hp == 5, "Cigarettes heal +1 to 5")

	# Dealer hits player down to 2 HP -> Sudden Death triggers
	ctrl.load_explicit_shells_for_test([
		GameTypes.ShellType.LIVE,
		GameTypes.ShellType.LIVE,
		GameTypes.ShellType.BLANK,
	])
	ctrl.state.player_hp = 3
	ctrl.state.phase = GameTypes.RoundPhase.DEALER_TURN
	ctrl.state.current_turn = GameTypes.TurnOwner.DEALER
	ctrl.shoot(GameTypes.TurnOwner.DEALER, GameTypes.ShootTarget.PLAYER)
	_assert(ctrl.state.player_hp == 2 and ctrl.state.player_sudden_death, "Dropping to <=2 in R3 triggers sudden death")

	ctrl.state.player_items.append(GameTypes.ItemType.CIGARETTES)
	var sd_heal: Dictionary = ctrl.use_item(GameTypes.TurnOwner.PLAYER, 0)
	_assert(not bool(sd_heal["ok"]), "Cigarettes disabled during sudden death")

	# Even if HP were 2, any hit while sudden_death is true is immediately fatal
	ctrl.state.phase = GameTypes.RoundPhase.DEALER_TURN
	ctrl.state.current_turn = GameTypes.TurnOwner.DEALER
	ctrl.shoot(GameTypes.TurnOwner.DEALER, GameTypes.ShootTarget.PLAYER)
	_assert(ctrl.state.player_hp == 0, "Hit in sudden death is fatal")
	_assert(ctrl.state.phase == GameTypes.RoundPhase.MATCH_OVER, "Player death ends match")
	_assert(ctrl.state.match_result == GameTypes.MatchResult.PLAYER_LOSS, "Match result is PLAYER_LOSS")


func _test_item_cap_eight_and_manual_advance() -> void:
	var ctrl: GameController = GameController.new()
	ctrl.auto_advance = false
	ctrl.start_new_match(55)
	_assert(ctrl.state.phase == GameTypes.RoundPhase.SHELL_REVEAL, "Manual mode pauses at SHELL_REVEAL")
	ctrl.finish_shell_reveal()
	_assert(ctrl.state.phase == GameTypes.RoundPhase.PLAYER_TURN, "finish_shell_reveal enters PLAYER_TURN")

	ctrl.start_round(3)
	ctrl.finish_shell_reveal()
	# Pre-fill to 7 items then reload -> capped at 8
	while ctrl.state.player_items.size() < 7:
		ctrl.state.player_items.append(GameTypes.ItemType.BEER)
	ctrl.load_explicit_shells_for_test([GameTypes.ShellType.LIVE])
	ctrl.state.player_items.append(GameTypes.ItemType.HAND_SAW)
	ctrl.use_item(GameTypes.TurnOwner.PLAYER, 7)
	ctrl.shoot(GameTypes.TurnOwner.PLAYER, GameTypes.ShootTarget.DEALER)
	_assert(ctrl.state.phase == GameTypes.RoundPhase.ACTION_LOCKED, "Manual mode pauses at ACTION_LOCKED after shot")
	ctrl.complete_pending_action()
	_assert(ctrl.state.player_items.size() == GameTypes.MAX_ITEMS_PER_SIDE, "Items capped at MAX_ITEMS_PER_SIDE (8)")
	_assert(ctrl.state.phase == GameTypes.RoundPhase.SHELL_REVEAL, "Reload transitions to SHELL_REVEAL")
