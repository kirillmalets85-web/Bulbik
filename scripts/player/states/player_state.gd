class_name PlayerState
extends State
## Базовое состояние движения Бульбика.
## Хранит свою позу (_pose) и общие проверки перехода.
## Наследники заполняют _pose в enter/physics_update и вызывают
## machine.transition_to(&"Имя") при смене движения.

var _pose := PoseTarget.new()


var player: BulbikPlayer:
	get:
		return context as BulbikPlayer


func enter(_msg: Dictionary = {}) -> void:
	_pose.reset()


func pose() -> PoseTarget:
	return _pose


## Прыжок с земли (или в пределах coyote time). Возвращает true, если сработал.
func _try_ground_jump() -> bool:
	var p := player
	if not p.try_ground_jump():
		return false
	machine.transition_to(BulbikPlayer.STATE_JUMP, {"air": false})
	return true


## Переходы, общие для наземных состояний (Idle, Run, Land).
## Возвращает true, если состояние уже сменилось.
func _check_ground_actions() -> bool:
	var p := player
	if _try_ground_jump():
		return true
	if p.input_state.kick_pressed:
		machine.transition_to(BulbikPlayer.STATE_KICK)
		return true
	if p.input_state.throw_pressed and p.held_bottle != null:
		machine.transition_to(BulbikPlayer.STATE_THROW)
		return true
	if p.input_state.catch_pressed and p.find_catch_target() != null:
		machine.transition_to(BulbikPlayer.STATE_CATCH)
		return true
	if p.input_state.aim_held:
		machine.transition_to(BulbikPlayer.STATE_AIM)
		return true
	if not p.is_on_floor():
		machine.transition_to(BulbikPlayer.STATE_FALL)
		return true
	return false


## Возврат к покою или бегу в зависимости от ввода и скорости.
func _return_to_locomotion(force_run: bool = false) -> void:
	var p := player
	var dir := p.get_move_direction()
	if force_run or dir.length_squared() > 0.01:
		machine.transition_to(BulbikPlayer.STATE_RUN)
	else:
		machine.transition_to(BulbikPlayer.STATE_IDLE)
