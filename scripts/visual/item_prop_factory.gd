class_name ItemPropFactory
extends RefCounted
## Builds Classic 5 tabletop props from unpacked PSX/Mint models, keeping Handcuffs as greybox placeholder.

const MODEL_HAND_SAW: String = "res://assets/models/mint/hand_saw.glb"
const MODEL_MAGNIFIER: String = "res://assets/models/mint/magnifying_glass.glb"
const MODEL_BEER_CAN: String = "res://assets/models/soda_can/PSX_Soda_Can_Pack/meshes/Can_Standard330.fbx"
const TEX_BEER_CAN: String = "res://assets/models/soda_can/PSX_Soda_Can_Pack/textures/128/can_generic_cola_worn.png"
const MODEL_CIGARETTES: String = "res://assets/models/doctor_cigarettes/PSXCigarette Pack[FIXED]/CigarettePack/CigarettePacks/PackCigarettesStandardOpenPulled.fbx"
const TEX_CIG_STICK: String = "res://assets/models/doctor_cigarettes/PSXCigarette Pack[FIXED]/Textures/CigaretteTexture.png"
const TEX_CIG_PACK: String = "res://assets/models/doctor_cigarettes/PSXCigarette Pack[FIXED]/Textures/packFrontTextureLowPolyOpened.png"


static func build_item_prop(item_type: GameTypes.ItemType) -> Node3D:
	var anchor: Node3D = Node3D.new()
	anchor.name = "PropAnchor"

	match item_type:
		GameTypes.ItemType.MAGNIFYING_GLASS:
			if not _attach_magnifier(anchor):
				_build_magnifier_fallback(anchor)
		GameTypes.ItemType.HANDCUFFS:
			# Handcuffs remain a clean greybox primitive placeholder (no model in _incoming).
			_build_handcuffs_placeholder(anchor)
		GameTypes.ItemType.HAND_SAW:
			if not _attach_hand_saw(anchor):
				_build_hand_saw_fallback(anchor)
		GameTypes.ItemType.BEER:
			if not _attach_beer_can(anchor):
				_build_beer_fallback(anchor)
		GameTypes.ItemType.CIGARETTES:
			if not _attach_cigarettes(anchor):
				_build_cigarettes_fallback(anchor)

	return anchor


static func _attach_magnifier(anchor: Node3D) -> bool:
	var ps: PackedScene = load(MODEL_MAGNIFIER) as PackedScene
	if ps == null:
		return false
	var inst: Node3D = ps.instantiate() as Node3D
	if inst == null:
		return false
	AssetMaterialHelper.apply_psx_material_settings(inst, false, 0.72)
	inst.rotation_degrees = Vector3(-90.0, 22.0, 0.0)
	var fitted: Node3D = AssetMaterialHelper.fit_into_anchor(inst, 0.125, true, 0.002)
	anchor.add_child(fitted)
	return true


static func _attach_hand_saw(anchor: Node3D) -> bool:
	var ps: PackedScene = load(MODEL_HAND_SAW) as PackedScene
	if ps == null:
		return false
	var inst: Node3D = ps.instantiate() as Node3D
	if inst == null:
		return false
	AssetMaterialHelper.apply_psx_material_settings(inst, false, 0.78)
	inst.rotation_degrees = Vector3(0.0, 18.0, 90.0)
	var fitted: Node3D = AssetMaterialHelper.fit_into_anchor(inst, 0.145, true, 0.002)
	anchor.add_child(fitted)
	return true


static func _attach_beer_can(anchor: Node3D) -> bool:
	var ps: PackedScene = load(MODEL_BEER_CAN) as PackedScene
	if ps == null:
		return false
	var inst: Node3D = ps.instantiate() as Node3D
	if inst == null:
		return false
	# Doctor/Soda FBX can drop textures on import: bind worn 128px texture explicitly.
	AssetMaterialHelper.bind_surface_texture(inst, -1, TEX_BEER_CAN, false, 0.78)
	var fitted: Node3D = AssetMaterialHelper.fit_into_anchor(inst, 0.11, true, 0.0)
	anchor.add_child(fitted)
	return true


