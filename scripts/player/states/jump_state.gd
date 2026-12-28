extends PlayerState
## Прыжок вверх (обычный и двойной). Пока кнопка удерживается, подъём выше;
## при отпускании гравитация усиливается. В воздухе можно сделать второй прыжок.


func enter(msg: Dictionary = {}) -> void:
	super.enter()
	var air_jump: bool = msg.get("air", false)
	_pose.arm_down_l = -48.0
	_pose.arm_down_r = -48.0
	_pose.arm_fwd_l = 8.0
	_pose.arm_fwd_r = 8.0
	_pose.elbow_l = 10.0
	_pose.elbow_r = 10.0
	_pose.leg_fwd_l = 26.0
	_pose.leg_fwd_r = 10.0
	_pose.knee_l = 52.0
	_pose.knee_r = 34.0
	_pose.spine_lean = -6.0
	_pose.tilt_fwd = -4.0
	_pose.squash = 1.09 if not air_jump else 1.12
	_pose.hips_height = 0.0


func physics_update(delta: float) -> void:
	var p := player
	var dir := p.get_move_direction()
	if dir.length_squared() > 0.01:
		var speed := p.sprint_speed if p.input_state.sprint_held else p.run_speed
		p.accelerate_horizontal(dir * speed, p.air_acceleration, delta)
		p.set_facing(dir, delta)

	# Переменная высота прыжка: без удерживания кнопки подъём короче.
	var gravity_mult := 1.0
	if p.velocity.y > 0.0:
		gravity_mult = 0.9 if p.input_state.jump_held else 1.8
	p.apply_gravity(delta, gravity_mult)

	var vy_before := p.velocity.y
	p.move_and_slide()

	# Двойной прыжок прямо из фазы подъёма.
	if p.jump_buffer_timer > 0.0 and p.jumps_used < p.max_jumps:
		if p.try_air_jump():
			_pose.squash = 1.12
			_pose.leg_fwd_l = 34.0
			_pose.knee_l = 64.0
			return

	if p.is_on_floor():
		_on_landed(-vy_before)
		return
	if p.velocity.y <= 0.0:
		machine.transition_to(BulbikPlayer.STATE_FALL)


func _on_landed(impact: float) -> void:
	var p := player
	p.note_landing()
	if impact > p.land_light_speed:
		machine.transition_to(BulbikPlayer.STATE_LAND, {"impact": impact})
	elif p.get_move_direction().length_squared() > 0.01:
		machine.transition_to(BulbikPlayer.STATE_RUN)
	else:
		machine.transition_to(BulbikPlayer.STATE_IDLE)
