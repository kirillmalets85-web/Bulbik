extends PlayerState
## Ловля бутылки (и подбор лежащей рядом): тянуться руками → поймать → прижать.
## В момент REACH_TIME состояние ищет ближайшую подходящую бутылку и берёт её.

const REACH_TIME := 0.13
const HUG_END := 0.34
const DURATION := 0.52
const MISS_END := 0.30

var _timer := 0.0
var _caught := false


func enter(_msg: Dictionary = {}) -> void:
	super.enter()
	_timer = 0.0
	_caught = false
	_pose.bob_amp = 0.0
	_update_pose(0.0)


func physics_update(delta: float) -> void:
	var p := player
	p.apply_gravity(delta)
	p.decelerate_horizontal(p.deceleration * 0.7, delta)
	p.move_and_slide()

	_timer += delta
	if not _caught and _timer >= REACH_TIME:
		var bottle := p.find_catch_target()
		if bottle != null and p.take_bottle(bottle):
			_caught = true

	if not _caught:
		if _timer >= MISS_END:
			_finish()
			return
	elif _timer >= DURATION:
		_finish()
		return
	_update_pose(_timer)


## После ловли остаёмся в прицеле, если прицеливание удерживается.
func _finish() -> void:
	if player.input_state.aim_held and player.is_on_floor():
		machine.transition_to(BulbikPlayer.STATE_AIM)
	else:
		_return_to_locomotion()


func _update_pose(t: float) -> void:
	_pose.reset()
	_pose.bob_amp = 0.0

	var arm_down_l := 64.0
	var arm_down_r := 64.0
	var arm_fwd_l := 6.0
	var arm_fwd_r := 6.0
	var elbow_l := 22.0
	var elbow_r := 22.0
	var lean := 0.0
	var tilt := 0.0
	var head := 0.0
	var knee := 8.0
	var hips := -0.005
	var squash := 1.0

	if t < REACH_TIME:
		# Тянемся обеими руками вперёд-вверх.
		var e := smoothstep(0.0, 1.0, t / REACH_TIME)
		arm_down_l = lerpf(64.0, 52.0, e)
		arm_down_r = lerpf(64.0, 52.0, e)
		arm_fwd_l = lerpf(6.0, 96.0, e)
		arm_fwd_r = lerpf(6.0, 96.0, e)
		elbow_l = lerpf(22.0, 12.0, e)
		elbow_r = lerpf(22.0, 12.0, e)
		lean = lerpf(0.0, -8.0, e)
		tilt = lerpf(0.0, -4.0, e)
		head = lerpf(0.0, -16.0, e)
		knee = lerpf(8.0, 18.0, e)
		hips = lerpf(-0.005, -0.02, e)
		squash = lerpf(1.0, 1.05, e)
	elif t < HUG_END:
		# Поймали: прижимаем бутылку к груди.
		var e := smoothstep(0.0, 1.0, (t - REACH_TIME) / (HUG_END - REACH_TIME))
		arm_down_l = lerpf(52.0, 66.0, e)
		arm_down_r = lerpf(52.0, 66.0, e)
		arm_fwd_l = lerpf(96.0, 48.0, e)
		arm_fwd_r = lerpf(96.0, 48.0, e)
		elbow_l = lerpf(12.0, 100.0, e)
		elbow_r = lerpf(12.0, 100.0, e)
		lean = lerpf(-8.0, 5.0, e)
		tilt = lerpf(-4.0, 2.0, e)
		head = lerpf(-16.0, 4.0, e)
		knee = lerpf(18.0, 16.0, e)
		hips = lerpf(-0.02, -0.025, e)
		squash = lerpf(1.05, 0.95, e)
	else:
		# Возвращаемся в стойку.
		var e := smoothstep(0.0, 1.0, (t - HUG_END) / maxf(DURATION - HUG_END, 0.01))
		arm_down_l = lerpf(66.0, 64.0, e)
		arm_down_r = lerpf(66.0, 64.0, e)
		arm_fwd_l = lerpf(48.0, 6.0, e)
		arm_fwd_r = lerpf(48.0, 6.0, e)
		elbow_l = lerpf(100.0, 22.0, e)
		elbow_r = lerpf(100.0, 22.0, e)
		lean = lerpf(5.0, 0.0, e)
		tilt = lerpf(2.0, 0.0, e)
		head = lerpf(4.0, 0.0, e)
		knee = lerpf(16.0, 6.0, e)
		hips = lerpf(-0.025, -0.005, e)
		squash = lerpf(0.95, 1.0, e)

	_pose.arm_down_l = arm_down_l
	_pose.arm_down_r = arm_down_r
	_pose.arm_fwd_l = arm_fwd_l
	_pose.arm_fwd_r = arm_fwd_r
	_pose.elbow_l = elbow_l
	_pose.elbow_r = elbow_r
	_pose.spine_lean = lean
	_pose.tilt_fwd = tilt
	_pose.head_nod = head
	_pose.knee_l = knee
	_pose.knee_r = knee
	_pose.hips_height = hips
	_pose.squash = squash
