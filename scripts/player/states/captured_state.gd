extends PlayerState
## Бульбик пойман: миньон держит его capture_time секунд. Бульбик не может
## бежать, бить и бросать — только вырывается. Потом миньон отпускает.
## Если миньона, который держал, сбили, Бульбик сразу свободен.

var _timer := 0.0
var _time := 0.0


func enter(_msg: Dictionary = {}) -> void:
	super.enter()
	_time = 0.0
	_timer = maxf(player.capture_time, 0.2)
	_update_pose(0.0)


func physics_update(delta: float) -> void:
	var p := player
	p.apply_gravity(delta)
	p.decelerate_horizontal(p.deceleration, delta)
	p.move_and_slide()

	_time += delta
	_timer -= delta
	if p.captured_by_minion == null:
		# Миньона сбили — хватка разжалась.
		p.note_landing()
		machine.transition_to(BulbikPlayer.STATE_IDLE)
		return
	if _timer <= 0.0:
		p.release_capture()
		return
	_update_pose(_time)


func _update_pose(t: float) -> void:
	_pose.reset()
	_pose.bob_amp = 0.0
	var s := sin(t * 14.0)
	var s2 := sin(t * 9.0 + 1.0)
	_pose.arm_down_l = 30.0 + 14.0 * s
	_pose.arm_down_r = 30.0 - 14.0 * s
	_pose.arm_fwd_l = 46.0 + 18.0 * s2
	_pose.arm_fwd_r = 46.0 - 18.0 * s2
	_pose.elbow_l = 74.0
	_pose.elbow_r = 74.0
	_pose.leg_fwd_l = 14.0 + 10.0 * s
	_pose.leg_fwd_r = 14.0 - 10.0 * s
	_pose.knee_l = 26.0
	_pose.knee_r = 26.0
	_pose.spine_lean = 8.0 + 4.0 * s2
	_pose.spine_twist = 8.0 * s
	_pose.tilt_fwd = 4.0
	_pose.hips_height = -0.03
	_pose.squash = 0.96
