class_name RoomPropsPresenter
extends Node3D
## Upgrades room surfaces, cage lamp, darkened chair, matte decals, table mat, and clutter.

const TEX_CONCRETE: String = "res://assets/textures/luna_textures/psx-free/textures/128/concrete_stained.png"
const TEX_FLOOR: String = "res://assets/textures/luna_textures/psx-free/textures/128/asphalt_cracked.png"
const TEX_TABLE_OVERLAY: String = "res://assets/textures/generated/scratched_table_overlay.png"
const TEX_DECAL_BLOOD: String = "res://assets/textures/luna_decals/psx-decals-free/decals/blood/blood_splat.png"
const TEX_DECAL_OIL: String = "res://assets/textures/luna_decals/psx-decals-free/decals/dirt/oil_spill.png"
const TEX_DECAL_CRACK: String = "res://assets/textures/luna_decals/psx-decals-free/decals/cracks/crack_impact.png"

const MODEL_LAMP_CAGE: String = "res://assets/models/luna_props/psx-horror-props-free-sample-1.0.0/models/glb/lamp_cage.glb"
const MODEL_CHAIR: String = "res://assets/models/luna_props/psx-horror-props-free-sample-1.0.0/models/glb/chair_waiting.glb"
const MODEL_CRT_TV: String = "res://assets/models/luna_props/psx-horror-props-free-sample-1.0.0/models/glb/crt_tv.glb"
const MODEL_OIL_DRUM: String = "res://assets/models/luna_props/psx-horror-props-free-sample-1.0.0/models/glb/oil_drum.glb"

const MODEL_AMMO_RED: String = "res://assets/models/doctor_ammo_boxes/PSXAmmoBoxes/12g/12g_red_240.fbx"
const MODEL_AMMO_GREEN: String = "res://assets/models/doctor_ammo_boxes/PSXAmmoBoxes/12g/12g_Green_240.fbx"
const TEX_AMMO_BOX_240: String = "res://assets/models/doctor_ammo_boxes/PSXAmmoBoxes/12g/Textures/12G_240px.png"
const TEX_AMMO_SHELLS: String = "res://assets/models/doctor_ammo_boxes/PSXAmmoBoxes/12g/Textures/12g.png"


func _ready() -> void:
	_tune_cool_environment()
	_upgrade_room_textures()


func _tune_cool_environment() -> void:
	var is_compat: bool = RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var we: WorldEnvironment = get_node_or_null("../WorldEnvironment") as WorldEnvironment
	if we != null and we.environment != null:
		we.environment.ambient_light_color = Color(0.05, 0.095, 0.095)
		we.environment.ambient_light_energy = 0.52 if is_compat else 0.38
		we.environment.fog_light_color = Color(0.025, 0.045, 0.045)
		we.environment.fog_density = 0.055 if is_compat else 0.065
	if is_compat:
		var rim: OmniLight3D = get_node_or_null("../RoomGeometry/DealerRimLight") as OmniLight3D
		if rim != null:
			rim.light_energy = maxf(rim.light_energy, 2.15)
	_upgrade_lamp()
	_upgrade_chairs()
	_spawn_table_mat_and_decals()
	_spawn_background_clutter()


func _upgrade_room_textures() -> void:
	var table_top: MeshInstance3D = get_node_or_null("Table/TableTop") as MeshInstance3D
	if table_top != null:
		var t_mat: StandardMaterial3D = _make_tiled_mat(TEX_TABLE_OVERLAY, Vector3(1.8, 1.2, 1.0), 0.92, false)
		if t_mat != null:
			t_mat.albedo_color = Color(0.76, 0.74, 0.68)
			t_mat.metallic_specular = 0.08
			table_top.set_surface_override_material(0, t_mat)

	var floor_mesh: MeshInstance3D = get_node_or_null("Floor") as MeshInstance3D
	if floor_mesh != null:
		var f_mat: StandardMaterial3D = _make_tiled_mat(TEX_FLOOR, Vector3(6.0, 6.0, 1.0), 0.96, true)
		if f_mat != null:
			f_mat.metallic_specular = 0.05
			floor_mesh.set_surface_override_material(0, f_mat)

	var wall_mat: StandardMaterial3D = _make_tiled_mat(TEX_CONCRETE, Vector3(4.0, 2.0, 1.0), 0.96, true)
	if wall_mat != null:
		wall_mat.albedo_color = Color(0.72, 0.76, 0.76)
		wall_mat.metallic_specular = 0.05
		for node_name in ["BackWall", "FrontWall", "LeftWall", "RightWall", "Ceiling"]:
			var wall: MeshInstance3D = get_node_or_null(node_name) as MeshInstance3D
			if wall != null:
				wall.set_surface_override_material(0, wall_mat)


