class_name DealerRig
extends Node3D
## Dealer presentation rig using MonsterPSX.fbx with idle sway, cuffs, and hit recoil.

const MODEL_DEALER: String = "res://assets/models/the_wrapper/MonsterPSX.fbx"
const TEX_DEALER: String = "res://assets/models/the_wrapper/MonsterPSX_Diffuse.png"

@export var body_node: Node3D
@export var head_node: Node3D
@export var mask_node: MeshInstance3D

var _base_body_pos: Vector3 = Vector3.ZERO
var _base_head_rot: Vector3 = Vector3.ZERO
var _elapsed: float = 0.0
var _cuff_indicator: MeshInstance3D
var _is_highlighted: bool = false
var _default_mask_mat: Material

var _dealer_model_root: Node3D
var _dealer_mesh: MeshInstance3D
var _dealer_default_mat: StandardMaterial3D
var _dealer_highlight_mat: StandardMaterial3D
var _intro_pose_active: bool = false
var _intro_tilt_tween: Tween
var _blood_particles: CPUParticles3D


func _ready() -> void:
	if body_node == null and has_node("DealerBody"):
		body_node = get_node("DealerBody") as Node3D
	if head_node == null and has_node("DealerBody/Head"):
		head_node = get_node("DealerBody/Head") as Node3D
	if mask_node == null and has_node("DealerBody/Head/Mask"):
		mask_node = get_node("DealerBody/Head/Mask") as MeshInstance3D

	if body_node != null:
		_base_body_pos = body_node.position
	if head_node != null:
		_base_head_rot = head_node.rotation
	if mask_node != null:
		_default_mask_mat = mask_node.get_surface_override_material(0)

	var cs: CollisionShape3D = get_node_or_null("DealerCollider/CollisionShape3D") as CollisionShape3D
	if cs != null and cs.shape is BoxShape3D:
		cs.position = Vector3(0.0, 0.88, 0.0)
		(cs.shape as BoxShape3D).size = Vector3(0.82, 1.35, 0.62)

	_mount_dealer_model()
	_build_cuff_indicator()
	_build_blood_particles()


func _process(delta: float) -> void:
	_elapsed += delta
	if body_node != null and not _intro_pose_active:
		body_node.position.y = _base_body_pos.y + sin(_elapsed * 1.4) * 0.012
	if _dealer_model_root != null and not _is_highlighted and not _intro_pose_active:
		_dealer_model_root.rotation.z = sin(_elapsed * 0.9) * 0.018
	elif head_node != null and not _is_highlighted and not _intro_pose_active:
		head_node.rotation.z = _base_head_rot.z + sin(_elapsed * 0.9) * 0.025