static func _attach_cigarettes(anchor: Node3D) -> bool:
	var ps: PackedScene = load(MODEL_CIGARETTES) as PackedScene
	if ps == null:
		return false
	var inst: Node3D = ps.instantiate() as Node3D
	if inst == null:
		return false
	AssetMaterialHelper.bind_surface_texture(inst, 0, TEX_CIG_STICK, false, 0.85)
	AssetMaterialHelper.bind_surface_texture(inst, 1, TEX_CIG_PACK, false, 0.85)
	inst.rotation_degrees = Vector3(0.0, -16.0, 0.0)
	var fitted: Node3D = AssetMaterialHelper.fit_into_anchor(inst, 0.095, true, 0.0)
	anchor.add_child(fitted)
	return true


static func _make_mat(color: Color, metallic: float = 0.2, roughness: float = 0.65, emission: Color = Color.BLACK) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = roughness
	if emission != Color.BLACK:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = 1.2
	return mat


static func _build_handcuffs_placeholder(parent: Node3D) -> void:
	var metal_mat: StandardMaterial3D = _make_mat(Color(0.68, 0.72, 0.74), 0.75, 0.38)
	for side in [-1.0, 1.0]:
		var cuff: MeshInstance3D = MeshInstance3D.new()
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = 0.026
		cyl.bottom_radius = 0.026
		cyl.height = 0.016
		cuff.mesh = cyl
		cuff.position = Vector3(side * 0.032, 0.012, 0.0)
		cuff.set_surface_override_material(0, metal_mat)
		parent.add_child(cuff)

	var link: MeshInstance3D = MeshInstance3D.new()
	var bar: BoxMesh = BoxMesh.new()
	bar.size = Vector3(0.04, 0.01, 0.012)
	link.mesh = bar
	link.position = Vector3(0.0, 0.012, 0.0)
	link.set_surface_override_material(0, metal_mat)
	parent.add_child(link)


static func _build_magnifier_fallback(parent: Node3D) -> void:
	var lens: MeshInstance3D = MeshInstance3D.new()
	var l_cyl: CylinderMesh = CylinderMesh.new()
	l_cyl.top_radius = 0.026
	l_cyl.bottom_radius = 0.026
	l_cyl.height = 0.018
	lens.mesh = l_cyl
	lens.position = Vector3(0.0, 0.016, 0.0)
	lens.set_surface_override_material(0, _make_mat(Color(0.45, 0.78, 0.85), 0.1, 0.2))
	parent.add_child(lens)


static func _build_hand_saw_fallback(parent: Node3D) -> void:
	var blade: MeshInstance3D = MeshInstance3D.new()
	var b_mesh: BoxMesh = BoxMesh.new()
	b_mesh.size = Vector3(0.022, 0.028, 0.095)
	blade.mesh = b_mesh
	blade.position = Vector3(0.0, 0.018, 0.0)
	blade.set_surface_override_material(0, _make_mat(Color(0.62, 0.65, 0.66), 0.6, 0.45))
	parent.add_child(blade)


static func _build_beer_fallback(parent: Node3D) -> void:
	var can: MeshInstance3D = MeshInstance3D.new()
	var c_mesh: CylinderMesh = CylinderMesh.new()
	c_mesh.top_radius = 0.026
	c_mesh.bottom_radius = 0.026
	c_mesh.height = 0.095
	can.mesh = c_mesh
	can.position = Vector3(0.0, 0.048, 0.0)
	can.set_surface_override_material(0, _make_mat(Color(0.24, 0.45, 0.22), 0.35, 0.45))
	parent.add_child(can)


static func _build_cigarettes_fallback(parent: Node3D) -> void:
	var pack: MeshInstance3D = MeshInstance3D.new()
	var p_mesh: BoxMesh = BoxMesh.new()
	p_mesh.size = Vector3(0.052, 0.072, 0.024)
	pack.mesh = p_mesh
	pack.position = Vector3(0.0, 0.036, 0.0)
	pack.set_surface_override_material(0, _make_mat(Color(0.78, 0.22, 0.16), 0.05, 0.75))
	parent.add_child(pack)
