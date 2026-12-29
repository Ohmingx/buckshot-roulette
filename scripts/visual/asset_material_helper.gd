class_name AssetMaterialHelper
extends RefCounted
## Shared PSX material normalization, texture binding, and AABB fitting utilities.


static func apply_psx_material_settings(
	root: Node,
	double_sided: bool = false,
	roughness_floor: float = 0.8,
	albedo_tint: Color = Color.WHITE,
	specular_cap: float = 0.25
) -> void:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		for c in cur.get_children():
			stack.append(c)
		if cur is MeshInstance3D:
			var mi: MeshInstance3D = cur as MeshInstance3D
			if mi.mesh == null:
				continue
			for s in mi.mesh.get_surface_count():
				var active: Material = mi.get_active_material(s)
				if active is StandardMaterial3D:
					var sm: StandardMaterial3D = (active as StandardMaterial3D).duplicate() as StandardMaterial3D
					sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
					sm.roughness = maxf(sm.roughness, roughness_floor)
					sm.metallic = minf(sm.metallic, 0.25)
					sm.metallic_specular = minf(sm.metallic_specular, specular_cap)
					if albedo_tint != Color.WHITE:
						sm.albedo_color = sm.albedo_color * albedo_tint
					if double_sided:
						sm.cull_mode = BaseMaterial3D.CULL_DISABLED
					mi.set_surface_override_material(s, sm)


static func bind_surface_texture(
	root: Node,
	surface_idx: int,
	tex_path: String,
	double_sided: bool = false,
	roughness: float = 0.85,
	albedo_tint: Color = Color.WHITE,
	specular: float = 0.2
) -> void:
	var tex: Texture2D = load(tex_path) as Texture2D
	if tex == null:
		return
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.albedo_color = albedo_tint
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = roughness
	mat.metallic = 0.08
	mat.metallic_specular = specular
	if double_sided:
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		for c in cur.get_children():
			stack.append(c)
		if cur is MeshInstance3D:
			var mi: MeshInstance3D = cur as MeshInstance3D
			if mi.mesh == null:
				continue
			if surface_idx < 0:
				for s in mi.mesh.get_surface_count():
					mi.set_surface_override_material(s, mat)
			elif surface_idx < mi.mesh.get_surface_count():
				mi.set_surface_override_material(surface_idx, mat)


static func bind_solid_material(
	node_name_substring: String,
	root: Node,
	color: Color,
	roughness: float = 0.65,
	metallic: float = 0.4
) -> void:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		for c in cur.get_children():
			stack.append(c)
		if cur is MeshInstance3D and cur.name.contains(node_name_substring):
			var mi: MeshInstance3D = cur as MeshInstance3D
			if mi.mesh != null:
				for s in mi.mesh.get_surface_count():
					mi.set_surface_override_material(s, mat)


static func hide_matching_nodes(root: Node, prefix: String) -> void:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		for c in cur.get_children():
			stack.append(c)
		if cur is Node3D and cur.name.begins_with(prefix):
			(cur as Node3D).visible = false


static func compute_merged_aabb(root: Node3D) -> AABB:
	var has_aabb: bool = false
	var merged: AABB = AABB()
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		for c in cur.get_children():
			stack.append(c)
		if cur is MeshInstance3D:
			var mi: MeshInstance3D = cur as MeshInstance3D
			if not mi.visible or mi.mesh == null:
				continue
			var local_aabb: AABB = mi.mesh.get_aabb()
			if local_aabb.size.length_squared() <= 0.0000001:
				continue
			var xf: Transform3D = _rel_transform(root, mi)
			var world_aabb: AABB = xf * local_aabb
			if not has_aabb:
				merged = world_aabb
				has_aabb = true
			else:
				merged = merged.merge(world_aabb)
	return merged


static func fit_into_anchor(
	inst: Node3D,
	target_max_dim: float,
	center_xz: bool = true,
	bottom_y: float = 0.0
) -> Node3D:
	var anchor: Node3D = Node3D.new()
	anchor.name = "ModelFit"
	anchor.add_child(inst)

	var aabb: AABB = compute_merged_aabb(inst)
	var max_dim: float = maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
	var s: float = target_max_dim / max_dim if max_dim > 0.0001 else 1.0
	inst.scale *= s

	var scaled_min: Vector3 = aabb.position * s
	var scaled_size: Vector3 = aabb.size * s
	var offset: Vector3 = Vector3.ZERO
	if center_xz:
		offset.x = -(scaled_min.x + scaled_size.x * 0.5)
		offset.z = -(scaled_min.z + scaled_size.z * 0.5)
	offset.y = bottom_y - scaled_min.y
	inst.position += offset
	return anchor


static func _rel_transform(root: Node, target: Node3D) -> Transform3D:
	var xf: Transform3D = Transform3D.IDENTITY
	var cur: Node = target
	while cur != null and cur != root:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf
