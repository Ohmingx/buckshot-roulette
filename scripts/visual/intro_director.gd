class_name IntroDirector
extends Node
## Slow-burn 5-act in-engine cold-open director using existing scene rigs, lighting, and retro shader.

signal intro_finished()

const TITLE_TEXT: String = "LEDGER // 04"

const ACT2_LINES: Array[String] = [
	"Your creditor called ahead. Said you were out of options.",
	"Good news. He cleared your balance with me. Just one signature.",
]

const ACT3_LINES: Array[String] = [
	"Don't mind the crossed-out ones. Terrible posture. Always rushed the second turn.",
	"I don't even keep the money. I just like watching people do the math when it's pointed at their own chin.",
]

const ACT4_LINES: Array[String] = [
	"Relax. I wired the monitor myself. First two mistakes just sting—keeps the evening from ending early.",
	"Three rounds. Survive the ledger, the door opens.",
]

const ACT5_CLOSING_LINE: String = "Now… let's see how lucky you feel."

@export var skip_intro: bool = false
@export var camera_rig: CameraRig
@export var dealer_rig: DealerRig
@export var shotgun_rig: ShotgunRig
@export var charge_monitor: ChargeMonitor
@export var waiver: IntroWaiver
@export var hud: HUDOverlay
@export var audio: AudioDirector
@export var raycaster: TableRaycaster

var _overhead_spot: SpotLight3D
var _lamp_bulb: MeshInstance3D
var _bulb_mat: StandardMaterial3D
var _dealer_rim_light: OmniLight3D

var _rest_spot_energy: float = 10.5
var _rest_bulb_emission: float = 3.0
var _rest_rim_energy: float = 1.6
var _rest_cam_xf: Transform3D = Transform3D.IDENTITY
var _rest_cam_fov: float = 54.0
var _captured_rest: bool = false

var _canvas: CanvasLayer
var _root_ctrl: Control
var _blackout: ColorRect
var _title_label: Label
var _caption_bg: ColorRect
var _caption_label: Label
var _skip_button: Button

var _run_id: int = 0
var _active: bool = false
var _waiting_for_sign: bool = false
var _signed_triggered: bool = false
var _advance_requested: bool = false
var _can_advance_input: bool = false
var _hovered_waiver: bool = false
var _cam_tween: Tween
var _title_tween: Tween


func _ready() -> void:
	_resolve_references()
	_build_intro_ui()
	_capture_rest_state()
	if raycaster != null:
		raycaster.hovered_changed.connect(_on_ray_hovered_changed)
		raycaster.clicked_target.connect(_on_ray_clicked_target)


func is_active() -> bool:
	return _active


func get_debug_state() -> String:
	return "active=%s waiting_sign=%s signed=%s" % [str(_active), str(_waiting_for_sign), str(_signed_triggered)]


func start_intro() -> void:
	_resolve_references()
	_capture_rest_state()
	if skip_intro:
		finish_immediately()
		return

	_run_id += 1
	var my_run: int = _run_id
	_active = true
	_waiting_for_sign = false
	_signed_triggered = false
	_advance_requested = false
	_can_advance_input = false
	_hovered_waiver = false

	_prepare_intro_stage()
	await _run_sequence(my_run)


func skip_now() -> void:
	if not _active:
		return
	_run_id += 1
	_cleanup_and_restore(true)
	_active = false
	intro_finished.emit()


func finish_immediately() -> void:
	_run_id += 1
	_cleanup_and_restore(true)
	_active = false
	intro_finished.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return

	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_ESCAPE:
				get_viewport().set_input_as_handled()
				skip_now()
				return
			if _waiting_for_sign and ke.keycode == KEY_SPACE:
				get_viewport().set_input_as_handled()
				_trigger_sign()
				return
			if _can_advance_input and ke.keycode == KEY_SPACE:
				get_viewport().set_input_as_handled()
				_advance_requested = true
				return
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if _can_advance_input and not _waiting_for_sign:
				get_viewport().set_input_as_handled()
				_advance_requested = true


func _on_ray_hovered_changed(target_kind: String, _payload: int) -> void:
	if not _active:
		return
	_hovered_waiver = _waiting_for_sign and not _signed_triggered and target_kind == "waiver"
	if waiver != null:
		waiver.set_highlighted(_hovered_waiver)


