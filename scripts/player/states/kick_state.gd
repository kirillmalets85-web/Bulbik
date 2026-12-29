extends PlayerState
## Удар ногой: короткий замах → мах правой ногой вперёд → возврат в стойку.
## В момент HIT_TIME Бульбик бьёт стоящих миньонов перед собой:
## каждый в пределах kick_range и конуса kick_angle_deg падает и отлетает.

const WINDUP_END := 0.12
const HIT_TIME := 0.18
const FOLLOW_END := 0.24
const DURATION := 0.44

var _timer := 0.0
var _hit_done := false


func enter(_msg: Dictionary = {}) -> void:
	super.enter()
	_timer = 0.0
	_hit_done = false
	# Небольшой выпад вперёд, чтобы дотянуться до убегающего миньона.
	if player.is_on_floor():
		var f := player.get_facing_direction()
		player.velocity.x = f.x * player.kick_lunge
		player.velocity.z = f.z * player.kick_lunge
	_update_pose(0.0)


func physics_update(delta: float) -> void:
	var p := player
	p.apply_gravity(delta)
	p.decelerate_horizontal(p.deceleration * 0.2, delta)
	if p.input_state.aim_held:
		p.face_aim_direction(delta, 2.0)
	p.move_and_slide()

	_timer += delta
	if not _hit_done and _timer >= HIT_TIME:
		_hit_done = true
		p.kick_minions()
	if _timer >= DURATION:
		if p.input_state.aim_held and p.is_on_floor():
			machine.transition_to(BulbikPlayer.STATE_AIM)
		else:
			_return_to_locomotion()
		return
	_update_pose(_timer)


func _update_pose(t: float) -> void:
	_pose.reset()
	_pose.bob_amp = 0.0

	var leg_r := 0.0
	var knee_r := 6.0
	var leg_l := 0.0
	var knee_l := 6.0
	var lean := 0.0
	var tilt := 0.0
	var arm_down_l := 64.0
	var arm_down_r := 64.0
	var arm_fwd_l := 6.0
	var arm_fwd_r := 6.0
	var elbow := 22.0
	var hips := -0.005
	var squash := 1.0

	if t < WINDUP_END:
		# Замах: правая нога уходит назад и сгибается, корпус отклоняется назад.
		var e := smoothstep(0.0, 1.0, t / WINDUP_END)
		leg_r = lerpf(0.0, -28.0, e)
		knee_r = lerpf(6.0, 70.0, e)
		knee_l = lerpf(6.0, 18.0, e)
		lean = lerpf(0.0, -8.0, e)
		tilt = lerpf(0.0, -4.0, e)
		arm_down_l = lerpf(64.0, 40.0, e)
		arm_down_r = lerpf(64.0, 40.0, e)
		arm_fwd_l = lerpf(6.0, 30.0, e)
		arm_fwd_r = lerpf(6.0, -24.0, e)
		elbow = lerpf(22.0, 40.0, e)
		hips = lerpf(-0.005, -0.03, e)
		squash = lerpf(1.0, 0.95, e)
	elif t < FOLLOW_END:
		# Удар: нога резко выпрямляется вперёд, корпус подаётся вперёд.
		var e := smoothstep(0.0, 1.0, (t - WINDUP_END) / (FOLLOW_END - WINDUP_END))
		leg_r = lerpf(-28.0, 78.0, e)
		knee_r = lerpf(70.0, 4.0, e)
		leg_l = lerpf(0.0, -8.0, e)
		knee_l = lerpf(18.0, 8.0, e)
		lean = lerpf(-8.0, 10.0, e)
		tilt = lerpf(-4.0, 6.0, e)
		arm_down_l = lerpf(40.0, 46.0, e)
		arm_down_r = lerpf(40.0, 46.0, e)
		arm_fwd_l = lerpf(30.0, -34.0, e)
		arm_fwd_r = lerpf(-24.0, 34.0, e)
		elbow = lerpf(40.0, 36.0, e)
		hips = lerpf(-0.03, 0.0, e)
		squash = lerpf(0.95, 1.03, e)
	else:
		# Возврат в стойку.
		var e := smoothstep(0.0, 1.0, (t - FOLLOW_END) / maxf(DURATION - FOLLOW_END, 0.01))
		leg_r = lerpf(78.0, 0.0, e)
		knee_r = lerpf(4.0, 6.0, e)
		leg_l = lerpf(-8.0, 0.0, e)
		knee_l = lerpf(8.0, 6.0, e)
		lean = lerpf(10.0, 0.0, e)
		tilt = lerpf(6.0, 0.0, e)
		arm_down_l = lerpf(46.0, 64.0, e)
		arm_down_r = lerpf(46.0, 64.0, e)
		arm_fwd_l = lerpf(-34.0, 6.0, e)
		arm_fwd_r = lerpf(34.0, 6.0, e)
		elbow = lerpf(36.0, 22.0, e)
		hips = lerpf(0.0, -0.005, e)
		squash = lerpf(1.03, 1.0, e)

	_pose.leg_fwd_r = leg_r
	_pose.knee_r = knee_r
	_pose.leg_fwd_l = leg_l
	_pose.knee_l = knee_l
	_pose.spine_lean = lean
	_pose.tilt_fwd = tilt
	_pose.arm_down_l = arm_down_l
	_pose.arm_down_r = arm_down_r
	_pose.arm_fwd_l = arm_fwd_l
	_pose.arm_fwd_r = arm_fwd_r
	_pose.elbow_l = elbow
	_pose.elbow_r = elbow
	_pose.hips_height = hips
	_pose.squash = squash
