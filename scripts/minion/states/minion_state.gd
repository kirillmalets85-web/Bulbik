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


## Вернуться к охоте, если Бульбик ещё не в магазине и близко, иначе — в покой.
func _return_to_locomotion() -> void:
	if minion.can_hunt() and minion.is_player_near(minion.alert_radius):
		machine.transition_to(Minion.STATE_HUNT)
	else:
		machine.transition_to(Minion.STATE_IDLE)