func _on_ray_clicked_target(target_kind: String, _payload: int) -> void:
	if not _active:
		return
	if _waiting_for_sign and not _signed_triggered and target_kind == "waiver":
		_trigger_sign()


func _trigger_sign() -> void:
	if _waiting_for_sign and not _signed_triggered:
		_signed_triggered = true


func _run_sequence(my_run: int) -> void:
	# --- ACT 1: LOCKED IN (~10s) ---
	var low_table_xf: Transform3D = _make_look_xf(Vector3(0.0, 0.99, 0.56), Vector3(0.0, 0.80, -0.08))
	_set_camera_instant(low_table_xf, 52.0)

	if not await _wait_seconds(my_run, 1.15):
		return

	if audio != null:
		audio.play_door_lock()
		audio.set_ambience_level(-22.0, -24.0)

	if not await _wait_seconds(my_run, 0.85):
		return

	# Slow overhead bulb flicker on + curtain lift while staring at scarred tabletop.
	if audio != null:
		audio.play_light_flicker()
		audio.set_ambience_level(-16.0, -20.0)
	_flicker_lamp_on()
	var tw_fade: Tween = create_tween()
	tw_fade.tween_property(_blackout, "color:a", 0.0, 2.2).set_trans(Tween.TRANS_SINE)

	# Quiet atmospheric hold + subtle fading title (~5.5s with no dialogue).
	_show_title_card(2.6)
	if not await _wait_seconds(my_run, 6.2):
		return

	# --- ACT 2: THE DEAL & THE LAST ONES (~16s) ---
	var corner_xf: Transform3D = _make_look_xf(Vector3(-0.18, 1.18, 0.64), Vector3(-1.35, 0.78, -1.55))
	await _tween_camera(my_run, low_table_xf, 52.0, corner_xf, 50.0, 3.0)
	if my_run != _run_id or not is_inside_tree():
		return

	if not await _wait_seconds(my_run, 0.9):
		return

	var waiver_xf: Transform3D = _make_look_xf(Vector3(0.03, 1.15, 0.59), Vector3(0.03, 0.803, 0.455))
	if audio != null:
		audio.play_paper_rustle()
	await _tween_camera(my_run, corner_xf, 50.0, waiver_xf, 48.0, 2.8)
	if my_run != _run_id or not is_inside_tree():
		return

	if not await _speak_line(my_run, ACT2_LINES[0], 2.8):
		return
	if not await _wait_seconds(my_run, 0.65):
		return
	if not await _speak_line(my_run, ACT2_LINES[1], 2.9):
		return
	_clear_caption()

	# --- ACT 3: THE PSYCHOPATH (~18s) ---
	var mid_gun_xf: Transform3D = _make_look_xf(Vector3(0.0, 1.16, 0.66), Vector3(0.0, 0.84, -0.05))
	var dealer_xf: Transform3D = _make_look_xf(Vector3(0.0, 1.29, 0.66), Vector3(0.0, 1.36, -0.82))
	await _tween_camera(my_run, waiver_xf, 48.0, mid_gun_xf, 46.0, 1.7)
	if my_run != _run_id or not is_inside_tree():
		return

	if dealer_rig != null:
		dealer_rig.animate_intro_head_tilt(0.16, 2.4)
	_dim_spot_for_dealer(true)
	await _tween_camera(my_run, mid_gun_xf, 46.0, dealer_xf, 44.0, 2.1)
	if my_run != _run_id or not is_inside_tree():
		return

	if not await _speak_line(my_run, ACT3_LINES[0], 3.1):
		return
	if not await _wait_seconds(my_run, 0.7):
		return
	if not await _speak_line(my_run, ACT3_LINES[1], 3.3):
		return
	_clear_caption()

	# --- ACT 4: THE MONITOR (~12s) ---
	var monitor_xf: Transform3D = _make_look_xf(Vector3(0.32, 1.09, 0.24), Vector3(0.70, 0.91, -0.34))
	_dim_spot_for_dealer(false)
	await _tween_camera(my_run, dealer_xf, 44.0, monitor_xf, 40.0, 2.3)
	if my_run != _run_id or not is_inside_tree():
		return

	if audio != null:
		audio.set_crt_static_active(true)
	_power_up_monitor_sequence(my_run)

	if not await _speak_line(my_run, ACT4_LINES[0], 2.9):
		return
	if not await _wait_seconds(my_run, 0.55):
		return

	var center_re_xf: Transform3D = _make_look_xf(Vector3(0.0, 1.24, 0.80), Vector3(0.0, 0.95, -0.25))
	_tween_camera_nonblocking(monitor_xf, 40.0, center_re_xf, 52.0, 2.6)
	if not await _speak_line(my_run, ACT4_LINES[1], 2.5):
		return
	if audio != null:
		audio.set_crt_static_active(false)
	_clear_caption()

	# --- ACT 5: INTERACTIVE SIGN-OFF ---
	var sign_xf: Transform3D = _make_look_xf(Vector3(0.03, 1.15, 0.59), Vector3(0.03, 0.803, 0.45))
	if dealer_rig != null:
		dealer_rig.reset_intro_pose()
	await _tween_camera(my_run, _get_current_cam_xf(), _get_current_cam_fov(), sign_xf, 48.0, 1.5)
	if my_run != _run_id or not is_inside_tree():
		return

	_waiting_for_sign = true
	if waiver != null:
		waiver.set_interactive(true)
	_set_caption_static("Tap Waiver to Sign" if DisplayServer.is_touchscreen_available() else "Click Waiver or [Space] to Sign")

	while my_run == _run_id and is_inside_tree() and not _signed_triggered:
		await get_tree().process_frame

	if my_run != _run_id or not is_inside_tree():
		return

	_waiting_for_sign = false
	_clear_caption()
	if waiver != null:
		waiver.play_sign_reveal()
	if audio != null:
		audio.play_sign_stamp()

	if not await _wait_seconds(my_run, 0.65):
		return

	if waiver != null:
		await waiver.slide_out_and_hide()
	if my_run != _run_id or not is_inside_tree():
		return

	await _tween_camera(my_run, sign_xf, 48.0, _rest_cam_xf, _rest_cam_fov, 1.4)
	if my_run != _run_id or not is_inside_tree():
		return

	if not await _speak_line(my_run, ACT5_CLOSING_LINE, 1.9, false):
		return

	_cleanup_and_restore(false)
	_active = false
	intro_finished.emit()


