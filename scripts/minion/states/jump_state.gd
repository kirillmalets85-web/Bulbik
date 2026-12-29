extends MinionState
## Прыжок миньона: вытягивается вверх и летит по инерции в заданную сторону.
## Используется из побега (испуганный подскок или перепрыгивание преграды).


func enter(msg: Dictionary = {}) -> void:
	super.enter()
	var m := minion
	m.velocity.y = m.jump_velocity
	var dir: Vector3 = msg.get("dir", Vector3.ZERO)
	if dir.length_squared() > 0.0001:
		dir = dir.normalized()
		m.velocity.x = dir.x * m.flee_speed
		m.velocity.z = dir.z * m.flee_speed
		m.set_facing(dir, 1.0, true)
	_pose.squash = 1.14
	_pose.tilt_fwd = 4.0
	_pose.waddle_roll = 5.0
	_pose.waddle_freq = 2.5


func physics_update(delta: float) -> void:
	var m := minion
	m.apply_gravity(delta)
	m.move_and_slide()

	if m.is_on_floor() and m.velocity.y <= 0.0:
		machine.transition_to(Minion.STATE_LAND)
		return
	if m.velocity.y <= 0.0:
		machine.transition_to(Minion.STATE_FALL)
