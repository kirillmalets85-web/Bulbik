extends PlayerState
## Приземление: короткое сжатие тела (squash) и восстановление.
## Глубина и длительность зависят от скорости удара о землю.

var _timer := 0.0
var _duration := 0.14
var _start_squash := 0.9
var _start_hips := -0.04
var _hard := 0.5


func enter(msg: Dictionary = {}) -> void:
	super.enter()
	var p := player
	var impact: float = msg.get("impact", 4.0)
	_hard = clampf((impact - p.land_light_speed) / maxf(p.land_hard_speed - p.land_light_speed, 0.01), 0.0, 1.0)
	_duration = lerpf(0.1, 0.24, _hard)
	_timer = _duration
	_start_squash = lerpf(0.93, 0.78, _hard)
	_start_hips = lerpf(-0.025, -0.075, _hard)
	_apply_pose(0.0)


func physics_update(delta: float) -> void:
	var p := player
	p.apply_gravity(delta)
	p.decelerate_horizontal(p.deceleration * 0.45, delta)
	if p.get_move_direction().length_squared() > 0.01:
		p.set_facing(p.get_move_direction(), delta)
	p.move_and_slide()

	_timer -= delta
	var t := 1.0 - clampf(_timer / _duration, 0.0, 1.0)
	_apply_pose(smoothstep(0.0, 1.0, t))

	if _timer > 0.0:
		return
	if _try_ground_jump():
		return
	if p.input_state.throw_pressed and p.held_bottle != null:
		machine.transition_to(BulbikPlayer.STATE_THROW)
		return
	if p.input_state.catch_pressed and p.find_catch_target() != null:
		machine.transition_to(BulbikPlayer.STATE_CATCH)
		return
	if not p.is_on_floor():
		machine.transition_to(BulbikPlayer.STATE_FALL)
		return
	_return_to_locomotion()


func _apply_pose(t: float) -> void:
	_pose.reset()
	var relax := 1.0 - t
	_pose.squash = lerpf(1.0, _start_squash, relax)
	_pose.hips_height = lerpf(-0.005, _start_hips, relax)
	_pose.knee_l = lerpf(6.0, 44.0, relax)
	_pose.knee_r = lerpf(6.0, 44.0, relax)
	_pose.leg_fwd_l = lerpf(0.0, 14.0, relax)
	_pose.leg_fwd_r = lerpf(0.0, 14.0, relax)
	_pose.arm_down_l = lerpf(64.0, 28.0, relax)
	_pose.arm_down_r = lerpf(64.0, 28.0, relax)
	_pose.arm_fwd_l = lerpf(6.0, -10.0, relax)
	_pose.arm_fwd_r = lerpf(6.0, -10.0, relax)
	_pose.elbow_l = lerpf(22.0, 30.0, relax)
	_pose.elbow_r = lerpf(22.0, 30.0, relax)
	_pose.spine_lean = lerpf(0.0, 12.0, relax)
	_pose.tilt_fwd = lerpf(0.0, 8.0, relax)
