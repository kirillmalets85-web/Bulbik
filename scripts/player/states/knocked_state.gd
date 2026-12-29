extends PlayerState
## Бульбик сбит с ног бутылкой: отлетает, падает на спину и лежит knocked_time,
## затем встаёт (последние GETUP_TIME секунд поза плавно возвращается в стойку).

const GETUP_TIME := 0.45

var _timer := 0.0


func enter(_msg: Dictionary = {}) -> void:
	super.enter()
	_timer = player.knocked_time
	_apply_pose(1.0)


func physics_update(delta: float) -> void:
	var p := player
	p.apply_gravity(delta)
	if p.is_on_floor():
		p.decelerate_horizontal(p.deceleration * 1.2, delta)
	p.move_and_slide()

	_timer -= delta
	if _timer <= 0.0:
		p.note_landing()
		machine.transition_to(BulbikPlayer.STATE_IDLE)
		return
	_apply_pose(clampf(_timer / GETUP_TIME, 0.0, 1.0))


func _apply_pose(amount: float) -> void:
	var a := clampf(amount, 0.0, 1.0)
	_pose.reset()
	_pose.bob_amp = 0.0
	_pose.fall_down = a
	_pose.arm_down_l = lerpf(64.0, -10.0, a)
	_pose.arm_down_r = lerpf(64.0, -10.0, a)
	_pose.arm_fwd_l = lerpf(6.0, -18.0, a)
	_pose.arm_fwd_r = lerpf(6.0, -18.0, a)
	_pose.elbow_l = lerpf(22.0, 30.0, a)
	_pose.elbow_r = lerpf(22.0, 30.0, a)
	_pose.leg_fwd_l = lerpf(0.0, 22.0, a)
	_pose.leg_fwd_r = lerpf(0.0, 10.0, a)
	_pose.knee_l = lerpf(4.0, 26.0, a)
	_pose.knee_r = lerpf(4.0, 14.0, a)
	_pose.head_nod = lerpf(0.0, 10.0, a)
