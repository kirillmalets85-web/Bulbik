class_name MinionState
extends State
## Базовое состояние миньона: хранит свою позу (_pose) и общие переходы.
## Наследники заполняют _pose и вызывают machine.transition_to(&"Имя").

var _pose := MinionPose.new()


var minion: Minion:
	get:
		return context as Minion


func enter(_msg: Dictionary = {}) -> void:
	_pose.reset()


func pose() -> MinionPose:
	return _pose


## Переход в погоню/побег или в покой в зависимости от близости Бульбика.
func _return_to_locomotion() -> void:
	if minion.wants_to_flee():
		machine.transition_to(Minion.STATE_FLEE)
	else:
		machine.transition_to(Minion.STATE_IDLE)
