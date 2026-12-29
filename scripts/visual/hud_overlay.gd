class_name HUDOverlay
extends CanvasLayer
## Minimal retro HUD overlay for turn/round status, shell reveal toast, aim prompts, and match restart.

signal shoot_dealer_pressed()
signal shoot_self_pressed()
signal cancel_aim_pressed()
signal restart_match_pressed()

var _root: Control
var _status_label: Label
var _toast_label: Label
var _hint_label: Label
var _aim_bar: HBoxContainer
var _end_panel: PanelContainer
var _end_title: Label
var _fade_rect: ColorRect
var _toast_serial: int = 0


func _ready() -> void:
	layer = 20
	_build_ui()


func update_status(round_num: int, turn_text: String, modifiers_text: String) -> void:
	if _status_label == null:
		return
	var text: String = "ROUND %d / %d   |   %s" % [round_num, GameTypes.TOTAL_ROUNDS, turn_text]
	if not modifiers_text.is_empty():
		text += "\n" + modifiers_text
	_status_label.text = text


func show_toast(message: String, duration: float = 2.0) -> void:
	if _toast_label == null:
		return
	_toast_serial += 1
	var my_serial: int = _toast_serial
	_toast_label.text = message
	_toast_label.visible = not message.is_empty()
	if duration > 0.0 and not message.is_empty():
		get_tree().create_timer(duration).timeout.connect(func() -> void:
			if _toast_serial == my_serial and _toast_label != null:
				_toast_label.visible = false
		)


func set_hint(text: String) -> void:
	if _hint_label != null:
		_hint_label.text = text


func set_aim_prompt_visible(visible_state: bool) -> void:
	if _aim_bar != null:
		_aim_bar.visible = visible_state


func show_match_end(player_won: bool) -> void:
	if _end_panel == null or _end_title == null:
		return
	_end_title.text = "YOU SURVIVED — VICTORY" if player_won else "FLATLINED — YOU DIED"
	_end_panel.visible = true


func hide_match_end() -> void:
	if _end_panel != null:
		_end_panel.visible = false


func pulse_blackout(hold_seconds: float = 0.28) -> void:
	if _fade_rect == null:
		return
	_fade_rect.color.a = 0.92
	var tw: Tween = create_tween()
	tw.tween_interval(hold_seconds)
	tw.tween_property(_fade_rect, "color:a", 0.0, 0.35).set_trans(Tween.TRANS_QUAD)


func _build_ui() -> void:
	_root = Control.new()
	_root.name = "HUDRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_status_label = Label.new()
	_status_label.position = Vector2(20, 16)
	_status_label.add_theme_font_size_override("font_size", 18)
	_status_label.add_theme_color_override("font_color", Color(0.92, 0.9, 0.68))
	_status_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
	_status_label.add_theme_constant_override("outline_size", 4)
	_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_status_label)

	_toast_label = Label.new()
	_toast_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast_label.offset_top = 48
	_toast_label.offset_bottom = 90
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 22)
	_toast_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	_toast_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
	_toast_label.add_theme_constant_override("outline_size", 5)
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_label.visible = false
	_root.add_child(_toast_label)

	_hint_label = Label.new()
	_hint_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_hint_label.offset_top = -46
	_hint_label.offset_bottom = -14
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.add_theme_font_size_override("font_size", 16)
	_hint_label.add_theme_color_override("font_color", Color(0.85, 0.86, 0.68))
	_hint_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
	_hint_label.add_theme_constant_override("outline_size", 4)
	_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hint_label)

	_aim_bar = HBoxContainer.new()
	_aim_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_aim_bar.offset_left = -190
	_aim_bar.offset_right = 190
	_aim_bar.offset_top = -104
	_aim_bar.offset_bottom = -60
	_aim_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_aim_bar.add_theme_constant_override("separation", 12)
	_aim_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aim_bar.visible = false
	_root.add_child(_aim_bar)

	var btn_dealer: Button = Button.new()
	btn_dealer.text = "Shoot Dealer"
	btn_dealer.pressed.connect(func() -> void: shoot_dealer_pressed.emit())
	_aim_bar.add_child(btn_dealer)

	var btn_self: Button = Button.new()
	btn_self.text = "Shoot Self"
	btn_self.pressed.connect(func() -> void: shoot_self_pressed.emit())
	_aim_bar.add_child(btn_self)

	var btn_cancel: Button = Button.new()
	btn_cancel.text = "Cancel"
	btn_cancel.pressed.connect(func() -> void: cancel_aim_pressed.emit())
	_aim_bar.add_child(btn_cancel)

	_end_panel = PanelContainer.new()
	_end_panel.set_anchors_preset(Control.PRESET_CENTER)
	_end_panel.offset_left = -180
	_end_panel.offset_right = 180
	_end_panel.offset_top = -70
	_end_panel.offset_bottom = 70
	_end_panel.visible = false
	_root.add_child(_end_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 14)
	_end_panel.add_child(vbox)

	_end_title = Label.new()
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_font_size_override("font_size", 22)
	_end_title.add_theme_color_override("font_color", Color(0.95, 0.8, 0.45))
	vbox.add_child(_end_title)

	var btn_restart: Button = Button.new()
	btn_restart.text = "Play Again"
	btn_restart.pressed.connect(func() -> void: restart_match_pressed.emit())
	vbox.add_child(btn_restart)

	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade_rect)
