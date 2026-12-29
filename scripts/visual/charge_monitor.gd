class_name ChargeMonitor
extends Node3D
## Diegetic 3D tabletop charge bulb display for Player and Dealer HP + sudden death state.

const MAX_PIPS: int = 6

var _dealer_pips: Array[MeshInstance3D] = []
var _player_pips: Array[MeshInstance3D] = []
var _dealer_cut_bar: MeshInstance3D
var _player_cut_bar: MeshInstance3D

var _mat_lit_player: StandardMaterial3D
var _mat_lit_dealer: StandardMaterial3D
var _mat_unlit: StandardMaterial3D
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
	var pips: Array[MeshInstance3D] = (
		_player_pips if owner == GameTypes.TurnOwner.PLAYER else _dealer_pips
	)
	var lit_mat: StandardMaterial3D = (
		_mat_sudden if sudden_death
		else (_mat_lit_player if owner == GameTypes.TurnOwner.PLAYER else _mat_lit_dealer)
	)
	for i in pips.size():
		var pip: MeshInstance3D = pips[i]
		pip.visible = i < max_hp
		if i < hp:
			pip.set_surface_override_material(0, lit_mat)
		else:
			pip.set_surface_override_material(0, _mat_unlit)

	if owner == GameTypes.TurnOwner.PLAYER and _player_cut_bar != null:
		_player_cut_bar.visible = sudden_death
	elif owner == GameTypes.TurnOwner.DEALER and _dealer_cut_bar != null:
		_dealer_cut_bar.visible = sudden_death


func _init_materials() -> void:
	_mat_lit_player = StandardMaterial3D.new()
	_mat_lit_player.albedo_color = Color(0.65, 1.0, 0.42)
	_mat_lit_player.emission_enabled = true
	_mat_lit_player.emission = Color(0.55, 0.98, 0.35)
	_mat_lit_player.emission_energy_multiplier = 4.2

	_mat_lit_dealer = StandardMaterial3D.new()
	_mat_lit_dealer.albedo_color = Color(1.0, 0.62, 0.25)
	_mat_lit_dealer.emission_enabled = true
	_mat_lit_dealer.emission = Color(1.0, 0.48, 0.16)
	_mat_lit_dealer.emission_energy_multiplier = 4.2

	_mat_unlit = StandardMaterial3D.new()
	_mat_unlit.albedo_color = Color(0.08, 0.09, 0.08)
	_mat_unlit.roughness = 0.85

	_mat_sudden = StandardMaterial3D.new()
	_mat_sudden.albedo_color = Color(0.95, 0.15, 0.12)
	_mat_sudden.emission_enabled = true
	_mat_sudden.emission = Color(0.95, 0.1, 0.08)
	_mat_sudden.emission_energy_multiplier = 3.2


func _build_monitor_geometry() -> void:
	var housing: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.36, 0.18, 0.08)
	housing.mesh = box
	var housing_mat: StandardMaterial3D = StandardMaterial3D.new()
	housing_mat.albedo_color = Color(0.11, 0.12, 0.11)
	housing_mat.metallic = 0.45
	housing_mat.roughness = 0.65
	housing.set_surface_override_material(0, housing_mat)
	add_child(housing)

	var pip_mesh: BoxMesh = BoxMesh.new()
	pip_mesh.size = Vector3(0.042, 0.042, 0.024)

	var cut_mesh: BoxMesh = BoxMesh.new()
	cut_mesh.size = Vector3(0.29, 0.01, 0.026)

	for i in MAX_PIPS:
		var x_pos: float = -0.118 + float(i) * 0.047

		var d_pip: MeshInstance3D = MeshInstance3D.new()
		d_pip.mesh = pip_mesh
		d_pip.position = Vector3(x_pos, 0.038, 0.046)
		d_pip.set_surface_override_material(0, _mat_unlit)
		add_child(d_pip)
		_dealer_pips.append(d_pip)

		var p_pip: MeshInstance3D = MeshInstance3D.new()
		p_pip.mesh = pip_mesh
		p_pip.position = Vector3(x_pos, -0.038, 0.046)
		p_pip.set_surface_override_material(0, _mat_unlit)
		add_child(p_pip)
		_player_pips.append(p_pip)

	_dealer_cut_bar = MeshInstance3D.new()
	_dealer_cut_bar.mesh = cut_mesh
	_dealer_cut_bar.position = Vector3(0.0, 0.035, 0.048)
	_dealer_cut_bar.set_surface_override_material(0, _mat_sudden)
	_dealer_cut_bar.visible = false
	add_child(_dealer_cut_bar)

	_player_cut_bar = MeshInstance3D.new()
	_player_cut_bar.mesh = cut_mesh
	_player_cut_bar.position = Vector3(0.0, -0.035, 0.048)
	_player_cut_bar.set_surface_override_material(0, _mat_sudden)
	_player_cut_bar.visible = false
	add_child(_player_cut_bar)
