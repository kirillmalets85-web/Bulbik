extends PlayerState
## Прицеливание: камера приближается через плечо, Бульбик смотрит туда же,
## куда камера, и медленно шагает в стороны (стрейф). Из прицела можно
## бросить бутылку (E / ЛКМ), прыгнуть, поймать бутылку или выйти из прицела,
## отпустив ПКМ (на телефоне — выключив кнопку «Прицел»).


func enter(_msg: Dictionary = {}) -> void:
	super.enter()
	_pose.knee_l = 16.0
	_pose.knee_r = 16.0
	_pose.leg_fwd_l = 10.0
	_pose.leg_fwd_r = 10.0
	_pose.hips_height = -0.03
	_pose.spine_lean = 8.0
	_pose.tilt_fwd = 4.0
	# Правая рука с бутылкой поднята к плечу, левая — вперёд для равновесия.
	_pose.arm_down_r = 44.0
	_pose.arm_fwd_r = 52.0
	_pose.elbow_r = 70.0
	_pose.arm_down_l = 40.0
	_pose.arm_fwd_l = 48.0
	_pose.elbow_l = 52.0
	_pose.bob_amp = 0.006
	_pose.bob_freq = 1.8


func physics_update(delta: float) -> void:
	var p := player
	var dir := p.get_move_direction()
	if dir.length_squared() > 0.01:
		p.accelerate_horizontal(dir * p.aim_move_speed, p.acceleration * 0.7, delta)
	else:
		p.decelerate_horizontal(p.deceleration, delta)
	p.face_aim_direction(delta)
	p.apply_gravity(delta)
	p.move_and_slide()

	if _try_ground_jump():
		return
	if p.input_state.kick_pressed:
		machine.transition_to(BulbikPlayer.STATE_KICK)
		return
	if p.input_state.throw_pressed and p.held_bottle != null:
		machine.transition_to(BulbikPlayer.STATE_THROW, {"aimed": true})
		return
	if p.input_state.catch_pressed and p.find_catch_target() != null:
		machine.transition_to(BulbikPlayer.STATE_CATCH, {"aimed": true})
		return
	if not p.is_on_floor():
		machine.transition_to(BulbikPlayer.STATE_FALL)
		return
	if not p.input_state.aim_held:
		_return_to_locomotion()
