class_name BloodSplatterOverlay
extends CanvasLayer
## Pixel-dithered crimson blood squirt & gravity drip overlay rendered above RetroShaderRect and below HUD text.

const SHADER_PATH: String = "res://shaders/blood_splatter.gdshader"
const TEX_HEAVY: String = "res://assets/textures/blood_splatter_heavy.png"
const TEX_LIGHT: String = "res://assets/textures/blood_splatter_light.png"

var _root: Control
var _rect: ColorRect
var _mat: ShaderMaterial
var _tex_heavy: Texture2D
var _tex_light: Texture2D
var _tween: Tween


func _ready() -> void:
	layer = 15
	_tex_heavy = load(TEX_HEAVY) as Texture2D
	_tex_light = load(TEX_LIGHT) as Texture2D
	_build_overlay()
	reset()


func play_heavy_squirt() -> void:
	_start_squirt(_tex_heavy, 0.11, 3.4, 1.0, 1.0, false)


func play_light_splatter(auto_fade: bool = false) -> void:
	_start_squirt(_tex_light, 0.10, 2.5, 0.0, 0.92, auto_fade)


func reset() -> void:
	_kill_tween()
	visible = false
	if _mat != null:
		_mat.set_shader_parameter("squirt_progress", 0.0)
		_mat.set_shader_parameter("drip_progress", 0.0)
		_mat.set_shader_parameter("vignette_flash", 0.0)
		_mat.set_shader_parameter("master_alpha", 1.0)


func is_mouse_passthrough_safe() -> bool:
	return _root != null and _rect != null and _root.mouse_filter == Control.MOUSE_FILTER_IGNORE and _rect.mouse_filter == Control.MOUSE_FILTER_IGNORE


func _start_squirt(
	tex: Texture2D,
	squirt_dur: float,
	drip_dur: float,
	flash_start: float,
	alpha_target: float,
	auto_fade: bool
) -> void:
	if _mat == null:
		return
	_kill_tween()
	if tex != null:
		_mat.set_shader_parameter("splatter_tex", tex)
	_mat.set_shader_parameter("squirt_progress", 0.0)
	_mat.set_shader_parameter("drip_progress", 0.0)
	_mat.set_shader_parameter("vignette_flash", flash_start)
	_mat.set_shader_parameter("master_alpha", alpha_target)
	visible = true

	_tween = create_tween()
	_tween.set_ignore_time_scale(true)
	_tween.set_parallel(true)
	_tween.tween_method(
		func(v: float) -> void:
			if _mat != null:
				_mat.set_shader_parameter("squirt_progress", v),
		0.0,
		1.0,
		squirt_dur
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	if flash_start > 0.0:
		_tween.tween_method(
			func(v: float) -> void:
				if _mat != null:
					_mat.set_shader_parameter("vignette_flash", v),
			flash_start,
			0.0,
			0.55
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_tween.tween_method(
		func(v: float) -> void:
			if _mat != null:
				_mat.set_shader_parameter("drip_progress", v),
		0.0,
		1.0,
		drip_dur
	).set_delay(0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	if auto_fade:
		_tween.chain().tween_interval(0.9)
		_tween.chain().tween_method(
			func(v: float) -> void:
				if _mat != null:
					_mat.set_shader_parameter("master_alpha", v),
			alpha_target,
			0.0,
			0.65
		).set_trans(Tween.TRANS_SINE)
		_tween.chain().tween_callback(func() -> void:
			visible = false
		)


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()


func _build_overlay() -> void:
	_root = Control.new()
	_root.name = "BloodOverlayRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_rect = ColorRect.new()
	_rect.name = "BloodSplatterRect"
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.color = Color.WHITE
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sh: Shader = load(SHADER_PATH) as Shader
	_mat = ShaderMaterial.new()
	if sh != null:
		_mat.shader = sh
	if _tex_heavy != null:
		_mat.set_shader_parameter("splatter_tex", _tex_heavy)
	_mat.set_shader_parameter("virtual_resolution", Vector2(320.0, 180.0))
	_rect.material = _mat
	_root.add_child(_rect)
