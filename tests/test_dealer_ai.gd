extends Node
## Headless/runtime unit tests for Milestone 2 probability-optimal Dealer AI and 3-round soak.

var _failures: int = 0
var _checks: int = 0


func _ready() -> void:
	run_all()


func run_all() -> void:
	_failures = 0
	_checks = 0

	_test_guaranteed_blank_shoots_self_without_wasting_items()
	_test_guaranteed_live_uses_cuffs_and_saw_then_shoots_player()
	_test_magnifier_resolves_uncertainty_then_acts()
	_test_cigarettes_heal_and_sudden_death_skip()
	_test_beer_cycles_low_odds_uncertainty()
	_test_full_three_round_soak()

	if _failures == 0:
		print("[TEST PASS] Milestone 2 Dealer AI: %d assertions passed." % _checks)
	else:
		push_error("[TEST FAIL] Milestone 2 Dealer AI: %d failures out of %d assertions." % [_failures, _checks])


func _assert(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		push_error("ASSERT FAILED: %s" % msg)


func _make_dealer_turn_controller(seed_val: int) -> GameController:
	var ctrl: GameController = GameController.new()
	ctrl.auto_advance = true
	ctrl.start_new_match(seed_val)
	ctrl.start_round(2)
	ctrl.state.dealer_items.clear()
	ctrl.state.player_items.clear()
	ctrl.state.phase = GameTypes.RoundPhase.DEALER_TURN
	ctrl.state.current_turn = GameTypes.TurnOwner.DEALER
	return ctrl


func _test_guaranteed_blank_shoots_self_without_wasting_items() -> void:
	var ctrl: GameController = _make_dealer_turn_controller(10)
	ctrl.load_explicit_shells_for_test([
		GameTypes.ShellType.BLANK,
		GameTypes.ShellType.BLANK,
	])
	ctrl.state.dealer_items.append(GameTypes.ItemType.HAND_SAW)
	ctrl.state.dealer_items.append(GameTypes.ItemType.HANDCUFFS)

	var step: Dictionary = ctrl.step_dealer_ai()
	_assert(bool(step["ok"]), "AI step succeeds")
	var dec: Dictionary = step["decision"]
	_assert(str(dec["action"]) == "shoot" and int(dec["target"]) == int(GameTypes.ShootTarget.DEALER), "0% live shoots self")
	_assert(ctrl.state.dealer_items.size() == 2, "Does not waste Saw/Handcuffs on guaranteed blank")
	_assert(ctrl.state.phase == GameTypes.RoundPhase.DEALER_TURN, "Dealer keeps turn after self-blank")


func _test_guaranteed_live_uses_cuffs_and_saw_then_shoots_player() -> void:
	var ctrl: GameController = _make_dealer_turn_controller(20)
	ctrl.load_explicit_shells_for_test([
		GameTypes.ShellType.LIVE,
		GameTypes.ShellType.LIVE,
	])
	ctrl.state.dealer_items.append(GameTypes.ItemType.HAND_SAW)
	ctrl.state.dealer_items.append(GameTypes.ItemType.HANDCUFFS)

	var s1: Dictionary = ctrl.step_dealer_ai()
	_assert(str(s1["decision"]["action"]) == "use_item" and int(s1["decision"]["item"]) == int(GameTypes.ItemType.HANDCUFFS), "Uses Handcuffs first on 100% live when player survives")

	var s2: Dictionary = ctrl.step_dealer_ai()
	_assert(str(s2["decision"]["action"]) == "use_item" and int(s2["decision"]["item"]) == int(GameTypes.ItemType.HAND_SAW), "Uses Hand Saw second on 100% live")

	var s3: Dictionary = ctrl.step_dealer_ai()
	_assert(str(s3["decision"]["action"]) == "shoot" and int(s3["decision"]["target"]) == int(GameTypes.ShootTarget.PLAYER), "Shoots player with sawed live")
	_assert(ctrl.state.player_hp == 2, "Player took 2 damage (4 -> 2)")
	_assert(ctrl.state.phase == GameTypes.RoundPhase.DEALER_TURN, "Player was cuffed, so Dealer retains turn")


func _test_magnifier_resolves_uncertainty_then_acts() -> void:
	var ctrl: GameController = _make_dealer_turn_controller(30)
	ctrl.load_explicit_shells_for_test([
		GameTypes.ShellType.BLANK,
		GameTypes.ShellType.LIVE,
	])
	ctrl.state.dealer_items.append(GameTypes.ItemType.MAGNIFYING_GLASS)
	ctrl.state.dealer_items.append(GameTypes.ItemType.HAND_SAW)

	var s1: Dictionary = ctrl.step_dealer_ai()
	_assert(str(s1["decision"]["action"]) == "use_item" and int(s1["decision"]["item"]) == int(GameTypes.ItemType.MAGNIFYING_GLASS), "Uses Magnifier when 50/50 uncertain")
	_assert(ctrl.state.last_peeked_shell == int(GameTypes.ShellType.BLANK), "Dealer peeked BLANK")

	var s2: Dictionary = ctrl.step_dealer_ai()
	_assert(str(s2["decision"]["action"]) == "shoot" and int(s2["decision"]["target"]) == int(GameTypes.ShootTarget.DEALER), "After peeking BLANK, shoots self")
	_assert(ctrl.state.dealer_items.size() == 1, "Hand Saw preserved for the remaining LIVE shell")


func _test_cigarettes_heal_and_sudden_death_skip() -> void:
	var ctrl: GameController = _make_dealer_turn_controller(40)
	ctrl.state.dealer_hp = 2
	ctrl.state.dealer_items.append(GameTypes.ItemType.CIGARETTES)
	var s1: Dictionary = ctrl.step_dealer_ai()
	_assert(str(s1["decision"]["action"]) == "use_item" and int(s1["decision"]["item"]) == int(GameTypes.ItemType.CIGARETTES), "Heals when damaged")
	_assert(ctrl.state.dealer_hp == 3, "HP increased from 2 to 3")

	ctrl.state.dealer_sudden_death = true
	ctrl.state.dealer_hp = 1
	ctrl.state.dealer_items.append(GameTypes.ItemType.CIGARETTES)
	ctrl.load_explicit_shells_for_test([GameTypes.ShellType.LIVE])
	var s2: Dictionary = ctrl.step_dealer_ai()
	_assert(str(s2["decision"]["action"]) == "shoot", "Skips Cigarettes in sudden death and shoots")


func _test_beer_cycles_low_odds_uncertainty() -> void:
	var ctrl: GameController = _make_dealer_turn_controller(50)
	ctrl.load_explicit_shells_for_test([
		GameTypes.ShellType.BLANK,
		GameTypes.ShellType.LIVE,
		GameTypes.ShellType.BLANK,
	])
	ctrl.state.dealer_items.append(GameTypes.ItemType.BEER)
	var s1: Dictionary = ctrl.step_dealer_ai()
	_assert(str(s1["decision"]["action"]) == "use_item" and int(s1["decision"]["item"]) == int(GameTypes.ItemType.BEER), "Drinks Beer when <=50% live and >1 shells remain")


func _test_full_three_round_soak() -> void:
	for seed_val in range(100, 108):
		var ctrl: GameController = GameController.new()
		ctrl.auto_advance = true
		ctrl.start_new_match(seed_val)
		var guard: int = 0
		while ctrl.state.phase != GameTypes.RoundPhase.MATCH_OVER and guard < 400:
			guard += 1
			if ctrl.state.phase == GameTypes.RoundPhase.DEALER_TURN:
				var res: Dictionary = ctrl.step_dealer_ai()
				_assert(bool(res["ok"]), "AI step valid during soak")
			elif ctrl.state.phase == GameTypes.RoundPhase.PLAYER_TURN:
				# Simple deterministic player policy for soak: shoot dealer if >=50% live, else self.
				var total: int = ctrl.state.chamber_live_remaining + ctrl.state.chamber_blank_remaining
				var p_live: float = float(ctrl.state.chamber_live_remaining) / float(maxi(1, total))
				var target: GameTypes.ShootTarget = (
					GameTypes.ShootTarget.DEALER if p_live >= 0.5 else GameTypes.ShootTarget.PLAYER
				)
				var p_res: Dictionary = ctrl.shoot(GameTypes.TurnOwner.PLAYER, target)
				_assert(bool(p_res["ok"]), "Player soak shot valid")
			else:
				break
		_assert(guard < 400, "Soak match seed %d finished without infinite loop" % seed_val)
		_assert(ctrl.state.phase == GameTypes.RoundPhase.MATCH_OVER, "Soak match seed %d reached MATCH_OVER" % seed_val)
		_assert(
			ctrl.state.match_result == GameTypes.MatchResult.PLAYER_WIN or ctrl.state.match_result == GameTypes.MatchResult.PLAYER_LOSS,
			"Soak match seed %d has valid MatchResult" % seed_val
		)
