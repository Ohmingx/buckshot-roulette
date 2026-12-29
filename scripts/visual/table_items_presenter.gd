class_name TableItemsPresenter
extends Node3D
## Manages 4x2 tabletop item grids for Player/Dealer and the shell-reveal tray on the table.

const TABLE_SURFACE_Y: float = 0.802

var _player_slots: Array[Node3D] = []
var _dealer_slots: Array[Node3D] = []
var _player_props: Array[Node3D] = []
var _dealer_props: Array[Node3D] = []
var _shell_tray: Node3D
var _hovered_player_slot: int = -1
var _mat_shell_live: StandardMaterial3D
var _mat_shell_blank: StandardMaterial3D


func _ready() -> void:
	_mat_shell_live = StandardMaterial3D.new()
	_mat_shell_live.albedo_color = Color(0.88, 0.18, 0.14)
	_mat_shell_live.roughness = 0.4

	_mat_shell_blank = StandardMaterial3D.new()
	_mat_shell_blank.albedo_color = Color(0.28, 0.46, 0.72)
	_mat_shell_blank.roughness = 0.45

	_build_slot_grids()
	_build_shell_tray()


func sync_items(
	player_items: Array[GameTypes.ItemType],
	dealer_items: Array[GameTypes.ItemType]
) -> void:
	_sync_side(_player_slots, _player_props, player_items)
	_sync_side(_dealer_slots, _dealer_props, dealer_items)
	set_hovered_slot(_hovered_player_slot)


func set_hovered_slot(slot_index: int) -> void:
	_hovered_player_slot = slot_index
	for i in _player_props.size():
		var prop: Node3D = _player_props[i]
		if prop == null:
			continue
		var target_y: float = 0.028 if i == slot_index else 0.0
		var tw: Tween = create_tween()
		tw.tween_property(prop, "position:y", target_y, 0.1).set_trans(Tween.TRANS_QUAD)


func show_shell_reveal_tray(live_count: int, blank_count: int) -> void:
	if _shell_tray == null:
		return
	for c in _shell_tray.get_children():
		_shell_tray.remove_child(c)
		c.queue_free()

	var total: int = live_count + blank_count
	var spacing: float = 0.048
	var start_x: float = -float(total - 1) * spacing * 0.5

	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.015
	cyl.bottom_radius = 0.015
	cyl.height = 0.06

	for i in total:
		var shell: MeshInstance3D = MeshInstance3D.new()
		shell.mesh = cyl
		shell.position = Vector3(start_x + float(i) * spacing, 0.032, 0.0)
		shell.material_override = _mat_shell_live if i < live_count else _mat_shell_blank
		_shell_tray.add_child(shell)

	_shell_tray.visible = true


func hide_shell_reveal_tray() -> void:
	if _shell_tray != null:
		_shell_tray.visible = false


func _sync_side(
	slots: Array[Node3D],
	props: Array[Node3D],
	items: Array[GameTypes.ItemType]
) -> void:
	for i in slots.size():
		if props[i] != null:
			slots[i].remove_child(props[i])
			props[i].queue_free()
			props[i] = null

		if i < items.size():
			var prop: Node3D = ItemPropFactory.build_item_prop(items[i])
			prop.scale = Vector3(0.01, 0.01, 0.01)
			slots[i].add_child(prop)
			props[i] = prop
			var tw: Tween = create_tween()
			tw.tween_property(prop, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _build_slot_grids() -> void:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(0.125, 0.15, 0.125)

	var pad_mesh: BoxMesh = BoxMesh.new()
	pad_mesh.size = Vector3(0.115, 0.002, 0.115)
	var pad_mat: StandardMaterial3D = StandardMaterial3D.new()
	pad_mat.albedo_color = Color(0.08, 0.09, 0.07)
	pad_mat.roughness = 0.98
	pad_mat.metallic_specular = 0.02

	for i in GameTypes.MAX_ITEMS_PER_SIDE:
		var col: int = i % 4
		var row: int = i / 4
		var x: float = -0.66 + float(col) * 0.14
		var p_z: float = 0.25 + float(row) * 0.15
		var d_z: float = -0.22 - float(row) * 0.15

		var p_slot: Node3D = Node3D.new()
		p_slot.name = "PlayerItemSlot_%d" % i
		p_slot.position = Vector3(x, TABLE_SURFACE_Y, p_z)
		add_child(p_slot)

		var p_mark: MeshInstance3D = MeshInstance3D.new()
		p_mark.mesh = pad_mesh
		p_mark.set_surface_override_material(0, pad_mat)
		p_slot.add_child(p_mark)

		var body: StaticBody3D = StaticBody3D.new()
		body.set_meta("interact_kind", "item_slot")
		body.set_meta("interact_id", i)
		var cs: CollisionShape3D = CollisionShape3D.new()
		cs.shape = shape
		cs.position = Vector3(0.0, 0.05, 0.0)
		body.add_child(cs)
		p_slot.add_child(body)

		_player_slots.append(p_slot)
		_player_props.append(null)

		var d_slot: Node3D = Node3D.new()
		d_slot.name = "DealerItemSlot_%d" % i
		d_slot.position = Vector3(x, TABLE_SURFACE_Y, d_z)
		add_child(d_slot)

		var d_mark: MeshInstance3D = MeshInstance3D.new()
		d_mark.mesh = pad_mesh
		d_mark.set_surface_override_material(0, pad_mat)
		d_slot.add_child(d_mark)

		_dealer_slots.append(d_slot)
		_dealer_props.append(null)


func _build_shell_tray() -> void:
	_shell_tray = Node3D.new()
	_shell_tray.name = "ShellRevealTray"
	_shell_tray.position = Vector3(0.32, TABLE_SURFACE_Y, 0.28)
	_shell_tray.visible = false
	add_child(_shell_tray)