func _speak_line(my_run: int, text_str: String, hold_seconds: float, allow_advance: bool = true) -> bool:
	if my_run != _run_id or not is_inside_tree():
		return false
	_advance_requested = false
	_can_advance_input = allow_advance

	_caption_bg.visible = true
	_caption_label.visible = true
	_caption_label.text = text_str
	_caption_label.visible_characters = 0

	var total_chars: int = text_str.length()
	var char_delay: float = 0.041
	var tick_counter: int = 0
	for i in range(1, total_chars + 1):
		if my_run != _run_id or not is_inside_tree():
			_can_advance_input = false
			return false
		if _advance_requested:
			_advance_requested = false
			_caption_label.visible_characters = -1
			break
		_caption_label.visible_characters = i
		var ch: String = text_str.substr(i - 1, 1)
		if ch != " " and (tick_counter % 2 == 0) and audio != null:
			audio.play_type_tick()
		tick_counter += 1
		var step_wait: float = char_delay * (2.6 if ch in [".", "—", "…"] else 1.0)
		var elapsed: float = 0.0
		while elapsed < step_wait:
			await get_tree().process_frame
			elapsed += get_process_delta_time()
			if my_run != _run_id or not is_inside_tree():
				_can_advance_input = false
				return false
			if _advance_requested:
				break

	_caption_label.visible_characters = -1
	var waited: float = 0.0
	while waited < hold_seconds:
		await get_tree().process_frame
		waited += get_process_delta_time()
		if my_run != _run_id or not is_inside_tree():
			_can_advance_input = false
			return false
		if _advance_requested:
			_advance_requested = false
			break

	_can_advance_input = false
	return true


func _wait_seconds(my_run: int, duration: float) -> bool:
	var waited: float = 0.0
	while waited < duration:
		await get_tree().process_frame
		waited += get_process_delta_time()
		if my_run != _run_id or not is_inside_tree():
			return false
		if _advance_requested and _can_advance_input:
			_advance_requested = false
			return true
	return true


