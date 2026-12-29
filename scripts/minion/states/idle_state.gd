extends MinionState
## Покой: миньон стоит и «дышит», пока Бульбик далеко.
## Если рядом оказался другой миньон — отходит в сторону, чтобы не налезать на него.
## Как только Бульбик подходит ближе alert_radius — убегает.


func enter(_msg: Dictionary = {}) -> void:
	super.enter()
	_pose.bob_amp = 0.014
	_pose.bob_freq = 1.4
	_pose.tilt_roll = 1.5


func physics_update(delta: float) -> void:
	var m := minion
	var sep := m.get_minion_separation(1.0)
	if sep.length_squared() > 0.0001:
		# Отходим от соседа маленькими шагами.
		var dir := sep.normalized()
		m.accelerate_horizontal(dir * 1.5, m.acceleration, delta)
		m.set_facing(dir, delta)
		_pose.bob_amp = 0.0
		_pose.waddle_freq = 3.2
		_pose.waddle_roll = 7.0
		_pose.waddle_twist = 4.0
		_pose.hop_amp = 0.02
	else:
		m.decelerate_horizontal(m.deceleration, delta)
		_pose.bob_amp = 0.014
		_pose.bob_freq = 1.4
		_pose.waddle_freq = 0.0
		_pose.waddle_roll = 0.0
		_pose.waddle_twist = 0.0
		_pose.hop_amp = 0.0
	m.apply_gravity(delta)
	m.move_and_slide()

	if m.is_player_near(m.alert_radius):
		machine.transition_to(Minion.STATE_STARTLED)
		return
	if not m.is_on_floor():
		machine.transition_to(Minion.STATE_FALL)
