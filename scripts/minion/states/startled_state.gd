extends MinionState
## Испуг: миньон заметил Бульбика, на миг замирает и оборачивается к нему,
## а затем бросается наутёк. Короткая задержка даёт Бульбику время догнать
## и ударить ногой, пока миньон не начал убегать.

var _timer := 0.0


func enter(_msg: Dictionary = {}) -> void:
	super.enter()
	_timer = minion.startle_time
	_pose.squash = 1.1
	_pose.tilt_fwd = -5.0
	_pose.tilt_roll = 3.0
	_pose.waddle_twist = 6.0
	_pose.waddle_freq = 9.0


func physics_update(delta: float) -> void:
	var m := minion
	m.apply_gravity(delta)
	m.decelerate_horizontal(m.deceleration, delta)
	if m.player != null:
		var to := m.player.global_position - m.global_position
		to.y = 0.0
		if to.length_squared() > 0.0001:
			m.set_facing(to.normalized(), delta)
	m.move_and_slide()

	_timer -= delta
	if _timer <= 0.0:
		if m.is_player_near(m.alert_radius * 1.3):
			machine.transition_to(Minion.STATE_FLEE)
		else:
			machine.transition_to(Minion.STATE_IDLE)