func _power_up_monitor_sequence(my_run: int) -> void:
	var steps: Array[Array] = [
		[false, 0],
		[true, 0],
		[false, 1],
		[true, 1],
	]
	for pair in steps:
		if not await _wait_seconds(my_run, 0.42):
			return
		if charge_monitor != null:
			charge_monitor.set_single_pip_lit(bool(pair[0]), int(pair[1]), true, 2)
		if audio != null:
			audio.play_crt_relay()


func _prepare_intro_stage() -> void:
	if hud != null:
		hud.set_gameplay_hud_visible(false)
	if camera_rig != null:
		camera_rig.set_intro_override(true)
	if charge_monitor != null:
		charge_monitor.set_all_dark()
	if waiver != null:
		waiver.reset_for_intro()
	if dealer_rig != null:
		dealer_rig.reset_intro_pose()
	if _overhead_spot != null:
		_overhead_spot.light_energy = 0.0
	if _bulb_mat != null:
		_bulb_mat.emission_energy_multiplier = 0.0
	if _dealer_rim_light != null:
		_dealer_rim_light.light_energy = 0.25
	if audio != null:
		audio.set_ambience_level(-42.0, -44.0)
	_canvas.visible = true
	_blackout.color = Color(0.0, 0.0, 0.0, 1.0)
	_title_label.modulate.a = 0.0
	_title_label.visible = false
	_clear_caption()
	if _skip_button != null:
		_skip_button.visible = true


func _cleanup_and_restore(immediate_waiver_hide: bool) -> void:
	_waiting_for_sign = false
	_can_advance_input = false
	_advance_requested = false
	if _cam_tween != null and _cam_tween.is_valid():
		_cam_tween.kill()
	if _title_tween != null and _title_tween.is_valid():
		_title_tween.kill()
	if audio != null:
		audio.set_crt_static_active(false)
		audio.set_ambience_level(-16.0, -20.0)
	if waiver != null and immediate_waiver_hide:
		waiver.hide_immediately()
	if dealer_rig != null:
		dealer_rig.reset_intro_pose()
	if _overhead_spot != null:
		_overhead_spot.light_energy = _rest_spot_energy
	if _bulb_mat != null:
		_bulb_mat.emission_energy_multiplier = _rest_bulb_emission
	if _dealer_rim_light != null:
		_dealer_rim_light.light_energy = _rest_rim_energy
	if camera_rig != null:
		camera_rig.restore_rest_transform(_rest_cam_xf, _rest_cam_fov)
		camera_rig.set_intro_override(false)
	if _canvas != null:
		_canvas.visible = false
	if hud != null:
		hud.set_gameplay_hud_visible(true)


func _flicker_lamp_on() -> void:
	var tw: Tween = create_tween()
	var stages: Array[Array] = [
		[0.08, 3.2, 0.9],
		[0.06, 0.3, 0.1],
		[0.09, 6.4, 1.9],
		[0.07, 1.1, 0.35],
		[0.14, 9.6, 2.8],
		[0.12, 4.5, 1.4],
		[0.45, _rest_spot_energy, _rest_bulb_emission],
	]
	for st in stages:
		var dur: float = float(st[0])
		var spot_e: float = float(st[1])
		var bulb_e: float = float(st[2])
		if _overhead_spot != null:
			tw.tween_property(_overhead_spot, "light_energy", spot_e, dur)
		if _bulb_mat != null:
			tw.parallel().tween_property(_bulb_mat, "emission_energy_multiplier", bulb_e, dur)
	if _dealer_rim_light != null:
		tw.parallel().tween_property(_dealer_rim_light, "light_energy", _rest_rim_energy, 1.1)


func _dim_spot_for_dealer(dimmed: bool) -> void:
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	if _overhead_spot != null:
		tw.tween_property(_overhead_spot, "light_energy", 6.8 if dimmed else _rest_spot_energy, 1.4).set_trans(Tween.TRANS_SINE)
	if _dealer_rim_light != null:
		tw.tween_property(_dealer_rim_light, "light_energy", 2.15 if dimmed else _rest_rim_energy, 1.4).set_trans(Tween.TRANS_SINE)


