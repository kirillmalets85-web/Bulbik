class_name PoseTarget
extends RefCounted
## Параметры процедурной позы Бульбика (все углы в градусах).
## Состояние движения заполняет нужные поля, а BulbikAnimator плавно
## переводит скелет к этой позе. Новое движение = новое состояние,
## которое просто выставляет свои параметры позы.

## Руки: опускание из T-позы (64 — вниз вдоль тела, 0 — в стороны, -30 — вверх),
## мах вперёд (положительный — вперёд/вверх через перёд, отрицательный — назад),
## сгиб локтя вперёд.
var arm_down_l := 64.0
var arm_down_r := 64.0
var arm_fwd_l := 6.0
var arm_fwd_r := 6.0
var elbow_l := 22.0
var elbow_r := 22.0

## Ноги: мах бедром вперёд, сгиб колена назад.
var leg_fwd_l := 0.0
var leg_fwd_r := 0.0
var knee_l := 4.0
var knee_r := 4.0

## Корпус: наклон вперёд, поворот вокруг вертикали, наклон вбок, кивок головы.
var spine_lean := 0.0
var spine_twist := 0.0
var spine_side := 0.0
var head_nod := 0.0
var head_yaw := 0.0

## Беговой цикл: амплитуды махов и сгиба колен (градусы), частота (Гц),
## покачивание по вертикали (м) и по крену (градусы).
var cycle_leg := 0.0
var cycle_arm := 0.0
var cycle_knee := 0.0
var cycle_speed := 0.0
var cycle_bob := 0.0
var cycle_roll := 0.0

## Спокойное покачивание/дыхание: амплитуда (м) и частота (Гц).
var bob_amp := 0.0
var bob_freq := 0.0

## Сжатие/растяжение по вертикали (1.0 — обычное состояние).
var squash := 1.0
## 0 — стоит, 1 — лежит на спине (падение от бутылки).
var fall_down := 0.0

## Наклон всего визуала: вперёд и вбок (градусы).
var tilt_fwd := 0.0
var tilt_roll := 0.0

## Смещение таза по вертикали в пространстве скелета (м, вниз — минус).
var hips_height := 0.0

const DEFAULTS: Dictionary = {
	&"arm_down_l": 64.0,
	&"arm_down_r": 64.0,
	&"arm_fwd_l": 6.0,
	&"arm_fwd_r": 6.0,
	&"elbow_l": 22.0,
	&"elbow_r": 22.0,
	&"leg_fwd_l": 0.0,
	&"leg_fwd_r": 0.0,
	&"knee_l": 4.0,
	&"knee_r": 4.0,
	&"spine_lean": 0.0,
	&"spine_twist": 0.0,
	&"spine_side": 0.0,
	&"head_nod": 0.0,
	&"head_yaw": 0.0,
	&"cycle_leg": 0.0,
	&"cycle_arm": 0.0,
	&"cycle_knee": 0.0,
	&"cycle_speed": 0.0,
	&"cycle_bob": 0.0,
	&"cycle_roll": 0.0,
	&"bob_amp": 0.0,
	&"bob_freq": 0.0,
	&"squash": 1.0,
	&"fall_down": 0.0,
	&"tilt_fwd": 0.0,
	&"tilt_roll": 0.0,
	&"hips_height": 0.0,
}


func _init() -> void:
	reset()


## Сброс всех параметров к позе покоя.
func reset() -> void:
	for key: StringName in DEFAULTS:
		set(key, DEFAULTS[key])


## Плавно (или мгновенно при weight = 1) перейти к другой позе.
func blend_to(other: PoseTarget, weight: float) -> void:
	for key: StringName in DEFAULTS:
		set(key, lerpf(float(get(key)), float(other.get(key)), weight))


func copy_from(other: PoseTarget) -> void:
	for key: StringName in DEFAULTS:
		set(key, other.get(key))