func _upgrade_lamp() -> void:
	var lamp_root: Node3D = get_node_or_null("OverheadLamp") as Node3D
	if lamp_root == null:
		return
	var ps: PackedScene = load(MODEL_LAMP_CAGE) as PackedScene
	if ps == null:
		return
	var inst: Node3D = ps.instantiate() as Node3D
	if inst == null:
		return
	AssetMaterialHelper.apply_psx_material_settings(inst, false, 0.8)
	_disable_shadow_casting(inst)
	var shade: MeshInstance3D = lamp_root.get_node_or_null("Shade") as MeshInstance3D
	if shade != null:
		shade.visible = false
	inst.position = Vector3(0.0, 0.26, 0.0)
	inst.scale = Vector3(1.15, 1.15, 1.15)
	lamp_root.add_child(inst)


func _disable_shadow_casting(root: Node) -> void:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		for c in cur.get_children():
			stack.append(c)
		if cur is GeometryInstance3D:
			(cur as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _upgrade_chairs() -> void:
	var ps: PackedScene = load(MODEL_CHAIR) as PackedScene
	if ps == null:
		return
	var dealer_chair: MeshInstance3D = get_node_or_null("DealerChair") as MeshInstance3D
	if dealer_chair != null:
		var dc: Node3D = ps.instantiate() as Node3D
		if dc != null:
			# Heavily darken the chair so its bright cream grid never competes with the Dealer silhouette.
			AssetMaterialHelper.apply_psx_material_settings(dc, false, 0.96, Color(0.11, 0.11, 0.10), 0.04)
			dealer_chair.visible = false
			var fitted: Node3D = AssetMaterialHelper.fit_into_anchor(dc, 0.84, true, 0.0)
			fitted.position = Vector3(0.0, 0.0, -0.92)
			add_child(fitted)


func _spawn_table_mat_and_decals() -> void:
	# Dark worn center mat under the shotgun to anchor its silhouette on the tabletop.
	var mat_mesh: MeshInstance3D = MeshInstance3D.new()
	mat_mesh.name = "ShotgunCenterMat"
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.96, 0.003, 0.28)
	mat_mesh.mesh = box
	mat_mesh.position = Vector3(0.0, 0.8015, 0.04)
	var m_mat: StandardMaterial3D = StandardMaterial3D.new()
	m_mat.albedo_color = Color(0.06, 0.07, 0.055)
	m_mat.roughness = 0.98
	m_mat.metallic_specular = 0.02
	mat_mesh.set_surface_override_material(0, m_mat)
	add_child(mat_mesh)

	# Matte dark oil/grime puddle (roughness 1.0, minimal specular so it never gleams like foil).
	_add_decal_quad("TableOilSpill", TEX_DECAL_OIL, Vector3(0.58, 0.802, 0.17), Vector2(0.28, 0.28), -90.0, 0.35, Color(0.14, 0.15, 0.12, 0.88))
	_add_decal_quad("FloorBlood", TEX_DECAL_BLOOD, Vector3(-0.35, 0.004, -0.55), Vector2(0.65, 0.65), -90.0, 0.4, Color(0.55, 0.5, 0.48, 0.85))
	_add_decal_quad("WallCrack", TEX_DECAL_CRACK, Vector3(-1.1, 1.45, -3.09), Vector2(0.9, 0.9), 0.0, 0.0, Color(0.7, 0.72, 0.68, 0.75))


func _add_decal_quad(
	decal_name: String,
	tex_path: String,
	pos: Vector3,
	quad_size: Vector2,
	rot_x_deg: float,
	rot_y_deg: float,
	tint: Color
) -> void:
	var tex: Texture2D = load(tex_path) as Texture2D
	if tex == null:
		return
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = decal_name
	var q: QuadMesh = QuadMesh.new()
	q.size = quad_size
	mi.mesh = q
	mi.position = pos
	mi.rotation_degrees = Vector3(rot_x_deg, rot_y_deg, 0.0)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.albedo_color = tint
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.45
	mat.roughness = 1.0
	mat.metallic = 0.0
	mat.metallic_specular = 0.02
	mi.set_surface_override_material(0, mat)
	add_child(mi)


