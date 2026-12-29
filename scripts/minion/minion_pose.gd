class_name MinionPose
extends RefCounted
## Параметры процедурной позы миньона (углы в градусах, расстояния в метрах).
## У модели миньона нет скелета, поэтому движение строится из наклона,
## покачивания, подпрыгивания и сжатия всего меша.
## Состояние миньона заполняет нужные поля, а MinionAnimator плавно
## переводит визуал к этой позе.

## Сжатие/растяжение по вертикали (1.0 — обычное состояние, <1 — присел, >1 — вытянулся).
var squash := 1.0
## Наклон корпуса вперёд (градусы, положительный — вперёд по ходу взгляда).
var tilt_fwd := 0.0
## Наклон вбок (градусы).
var tilt_roll := 0.0
## 0 — стоит, 1 — лежит на спине (падение от толчка или бутылки).
var fall_down := 0.0

## Спокойное «дыхание»: амплитуда (м) и частота (Гц).
var bob_amp := 0.0
var bob_freq := 0.0

## Беговой/испуганный цикл: покачивание вбок и вокруг оси (градусы),
## частота (Гц) и подпрыгивание (м).
var waddle_roll := 0.0
var waddle_twist := 0.0
var waddle_freq := 0.0
var hop_amp := 0.0

const DEFAULTS: Dictionary = {
	&"squash": 1.0,
	&"tilt_fwd": 0.0,
	&"tilt_roll": 0.0,
	&"fall_down": 0.0,
	&"bob_amp": 0.0,
	&"bob_freq": 0.0,
	&"waddle_roll": 0.0,
	&"waddle_twist": 0.0,
	&"waddle_freq": 0.0,
	&"hop_amp": 0.0,
}


func _init() -> void:
	reset()


## Сброс всех параметров к позе покоя.
func reset() -> void:
	for key: StringName in DEFAULTS:
		set(key, DEFAULTS[key])


## Плавно (или мгновенно при weight = 1) перейти к другой позе.
func blend_to(other: MinionPose, weight: float) -> void:
	for key: StringName in DEFAULTS:
		set(key, lerpf(float(get(key)), float(other.get(key)), weight))


func copy_from(other: MinionPose) -> void:
	for key: StringName in DEFAULTS:
		set(key, other.get(key))
