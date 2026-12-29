class_name MinionWalker
extends Node3D
## Миньон-прохожий.
## Модель (minion4.obj) и идея процедурной анимации взяты из ветки
## 28-12-26-movement: у меша нет скелета, поэтому шаг строится из наклона,
## покачивания, подпрыгивания и сжатия всего корпуса.
## Охота, физика и состояния той ветки здесь не нужны — миньон просто гуляет
## по улице или стоит на месте (например, гостем на похоронах).
## Улица двигает узел и задаёт set_travel(), остальное анимируется само.
##
## Меш смотрит вперёд по локальной -Z (как у героя), стоит на ступнях,
## поэтому model сдвинут вниз на высоту вращения, а вращаем мы Pivot:
## наклон и переваливание идут вокруг бёдер, а не вокруг пяток.

const MODEL := "res://3D-models/dave-minion-low-poly-minion-rush-unity-port/source/minion4.obj"
const SKIN := "res://3D-models/dave-minion-low-poly-minion-rush-unity-port/textures/decominion_df_by_minionrushdude8_dkee9oe.png"
## Высота меша minion4.obj в единицах модели (по его границам).
const MODEL_HEIGHT := 2.37
## Доля роста, на которой находятся бёдра: вокруг них наклоняется корпус.
const HIP := 0.55

## Рост миньона в метрах. Прохожие чуть ниже Бульбика, гости — ещё ниже.
@export var height := 1.42
## Сдвиг фазы шага, чтобы прохожие не двигались синхронно.
@export var phase := 0.0
## Скорость плавного разворота (экспоненциальное сглаживание).
@export var turn_speed := 7.0
## Постоянный наклон корпуса вперёд в градусах (гости склоняются).
@export var bow := 1.0

## 0 — стоит и чуть покачивается, 1 — идёт в полную силу.
var pace := 0.0

static var skin_material: StandardMaterial3D
static var shadow_mesh: Mesh
static var shadow_material: StandardMaterial3D

var _pivot: Node3D
var _yaw := 0.0
var _target_yaw := 0.0
var _time := 0.0
var _step := 0.0


func _ready() -> void:
	build()


## Собрать миньона из готового меша. Вызывается один раз из _ready().
func build() -> void:
	if _pivot != null:
		return
	var mesh := load(MODEL) as Mesh
	if mesh == null:
		push_warning("MinionWalker: не загрузилась модель миньона")
		return
	var hip := height * HIP
	var model := MeshInstance3D.new()
	model.name = "Model"
	model.mesh = mesh
	model.material_override = _skin()
	model.scale = Vector3.ONE * (height / MODEL_HEIGHT)
	model.position = Vector3(0.0, -hip, 0.0)
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	_pivot.position = Vector3(0.0, hip, 0.0)
	add_child(_pivot)
	_pivot.add_child(model)
	_add_shadow()


## Пятно-тень под ногами: у прежних прохожих она была, и без неё миньон
## выглядит приклеенным к асфальту.
func _add_shadow() -> void:
	if shadow_mesh == null:
		var disc := CylinderMesh.new()
		disc.top_radius = 1.0
		disc.bottom_radius = 1.0
		disc.height = 1.0
		disc.radial_segments = 14
		disc.rings = 1
		shadow_mesh = disc
	if shadow_material == null:
		shadow_material = StandardMaterial3D.new()
		shadow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		shadow_material.albedo_color = Color(0.0, 0.0, 0.0, 0.26)
		shadow_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var shadow := MeshInstance3D.new()
	shadow.name = "Shadow"
	shadow.mesh = shadow_mesh
	shadow.material_override = shadow_material
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var radius := height * 0.30
	shadow.scale = Vector3(radius, 0.003, radius)
	shadow.position = Vector3(0.0, 0.02, 0.0)
	add_child(shadow)


## Общая текстура для всех миньонов: один материал на всю толпу.
static func _skin() -> StandardMaterial3D:
	if skin_material == null:
		skin_material = StandardMaterial3D.new()
		skin_material.albedo_texture = load(SKIN) as Texture2D
		skin_material.roughness = 0.88
		skin_material.metallic = 0.0
	return skin_material


## Идти по мировой оси X: direction = +1 вправо, -1 влево.
## amount — насколько быстро (0 — стоит, 1 — полный шаг).
func set_travel(direction: float, amount: float = 1.0) -> void:
	pace = clampf(amount, 0.0, 1.0)
	if absf(direction) > 0.001:
		_target_yaw = atan2(-signf(direction), 0.0)


## Развернуться лицом к точке (миньону важно, куда смотреть).
func face_towards(point: Vector3) -> void:
	var to := point - global_position
	to.y = 0.0
	if to.length_squared() < 0.0001:
		return
	_target_yaw = atan2(-to.x, -to.z)


## Мгновенно развернуться (для постановки в сцене).
func snap_facing() -> void:
	_yaw = _target_yaw
	rotation.y = _yaw


func _process(delta: float) -> void:
	if _pivot == null:
		return
	_time += delta
	_yaw = lerp_angle(_yaw, _target_yaw, 1.0 - exp(-turn_speed * delta))
	rotation.y = _yaw
	var amount := clampf(pace, 0.0, 1.0)
	var hip := height * HIP
	# Фаза шага: в покое чуть покачивается, в движении часто перебирает ногами.
	# Частоту и размахи подобраны по миньону из ветки 28-12-26-movement
	# (waddle_freq 3.0-4.8, waddle_roll 8-16, waddle_twist 5-9).
	_step = fposmod(_step + delta * TAU * (0.5 + 2.5 * amount), TAU)
	var swing := sin(_step)
	var hop := absf(swing) * hip * 0.075 * amount
	hop += sin(_time * TAU * 1.4 + phase) * hip * 0.02
	_pivot.position.y = hip + hop
	_pivot.rotation = Vector3(
		-deg_to_rad(bow + 1.1 + 9.0 * amount + 2.0 * absf(swing) * amount),
		deg_to_rad((1.0 + 6.0 * amount) * swing),
		deg_to_rad((1.5 + 11.5 * amount) * swing)
	)
	# Сжатие на приземлении — «мультяшный» вес.
	var squash := 1.0 + 0.07 * amount * cos(_step * 2.0)
	_pivot.scale = Vector3(1.0 / sqrt(squash), squash, 1.0 / sqrt(squash))