func _show_title_card(hold_seconds: float) -> void:
	if _title_tween != null and _title_tween.is_valid():
		_title_tween.kill()
	_title_label.text = TITLE_TEXT
	_title_label.modulate.a = 0.0
	_title_label.visible = true
	_title_tween = create_tween()
	_title_tween.tween_interval(1.1)
	_title_tween.tween_property(_title_label, "modulate:a", 0.88, 1.1).set_trans(Tween.TRANS_SINE)
	_title_tween.tween_interval(hold_seconds)
	_title_tween.tween_property(_title_label, "modulate:a", 0.0, 1.4).set_trans(Tween.TRANS_SINE)
	_title_tween.tween_callback(func() -> void:
		if _title_label != null:
			_title_label.visible = false
	)


func _set_caption_static(text_str: String) -> void:
	_caption_bg.visible = true
	_caption_label.visible = true
	_caption_label.visible_characters = -1
	_caption_label.text = text_str


func _clear_caption() -> void:
	if _caption_bg != null:
		_caption_bg.visible = false
	if _caption_label != null:
		_caption_label.visible = false
		_caption_label.text = ""


func _make_look_xf(world_pos: Vector3, look_target: Vector3) -> Transform3D:
	var dir: Vector3 = (look_target - world_pos).normalized()
	var basis: Basis = Basis.looking_at(dir, Vector3.UP)
	return Transform3D(basis, world_pos)


func _get_current_cam_xf() -> Transform3D:
	if camera_rig != null and camera_rig.camera != null:
		return camera_rig.camera.global_transform
	return _rest_cam_xf


func _get_current_cam_fov() -> float:
	if camera_rig != null and camera_rig.camera != null:
		return camera_rig.camera.fov
	return _rest_cam_fov


func _set_camera_instant(world_xf: Transform3D, fov: float) -> void:
	if camera_rig != null and camera_rig.camera != null:
		camera_rig.camera.global_transform = world_xf
		camera_rig.camera.fov = fov


