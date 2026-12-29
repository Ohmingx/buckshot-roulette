class_name MatchDirector
extends Node
## Bridges pure GameController events to 3D rigs, raycast input, HUD, and AudioDirector.

@export var controller: GameController
@export var raycaster: TableRaycaster
@export var shotgun_rig: ShotgunRig
@export var dealer_rig: DealerRig
@export var charge_monitor: ChargeMonitor
@export var hud: HUDOverlay
@export var audio: AudioDirector
@export var items_presenter: TableItemsPresenter
@export var camera_rig: CameraRig
@export var retro_shader_rect: ColorRect
@export var intro_director: IntroDirector
@export var blood_overlay: BloodSplatterOverlay
@export var start_round_override: int = 1
@export var skip_intro: bool = false
@export var splatter_on_round_ko: bool = false

var _aiming_shotgun: bool = false
var _busy_sequence: bool = false
var _dealer_loop_active: bool = false
var _intro_active: bool = false
var _active_shell_reveal_id: int = 0
var _round_transition_id: int = 0
var _hitstop_serial: int = 0
var _self_aim_cs: CollisionShape3D
var _ca_tween: Tween


func get_debug_state_line() -> String:
	if controller == null:
		return "controller=null"
	var s: GameState = controller.state
	var shells_left: int = s.chamber_live_remaining + s.chamber_blank_remaining
	return "round=%d phase=%d turn=%d dealer_hp=%d player_hp=%d shells=%d busy=%s" % [
		s.round_number,
		int(s.phase),
		int(s.current_turn),
		s.dealer_hp,
		s.player_hp,
		shells_left,
		str(_busy_sequence),
	]


func _ready() -> void:
	_resolve_dependencies()
	_self_aim_cs = get_node_or_null("RoomGeometry/Table/SelfAimZone/CollisionShape3D") as CollisionShape3D
	if _self_aim_cs != null and _self_aim_cs.shape is BoxShape3D:
		_self_aim_cs.position = Vector3(0.0, 0.80, 0.18)
		(_self_aim_cs.shape as BoxShape3D).size = Vector3(1.10, 0.16, 0.22)
		_self_aim_cs.disabled = true
	_connect_signals()
	call_deferred("_begin_match")


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _unhandled_input(event: InputEvent) -> void:
	if controller == null or _busy_sequence or _intro_active:
		return
	if controller.state.phase != GameTypes.RoundPhase.PLAYER_TURN:
		return

	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_1 or ke.keycode == KEY_S:
				get_viewport().set_input_as_handled()
				_try_player_shoot(GameTypes.ShootTarget.PLAYER)
			elif ke.keycode == KEY_2 or ke.keycode == KEY_D:
				get_viewport().set_input_as_handled()
				_try_player_shoot(GameTypes.ShootTarget.DEALER)
			elif ke.keycode == KEY_ESCAPE and _aiming_shotgun:
				get_viewport().set_input_as_handled()
				_cancel_aim()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed and _aiming_shotgun:
			get_viewport().set_input_as_handled()
			_cancel_aim()


func _resolve_dependencies() -> void:
	if controller == null:
		controller = get_node_or_null("GameController") as GameController
	if raycaster == null:
		raycaster = get_node_or_null("TableRaycaster") as TableRaycaster
	if shotgun_rig == null:
		shotgun_rig = get_node_or_null("ShotgunAnchor") as ShotgunRig
	if dealer_rig == null:
		dealer_rig = get_node_or_null("DealerAnchor") as DealerRig
	if charge_monitor == null:
		charge_monitor = get_node_or_null("ChargeMonitor") as ChargeMonitor
	if hud == null:
		hud = get_node_or_null("HUDLayer") as HUDOverlay
	if audio == null:
		audio = get_node_or_null("AudioDirector") as AudioDirector
	if items_presenter == null:
		items_presenter = get_node_or_null("TableItemsPresenter") as TableItemsPresenter
	if camera_rig == null:
		camera_rig = get_node_or_null("CameraRig") as CameraRig
	if retro_shader_rect == null:
		retro_shader_rect = get_node_or_null("PostProcessLayer/RetroShaderRect") as ColorRect
	if intro_director == null:
		intro_director = get_node_or_null("IntroDirector") as IntroDirector
	if blood_overlay == null:
		blood_overlay = get_node_or_null("BloodSplatterLayer") as BloodSplatterOverlay


