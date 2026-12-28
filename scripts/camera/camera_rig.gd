class_name CameraRig
extends Node3D
## Камера от третьего лица: плавно следует за игроком и смотрит на него.

@export var target_path: NodePath
@export var offset := Vector3(0.0, 2.8, 5.2)
@export var look_height := 0.45
@export var follow_speed := 6.0

var _target: Node3D


func _ready() -> void:
	_target = get_node_or_null(target_path) as Node3D
	if _target != null:
		global_position = _target.global_position + offset
		_look_at_target()


func _physics_process(delta: float) -> void:
	if _target == null:
		return
	var desired := _target.global_position + offset
	var weight := 1.0 - exp(-follow_speed * delta)
	global_position = global_position.lerp(desired, weight)
	_look_at_target()


func _look_at_target() -> void:
	if _target == null:
		return
	var focus := _target.global_position + Vector3(0.0, look_height, 0.0)
	if global_position.distance_squared_to(focus) > 0.0001:
		look_at(focus, Vector3.UP)
