extends PlayerState
## Падение: руки в стороны, ноги слегка согнуты. Можно сделать
## воздушный прыжок (в пределах max_jumps) или приземлиться.


func enter(_msg: Dictionary = {}) -> void:
	super.enter()
	_pose.arm_down_l = -8.0
	_pose.arm_down_r = -8.0
	_pose.arm_fwd_l = -14.0
	_pose.arm_fwd_r = -14.0
	_pose.elbow_l = 14.0
	_pose.elbow_r = 14.0
	_pose.leg_fwd_l = 14.0
	_pose.leg_fwd_r = -8.0
	_pose.knee_l = 30.0
	_pose.knee_r = 22.0
	_pose.spine_lean = 4.0
	_pose.tilt_fwd = 2.0
	_pose.tilt_roll = 3.0
	_pose.squash = 1.05


func physics_update(delta: float) -> void:
	var p := player
	var dir := p.get_move_direction()
	if dir.length_squared() > 0.01:
		var speed := p.sprint_speed if p.input_state.sprint_held else p.run_speed
		p.accelerate_horizontal(dir * speed, p.air_acceleration, delta)
		p.set_facing(dir, delta)

	p.apply_gravity(delta)
	var vy_before := p.velocity.y
	p.move_and_slide()

	# Воздушный прыжок.
	if p.jump_buffer_timer > 0.0 and p.jumps_used < p.max_jumps:
		if p.try_air_jump():
			machine.transition_to(BulbikPlayer.STATE_JUMP, {"air": true})
			return

	if p.is_on_floor():
		var impact := -vy_before
		p.note_landing()
		if impact > p.land_light_speed:
			machine.transition_to(BulbikPlayer.STATE_LAND, {"impact": impact})
		elif dir.length_squared() > 0.01:
			machine.transition_to(BulbikPlayer.STATE_RUN)
		else:
			machine.transition_to(BulbikPlayer.STATE_IDLE)
