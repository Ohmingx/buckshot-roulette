class_name ShotgunRig
extends Node3D
## Procedural tween rig for shotgun aiming, dramatic fire recoil, barrel saw-off, and shell ejection.

signal fired_impact(shooter: int, target: int, shell_type: int)

const MODEL_STANDARD: String = "res://assets/models/doctor_shotgun/PSXShotgunPack[FIXED]/Files/pumpActionShotgun/Fbx/PumpActionShotgun.fbx"
const MODEL_SAWED: String = "res://assets/models/doctor_shotgun/PSXShotgunPack[FIXED]/Files/pumpActionShotgun/Fbx/SawedOffPumpActionShotgun.fbx"
const TEX_SHOTGUN: String = "res://assets/models/doctor_shotgun/PSXShotgunPack[FIXED]/Files/pumpActionShotgun/Textures/PAShotgunText.png"

@export var model_node: Node3D
@export var barrel_node: MeshInstance3D
@export var pump_node: MeshInstance3D

var _rest_pos: Vector3 = Vector3.ZERO
var _rest_rot: Vector3 = Vector3(0.0, PI * 0.5, 0.0)
var _muzzle_flash: OmniLight3D
var _is_aiming: bool = false

var _standard_rig: Node3D
var _sawed_rig: Node3D
var _standard_pump: MeshInstance3D
var _sawed_pump: MeshInstance3D
var _is_sawed: bool = false

var _mat_shell_live: StandardMaterial3D
var _mat_shell_blank: StandardMaterial3D


func _ready() -> void:
	if model_node == null and has_node("ShotgunModel"):
		model_node = get_node("ShotgunModel") as Node3D
	if barrel_node == null and has_node("ShotgunModel/Barrel"):
		barrel_node = get_node("ShotgunModel/Barrel") as MeshInstance3D
	if pump_node == null and has_node("ShotgunModel/Pump"):
		pump_node = get_node("ShotgunModel/Pump") as MeshInstance3D

	if model_node != null:
		_rest_pos = model_node.position
		_rest_rot = model_node.rotation

	var cs: CollisionShape3D = get_node_or_null("ShotgunCollider/CollisionShape3D") as CollisionShape3D
	if cs != null and cs.shape is BoxShape3D:
		cs.position = Vector3(0.0, 0.07, 0.0)
		(cs.shape as BoxShape3D).size = Vector3(1.06, 0.22, 0.26)

	_mount_fbx_models()
	_build_muzzle_flash()
	_init_shell_materials()


func set_sawed(active: bool) -> void:
	_is_sawed = active
	if _standard_rig != null and _sawed_rig != null:
		_standard_rig.visible = not active
		_sawed_rig.visible = active
		return

	if barrel_node == null:
		return
	if active:
		barrel_node.scale = Vector3(1.0, 0.52, 1.0)
		barrel_node.position = Vector3(0.0, 0.018, -0.28)
	else:
		barrel_node.scale = Vector3.ONE
		barrel_node.position = Vector3(0.0, 0.018, -0.4)


func set_highlighted(active: bool) -> void:
	if model_node == null or _is_aiming:
		return
	var target_y: float = _rest_pos.y + (0.032 if active else 0.0)
	var tw: Tween = create_tween()
	tw.tween_property(model_node, "position:y", target_y, 0.12).set_trans(Tween.TRANS_QUAD)