func _begin_match() -> void:
	if controller == null:
		return
	Engine.time_scale = 1.0
	if blood_overlay != null:
		blood_overlay.reset()
	await get_tree().process_frame
	controller.auto_advance = false
	var should_play_intro: bool = (
		intro_director != null
		and not skip_intro
		and not intro_director.skip_intro
		and start_round_override <= 1
	)
	if should_play_intro:
		_intro_active = true
		intro_director.start_intro()
		return

	var waiver_node: IntroWaiver = get_node_or_null("IntroWaiver") as IntroWaiver
	if waiver_node != null:
		waiver_node.hide_immediately()
	_start_gameplay()


func _start_gameplay() -> void:
	if controller == null:
		return
	if start_round_override > 1:
		controller.start_round(start_round_override)
	else:
		controller.start_new_match()


func _on_intro_finished() -> void:
	_intro_active = false
	_start_gameplay()


func _connect_signals() -> void:
	if controller != null:
		controller.match_started.connect(_on_match_started)
		controller.round_started.connect(_on_round_started)
		controller.shells_loaded.connect(_on_shells_loaded)
		controller.items_distributed.connect(_on_items_distributed)
		controller.turn_changed.connect(_on_turn_changed)
		controller.turn_skipped_by_cuffs.connect(_on_turn_skipped_by_cuffs)
		controller.item_used.connect(_on_item_used)
		controller.item_rejected.connect(_on_item_rejected)
		controller.health_changed.connect(_on_health_changed)
		controller.sudden_death_triggered.connect(_on_sudden_death_triggered)
		controller.round_ended.connect(_on_round_ended)
		controller.match_ended.connect(_on_match_ended)

	if raycaster != null:
		raycaster.hovered_changed.connect(_on_hovered_changed)
		raycaster.clicked_target.connect(_on_clicked_target)

	if shotgun_rig != null:
		shotgun_rig.fired_impact.connect(_on_shotgun_fired_impact)

	if hud != null:
		hud.shoot_dealer_pressed.connect(func() -> void: _try_player_shoot(GameTypes.ShootTarget.DEALER))
		hud.shoot_self_pressed.connect(func() -> void: _try_player_shoot(GameTypes.ShootTarget.PLAYER))
		hud.cancel_aim_pressed.connect(_cancel_aim)
		hud.restart_match_pressed.connect(_on_restart_pressed)

	if intro_director != null:
		intro_director.intro_finished.connect(_on_intro_finished)


func _on_match_started() -> void:
	_round_transition_id += 1
	_hitstop_serial += 1
	Engine.time_scale = 1.0
	_set_aiming(false)
	_busy_sequence = false
	_dealer_loop_active = false
	if blood_overlay != null:
		blood_overlay.reset()
	if hud != null:
		hud.hide_match_end()
	if shotgun_rig != null:
		shotgun_rig.set_sawed(false)
	if dealer_rig != null:
		dealer_rig.set_cuffed(false)
		dealer_rig.reset_blood_spray()


func _on_round_started(round_number: int, _max_hp: int, items_per_load: int, has_sudden_death: bool) -> void:
	_set_aiming(false)
	if items_presenter != null and controller != null:
		items_presenter.sync_items(controller.state.player_items, controller.state.dealer_items)
	if hud != null:
		var subtitle: String = "FINAL ROUND" if has_sudden_death else ("ITEMS UNLOCKED" if items_per_load > 0 else "DOUBLE OR NOTHING")
		hud.show_toast("ROUND %d — %s" % [round_number, subtitle], 1.6)
	_refresh_status()


func _on_shells_loaded(live_count: int, blank_count: int, _load_index: int) -> void:
	_set_aiming(false)
	if shotgun_rig != null:
		shotgun_rig.set_sawed(false)
	if items_presenter != null:
		items_presenter.show_shell_reveal_tray(live_count, blank_count)
	if audio != null:
		audio.play_rack()
	if hud != null:
		hud.set_aim_prompt_visible(false)
		hud.show_toast("CHAMBER LOADED:  %d LIVE  |  %d BLANK" % [live_count, blank_count], 2.1)
		hud.set_hint("Inspecting chamber load...")
	_refresh_status()
	_schedule_shell_reveal_finish()


