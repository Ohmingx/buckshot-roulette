class_name ChargeMonitor
extends Node3D
## Diegetic 3D CRT charge monitor with centered, spaced phosphor pips and row labels.

const MAX_PIPS: int = 6
const PIP_SPACING: float = 0.046
const PIPS_CENTER_X: float = 0.045
const TEX_CRT_OVERLAY: String = "res://assets/textures/generated/crt_crack_overlay.png"

var _dealer_pips: Array[MeshInstance3D] = []
var _player_pips: Array[MeshInstance3D] = []
var _dealer_cut_bar: MeshInstance3D
var _player_cut_bar: MeshInstance3D

var _mat_lit_player: StandardMaterial3D
var _mat_lit_dealer: StandardMaterial3D
var _mat_unlit_player: StandardMaterial3D
var _mat_unlit_dealer: StandardMaterial3D
var _mat_sudden: StandardMaterial3D
var _pulse_time: float = 0.0


func _ready() -> void:
	_init_materials()
	_build_monitor_geometry()


func _process(delta: float) -> void:
	if (_dealer_cut_bar != null and _dealer_cut_bar.visible) or (_player_cut_bar != null and _player_cut_bar.visible):
		_pulse_time += delta * 5.0
		if _mat_sudden != null:
			_mat_sudden.emission_energy_multiplier = 2.6 + sin(_pulse_time) * 1.4


func update_charges(owner: GameTypes.TurnOwner, hp: int, max_hp: int, sudden_death: bool) -> void:
	var is_player: bool = owner == GameTypes.TurnOwner.PLAYER
	var pips: Array[MeshInstance3D] = _player_pips if is_player else _dealer_pips
	var lit_mat: StandardMaterial3D = (
		_mat_sudden if sudden_death
		else (_mat_lit_player if is_player else _mat_lit_dealer)
	)
	var unlit_mat: StandardMaterial3D = _mat_unlit_player if is_player else _mat_unlit_dealer

	var active_count: int = clampi(max_hp, 1, MAX_PIPS)
	var start_x: float = PIPS_CENTER_X - float(active_count - 1) * PIP_SPACING * 0.5

	for i in pips.size():
		var pip: MeshInstance3D = pips[i]
		pip.visible = i < active_count
		if pip.visible:
			pip.position.x = start_x + float(i) * PIP_SPACING
			pip.set_surface_override_material(0, lit_mat if i < hp else unlit_mat)

	if is_player and _player_cut_bar != null:
		_player_cut_bar.visible = sudden_death
	elif not is_player and _dealer_cut_bar != null:
		_dealer_cut_bar.visible = sudden_death


func set_all_dark(preview_pips: int = 2) -> void:
	var active_count: int = clampi(preview_pips, 1, MAX_PIPS)
	var start_x: float = PIPS_CENTER_X - float(active_count - 1) * PIP_SPACING * 0.5
	for i in _dealer_pips.size():
		var d_pip: MeshInstance3D = _dealer_pips[i]
		d_pip.visible = i < active_count
		if d_pip.visible:
			d_pip.position.x = start_x + float(i) * PIP_SPACING
			d_pip.set_surface_override_material(0, _mat_unlit_dealer)
	for i in _player_pips.size():
		var p_pip: MeshInstance3D = _player_pips[i]
		p_pip.visible = i < active_count
		if p_pip.visible:
			p_pip.position.x = start_x + float(i) * PIP_SPACING
			p_pip.set_surface_override_material(0, _mat_unlit_player)
	if _dealer_cut_bar != null:
		_dealer_cut_bar.visible = false
	if _player_cut_bar != null:
		_player_cut_bar.visible = false


func set_single_pip_lit(is_player: bool, pip_idx: int, lit: bool, max_hp: int = 2) -> void:
	var pips: Array[MeshInstance3D] = _player_pips if is_player else _dealer_pips
	if pip_idx < 0 or pip_idx >= pips.size():
		return
	var active_count: int = clampi(max_hp, 1, MAX_PIPS)
	var start_x: float = PIPS_CENTER_X - float(active_count - 1) * PIP_SPACING * 0.5
	var pip: MeshInstance3D = pips[pip_idx]
	pip.visible = pip_idx < active_count
	pip.position.x = start_x + float(pip_idx) * PIP_SPACING
	var target_mat: StandardMaterial3D = (
		(_mat_lit_player if is_player else _mat_lit_dealer)
		if lit else
		(_mat_unlit_player if is_player else _mat_unlit_dealer)
	)
	pip.set_surface_override_material(0, target_mat)


func _init_materials() -> void:
	_mat_lit_player = StandardMaterial3D.new()
	_mat_lit_player.albedo_color = Color(0.45, 1.0, 0.42)
	_mat_lit_player.emission_enabled = true
	_mat_lit_player.emission = Color(0.38, 0.96, 0.34)
	_mat_lit_player.emission_energy_multiplier = 3.8

	_mat_lit_dealer = StandardMaterial3D.new()
	_mat_lit_dealer.albedo_color = Color(1.0, 0.56, 0.18)
	_mat_lit_dealer.emission_enabled = true
	_mat_lit_dealer.emission = Color(1.0, 0.44, 0.12)
	_mat_lit_dealer.emission_energy_multiplier = 3.8

	_mat_unlit_player = StandardMaterial3D.new()
	_mat_unlit_player.albedo_color = Color(0.06, 0.14, 0.07)
	_mat_unlit_player.roughness = 0.9

	_mat_unlit_dealer = StandardMaterial3D.new()
	_mat_unlit_dealer.albedo_color = Color(0.14, 0.08, 0.05)
	_mat_unlit_dealer.roughness = 0.9

	_mat_sudden = StandardMaterial3D.new()
	_mat_sudden.albedo_color = Color(0.95, 0.15, 0.12)
	_mat_sudden.emission_enabled = true
	_mat_sudden.emission = Color(0.95, 0.1, 0.08)
	_mat_sudden.emission_energy_multiplier = 3.2


