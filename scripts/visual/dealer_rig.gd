class_name DealerRig
extends Node3D
## Placeholder procedural animation rig for the masked Dealer.

@export var body_node: Node3D
@export var head_node: Node3D
@export var mask_node: MeshInstance3D

var _base_body_pos: Vector3 = Vector3.ZERO
var _base_head_rot: Vector3 = Vector3.ZERO
var _elapsed: float = 0.0
var _cuff_indicator: MeshInstance3D
var _is_highlighted: bool = false
var _default_mask_mat: Material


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
		(cs.shape as BoxShape3D).size = Vector3(0.62, 1.15, 0.48)

	_build_cuff_indicator()


func _process(delta: float) -> void:
	_elapsed += delta
	if body_node != null:
		body_node.position.y = _base_body_pos.y + sin(_elapsed * 1.4) * 0.012
	if head_node != null and not _is_highlighted:
		head_node.rotation.z = _base_head_rot.z + sin(_elapsed * 0.9) * 0.025


func set_cuffed(active: bool) -> void:
	if _cuff_indicator != null:
		_cuff_indicator.visible = active


func set_highlighted(active: bool) -> void:
	_is_highlighted = active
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
	if head_node == null:
		return
	var tw: Tween = create_tween()
	tw.tween_property(head_node, "rotation:z", _base_head_rot.z + 0.14, 0.25).set_trans(Tween.TRANS_SINE)
	tw.tween_property(head_node, "rotation:z", _base_head_rot.z, 0.3).set_trans(Tween.TRANS_SINE)


func animate_hit_recoil() -> void:
	if body_node == null:
		return
	var tw: Tween = create_tween()
	tw.tween_property(body_node, "rotation:x", -0.28, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(body_node, "rotation:x", 0.0, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished


func _build_cuff_indicator() -> void:
	if body_node == null:
		return
	_cuff_indicator = MeshInstance3D.new()
	var bar: BoxMesh = BoxMesh.new()
	bar.size = Vector3(0.56, 0.045, 0.045)
	_cuff_indicator.mesh = bar
	_cuff_indicator.position = Vector3(0.0, 0.36, 0.28)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.68, 0.72, 0.75)
	mat.metallic = 0.85
	mat.roughness = 0.3
	_cuff_indicator.set_surface_override_material(0, mat)
	_cuff_indicator.visible = false
	body_node.add_child(_cuff_indicator)