func _on_items_distributed(_player_new: Array[int], _dealer_new: Array[int]) -> void:
	if items_presenter != null and controller != null:
		items_presenter.sync_items(controller.state.player_items, controller.state.dealer_items)


func _schedule_shell_reveal_finish() -> void:
	if not is_inside_tree():
		return
	_active_shell_reveal_id += 1
	var my_id: int = _active_shell_reveal_id
	await get_tree().create_timer(1.8).timeout
	if not is_inside_tree():
		return
	if my_id == _active_shell_reveal_id and controller != null:
		if items_presenter != null:
			items_presenter.hide_shell_reveal_tray()
		controller.finish_shell_reveal()


func _on_turn_changed(current_turn: int) -> void:
	_set_aiming(false)
	_refresh_status()
	if hud != null:
		if current_turn == int(GameTypes.TurnOwner.PLAYER):
			hud.set_hint(_player_idle_hint())
		else:
			hud.set_hint("Dealer's turn...")
	if current_turn == int(GameTypes.TurnOwner.DEALER) and not _dealer_loop_active:
		_run_dealer_turn_loop()


func _on_turn_skipped_by_cuffs(skipped_owner: int) -> void:
	if dealer_rig != null:
		dealer_rig.set_cuffed(false)
	if hud != null:
		var who: String = "PLAYER" if skipped_owner == int(GameTypes.TurnOwner.PLAYER) else "DEALER"
		hud.show_toast("%s SKIPPED (HANDCUFFED)" % who, 1.8)
	_refresh_status()


func _on_item_used(actor: int, item_type: int, _slot_index: int, details: Dictionary) -> void:
	if audio != null:
		if item_type == int(GameTypes.ItemType.HANDCUFFS):
			audio.play_cuff()
		elif item_type == int(GameTypes.ItemType.BEER):
			audio.play_shell_eject()
		else:
			audio.play_item_use()

	if items_presenter != null and controller != null:
		items_presenter.sync_items(controller.state.player_items, controller.state.dealer_items)

	if item_type == int(GameTypes.ItemType.HAND_SAW) and shotgun_rig != null:
		shotgun_rig.set_sawed(true)
	elif item_type == int(GameTypes.ItemType.HANDCUFFS) and dealer_rig != null:
		dealer_rig.set_cuffed(int(details.get("cuffed_owner", -1)) == int(GameTypes.TurnOwner.DEALER))

	if hud != null:
		var actor_name: String = "YOU" if actor == int(GameTypes.TurnOwner.PLAYER) else "DEALER"
		var item_name: String = GameTypes.item_display_name(item_type as GameTypes.ItemType)
		if item_type == int(GameTypes.ItemType.MAGNIFYING_GLASS) and actor == int(GameTypes.TurnOwner.PLAYER):
			var peek_str: String = "LIVE" if int(details.get("peeked_shell", 0)) == int(GameTypes.ShellType.LIVE) else "BLANK"
			hud.show_toast("MAGNIFIER: CURRENT SHELL IS %s" % peek_str, 2.2)
		elif item_type == int(GameTypes.ItemType.BEER):
			var ejected_str: String = "LIVE" if int(details.get("ejected_shell", 0)) == int(GameTypes.ShellType.LIVE) else "BLANK"
			hud.show_toast("%s DRANK BEER — EJECTED %s" % [actor_name, ejected_str], 2.0)
		else:
			hud.show_toast("%s USED %s" % [actor_name, item_name.to_upper()], 1.6)
	_refresh_status()


func _on_item_rejected(actor: int, reason: String) -> void:
	if actor == int(GameTypes.TurnOwner.PLAYER) and hud != null:
		hud.show_toast(reason, 1.5)


func _on_health_changed(owner_id: int, new_hp: int, max_hp: int, sudden_death: bool) -> void:
	if charge_monitor != null:
		charge_monitor.update_charges(owner_id as GameTypes.TurnOwner, new_hp, max_hp, sudden_death)
	_refresh_status()


func _on_sudden_death_triggered(owner_id: int) -> void:
	if audio != null:
		audio.play_heartbeat()
	if hud != null:
		var who: String = "PLAYER" if owner_id == int(GameTypes.TurnOwner.PLAYER) else "DEALER"
		hud.show_toast("%s WIRES CUT — SUDDEN DEATH!" % who, 2.2)


