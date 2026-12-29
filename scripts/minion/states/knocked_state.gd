extends MinionState
## Миньон сбит с ног (толчком Бульбика или бутылкой): отлетает, падает на спину
## и лежит knocked_time секунд, после чего переходит в подъём.

var _timer := 0.0
var _landed := false


func enter(_msg: Dictionary = {}) -> void:
	super.enter()
	_timer = minion.knocked_time
	_landed = false
	minion.velocity = minion.knock_velocity
	_pose.fall_down = 1.0
	_pose.squash = 1.0
	_pose.tilt_fwd = 0.0
	_pose.tilt_roll = 0.0
	_pose.bob_amp = 0.0


func physics_update(delta: float) -> void:
	var m := minion
	_timer -= delta

	# Полёт после толчка и скольжение по земле с затуханием.
	m.apply_gravity(delta)
	if m.is_on_floor():
		if not _landed:
			_landed = true
			_pose.squash = 0.92
		m.decelerate_horizontal(m.deceleration * 1.1, delta)
	m.move_and_slide()

	_pose.fall_down = 1.0
	# Лёгкое «подпрыгивание» при приземлении быстро возвращается к 1.0.
	if _landed:
		_pose.squash = lerpf(_pose.squash, 1.0, 1.0 - exp(-10.0 * delta))

	if _timer <= 0.0:
		machine.transition_to(Minion.STATE_GETUP)
