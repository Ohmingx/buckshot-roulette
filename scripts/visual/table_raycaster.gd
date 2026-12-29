class_name TableRaycaster
extends Node
## Raycasts mouse cursor from PlayerCamera onto tabletop StaticBody3D interactables.

signal hovered_changed(target_kind: String, payload: int)
signal clicked_target(target_kind: String, payload: int)

@export var camera: Camera3D
@export var ray_length: float = 12.0
@export var collision_mask: int = 1

var _last_kind: String = ""
var _last_payload: int = -1


func _ready() -> void:
	if camera == null:
		camera = get_node_or_null("../CameraRig/PlayerCamera") as Camera3D


func _process(_delta: float) -> void:
	if camera == null or not is_inside_tree():
		return
	var hit: Dictionary = _cast_from_mouse()
	var kind: String = str(hit.get("kind", ""))
	var payload: int = int(hit.get("payload", -1))
	if kind != _last_kind or payload != _last_payload:
		_last_kind = kind
		_last_payload = payload
		hovered_changed.emit(kind, payload)


func _unhandled_input(event: InputEvent) -> void:
	if camera == null:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var vp: Viewport = get_viewport()
			# Cast event.position first so mobile touch taps never hit a stale mouse position.
			var hit: Dictionary = _cast_at_position(mb.position)
			if hit.is_empty() and vp != null:
				hit = _cast_at_position(vp.get_mouse_position())
			var kind: String = str(hit.get("kind", ""))
			if not kind.is_empty():
				clicked_target.emit(kind, int(hit.get("payload", -1)))
				if vp != null:
					vp.set_input_as_handled()


func _cast_from_mouse() -> Dictionary:
	var vp: Viewport = get_viewport()
	if vp == null:
		return {}
	return _cast_at_position(vp.get_mouse_position())


func _cast_at_position(screen_pos: Vector2) -> Dictionary:
	if camera == null:
		return {}
	var world: World3D = camera.get_world_3d()
	if world == null:
		return {}
	var space: PhysicsDirectSpaceState3D = world.direct_space_state
	if space == null:
		return {}

	var origin: Vector3 = camera.project_ray_origin(screen_pos)
	var end: Vector3 = origin + camera.project_ray_normal(screen_pos) * ray_length
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, end, collision_mask)
	query.collide_with_bodies = true
	query.collide_with_areas = false

	var result: Dictionary = space.intersect_ray(query)
	if result.is_empty():
		return {}

	var collider: Object = result.get("collider", null)
	if collider == null or not (collider is Node):
		return {}

	var node: Node = collider as Node
	if not node.has_meta("interact_kind"):
		return {}

	return {
		"kind": str(node.get_meta("interact_kind", "")),
		"payload": int(node.get_meta("interact_id", -1)),
	}