func _tween_camera(
	my_run: int,
	from_xf: Transform3D,
	from_fov: float,
	to_xf: Transform3D,
	to_fov: float,
	duration: float
) -> void:
	if camera_rig == null or camera_rig.camera == null:
		return
	if _cam_tween != null and _cam_tween.is_valid():
		_cam_tween.kill()
	var cam: Camera3D = camera_rig.camera
	_cam_tween = create_tween()
	_cam_tween.tween_method(
		func(t: float) -> void:
			if cam != null and is_inside_tree():
				cam.global_transform = from_xf.interpolate_with(to_xf, t)
				cam.fov = lerpf(from_fov, to_fov, t),
		0.0,
		1.0,
		duration
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _cam_tween.finished
	if my_run != _run_id or not is_inside_tree():
		return


func _tween_camera_nonblocking(
	from_xf: Transform3D,
	from_fov: float,
	to_xf: Transform3D,
	to_fov: float,
	duration: float
) -> void:
	if camera_rig == null or camera_rig.camera == null:
		return
	if _cam_tween != null and _cam_tween.is_valid():
		_cam_tween.kill()
	var cam: Camera3D = camera_rig.camera
	_cam_tween = create_tween()
	_cam_tween.tween_method(
		func(t: float) -> void:
			if cam != null and is_inside_tree():
				cam.global_transform = from_xf.interpolate_with(to_xf, t)
				cam.fov = lerpf(from_fov, to_fov, t),
		0.0,
		1.0,
		duration
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _resolve_references() -> void:
	var main_node: Node = get_parent()
	if main_node == null:
		return
	if camera_rig == null:
		camera_rig = main_node.get_node_or_null("CameraRig") as CameraRig
	if dealer_rig == null:
		dealer_rig = main_node.get_node_or_null("DealerAnchor") as DealerRig
	if shotgun_rig == null:
		shotgun_rig = main_node.get_node_or_null("ShotgunAnchor") as ShotgunRig
	if charge_monitor == null:
		charge_monitor = main_node.get_node_or_null("ChargeMonitor") as ChargeMonitor
	if waiver == null:
		waiver = main_node.get_node_or_null("IntroWaiver") as IntroWaiver
	if hud == null:
		hud = main_node.get_node_or_null("HUDLayer") as HUDOverlay
	if audio == null:
		audio = main_node.get_node_or_null("AudioDirector") as AudioDirector
	if raycaster == null:
		raycaster = main_node.get_node_or_null("TableRaycaster") as TableRaycaster
	_overhead_spot = main_node.get_node_or_null("RoomGeometry/OverheadLamp/OverheadSpot") as SpotLight3D
	_lamp_bulb = main_node.get_node_or_null("RoomGeometry/OverheadLamp/Bulb") as MeshInstance3D
	if _lamp_bulb != null:
		var mat: Material = _lamp_bulb.get_active_material(0)
		if mat is StandardMaterial3D:
			_bulb_mat = mat as StandardMaterial3D
	_dealer_rim_light = main_node.get_node_or_null("RoomGeometry/DealerRimLight") as OmniLight3D


func _capture_rest_state() -> void:
	if _captured_rest:
		return
	_captured_rest = true
	if _overhead_spot != null:
		_rest_spot_energy = _overhead_spot.light_energy
	if _bulb_mat != null:
		_rest_bulb_emission = _bulb_mat.emission_energy_multiplier
	if _dealer_rim_light != null:
		_rest_rim_energy = _dealer_rim_light.light_energy
	if camera_rig != null and camera_rig.camera != null:
		_rest_cam_xf = camera_rig.camera.global_transform
		_rest_cam_fov = camera_rig.camera.fov


func _build_intro_ui() -> void:
	_canvas = CanvasLayer.new()
	_canvas.name = "IntroCanvas"
	_canvas.layer = 19
	_canvas.visible = false
	add_child(_canvas)

	_root_ctrl = Control.new()
	_root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_root_ctrl)

	_blackout = ColorRect.new()
	_blackout.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blackout.color = Color(0.0, 0.0, 0.0, 0.0)
	_blackout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_ctrl.add_child(_blackout)

	_title_label = Label.new()
	_title_label.set_anchors_preset(Control.PRESET_CENTER)
	_title_label.offset_left = -220
	_title_label.offset_right = 220
	_title_label.offset_top = -36
	_title_label.offset_bottom = 36
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 24)
	_title_label.add_theme_color_override("font_color", Color(0.86, 0.80, 0.56))
	_title_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
	_title_label.add_theme_constant_override("outline_size", 5)
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_label.visible = false
	_root_ctrl.add_child(_title_label)

	_caption_bg = ColorRect.new()
	_caption_bg.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_caption_bg.offset_top = -66
	_caption_bg.offset_bottom = -12
	_caption_bg.color = Color(0.015, 0.02, 0.018, 0.72)
	_caption_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_bg.visible = false
	_root_ctrl.add_child(_caption_bg)

	_caption_label = Label.new()
	_caption_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_caption_label.offset_left = 140
	_caption_label.offset_right = -140
	_caption_label.offset_top = -64
	_caption_label.offset_bottom = -14
	_caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption_label.add_theme_font_size_override("font_size", 16)
	_caption_label.add_theme_color_override("font_color", Color(0.94, 0.90, 0.70))
	_caption_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.98))
	_caption_label.add_theme_constant_override("outline_size", 4)
	_caption_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_label.visible = false
	_root_ctrl.add_child(_caption_label)

	_skip_button = Button.new()
	_skip_button.name = "SkipIntroButton"
	_skip_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_skip_button.offset_left = -124
	_skip_button.offset_right = -14
	_skip_button.offset_top = -54
	_skip_button.offset_bottom = -12
	_skip_button.custom_minimum_size = Vector2(110, 42)
	_skip_button.text = "Skip" if DisplayServer.is_touchscreen_available() else "[Esc] Skip"
	_skip_button.focus_mode = Control.FOCUS_NONE
	_skip_button.add_theme_font_size_override("font_size", 14)
	_skip_button.add_theme_color_override("font_color", Color(0.86, 0.83, 0.66, 0.90))
	var skip_sb: StyleBoxFlat = StyleBoxFlat.new()
	skip_sb.bg_color = Color(0.04, 0.05, 0.04, 0.72)
	skip_sb.border_color = Color(0.45, 0.43, 0.30, 0.55)
	skip_sb.set_border_width_all(1)
	skip_sb.set_content_margin_all(8)
	_skip_button.add_theme_stylebox_override("normal", skip_sb)
	var skip_hover: StyleBoxFlat = skip_sb.duplicate() as StyleBoxFlat
	skip_hover.bg_color = Color(0.14, 0.16, 0.12, 0.88)
	_skip_button.add_theme_stylebox_override("hover", skip_hover)
	_skip_button.add_theme_stylebox_override("pressed", skip_hover)
	_skip_button.pressed.connect(skip_now)
	_root_ctrl.add_child(_skip_button)
