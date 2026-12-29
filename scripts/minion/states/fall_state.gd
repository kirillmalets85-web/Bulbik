extends MinionState
## Падение: миньон сжимается и «болтает» телом в воздухе, затем приземляется.


func enter(_msg: Dictionary = {}) -> void:
	super.enter()
	_pose.squash = 0.94
	_pose.tilt_fwd = -5.0
	_pose.waddle_roll = 12.0
	_pose.waddle_twist = 16.0
	_pose.waddle_freq = 5.5


func physics_update(delta: float) -> void:
	var m := minion
	var vy_before := m.velocity.y
	m.apply_gravity(delta)
	m.move_and_slide()

	if m.is_on_floor():
		var impact := maxf(-vy_before, 0.0)
		_pose.waddle_roll = 0.0
		_pose.waddle_twist = 0.0
		_pose.waddle_freq = 0.0
		_pose.squash = 1.0
		machine.transition_to(Minion.STATE_LAND, {"impact": impact})