func _spawn_background_clutter() -> void:
	var clutter: Node3D = Node3D.new()
	clutter.name = "Clutter"
	add_child(clutter)

	_place_glb_prop(clutter, "OilDrumLeft", MODEL_OIL_DRUM, 0.9, Vector3(-1.62, 0.0, -1.85), 18.0, Color(0.55, 0.58, 0.56))
	_place_glb_prop(clutter, "CRTTVOnDrum", MODEL_CRT_TV, 0.48, Vector3(-1.59, 0.9, -1.84), 28.0, Color(0.52, 0.56, 0.55))

	# Separated right-hand ammo boxes with darkened flaps so they don't blow out under the spot.
	_place_ammo_box(clutter, "AmmoBox12gRed", MODEL_AMMO_RED, Vector3(0.86, 0.801, -0.07), -18.0)
	_place_ammo_box(clutter, "AmmoBox12gGreen", MODEL_AMMO_GREEN, Vector3(0.79, 0.801, 0.16), 12.0)

	# Left-edge balance prop for Round 1: matte ashtray + spent red shell casing outside the 4x2 item grid.
	_spawn_left_ashtray_prop(clutter, Vector3(-0.84, 0.801, 0.02))


func _spawn_left_ashtray_prop(parent: Node3D, pos: Vector3) -> void:
	var prop: Node3D = Node3D.new()
	prop.name = "LeftAshtrayProp"
	prop.position = pos
	parent.add_child(prop)

	var tray: MeshInstance3D = MeshInstance3D.new()
	var tray_mesh: CylinderMesh = CylinderMesh.new()
	tray_mesh.top_radius = 0.055
	tray_mesh.bottom_radius = 0.048
	tray_mesh.height = 0.018
	tray.mesh = tray_mesh
	tray.position = Vector3(0.0, 0.009, 0.0)
	var tray_mat: StandardMaterial3D = StandardMaterial3D.new()
	tray_mat.albedo_color = Color(0.11, 0.12, 0.11)
	tray_mat.roughness = 0.92
	tray_mat.metallic_specular = 0.08
	tray.set_surface_override_material(0, tray_mat)
	prop.add_child(tray)

	var spent: MeshInstance3D = MeshInstance3D.new()
	var shell_mesh: CylinderMesh = CylinderMesh.new()
	shell_mesh.top_radius = 0.012
	shell_mesh.bottom_radius = 0.012
	shell_mesh.height = 0.048
	spent.mesh = shell_mesh
	spent.position = Vector3(0.08, 0.012, 0.04)
	spent.rotation_degrees = Vector3(90.0, 34.0, 0.0)
	var spent_mat: StandardMaterial3D = StandardMaterial3D.new()
	spent_mat.albedo_color = Color(0.48, 0.12, 0.10)
	spent_mat.roughness = 0.85
	spent_mat.metallic_specular = 0.12
	spent.set_surface_override_material(0, spent_mat)
	prop.add_child(spent)


func _place_glb_prop(
	parent: Node3D,
	prop_name: String,
	path: String,
	target_height: float,
	pos: Vector3,
	yaw_deg: float,
	tint: Color = Color.WHITE
) -> void:
	var ps: PackedScene = load(path) as PackedScene
	if ps == null:
		return
	var inst: Node3D = ps.instantiate() as Node3D
	if inst == null:
		return
	AssetMaterialHelper.apply_psx_material_settings(inst, false, 0.9, tint, 0.12)
	var fitted: Node3D = AssetMaterialHelper.fit_into_anchor(inst, target_height, true, 0.0)
	fitted.name = prop_name
	fitted.position = pos
	fitted.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	parent.add_child(fitted)


func _place_ammo_box(
	parent: Node3D,
	prop_name: String,
	path: String,
	pos: Vector3,
	yaw_deg: float
) -> void:
	var ps: PackedScene = load(path) as PackedScene
	if ps == null:
		return
	var inst: Node3D = ps.instantiate() as Node3D
	if inst == null:
		return
	# Doctor_sci3nce ammo boxes: bind PNGs + double-sided + muted tint so inner flaps don't blow out.
	var flap_tint: Color = Color(0.50, 0.48, 0.44)
	AssetMaterialHelper.bind_surface_texture(inst, 0, TEX_AMMO_BOX_240, true, 0.95, flap_tint, 0.06)
	AssetMaterialHelper.bind_surface_texture(inst, 1, TEX_AMMO_BOX_240, true, 0.95, flap_tint, 0.06)
	AssetMaterialHelper.bind_surface_texture(inst, 2, TEX_AMMO_SHELLS, true, 0.92, flap_tint, 0.06)
	var fitted: Node3D = AssetMaterialHelper.fit_into_anchor(inst, 0.13, true, 0.0)
	fitted.name = prop_name
	fitted.position = pos
	fitted.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	parent.add_child(fitted)


func _make_tiled_mat(tex_path: String, uv_scale: Vector3, roughness: float, nearest: bool) -> StandardMaterial3D:
	var tex: Texture2D = load(tex_path) as Texture2D
	if tex == null:
		return null
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.uv1_scale = uv_scale
	mat.roughness = roughness
	mat.metallic = 0.05
	mat.metallic_specular = 0.1
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST if nearest else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return mat