func _on_round_ended(round_number: int, winner: int) -> void:
	if controller == null or not is_inside_tree():
		return
	if controller.state.phase == GameTypes.RoundPhase.ROUND_OVER:
		_round_transition_id += 1
		var my_transition: int = _round_transition_id
		var who: String = "YOU" if winner == int(GameTypes.TurnOwner.PLAYER) else "DEALER"
		if hud != null:
			hud.show_toast("ROUND %d WON BY %s" % [round_number, who], 1.8)
		await get_tree().create_timer(1.5).timeout
		if not is_inside_tree() or my_transition != _round_transition_id:
			return
		if hud != null:
			hud.pulse_blackout(0.35)
		await get_tree().create_timer(0.3).timeout
		if not is_inside_tree() or my_transition != _round_transition_id:
			return
		if controller != null and controller.state.phase == GameTypes.RoundPhase.ROUND_OVER:
			controller.advance_to_next_round()


func _on_match_ended(result: int) -> void:
	_set_aiming(false)
	if hud != null:
		hud.set_hint("")
		hud.show_match_end(result == int(GameTypes.MatchResult.PLAYER_WIN))


func _on_hovered_changed(target_kind: String, payload: int) -> void:
	if _intro_active:
		return
	var can_player_act: bool = (
		controller != null
		and controller.state.phase == GameTypes.RoundPhase.PLAYER_TURN
		and not _busy_sequence
	)
	if shotgun_rig != null:
		shotgun_rig.set_highlighted(can_player_act and not _aiming_shotgun and target_kind == "shotgun")
	if dealer_rig != null:
		dealer_rig.set_highlighted(can_player_act and _aiming_shotgun and target_kind == "dealer")
	if items_presenter != null:
		var hover_slot: int = payload if (can_player_act and not _aiming_shotgun and target_kind == "item_slot") else -1
		items_presenter.set_hovered_slot(hover_slot)

	if hud != null and can_player_act:
		var is_touch: bool = DisplayServer.is_touchscreen_available()
		if _aiming_shotgun:
			if target_kind == "dealer":
				hud.set_hint("Tap to Shoot Dealer" if is_touch else "Click to Shoot Dealer  [2/D]")
			elif target_kind == "self_zone":
				hud.set_hint("Tap to Shoot Self (Blank = Extra Turn)" if is_touch else "Click to Shoot Self (Blank = Extra Turn)  [1/S]")
			else:
				hud.set_hint(_aim_prompt_hint())
		else:
			if target_kind == "shotgun":
				hud.set_hint("Tap Shotgun to Aim" if is_touch else "Click Shotgun to Aim  |  [1/S] Self  [2/D] Dealer")
			elif target_kind == "item_slot" and payload >= 0 and payload < controller.state.player_items.size():
				var it: GameTypes.ItemType = controller.state.player_items[payload]
				hud.set_hint("%s — %s" % [GameTypes.item_display_name(it), GameTypes.item_description(it)])
			else:
				hud.set_hint(_player_idle_hint())


func _on_clicked_target(target_kind: String, payload: int) -> void:
	if controller == null or _busy_sequence or _intro_active:
		return
	if controller.state.phase != GameTypes.RoundPhase.PLAYER_TURN:
		return

	if target_kind == "shotgun" and not _aiming_shotgun:
		_set_aiming(true)
		if hud != null:
			hud.set_hint(_aim_prompt_hint())
		return

	if _aiming_shotgun:
		if target_kind == "dealer":
			_try_player_shoot(GameTypes.ShootTarget.DEALER)
		elif target_kind == "self_zone":
			_try_player_shoot(GameTypes.ShootTarget.PLAYER)
		return

	if target_kind == "item_slot" and payload >= 0:
		_try_player_use_item(payload)


func _cancel_aim() -> void:
	_set_aiming(false)
	if hud != null:
		hud.set_hint(_player_idle_hint())


func _player_idle_hint() -> String:
	if DisplayServer.is_touchscreen_available():
		return "Your turn — Tap Shotgun to aim or tap an Item"
	return "Your turn — Click Shotgun to aim  |  [1/S] Self  [2/D] Dealer"


func _aim_prompt_hint() -> String:
	if DisplayServer.is_touchscreen_available():
		return "Tap Dealer, Self, or a button below"
	return "Choose Target: Click Dealer [2/D] or Self [1/S]"


func _set_aiming(enabled: bool) -> void:
	_aiming_shotgun = enabled
	if _self_aim_cs != null:
		_self_aim_cs.disabled = not enabled
	if camera_rig != null:
		camera_rig.tilt_for_aim(enabled)
	if shotgun_rig != null:
		shotgun_rig.set_highlighted(enabled)
	if not enabled and dealer_rig != null:
		dealer_rig.set_highlighted(false)
	if hud != null:
		hud.set_aim_prompt_visible(enabled)


func _try_player_use_item(slot_index: int) -> void:
	if controller == null or _busy_sequence or not is_inside_tree():
		return
	if controller.state.phase != GameTypes.RoundPhase.PLAYER_TURN:
		return
	_busy_sequence = true
	var res: Dictionary = controller.use_item(GameTypes.TurnOwner.PLAYER, slot_index)
	if bool(res.get("ok", false)) and int(res.get("item", -1)) == int(GameTypes.ItemType.BEER):
		if shotgun_rig != null:
			await shotgun_rig.animate_beer_eject(int(res.get("ejected_shell", 0)) as GameTypes.ShellType)
		if is_inside_tree() and bool(res.get("chamber_empty", false)):
			controller.complete_pending_action()
	_busy_sequence = false


func _try_player_shoot(target: GameTypes.ShootTarget) -> void:
	if controller == null or _busy_sequence:
		return
	if controller.state.phase != GameTypes.RoundPhase.PLAYER_TURN:
		return
	_set_aiming(false)
	await _execute_shot_sequence(GameTypes.TurnOwner.PLAYER, target)


func _run_dealer_turn_loop() -> void:
	if _dealer_loop_active or controller == null or not is_inside_tree():
		return
	_dealer_loop_active = true
	while is_inside_tree() and controller != null and controller.state.phase == GameTypes.RoundPhase.DEALER_TURN:
		if dealer_rig != null:
			dealer_rig.animate_think_tilt()
		await get_tree().create_timer(0.65).timeout
		if not is_inside_tree() or controller == null or controller.state.phase != GameTypes.RoundPhase.DEALER_TURN:
			break

		var decision: Dictionary = DealerAI.choose_action(controller.state)
		var action: String = str(decision.get("action", "shoot"))
		if action == "use_item":
			var slot: int = int(decision.get("slot_index", -1))
			var res: Dictionary = controller.use_item(GameTypes.TurnOwner.DEALER, slot)
			if not bool(res.get("ok", false)):
				await _execute_shot_sequence(GameTypes.TurnOwner.DEALER, GameTypes.ShootTarget.PLAYER)
				continue
			if int(res.get("item", -1)) == int(GameTypes.ItemType.BEER):
				if shotgun_rig != null:
					await shotgun_rig.animate_beer_eject(int(res.get("ejected_shell", 0)) as GameTypes.ShellType)
				if is_inside_tree() and bool(res.get("chamber_empty", false)):
					controller.complete_pending_action()
					break
			if is_inside_tree() and controller.state.phase == GameTypes.RoundPhase.DEALER_TURN:
				await get_tree().create_timer(0.45).timeout
		else:
			var target: GameTypes.ShootTarget = int(decision.get("target", int(GameTypes.ShootTarget.PLAYER))) as GameTypes.ShootTarget
			await _execute_shot_sequence(GameTypes.TurnOwner.DEALER, target)
	_dealer_loop_active = false
	if is_inside_tree() and controller != null and controller.state.phase == GameTypes.RoundPhase.DEALER_TURN:
		call_deferred("_run_dealer_turn_loop")


func _execute_shot_sequence(shooter: GameTypes.TurnOwner, target: GameTypes.ShootTarget) -> void:
	if controller == null:
		return
	_busy_sequence = true
	var res: Dictionary = controller.shoot(shooter, target)
	if not bool(res.get("ok", false)):
		_busy_sequence = false
		return

	var shell: GameTypes.ShellType = int(res.get("shell", 0)) as GameTypes.ShellType
	if shotgun_rig != null:
		await shotgun_rig.animate_aim_and_fire(shooter, target, shell)
		shotgun_rig.set_sawed(false)
	if camera_rig != null:
		camera_rig.tilt_for_aim(false)

	if hud != null:
		var shell_word: String = "LIVE!" if shell == GameTypes.ShellType.LIVE else "BLANK"
		hud.show_toast(shell_word, 1.2)

	_busy_sequence = false
	controller.complete_pending_action()