func animate_aim_and_fire(
	shooter: GameTypes.TurnOwner,
	target: GameTypes.ShootTarget,
	shell: GameTypes.ShellType
) -> void:
	if model_node == null:
		fired_impact.emit(int(shooter), int(target), int(shell))
		return

	_is_aiming = true
	var aim_pos: Vector3
	var aim_yaw: float
	if shooter == GameTypes.TurnOwner.PLAYER:
		if target == GameTypes.ShootTarget.DEALER:
			aim_pos = Vector3(0.0, 0.24, 0.34)
			aim_yaw = 0.0
		else:
			aim_pos = Vector3(0.0, 0.26, 0.42)
			aim_yaw = PI
	else:
		if target == GameTypes.ShootTarget.PLAYER:
			aim_pos = Vector3(0.0, 0.24, -0.34)
			aim_yaw = PI
		else:
			aim_pos = Vector3(0.0, 0.26, -0.42)
			aim_yaw = 0.0

	var tw_aim: Tween = create_tween()
	tw_aim.set_parallel(true)
	tw_aim.tween_property(model_node, "position", aim_pos, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_aim.tween_property(model_node, "rotation", Vector3(0.0, aim_yaw, 0.0), 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw_aim.finished

	# Dramatic beat before pulling the trigger.
	if not is_inside_tree():
		_is_aiming = false
		return
	await get_tree().create_timer(0.45).timeout

	fired_impact.emit(int(shooter), int(target), int(shell))

	if shell == GameTypes.ShellType.LIVE:
		if _muzzle_flash != null:
			_muzzle_flash.light_energy = 12.0
			_muzzle_flash.visible = true
		var recoil_dir: Vector3 = model_node.transform.basis.z * 0.14
		var tw_recoil: Tween = create_tween()
		tw_recoil.tween_property(model_node, "position", aim_pos + recoil_dir + Vector3(0.0, 0.05, 0.0), 0.06)
		tw_recoil.tween_property(model_node, "rotation:x", 0.18 if aim_yaw == 0.0 else -0.18, 0.06)
		await tw_recoil.finished
		if _muzzle_flash != null:
			_muzzle_flash.visible = false
	else:
		var tw_click: Tween = create_tween()
		tw_click.tween_property(model_node, "position:y", aim_pos.y - 0.015, 0.05)
		tw_click.tween_property(model_node, "position:y", aim_pos.y, 0.07)
		await tw_click.finished

	await _animate_rack_and_eject(shell)

	var tw_rest: Tween = create_tween()
	tw_rest.set_parallel(true)
	tw_rest.tween_property(model_node, "position", _rest_pos, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw_rest.tween_property(model_node, "rotation", _rest_rot, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tw_rest.finished
	_is_aiming = false


func animate_beer_eject(shell: GameTypes.ShellType) -> void:
	if model_node == null:
		return
	_is_aiming = true
	var tw_lift: Tween = create_tween()
	tw_lift.tween_property(model_node, "position:y", _rest_pos.y + 0.14, 0.18).set_trans(Tween.TRANS_QUAD)
	await tw_lift.finished
	await _animate_rack_and_eject(shell)
	var tw_drop: Tween = create_tween()
	tw_drop.tween_property(model_node, "position", _rest_pos, 0.18).set_trans(Tween.TRANS_QUAD)
	await tw_drop.finished
	_is_aiming = false


func _animate_rack_and_eject(shell: GameTypes.ShellType) -> void:
	var active_pump: MeshInstance3D = _sawed_pump if _is_sawed else _standard_pump
	if active_pump != null:
		var p_rest: float = active_pump.position.x
		var tw_pump: Tween = create_tween()
		tw_pump.tween_property(active_pump, "position:x", p_rest - 0.12, 0.09)
		tw_pump.tween_property(active_pump, "position:x", p_rest, 0.09)
		_spawn_ejecting_shell(shell)
		await tw_pump.finished
	elif pump_node != null:
		var p_rest_z: float = pump_node.position.z
		var tw_fb: Tween = create_tween()
		tw_fb.tween_property(pump_node, "position:z", p_rest_z + 0.09, 0.09)
		tw_fb.tween_property(pump_node, "position:z", p_rest_z, 0.09)
		_spawn_ejecting_shell(shell)
		await tw_fb.finished
	else:
		_spawn_ejecting_shell(shell)
		await get_tree().create_timer(0.18).timeout


func _spawn_ejecting_shell(shell: GameTypes.ShellType) -> void:
	if model_node == null:
		return
	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.014
	cyl.bottom_radius = 0.014
	cyl.height = 0.055
	mesh_inst.mesh = cyl
	mesh_inst.set_surface_override_material(
		0,
		_mat_shell_live if shell == GameTypes.ShellType.LIVE else _mat_shell_blank
	)
	add_child(mesh_inst)
	mesh_inst.global_position = model_node.global_position + Vector3(0.05, 0.06, 0.0)
	mesh_inst.rotation = Vector3(0.4, 0.3, 1.1)

	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(mesh_inst, "global_position", mesh_inst.global_position + Vector3(0.28, 0.24, 0.12), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mesh_inst, "rotation", Vector3(3.2, 1.8, 4.0), 0.45)
	tw.chain().tween_property(mesh_inst, "global_position:y", -0.02, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(mesh_inst.queue_free)


func _mount_fbx_models() -> void:
	if model_node == null:
		return
	_standard_rig = _load_shotgun_variant(MODEL_STANDARD, 0.96)
	_sawed_rig = _load_shotgun_variant(MODEL_SAWED, 0.62)
	if _standard_rig != null and _sawed_rig != null:
		# Hide greybox primitives now that real PSX shotgun meshes are mounted.
		for child in model_node.get_children():
			if child is MeshInstance3D:
				(child as MeshInstance3D).visible = false
		_standard_pump = _find_pump_mesh(_standard_rig)
		_sawed_pump = _find_pump_mesh(_sawed_rig)
		_sawed_rig.visible = false
		model_node.add_child(_standard_rig)
		model_node.add_child(_sawed_rig)


func _load_shotgun_variant(scene_path: String, target_length: float) -> Node3D:
	var ps: PackedScene = load(scene_path) as PackedScene
	if ps == null:
		return null
	var inst: Node3D = ps.instantiate() as Node3D
	if inst == null:
		return null
	AssetMaterialHelper.hide_matching_nodes(inst, "ShellLowPoly")
	# Matte gunmetal/wood tint removes harsh white specular streak on the receiver top edge.
	AssetMaterialHelper.bind_surface_texture(inst, -1, TEX_SHOTGUN, false, 0.93, Color(0.68, 0.68, 0.66), 0.08)
	AssetMaterialHelper.bind_solid_material("Trigger", inst, Color(0.09, 0.09, 0.09), 0.8, 0.25)
	# FBX barrel points along +X; +90 deg Y maps +X -> -Z; -2.2 deg Z levels the barrel onto the mat.
	inst.rotation_degrees = Vector3(0.0, 90.0, -2.2)
	return AssetMaterialHelper.fit_into_anchor(inst, target_length, true, -0.006)


func _find_pump_mesh(root: Node) -> MeshInstance3D:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		for c in cur.get_children():
			stack.append(c)
		if cur is MeshInstance3D and cur.name.begins_with("Pump"):
			return cur as MeshInstance3D
	return null


func _build_muzzle_flash() -> void:
	if model_node == null:
		return
	_muzzle_flash = OmniLight3D.new()
	_muzzle_flash.position = Vector3(0.0, 0.09, -0.54)
	_muzzle_flash.light_color = Color(1.0, 0.72, 0.32)
	_muzzle_flash.omni_range = 4.6
	_muzzle_flash.omni_attenuation = 1.2
	_muzzle_flash.visible = false
	model_node.add_child(_muzzle_flash)


func _init_shell_materials() -> void:
	_mat_shell_live = StandardMaterial3D.new()
	_mat_shell_live.albedo_color = Color(0.88, 0.16, 0.12)
	_mat_shell_live.roughness = 0.45

	_mat_shell_blank = StandardMaterial3D.new()
	_mat_shell_blank.albedo_color = Color(0.25, 0.44, 0.68)
	_mat_shell_blank.roughness = 0.48
