class_name CameraRig
extends Node3D
## Seated first-person camera rig with aim lean, subtle sway, and live-shot punch shake.

@export var camera: Camera3D

var _base_cam_pos: Vector3 = Vector3.ZERO
var _base_fov: float = 54.0
var _elapsed: float = 0.0
var _shake_offset: Vector3 = Vector3.ZERO
var _shake_strength: float = 0.0
var _intro_override: bool = false


func _ready() -> void:
	if camera == null and has_node("PlayerCamera"):
		camera = get_node("PlayerCamera") as Camera3D
	if camera != null:
		_base_cam_pos = camera.position
		_base_fov = camera.fov


func set_intro_override(enabled: bool) -> void:
	_intro_override = enabled


func restore_rest_transform(world_xf: Transform3D, fov_deg: float) -> void:
	if camera == null:
		return
	camera.global_transform = world_xf
	camera.fov = fov_deg


func _process(delta: float) -> void:
	_elapsed += delta
	if camera == null or _intro_override:
		return

	var idle_y: float = sin(_elapsed * 1.1) * 0.004
	var idle_x: float = cos(_elapsed * 0.7) * 0.003

	if _shake_strength > 0.001:
		_shake_offset = Vector3(
			sin(_elapsed * 67.0) * _shake_strength,
			cos(_elapsed * 83.0) * _shake_strength,
			0.0
		)
		_shake_strength = lerpf(_shake_strength, 0.0, minf(1.0, delta * 12.0))
	else:
		_shake_offset = Vector3.ZERO
		_shake_strength = 0.0

	camera.position = _base_cam_pos + Vector3(idle_x, idle_y, 0.0) + _shake_offset


func tilt_for_aim(aiming: bool) -> void:
	if camera == null:
		return
	var target_fov: float = _base_fov - 4.0 if aiming else _base_fov
	var tw: Tween = create_tween()
	tw.tween_property(camera, "fov", target_fov, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func punch_shake(intensity: float = 0.075) -> void:
	_shake_strength = maxf(_shake_strength, intensity)