func _on_shotgun_fired_impact(_shooter: int, target: int, shell_type: int) -> void:
	var is_live: bool = shell_type == int(GameTypes.ShellType.LIVE)
	if audio != null:
		if is_live:
			audio.play_shot_live()
			audio.play_hurt()
		else:
			audio.play_shot_blank()
		audio.play_shell_eject()

	if is_live:
		_pulse_chromatic_aberration()
		var is_player_fatal: bool = (
			target == int(GameTypes.ShootTarget.PLAYER)
			and controller != null
			and controller.state.player_hp <= 0
		)
		var is_dealer_ko: bool = (
			target == int(GameTypes.ShootTarget.DEALER)
			and controller != null
			and controller.state.dealer_hp <= 0
		)
		var is_match_ending_dealer: bool = is_dealer_ko and controller.state.round_number >= GameTypes.TOTAL_ROUNDS
		var trigger_dealer_splatter: bool = is_match_ending_dealer or (is_dealer_ko and splatter_on_round_ko)

		if is_player_fatal:
			if blood_overlay != null:
				blood_overlay.play_heavy_squirt()
			if audio != null:
				audio.play_blood_splatter()
			_trigger_brief_hitstop(0.07)
			if camera_rig != null:
				camera_rig.punch_shake(0.16)
		elif trigger_dealer_splatter:
			if dealer_rig != null:
				dealer_rig.play_blood_spray()
			if blood_overlay != null:
				blood_overlay.play_light_splatter(not is_match_ending_dealer)
			if audio != null:
				audio.play_blood_splatter()
			if camera_rig != null:
				camera_rig.punch_shake(0.085)
			if dealer_rig != null:
				dealer_rig.animate_hit_recoil()
		else:
			if camera_rig != null:
				camera_rig.punch_shake(0.11 if target == int(GameTypes.ShootTarget.PLAYER) else 0.065)
			if target == int(GameTypes.ShootTarget.PLAYER) and hud != null:
				hud.pulse_blackout(0.24)
			elif target == int(GameTypes.ShootTarget.DEALER) and dealer_rig != null:
				dealer_rig.animate_hit_recoil()


func _trigger_brief_hitstop(duration_sec: float) -> void:
	if not is_inside_tree():
		return
	_hitstop_serial += 1
	var my_serial: int = _hitstop_serial
	Engine.time_scale = 0.08
	get_tree().create_timer(duration_sec, true, false, true).timeout.connect(func() -> void:
		if _hitstop_serial == my_serial:
			Engine.time_scale = 1.0
	)


func _pulse_chromatic_aberration() -> void:
	if retro_shader_rect == null or not (retro_shader_rect.material is ShaderMaterial):
		return
	var sm: ShaderMaterial = retro_shader_rect.material as ShaderMaterial
	if _ca_tween != null and _ca_tween.is_valid():
		_ca_tween.kill()
	sm.set_shader_parameter("aberration_strength", 0.0095)
	_ca_tween = create_tween()
	_ca_tween.tween_method(
		func(v: float) -> void: sm.set_shader_parameter("aberration_strength", v),
		0.0095,
		0.0018,
		0.24
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _on_restart_pressed() -> void:
	if controller != null:
		controller.start_new_match()


func _refresh_status() -> void:
	if controller == null or hud == null:
		return
	var turn_str: String = "YOUR TURN" if controller.state.current_turn == GameTypes.TurnOwner.PLAYER else "DEALER TURN"
	if controller.state.phase == GameTypes.RoundPhase.SHELL_REVEAL:
		turn_str = "LOADING"
	elif controller.state.phase == GameTypes.RoundPhase.MATCH_OVER:
		turn_str = "MATCH OVER"

	var mods: Array[String] = []
	if controller.state.sawed_active:
		mods.append("SAWED 2x")
	if controller.state.cuffed_owner == int(GameTypes.TurnOwner.DEALER):
		mods.append("DEALER CUFFED")
	elif controller.state.cuffed_owner == int(GameTypes.TurnOwner.PLAYER):
		mods.append("YOU CUFFED")
	if controller.state.player_sudden_death:
		mods.append("YOUR WIRES CUT")
	if controller.state.dealer_sudden_death:
		mods.append("DEALER WIRES CUT")

	hud.update_status(controller.state.round_number, turn_str, "  |  ".join(mods))
