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
var _hint_bg: ColorRect
var _hint_label: Label
var _aim_bar: HBoxContainer
var _end_panel: PanelContainer
var _end_title: Label
var _fade_rect: ColorRect
var _fade_tween: Tween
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


func set_gameplay_hud_visible(visible_state: bool) -> void:
	if _status_label != null:
		_status_label.visible = visible_state
	if _hint_bg != null:
		_hint_bg.visible = visible_state
	if _hint_label != null:
		_hint_label.visible = visible_state
	if not visible_state:
		if _toast_label != null:
			_toast_label.visible = false
		if _aim_bar != null:
			_aim_bar.visible = false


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
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_rect.color.a = 0.92
	_fade_tween = create_tween()
	_fade_tween.tween_interval(hold_seconds)
	_fade_tween.tween_property(_fade_rect, "color:a", 0.0, 0.35).set_trans(Tween.TRANS_QUAD)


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

	_hint_bg = ColorRect.new()
	_hint_bg.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_hint_bg.offset_top = -42
	_hint_bg.offset_bottom = -6
	_hint_bg.color = Color(0.015, 0.02, 0.018, 0.72)
	_hint_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hint_bg)

	_hint_label = Label.new()
	_hint_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_hint_label.offset_top = -39
	_hint_label.offset_bottom = -9
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint_label.add_theme_font_size_override("font_size", 15)
	_hint_label.add_theme_color_override("font_color", Color(0.95, 0.92, 0.72))
	_hint_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.98))
	_hint_label.add_theme_constant_override("outline_size", 4)
	_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hint_label)

	var is_touch: bool = DisplayServer.is_touchscreen_available()

	_aim_bar = HBoxContainer.new()
	_aim_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_aim_bar.offset_left = -280
	_aim_bar.offset_right = 280
	_aim_bar.offset_top = -104
	_aim_bar.offset_bottom = -48
	_aim_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_aim_bar.add_theme_constant_override("separation", 16)
	_aim_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aim_bar.visible = false
	_root.add_child(_aim_bar)

	var btn_dealer: Button = Button.new()
	btn_dealer.text = "Shoot Dealer" if is_touch else "Shoot Dealer [2/D]"
	btn_dealer.custom_minimum_size = Vector2(168, 50)
	_style_touch_button(btn_dealer, Color(0.55, 0.16, 0.12))
	btn_dealer.pressed.connect(func() -> void: shoot_dealer_pressed.emit())
	_aim_bar.add_child(btn_dealer)

	var btn_self: Button = Button.new()
	btn_self.text = "Shoot Self" if is_touch else "Shoot Self [1/S]"
	btn_self.custom_minimum_size = Vector2(160, 50)
	_style_touch_button(btn_self, Color(0.26, 0.36, 0.22))
	btn_self.pressed.connect(func() -> void: shoot_self_pressed.emit())
	_aim_bar.add_child(btn_self)

	var btn_cancel: Button = Button.new()
	btn_cancel.text = "Cancel" if is_touch else "Cancel [Esc]"
	btn_cancel.custom_minimum_size = Vector2(128, 50)
	_style_touch_button(btn_cancel, Color(0.22, 0.22, 0.20))
	btn_cancel.pressed.connect(func() -> void: cancel_aim_pressed.emit())
	_aim_bar.add_child(btn_cancel)

	_end_panel = PanelContainer.new()
	_end_panel.set_anchors_preset(Control.PRESET_CENTER)
	_end_panel.offset_left = -220
	_end_panel.offset_right = 220
	_end_panel.offset_top = -95
	_end_panel.offset_bottom = 95
	var panel_sb: StyleBoxFlat = StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.03, 0.035, 0.03, 0.90)
	panel_sb.border_color = Color(0.45, 0.42, 0.28, 0.85)
	panel_sb.set_border_width_all(2)
	panel_sb.set_content_margin_all(20)
	_end_panel.add_theme_stylebox_override("panel", panel_sb)
	_end_panel.visible = false
	_root.add_child(_end_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 18)
	_end_panel.add_child(vbox)

	_end_title = Label.new()
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_font_size_override("font_size", 24)
	_end_title.add_theme_color_override("font_color", Color(0.95, 0.8, 0.45))
	_end_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_end_title)

	var btn_restart: Button = Button.new()
	btn_restart.text = "Play Again"
	btn_restart.custom_minimum_size = Vector2(220, 54)
	_style_touch_button(btn_restart, Color(0.32, 0.34, 0.20))
	btn_restart.pressed.connect(func() -> void: restart_match_pressed.emit())
	vbox.add_child(btn_restart)

	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade_rect)


func _style_touch_button(btn: Button, accent: Color) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 16)
	btn.add_theme_color_override("font_color", Color(0.95, 0.92, 0.78))
	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = Color(0.06, 0.07, 0.06, 0.92)
	normal.border_color = accent
	normal.set_border_width_all(2)
	normal.set_content_margin_all(10)
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(accent.r * 0.45, accent.g * 0.45, accent.b * 0.45, 0.95)
	var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(accent.r * 0.65, accent.g * 0.65, accent.b * 0.65, 0.98)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
