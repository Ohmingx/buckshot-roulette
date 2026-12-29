class_name ItemPropFactory
extends RefCounted
## Builds greybox primitive meshes for Classic 5 items with clean PropAnchor roots for .glb swaps.


static func build_item_prop(item_type: GameTypes.ItemType) -> Node3D:
	var anchor: Node3D = Node3D.new()
	anchor.name = "PropAnchor"

	match item_type:
		GameTypes.ItemType.MAGNIFYING_GLASS:
			_build_magnifier(anchor)
		GameTypes.ItemType.HANDCUFFS:
			_build_handcuffs(anchor)
		GameTypes.ItemType.HAND_SAW:
			_build_hand_saw(anchor)
		GameTypes.ItemType.BEER:
			_build_beer(anchor)
		GameTypes.ItemType.CIGARETTES:
			_build_cigarettes(anchor)

	return anchor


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


static func _build_magnifier(parent: Node3D) -> void:
	var handle: MeshInstance3D = MeshInstance3D.new()
	var h_cyl: CylinderMesh = CylinderMesh.new()
	h_cyl.top_radius = 0.01
	h_cyl.bottom_radius = 0.012
	h_cyl.height = 0.08
	handle.mesh = h_cyl
	handle.rotation_degrees = Vector3(90, 0, 20)
	handle.position = Vector3(-0.01, 0.016, 0.035)
	handle.set_surface_override_material(0, _make_mat(Color(0.24, 0.14, 0.08)))
	parent.add_child(handle)

	var rim: MeshInstance3D = MeshInstance3D.new()
	var r_cyl: CylinderMesh = CylinderMesh.new()
	r_cyl.top_radius = 0.034
	r_cyl.bottom_radius = 0.034
	r_cyl.height = 0.014
	rim.mesh = r_cyl
	rim.position = Vector3(0.008, 0.016, -0.02)
	rim.set_surface_override_material(0, _make_mat(Color(0.55, 0.56, 0.58), 0.75, 0.35))
	parent.add_child(rim)

	var lens: MeshInstance3D = MeshInstance3D.new()
	var l_cyl: CylinderMesh = CylinderMesh.new()
	l_cyl.top_radius = 0.026
	l_cyl.bottom_radius = 0.026
	l_cyl.height = 0.018
	lens.mesh = l_cyl
	lens.position = Vector3(0.008, 0.016, -0.02)
	lens.set_surface_override_material(0, _make_mat(Color(0.45, 0.78, 0.85), 0.1, 0.2, Color(0.18, 0.42, 0.48)))
	parent.add_child(lens)


static func _build_handcuffs(parent: Node3D) -> void:
	var metal_mat: StandardMaterial3D = _make_mat(Color(0.68, 0.72, 0.74), 0.85, 0.3)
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


static func _build_hand_saw(parent: Node3D) -> void:
	var blade: MeshInstance3D = MeshInstance3D.new()
	var b_mesh: BoxMesh = BoxMesh.new()
	b_mesh.size = Vector3(0.022, 0.028, 0.095)
	blade.mesh = b_mesh
	blade.position = Vector3(0.0, 0.018, -0.015)
	blade.set_surface_override_material(0, _make_mat(Color(0.62, 0.65, 0.66), 0.8, 0.35))
	parent.add_child(blade)

	var grip: MeshInstance3D = MeshInstance3D.new()
	var g_mesh: BoxMesh = BoxMesh.new()
	g_mesh.size = Vector3(0.026, 0.04, 0.04)
	grip.mesh = g_mesh
	grip.position = Vector3(0.0, 0.024, 0.042)
	grip.set_surface_override_material(0, _make_mat(Color(0.82, 0.38, 0.12), 0.1, 0.65))
	parent.add_child(grip)


static func _build_beer(parent: Node3D) -> void:
	var can: MeshInstance3D = MeshInstance3D.new()
	var c_mesh: CylinderMesh = CylinderMesh.new()
	c_mesh.top_radius = 0.026
	c_mesh.bottom_radius = 0.026
	c_mesh.height = 0.095
	can.mesh = c_mesh
	can.position = Vector3(0.0, 0.048, 0.0)
	can.set_surface_override_material(0, _make_mat(Color(0.24, 0.45, 0.22), 0.35, 0.45))
	parent.add_child(can)

	var rim: MeshInstance3D = MeshInstance3D.new()
	var r_mesh: CylinderMesh = CylinderMesh.new()
	r_mesh.top_radius = 0.024
	r_mesh.bottom_radius = 0.026
	r_mesh.height = 0.01
	rim.mesh = r_mesh
	rim.position = Vector3(0.0, 0.098, 0.0)
	rim.set_surface_override_material(0, _make_mat(Color(0.75, 0.78, 0.78), 0.8, 0.3))
	parent.add_child(rim)


static func _build_cigarettes(parent: Node3D) -> void:
	var pack: MeshInstance3D = MeshInstance3D.new()
	var p_mesh: BoxMesh = BoxMesh.new()
	p_mesh.size = Vector3(0.052, 0.072, 0.024)
	pack.mesh = p_mesh
	pack.position = Vector3(0.0, 0.036, 0.0)
	pack.set_surface_override_material(0, _make_mat(Color(0.78, 0.22, 0.16), 0.05, 0.75))
	parent.add_child(pack)

	var cig: MeshInstance3D = MeshInstance3D.new()
	var c_mesh: CylinderMesh = CylinderMesh.new()
	c_mesh.top_radius = 0.005
	c_mesh.bottom_radius = 0.005
	c_mesh.height = 0.03
	cig.mesh = c_mesh
	cig.position = Vector3(0.01, 0.078, 0.0)
	cig.set_surface_override_material(0, _make_mat(Color(0.92, 0.9, 0.82), 0.0, 0.8))
	parent.add_child(cig)
