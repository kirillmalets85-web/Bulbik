class_name BulbikAnimator
extends Node3D
## Процедурный аниматор Бульбика.
## У модели нет готовых клипов, поэтому поза строится из PoseTarget:
## скрипт поворачивает кости Mixamo-скелета относительно их rest-позы
## и наклоняет/сжимает весь визуал. Новые движения не требуют правок здесь —
## достаточно нового состояния, которое вернёт свой PoseTarget.

@export var blend_speed := 14.0
## Надеть жёлтый шарф (BulbikScarf). Выключается для отладки без шарфа.
@export var scarf := true

const B_HIPS := &"Hips"
const B_SPINE := &"Spine"
const B_SPINE1 := &"Spine1"
const B_SPINE2 := &"Spine2"
const B_HEAD := &"Head"
const B_ARM_L := &"LeftArm"
const B_ARM_R := &"RightArm"
const B_FOREARM_L := &"LeftForeArm"
const B_FOREARM_R := &"RightForeArm"
const B_HAND_R := &"RightHand"
const B_LEG_L := &"LeftUpLeg"
const B_LEG_R := &"RightUpLeg"
const B_SHIN_L := &"LeftLeg"
const B_SHIN_R := &"RightLeg"

## Оси в пространстве скелета: +X — перёд персонажа, +Y — влево, +Z — вверх.
const AXIS_X := Vector3(1.0, 0.0, 0.0)
const AXIS_Y := Vector3(0.0, 1.0, 0.0)
const AXIS_Z := Vector3(0.0, 0.0, 1.0)

const BONE_NAMES: Array[StringName] = [
	&"LeftHand",
	B_HIPS, B_SPINE, B_SPINE1, B_SPINE2, B_HEAD,
	B_ARM_L, B_ARM_R, B_FOREARM_L, B_FOREARM_R, B_HAND_R,
	B_LEG_L, B_LEG_R, B_SHIN_L, B_SHIN_R,
]

var _skeleton: Skeleton3D
var _model: Node3D
var _scarf: BulbikScarf
var _scarf_bone := -1
var _scarf_rest := Transform3D.IDENTITY
var _bones: Dictionary = {}
var _current := PoseTarget.new()
var _target := PoseTarget.new()
var _phase := 0.0
var _time := 0.0


func _ready() -> void:
	var found := find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		push_error("BulbikAnimator: в модели не найден Skeleton3D")
		return
	_skeleton = found[0] as Skeleton3D
	for bone_key: StringName in BONE_NAMES:
		var idx := _skeleton.find_bone("mixamorig_" + String(bone_key))
		if idx >= 0:
			_bones[bone_key] = idx
		else:
			push_warning("BulbikAnimator: кость mixamorig_%s не найдена" % bone_key)
	_model = get_node_or_null("Model") as Node3D
	_apply_skeleton(_current)
	if scarf:
		_wear_scarf()


## Задать целевую позу (обычно вызывается игроком из текущего состояния).
func set_target(pose: PoseTarget) -> void:
	_target.copy_from(pose)


## Мгновенно применить позу без плавного перехода (для отладки/скриншотов).
func apply_now(pose: PoseTarget) -> void:
	_target.copy_from(pose)
	_current.copy_from(pose)
	_apply_visual_transform()
	_apply_skeleton(_current)
	_update_scarf()


func current_pose() -> PoseTarget:
	return _current


## Позиция кости в мировых координатах (нужна, чтобы бутылка следовала за рукой).
func get_bone_global_position(bone_key: StringName) -> Vector3:
	if _skeleton == null or not _bones.has(bone_key):
		return global_position
	var idx: int = _bones[bone_key]
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(idx).origin


## Позиция правой кисти в мировых координатах.
func get_right_hand_position() -> Vector3:
	return get_bone_global_position(B_HAND_R)


func _process(delta: float) -> void:
	if _skeleton == null:
		return
	_time += delta
	var weight := 1.0 - exp(-blend_speed * delta)
	_current.blend_to(_target, weight)
	if _current.cycle_speed > 0.01:
		_phase = fposmod(_phase + delta * TAU * _current.cycle_speed, TAU)
	_apply_visual_transform()
	_apply_skeleton(_current)
	_update_scarf()


## Шарф висит на груди. Крепим его к кости Spine2: считаем позу этой кости
## в пространстве модели и переносим на шарф, поэтому он наклоняется вместе
## с корпусом, но не дёргается при повороте или сжатии всего героя.
func _wear_scarf() -> void:
	if _model == null or _skeleton == null:
		return
	_scarf_bone = _skeleton.find_bone("mixamorig_Spine2")
	if _scarf_bone < 0:
		push_warning("BulbikAnimator: нет кости Spine2 — шарф не надет")
		return
	_scarf_rest = _skeleton.get_bone_global_rest(_scarf_bone).affine_inverse()
	_scarf = BulbikScarf.new()
	_scarf.name = "Scarf"
	_model.add_child(_scarf)
	_update_scarf()


func _update_scarf() -> void:
	if _scarf == null or _scarf_bone < 0:
		return
	# Переводим позу кости в пространство модели: Model может быть повёрнут
	# или масштабирован, а шарф нарисован прямо в координатах модели.
	var to_model := _model.global_transform.affine_inverse() * _skeleton.global_transform
	var pose := _skeleton.get_bone_global_pose(_scarf_bone)
	_scarf.transform = to_model * pose * _scarf_rest * to_model.affine_inverse()


