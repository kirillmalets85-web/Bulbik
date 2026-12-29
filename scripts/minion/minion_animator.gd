class_name MinionAnimator
extends Node3D
## Процедурный аниматор миньона.
## Меш миньона — статичный (без скелета), поэтому поза задаётся
## через MinionPose: сжатие, наклон, покачивание и падение на спину.
## Поворот по вертикали (куда смотрит миньон) выставляет сам Minion,
## этот скрипт отвечает за position.y, scale и вращение узла Pivot.

@export var blend_speed := 16.0
## Высота центра вращения над ногами (м): вокруг неё наклоняется и падает миньон.
@export var pivot_height := 0.42
## Высота центра вращения, когда миньон лежит на спине (м).
@export var lie_height := 0.21

@onready var pivot: Node3D = $Pivot

var _current := MinionPose.new()
var _target := MinionPose.new()
var _phase := 0.0
var _time := 0.0


func _ready() -> void:
	_apply(_current)


## Задать целевую позу (вызывается миньоном из текущего состояния).
func set_target(pose: MinionPose) -> void:
	_target.copy_from(pose)


## Мгновенно применить позу без плавного перехода.
func apply_now(pose: MinionPose) -> void:
	_target.copy_from(pose)
	_current.copy_from(pose)
	_apply(_current)


func current_pose() -> MinionPose:
	return _current


func _process(delta: float) -> void:
	_time += delta
	var weight := 1.0 - exp(-blend_speed * delta)
	_current.blend_to(_target, weight)
	if _current.waddle_freq > 0.01:
		_phase = fposmod(_phase + delta * TAU * _current.waddle_freq, TAU)
	_apply(_current)


func _apply(c: MinionPose) -> void:
	# Сжатие/растяжение вокруг ног (начало координат визуала).
	var sq := clampf(c.squash, 0.5, 1.6)
	var lateral := 1.0 / sqrt(sq)
	scale = Vector3(lateral, sq, lateral)

	# Подпрыгивание и «дыхание».
	position.y = c.bob_amp * sin(_time * TAU * c.bob_freq) + c.hop_amp * absf(sin(_phase))

	if pivot == null:
		return
	var down := clampf(c.fall_down, 0.0, 1.0)
	# Наклон вокруг центра тела; при падении поворачиваем на спину и опускаем к земле.
	pivot.position.y = pivot_height - down * (pivot_height - lie_height)
	var s := sin(_phase)
	pivot.rotation = Vector3(
		-deg_to_rad(c.tilt_fwd) + down * PI * 0.5,
		deg_to_rad(c.waddle_twist * s),
		deg_to_rad(c.tilt_roll + c.waddle_roll * s)
	)