func animate_intro_head_tilt(target_rad: float, duration: float) -> void:
	var target: Node3D = _dealer_model_root if _dealer_model_root != null else head_node
	if target == null:
		return
	_intro_pose_active = true
	if _intro_tilt_tween != null and _intro_tilt_tween.is_valid():
		_intro_tilt_tween.kill()
	var base_z: float = 0.0 if _dealer_model_root != null else _base_head_rot.z
	_intro_tilt_tween = create_tween()
	_intro_tilt_tween.tween_property(target, "rotation:z", base_z + target_rad, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func reset_intro_pose() -> void:
	_intro_pose_active = false
	if _intro_tilt_tween != null and _intro_tilt_tween.is_valid():
		_intro_tilt_tween.kill()
	if _dealer_model_root != null:
		_dealer_model_root.rotation.z = 0.0
	if head_node != null:
		head_node.rotation = _base_head_rot
	if body_node != null:
		body_node.position = _base_body_pos
		body_node.rotation = Vector3.ZERO


func set_cuffed(active: bool) -> void:
	if _cuff_indicator != null:
		_cuff_indicator.visible = active


func set_highlighted(active: bool) -> void:
	_is_highlighted = active
	if _dealer_mesh != null and _dealer_default_mat != null:
		_dealer_mesh.set_surface_override_material(0, _dealer_highlight_mat if active else _dealer_default_mat)
		return

	if mask_node == null:
		return
	if active:
		var hl: StandardMaterial3D = StandardMaterial3D.new()
		hl.albedo_color = Color(0.95, 0.85, 0.55)
		hl.emission_enabled = true
		hl.emission = Color(0.35, 0.25, 0.08)
		mask_node.set_surface_override_material(0, hl)
	else:
		mask_node.set_surface_override_material(0, _default_mask_mat)


func animate_think_tilt() -> void:
	var target: Node3D = _dealer_model_root if _dealer_model_root != null else head_node
	if target == null:
		return
	var base_z: float = 0.0 if _dealer_model_root != null else _base_head_rot.z
	var tw: Tween = create_tween()
	tw.tween_property(target, "rotation:z", base_z + 0.09, 0.25).set_trans(Tween.TRANS_SINE)
	tw.tween_property(target, "rotation:z", base_z, 0.3).set_trans(Tween.TRANS_SINE)


func animate_hit_recoil() -> void:
	if body_node == null:
		return
	var tw: Tween = create_tween()
	tw.tween_property(body_node, "rotation:x", -0.28, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(body_node, "rotation:x", 0.0, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished


func _mount_dealer_model() -> void:
	if body_node == null:
		return
	var ps: PackedScene = load(MODEL_DEALER) as PackedScene
	if ps == null:
		return
	var inst: Node3D = ps.instantiate() as Node3D
	if inst == null:
		return

	AssetMaterialHelper.hide_matching_nodes(inst, "WGT_")
	AssetMaterialHelper.bind_surface_texture(inst, -1, TEX_DEALER, false, 0.90, Color(0.88, 0.88, 0.86), 0.12)
	_dealer_model_root = AssetMaterialHelper.fit_into_anchor(inst, 1.72, true, -0.22)
	_dealer_mesh = _find_named_mesh(inst, "MonsterPSX")

	if _dealer_mesh != null:
		var base_mat: Material = _dealer_mesh.get_active_material(0)
		if base_mat is StandardMaterial3D:
			_dealer_default_mat = base_mat as StandardMaterial3D
			_dealer_highlight_mat = _dealer_default_mat.duplicate() as StandardMaterial3D
			_dealer_highlight_mat.emission_enabled = true
			_dealer_highlight_mat.emission = Color(0.28, 0.22, 0.08)

	# Hide greybox primitives while keeping DealerBody + DealerCollider intact.
	for child in body_node.get_children():
		if child is MeshInstance3D:
			(child as MeshInstance3D).visible = false
	body_node.add_child(_dealer_model_root)


func _find_named_mesh(root: Node, target_name: String) -> MeshInstance3D:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		for c in cur.get_children():
			stack.append(c)
		if cur is MeshInstance3D and cur.name == target_name:
			return cur as MeshInstance3D
	return null


func _build_cuff_indicator() -> void:
	if body_node == null:
		return
	_cuff_indicator = MeshInstance3D.new()
	var bar: BoxMesh = BoxMesh.new()
	bar.size = Vector3(0.56, 0.045, 0.045)
	_cuff_indicator.mesh = bar
	_cuff_indicator.position = Vector3(0.0, 0.42, 0.28)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.68, 0.72, 0.75)
	mat.metallic = 0.85
	mat.roughness = 0.3
	_cuff_indicator.set_surface_override_material(0, mat)
	_cuff_indicator.visible = false
	body_node.add_child(_cuff_indicator)


func play_blood_spray() -> void:
	if _blood_particles == null:
		return
	_blood_particles.restart()
	_blood_particles.emitting = true


func reset_blood_spray() -> void:
	if _blood_particles != null:
		_blood_particles.emitting = false


func _build_blood_particles() -> void:
	if body_node == null:
		return
	_blood_particles = CPUParticles3D.new()
	_blood_particles.name = "DealerBloodBurst"
	_blood_particles.position = Vector3(0.0, 1.02, 0.08)
	_blood_particles.one_shot = true
	_blood_particles.emitting = false
	_blood_particles.amount = 34
	_blood_particles.explosiveness = 0.94
	_blood_particles.lifetime = 0.9
	_blood_particles.randomness = 0.35
	_blood_particles.direction = Vector3(0.0, 0.62, -0.78)
	_blood_particles.spread = 54.0
	_blood_particles.initial_velocity_min = 2.8
	_blood_particles.initial_velocity_max = 5.8
	_blood_particles.gravity = Vector3(0.0, -9.8, 0.0)
	_blood_particles.damping_min = 0.5
	_blood_particles.damping_max = 1.4
	_blood_particles.scale_amount_min = 0.5
	_blood_particles.scale_amount_max = 1.4

	var drop_mesh: BoxMesh = BoxMesh.new()
	drop_mesh.size = Vector3(0.032, 0.032, 0.032)
	var drop_mat: StandardMaterial3D = StandardMaterial3D.new()
	drop_mat.albedo_color = Color(0.45, 0.04, 0.055)
	drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_mesh.material = drop_mat
	_blood_particles.mesh = drop_mesh
	body_node.add_child(_blood_particles)
