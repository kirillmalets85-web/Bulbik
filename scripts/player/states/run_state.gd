extends PlayerState
## Бег и ускорение (Shift). Беговой цикл процедурный: частота и амплитуда
## зависят от текущей скорости.


func physics_update(delta: float) -> void:
	var p := player
	var dir := p.get_move_direction()
	var has_input := dir.length_squared() > 0.01
	var sprinting := has_input and p.input_state.sprint_held
	var target_speed := p.sprint_speed if sprinting else p.run_speed

	if has_input:
		p.accelerate_horizontal(dir * target_speed, p.acceleration, delta)
		p.set_facing(dir, delta)
	else:
		p.decelerate_horizontal(p.deceleration, delta)

	p.apply_gravity(delta)
	p.move_and_slide()

	var speed := Vector2(p.velocity.x, p.velocity.z).length()
	_update_pose(speed, sprinting)

	if _check_ground_actions():
		return
	if not has_input and speed < 0.35:
		machine.transition_to(BulbikPlayer.STATE_IDLE)


func _update_pose(speed: float, sprinting: bool) -> void:
	var p := player
	var t := clampf(speed / p.sprint_speed, 0.0, 1.0)
	_pose.cycle_speed = lerpf(1.5, 3.1, t)
	_pose.cycle_leg = lerpf(26.0, 46.0, t)
	_pose.cycle_arm = lerpf(24.0, 48.0, t)
	_pose.cycle_knee = lerpf(34.0, 68.0, t)
	_pose.cycle_bob = lerpf(0.018, 0.035, t)
	_pose.cycle_roll = lerpf(2.0, 5.0, t)
	_pose.arm_down_l = 62.0
	_pose.arm_down_r = 62.0
	_pose.arm_fwd_l = 10.0
	_pose.arm_fwd_r = 10.0
	_pose.elbow_l = lerpf(35.0, 62.0, t)
	_pose.elbow_r = lerpf(35.0, 62.0, t)
	_pose.knee_l = 10.0
	_pose.knee_r = 10.0
	_pose.spine_lean = lerpf(4.0, 12.0, t)
	_pose.tilt_fwd = lerpf(5.0, 12.0, t)
	_pose.hips_height = -0.015
	_pose.bob_amp = 0.0
	_pose.squash = 1.0
	if sprinting:
		_pose.tilt_fwd += 2.0
