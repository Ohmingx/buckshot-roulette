class_name IntroWaiver
extends Node3D
## Foreground Release Waiver prop with Nearest-filtered PSX texture, signature reveal, and slide tweens.

const TEX_WAIVER: String = "res://assets/textures/waiver_sheet.png"

@export var rest_position: Vector3 = Vector3(0.03, 0.8035, 0.41)
@export var rest_yaw_rad: float = 0.09

var _paper_root: Node3D
var _sheet_mesh: MeshInstance3D
var _base_mat: StandardMaterial3D
var _hl_mat: StandardMaterial3D
var _collider: StaticBody3D
var _collision_shape: CollisionShape3D
var _signature_group: Node3D
var _stamp_label: Label3D
var _slide_tween: Tween
var _signed: bool = false


func _ready() -> void:
	position = rest_position
	rotation = Vector3(0.0, rest_yaw_rad, 0.0)
	_build_waiver_mesh()
	_build_signature_mark()
	_build_collider()
	set_interactive(false)


func reset_for_intro() -> void:
	_kill_tween()
	_signed = false
	visible = true
	position = rest_position
	rotation = Vector3(0.0, rest_yaw_rad, 0.0)
	if _signature_group != null:
		_signature_group.visible = false
	if _stamp_label != null:
		_stamp_label.visible = false
	set_highlighted(false)
	set_interactive(false)


func set_interactive(enabled: bool) -> void:
	if _collision_shape != null:
		_collision_shape.disabled = not enabled
	if not enabled:
		set_highlighted(false)


func set_highlighted(active: bool) -> void:
	if _sheet_mesh == null or _base_mat == null or _hl_mat == null:
		return
	var can_hl: bool = active and visible and not _signed
	_sheet_mesh.set_surface_override_material(0, _hl_mat if can_hl else _base_mat)


func play_sign_reveal() -> void:
	if _signed:
		return
	_signed = true
	set_interactive(false)
	if _signature_group != null:
		_signature_group.visible = true
		_signature_group.scale = Vector3(0.05, 1.0, 1.0)
		var tw_sig: Tween = create_tween()
		tw_sig.tween_property(_signature_group, "scale:x", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if _stamp_label != null:
		_stamp_label.visible = true
		_stamp_label.scale = Vector3(1.45, 1.45, 1.45)
		var tw_stamp: Tween = create_tween()
		tw_stamp.tween_interval(0.18)
		tw_stamp.tween_property(_stamp_label, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func slide_out_and_hide() -> void:
	_kill_tween()
	set_interactive(false)
	_slide_tween = create_tween()
	_slide_tween.set_parallel(true)
	_slide_tween.tween_property(self, "position", rest_position + Vector3(-0.34, -0.002, 0.28), 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_slide_tween.tween_property(self, "rotation:y", rest_yaw_rad - 0.35, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await _slide_tween.finished
	if is_inside_tree():
		visible = false


func hide_immediately() -> void:
	_kill_tween()
	set_interactive(false)
	visible = false


func _kill_tween() -> void:
	if _slide_tween != null and _slide_tween.is_valid():
		_slide_tween.kill()


func _build_waiver_mesh() -> void:
	_paper_root = Node3D.new()
	_paper_root.name = "WaiverMeshRoot"
	add_child(_paper_root)

	# Thin dark backing card for crisp tabletop contact shadow and paper thickness.
	var backing: MeshInstance3D = MeshInstance3D.new()
	var back_box: BoxMesh = BoxMesh.new()
	back_box.size = Vector3(0.22, 0.0018, 0.295)
	backing.mesh = back_box
	var back_mat: StandardMaterial3D = StandardMaterial3D.new()
	back_mat.albedo_color = Color(0.24, 0.21, 0.15)
	back_mat.roughness = 0.96
	back_mat.metallic_specular = 0.02
	backing.set_surface_override_material(0, back_mat)
	_paper_root.add_child(backing)

	# Top printed waiver face with Nearest filtering and high roughness.
	_sheet_mesh = MeshInstance3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.22, 0.295)
	_sheet_mesh.mesh = quad
	_sheet_mesh.position = Vector3(0.0, 0.0013, 0.0)
	_sheet_mesh.rotation_degrees = Vector3(-90.0, 0.0, 0.0)

	var tex: Texture2D = load(TEX_WAIVER) as Texture2D
	_base_mat = StandardMaterial3D.new()
	if tex != null:
		_base_mat.albedo_texture = tex
	_base_mat.albedo_color = Color(0.86, 0.84, 0.78)
	_base_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_base_mat.roughness = 0.96
	_base_mat.metallic = 0.0
	_base_mat.metallic_specular = 0.04

	_hl_mat = _base_mat.duplicate() as StandardMaterial3D
	_hl_mat.emission_enabled = true
	_hl_mat.emission = Color(0.24, 0.20, 0.10)
	_hl_mat.emission_energy_multiplier = 0.55

	_sheet_mesh.set_surface_override_material(0, _base_mat)
	_paper_root.add_child(_sheet_mesh)


func _build_signature_mark() -> void:
	_signature_group = Node3D.new()
	_signature_group.name = "InkSignature"
	# Positioned over the 4th signature line near the bottom of the 0.22 x 0.295 sheet.
	_signature_group.position = Vector3(-0.048, 0.0022, 0.112)
	_signature_group.visible = false
	add_child(_signature_group)

	var ink_mat: StandardMaterial3D = StandardMaterial3D.new()
	ink_mat.albedo_color = Color(0.08, 0.05, 0.05)
	ink_mat.roughness = 0.92
	ink_mat.metallic_specular = 0.05

	var seg_offsets: Array[Vector3] = [
		Vector3(0.014, 0.0, -0.003),
		Vector3(0.036, 0.0, 0.002),
		Vector3(0.058, 0.0, -0.004),
		Vector3(0.082, 0.0, 0.001),
		Vector3(0.106, 0.0, -0.002),
	]
	var seg_rots: Array[float] = [-0.28, 0.34, -0.22, 0.26, -0.15]
	var seg_box: BoxMesh = BoxMesh.new()
	seg_box.size = Vector3(0.032, 0.0012, 0.0055)

	for i in seg_offsets.size():
		var stroke: MeshInstance3D = MeshInstance3D.new()
		stroke.mesh = seg_box
		stroke.position = seg_offsets[i]
		stroke.rotation.y = seg_rots[i]
		stroke.set_surface_override_material(0, ink_mat)
		_signature_group.add_child(stroke)

	_stamp_label = Label3D.new()
	_stamp_label.name = "AcceptedStamp"
	_stamp_label.text = "ACCEPTED"
	_stamp_label.position = Vector3(0.042, 0.0028, 0.068)
	_stamp_label.rotation_degrees = Vector3(-90.0, -9.0, 0.0)
	_stamp_label.pixel_size = 0.0011
	_stamp_label.font_size = 24
	_stamp_label.outline_size = 3
	_stamp_label.modulate = Color(0.68, 0.14, 0.11, 0.92)
	_stamp_label.outline_modulate = Color(0.15, 0.04, 0.04, 0.85)
	_stamp_label.shaded = false
	_stamp_label.visible = false
	add_child(_stamp_label)


func _build_collider() -> void:
	_collider = StaticBody3D.new()
	_collider.name = "WaiverCollider"
	_collider.set_meta("interact_kind", "waiver")
	add_child(_collider)

	_collision_shape = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.30, 0.06, 0.38)
	_collision_shape.shape = box
	_collision_shape.position = Vector3(0.0, 0.015, 0.0)
	_collider.add_child(_collision_shape)
