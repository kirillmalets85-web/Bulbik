extends PlayerState
## Бросок бутылки: замах → выпуск → возврат в стойку.
## Бутылка вылетает из точки удержания в момент RELEASE_TIME.
## Тайминги фаз вынесены в константы, чтобы их было легко подстроить.

const WINDUP_END := 0.30
const RELEASE_TIME := 0.46
const DURATION := 0.72

var _timer := 0.0
var _released := false


func enter(_msg: Dictionary = {}) -> void:
	super.enter()
	_timer = 0.0
	_released = false
	_pose.bob_amp = 0.0
	_update_pose(0.0)


func physics_update(delta: float) -> void:
	var p := player
	p.apply_gravity(delta)
	p.decelerate_horizontal(p.deceleration * 0.6, delta)
	# Бульбик разворачивается туда, куда смотрит камера: бутылка летит в перекрестие.
	p.face_aim_direction(delta, 2.2)
	p.move_and_slide()

	# Если бутылку забрали/сбросили — бросок отменяется.
	if not _released and p.held_bottle == null:
		_finish()
		return

	_timer += delta
	if not _released and _timer >= RELEASE_TIME:
		_released = true
		p.throw_held_bottle()

	if _timer >= DURATION:
		_finish()
		return
	_update_pose(_timer)


## После броска остаёмся в прицеле, если прицеливание ещё удерживается.
func _finish() -> void:
	if player.input_state.aim_held and player.is_on_floor():
		machine.transition_to(BulbikPlayer.STATE_AIM)
	else:
		_return_to_locomotion()


func _update_pose(t: float) -> void:
	_pose.reset()
	_pose.bob_amp = 0.0
	# Базовые (нейтральные) значения для плавного входа и выхода из броска.
	var arm_down_r := 64.0
	var arm_fwd_r := 6.0
	var elbow_r := 22.0
	var arm_down_l := 64.0
	var arm_fwd_l := 6.0
	var elbow_l := 22.0
	var twist := 0.0
	var lean := 0.0
	var tilt := 0.0
	var hips := 0.0
	var knee := 8.0
	var leg_l := 0.0
	var leg_r := 0.0
	var squash := 1.0

	if t < WINDUP_END:
		# Замах: правая рука уходит назад-вверх, корпус разворачивается.
		var e := smoothstep(0.0, 1.0, t / WINDUP_END)
		arm_down_r = lerpf(64.0, 38.0, e)
		arm_fwd_r = lerpf(6.0, -78.0, e)
		elbow_r = lerpf(22.0, 78.0, e)
		arm_down_l = lerpf(64.0, 54.0, e)
		arm_fwd_l = lerpf(6.0, 42.0, e)
		elbow_l = lerpf(22.0, 44.0, e)
		twist = lerpf(0.0, -26.0, e)
		lean = lerpf(0.0, -10.0, e)
		tilt = lerpf(0.0, -5.0, e)
		hips = lerpf(0.0, -0.03, e)
		knee = lerpf(8.0, 22.0, e)
		leg_l = lerpf(0.0, 12.0, e)
		leg_r = lerpf(0.0, -8.0, e)
		squash = lerpf(1.0, 0.96, e)
	elif t < RELEASE_TIME:
		# Выпуск: рука резко идёт вперёд-вверх, корпус наклоняется вперёд.
		var e := smoothstep(0.0, 1.0, (t - WINDUP_END) / (RELEASE_TIME - WINDUP_END))
		arm_down_r = lerpf(38.0, 58.0, e)
		arm_fwd_r = lerpf(-78.0, 112.0, e)
		elbow_r = lerpf(78.0, 6.0, e)
		arm_down_l = lerpf(54.0, 60.0, e)
		arm_fwd_l = lerpf(42.0, -22.0, e)
		elbow_l = lerpf(44.0, 24.0, e)
		twist = lerpf(-26.0, 18.0, e)
		lean = lerpf(-10.0, 18.0, e)
		tilt = lerpf(-5.0, 9.0, e)
		hips = lerpf(-0.03, 0.0, e)
		knee = lerpf(22.0, 12.0, e)
		leg_l = lerpf(12.0, 16.0, e)
		leg_r = lerpf(-8.0, -14.0, e)
		squash = lerpf(0.96, 1.06, e)
	else:
		# Возврат в стойку.
		var e := smoothstep(0.0, 1.0, (t - RELEASE_TIME) / maxf(DURATION - RELEASE_TIME, 0.01))
		arm_down_r = lerpf(58.0, 64.0, e)
		arm_fwd_r = lerpf(112.0, 6.0, e)
		elbow_r = lerpf(6.0, 22.0, e)
		arm_down_l = lerpf(60.0, 64.0, e)
		arm_fwd_l = lerpf(-22.0, 6.0, e)
		elbow_l = lerpf(24.0, 22.0, e)
		twist = lerpf(18.0, 0.0, e)
		lean = lerpf(18.0, 0.0, e)
		tilt = lerpf(9.0, 0.0, e)
		hips = lerpf(0.0, -0.005, e)
		knee = lerpf(12.0, 6.0, e)
		leg_l = lerpf(16.0, 0.0, e)
		leg_r = lerpf(-14.0, 0.0, e)
		squash = lerpf(1.06, 1.0, e)

	_pose.arm_down_r = arm_down_r
	_pose.arm_fwd_r = arm_fwd_r
	_pose.elbow_r = elbow_r
	_pose.arm_down_l = arm_down_l
	_pose.arm_fwd_l = arm_fwd_l
	_pose.elbow_l = elbow_l
	_pose.spine_twist = twist
	_pose.spine_lean = lean
	_pose.tilt_fwd = tilt
	_pose.hips_height = hips
	_pose.knee_l = knee
	_pose.knee_r = knee
	_pose.leg_fwd_l = leg_l
	_pose.leg_fwd_r = leg_r
	_pose.squash = squash