func _apply_visual_transform() -> void:
	var c := _current
	# fall_down поворачивает всего Бульбика вокруг ступней — он падает на спину.
	rotation = Vector3(-deg_to_rad(c.tilt_fwd) + deg_to_rad(c.fall_down) * 82.0, 0.0, deg_to_rad(c.tilt_roll))
	var sq := clampf(c.squash, 0.5, 1.6)
	var lateral := 1.0 / sqrt(sq)
	scale = Vector3(lateral, sq, lateral)


func _apply_skeleton(c: PoseTarget) -> void:
	if _skeleton == null:
		return
	_skeleton.reset_bone_poses()

	var s := sin(_phase)
	var rots: Dictionary = {}

	# --- Ноги: мах бедром вперёд и сгиб колена назад ---
	var leg_l := c.leg_fwd_l + c.cycle_leg * s
	var leg_r := c.leg_fwd_r - c.cycle_leg * s
	var knee_l := c.knee_l + c.cycle_knee * maxf(0.0, -s)
	var knee_r := c.knee_r + c.cycle_knee * maxf(0.0, s)
	_add_rotation(rots, B_LEG_L, AXIS_Y, -deg_to_rad(leg_l))
	_add_rotation(rots, B_LEG_R, AXIS_Y, -deg_to_rad(leg_r))
	_add_rotation(rots, B_SHIN_L, AXIS_Y, deg_to_rad(knee_l))
	_add_rotation(rots, B_SHIN_R, AXIS_Y, deg_to_rad(knee_r))

	# --- Руки: опускание из T-позы, мах вперёд/назад, сгиб локтя ---
	var arm_fwd_l := c.arm_fwd_l - c.cycle_arm * s
	var arm_fwd_r := c.arm_fwd_r + c.cycle_arm * s
	_add_rotation(rots, B_ARM_L, AXIS_X, -deg_to_rad(c.arm_down_l))
	_add_rotation(rots, B_ARM_L, AXIS_Y, -deg_to_rad(arm_fwd_l))
	_add_rotation(rots, B_FOREARM_L, AXIS_Z, -deg_to_rad(c.elbow_l))
	_add_rotation(rots, B_ARM_R, AXIS_X, deg_to_rad(c.arm_down_r))
	_add_rotation(rots, B_ARM_R, AXIS_Y, -deg_to_rad(arm_fwd_r))
	_add_rotation(rots, B_FOREARM_R, AXIS_Z, deg_to_rad(c.elbow_r))

	# --- Корпус и голова ---
	_add_rotation(rots, B_SPINE, AXIS_Y, deg_to_rad(c.spine_lean * 0.35))
	_add_rotation(rots, B_SPINE1, AXIS_Y, deg_to_rad(c.spine_lean * 0.35))
	_add_rotation(rots, B_SPINE2, AXIS_Y, deg_to_rad(c.spine_lean * 0.30))
	_add_rotation(rots, B_SPINE1, AXIS_Z, deg_to_rad(c.spine_twist * 0.5))
	_add_rotation(rots, B_SPINE2, AXIS_Z, deg_to_rad(c.spine_twist * 0.5))
	_add_rotation(rots, B_SPINE, AXIS_X, deg_to_rad(c.spine_side * 0.5))
	_add_rotation(rots, B_SPINE2, AXIS_X, deg_to_rad(c.spine_side * 0.5))
	_add_rotation(rots, B_HEAD, AXIS_Y, deg_to_rad(c.head_nod))
	_add_rotation(rots, B_HEAD, AXIS_Z, deg_to_rad(c.spine_twist * 0.25))

	# --- Смещение таза: приседание, дыхание, покачивание в беге ---
	var dz := c.hips_height
	dz += c.bob_amp * sin(_time * TAU * c.bob_freq)
	dz += c.cycle_bob * cos(2.0 * _phase)
	if _bones.has(B_HIPS):
		var hips: int = _bones[B_HIPS]
		var rest_pos := _skeleton.get_bone_rest(hips).origin
		_skeleton.set_bone_pose_position(hips, rest_pos + Vector3(0.0, 0.0, dz))

	# --- Применяем накопленные повороты к костям (в пространстве скелета) ---
	for key: Variant in rots:
		var bone: int = key
		var q_delta: Quaternion = rots[bone]
		var rest_local_q := _skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
		var parent := _skeleton.get_bone_parent(bone)
		if parent >= 0:
			var parent_basis := _skeleton.get_bone_global_rest(parent).basis
			var local_basis := parent_basis.inverse() * Basis(q_delta) * parent_basis
			var local_q := local_basis.get_rotation_quaternion()
			_skeleton.set_bone_pose_rotation(bone, local_q * rest_local_q)
		else:
			_skeleton.set_bone_pose_rotation(bone, q_delta * rest_local_q)


func _add_rotation(rots: Dictionary, bone_key: StringName, axis: Vector3, angle: float) -> void:
	if not _bones.has(bone_key):
		return
	var idx: int = _bones[bone_key]
	var q := Quaternion(axis, angle)
	if rots.has(idx):
		rots[idx] = q * (rots[idx] as Quaternion)
	else:
		rots[idx] = q