func _build_monitor_geometry() -> void:
	var housing: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.44, 0.22, 0.09)
	housing.mesh = box
	var housing_mat: StandardMaterial3D = StandardMaterial3D.new()
	housing_mat.albedo_color = Color(0.09, 0.10, 0.09)
	housing_mat.metallic = 0.25
	housing_mat.roughness = 0.85
	housing_mat.metallic_specular = 0.15
	housing.set_surface_override_material(0, housing_mat)
	add_child(housing)

	var screen_bg: MeshInstance3D = MeshInstance3D.new()
	var screen_box: BoxMesh = BoxMesh.new()
	screen_box.size = Vector3(0.39, 0.17, 0.012)
	screen_bg.mesh = screen_box
	screen_bg.position = Vector3(0.0, 0.0, 0.043)
	var screen_mat: StandardMaterial3D = StandardMaterial3D.new()
	screen_mat.albedo_color = Color(0.02, 0.03, 0.025)
	screen_mat.roughness = 0.95
	screen_mat.metallic_specular = 0.05
	screen_bg.set_surface_override_material(0, screen_mat)
	add_child(screen_bg)

	var divider: MeshInstance3D = MeshInstance3D.new()
	var div_box: BoxMesh = BoxMesh.new()
	div_box.size = Vector3(0.35, 0.005, 0.008)
	divider.mesh = div_box
	divider.position = Vector3(0.0, 0.0, 0.049)
	var div_mat: StandardMaterial3D = StandardMaterial3D.new()
	div_mat.albedo_color = Color(0.14, 0.18, 0.14)
	div_mat.roughness = 0.9
	divider.set_surface_override_material(0, div_mat)
	add_child(divider)

	_add_row_label("DLR", Vector3(-0.142, 0.042, 0.052), Color(0.95, 0.56, 0.22))
	_add_row_label("YOU", Vector3(-0.142, -0.042, 0.052), Color(0.48, 0.95, 0.42))

	var pip_mesh: BoxMesh = BoxMesh.new()
	pip_mesh.size = Vector3(0.024, 0.038, 0.014)

	var cut_mesh: BoxMesh = BoxMesh.new()
	cut_mesh.size = Vector3(0.28, 0.009, 0.018)

	for i in MAX_PIPS:
		var x_pos: float = PIPS_CENTER_X + (float(i) - 2.5) * PIP_SPACING

		var d_pip: MeshInstance3D = MeshInstance3D.new()
		d_pip.mesh = pip_mesh
		d_pip.position = Vector3(x_pos, 0.042, 0.051)
		d_pip.set_surface_override_material(0, _mat_unlit_dealer)
		add_child(d_pip)
		_dealer_pips.append(d_pip)

		var p_pip: MeshInstance3D = MeshInstance3D.new()
		p_pip.mesh = pip_mesh
		p_pip.position = Vector3(x_pos, -0.042, 0.051)
		p_pip.set_surface_override_material(0, _mat_unlit_player)
		add_child(p_pip)
		_player_pips.append(p_pip)

	_dealer_cut_bar = MeshInstance3D.new()
	_dealer_cut_bar.mesh = cut_mesh
	_dealer_cut_bar.position = Vector3(PIPS_CENTER_X, 0.042, 0.058)
	_dealer_cut_bar.set_surface_override_material(0, _mat_sudden)
	_dealer_cut_bar.visible = false
	add_child(_dealer_cut_bar)

	_player_cut_bar = MeshInstance3D.new()
	_player_cut_bar.mesh = cut_mesh
	_player_cut_bar.position = Vector3(PIPS_CENTER_X, -0.042, 0.058)
	_player_cut_bar.set_surface_override_material(0, _mat_sudden)
	_player_cut_bar.visible = false
	add_child(_player_cut_bar)

	var crt_tex: Texture2D = load(TEX_CRT_OVERLAY) as Texture2D
	if crt_tex != null:
		var glass: MeshInstance3D = MeshInstance3D.new()
		var q_mesh: QuadMesh = QuadMesh.new()
		q_mesh.size = Vector2(0.38, 0.16)
		glass.mesh = q_mesh
		glass.position = Vector3(0.0, 0.0, 0.062)
		var g_mat: StandardMaterial3D = StandardMaterial3D.new()
		g_mat.albedo_texture = crt_tex
		g_mat.albedo_color = Color(0.8, 0.85, 0.72, 0.14)
		g_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		g_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		g_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glass.set_surface_override_material(0, g_mat)
		add_child(glass)


func _add_row_label(text_str: String, pos: Vector3, color: Color) -> void:
	var lbl: Label3D = Label3D.new()
	lbl.text = text_str
	lbl.position = pos
	lbl.pixel_size = 0.0018
	lbl.font_size = 24
	lbl.outline_size = 4
	lbl.modulate = color
	lbl.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	lbl.shaded = false
	add_child(lbl)
