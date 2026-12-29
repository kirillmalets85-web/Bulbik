class_name CameraRig
extends Node3D
## Камера от третьего лица: вращается мышью (ПК) или свайпом (телефон),
## плавно следует за игроком, а при прицеливании приближается через плечо.
## ПК: мышь управляет обзором, Esc отпускает курсор, клик — возвращает.
## Телефон: обзор приходит из TouchControls (look_delta).
## Движение Бульбика считается относительно этой камеры:
## get_forward() — «вперёд» по камере, get_right() — «вправо».

@export var target_path: NodePath

@export_group("Камера")
## Высота точки вращения камеры над ногами игрока (м).
@export var pivot_height := 0.95
## Расстояние от игрока в обычном режиме и при прицеливании (м).
@export var distance := 4.8
@export var aim_distance := 2.6
## Сдвиг камеры вправо, чтобы игрок не закрывал перекрестие (м).
@export var hip_shoulder := 0.35
@export var aim_shoulder := 0.62
@export var fov_normal := 60.0
@export var fov_aim := 46.0
@export var start_yaw_deg := 0.0
@export var start_pitch_deg := 12.0
@export var min_pitch_deg := -35.0
@export var max_pitch_deg := 60.0

@export_group("Управление")
@export var mouse_sensitivity := 0.0026
@export var touch_sensitivity := 0.0052
@export var follow_speed := 16.0
@export var zoom_speed := 10.0
## Зазор от стены, когда камера упирается в препятствие (м).
@export var wall_margin := 0.25
@export var min_camera_distance := 0.8

@onready var camera: Camera3D = $Camera3D

## Текущий поворот камеры: yaw — вокруг вертикали, pitch — наклон вниз (радианы).
var yaw := 0.0
var pitch := 0.0
## После захвата курсора кликом бросок в этот момент не срабатывает.
var capture_guard := 0.0

var _target: Node3D
var _player: BulbikPlayer
var _pivot := Vector3.ZERO
var _look_buffer := Vector2.ZERO
var _cur_distance := 0.0
var _cur_shoulder := 0.0
var _cur_fov := 60.0
var _initialized := false


func _enter_tree() -> void:
	add_to_group("camera_rig")


func _ready() -> void:
	_target = get_node_or_null(target_path) as Node3D
	yaw = deg_to_rad(start_yaw_deg)
	pitch = deg_to_rad(start_pitch_deg)
	_cur_distance = distance
	_cur_shoulder = hip_shoulder
	_cur_fov = fov_normal
	if _target != null:
		_pivot = _target.global_position + Vector3(0.0, pivot_height, 0.0)
	_initialized = true
	_apply_camera(0.0)
	if not is_touch_device():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func is_touch_device() -> bool:
	return DisplayServer.is_touchscreen_available()


func is_mouse_captured() -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


## Вернуть камеру в стартовое положение (например, при сбросе игрока).
func reset_view() -> void:
	yaw = deg_to_rad(start_yaw_deg)
	pitch = deg_to_rad(start_pitch_deg)
	_look_buffer = Vector2.ZERO
	if _target != null:
		_pivot = _target.global_position + Vector3(0.0, pivot_height, 0.0)


## Горизонтальное направление «вперёд» по камере.
func get_forward() -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw))


## Горизонтальное направление «вправо» по камере.
func get_right() -> Vector3:
	return Vector3(cos(yaw), 0.0, -sin(yaw))


## Повернуть камеру программно (например, в тестах или при старте).
func set_view(new_yaw: float, new_pitch: float) -> void:
	yaw = wrapf(new_yaw, -PI, PI)
	pitch = clampf(new_pitch, deg_to_rad(min_pitch_deg), deg_to_rad(max_pitch_deg))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and is_mouse_captured():
		_look_buffer += (event as InputEventMouseMotion).relative
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not is_mouse_captured() and not is_touch_device():
			# Клик при отпущенном курсоре возвращает его в игру, но не бросает бутылку.
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			capture_guard = 0.25
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and not is_touch_device():
		if is_mouse_captured():
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			capture_guard = 0.25
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	capture_guard = maxf(capture_guard - delta, 0.0)

	# 1. Обзор: мышь (ПК) и свайп (телефон).
	if _look_buffer != Vector2.ZERO:
		yaw -= _look_buffer.x * mouse_sensitivity
		pitch += _look_buffer.y * mouse_sensitivity
		_look_buffer = Vector2.ZERO
	var tc := get_tree().get_first_node_in_group("touch_controls") as TouchControls
	if tc != null and tc.look_delta != Vector2.ZERO:
		yaw -= tc.look_delta.x * touch_sensitivity
		pitch += tc.look_delta.y * touch_sensitivity
		tc.look_delta = Vector2.ZERO
	pitch = clampf(pitch, deg_to_rad(min_pitch_deg), deg_to_rad(max_pitch_deg))
	yaw = wrapf(yaw, -PI, PI)

	if not _initialized or _target == null:
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as BulbikPlayer
	var aiming := _player != null and _player.is_aiming()

	# 2. При прицеливании камера ближе, через плечо и с меньшим углом обзора.
	var w := 1.0 - exp(-zoom_speed * delta)
	_cur_distance = lerpf(_cur_distance, aim_distance if aiming else distance, w)
	_cur_shoulder = lerpf(_cur_shoulder, aim_shoulder if aiming else hip_shoulder, w)
	_cur_fov = lerpf(_cur_fov, fov_aim if aiming else fov_normal, w)
	_apply_camera(delta)


func _apply_camera(delta: float) -> void:
	if _target == null or camera == null:
		return
	var desired_pivot := _target.global_position + Vector3(0.0, pivot_height, 0.0)
	if delta > 0.0:
		_pivot = _pivot.lerp(desired_pivot, 1.0 - exp(-follow_speed * delta))
	else:
		_pivot = desired_pivot

	var basis := Basis.from_euler(Vector3(-pitch, yaw, 0.0))
	var forward := -basis.z
	var right := basis.x
	var pos := _pivot - forward * _cur_distance + right * _cur_shoulder

	# 3. Камера не залезает в стены и ящики.
	var space := get_world_3d().direct_space_state
	if space != null:
		var q := PhysicsRayQueryParameters3D.create(_pivot, pos, 1)
		if _target is CollisionObject3D:
			q.exclude = [(_target as CollisionObject3D).get_rid()]
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			var dir := pos - _pivot
			var dist := maxf(_pivot.distance_to(hit.position) - wall_margin, min_camera_distance)
			pos = _pivot + dir.normalized() * dist
	pos.y = maxf(pos.y, 0.25)

	camera.global_transform = Transform3D(basis, pos)
	camera.fov = _cur_fov
