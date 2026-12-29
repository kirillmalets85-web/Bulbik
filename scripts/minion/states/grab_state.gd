extends MinionState
## Ловля: миньон хватает лежащего Бульбика и держит его, пока Бульбик
## пытается вырваться (capture_time в состоянии Бульбика). Затем отпускает
## и на grab_cooldown теряет право ловить. Если Бульбик успел встать —
## миньон возвращается к охоте.

const APPROACH_TIMEOUT := 1.0
const CAPTURE_RANGE := 1.25
const HOLD_DIST := 0.72

var _timer := 0.0
var _holding := false


func enter(_msg: Dictionary = {}) -> void:
	super.enter()
	_timer = 0.0
	_holding = false


func physics_update(delta: float) -> void:
	var m := minion
	var p := m.player
	if p == null:
		machine.transition_to(Minion.STATE_IDLE)
		return
	var to := p.global_position - m.global_position
	to.y = 0.0
	var dist := to.length()
	var dir := to.normalized() if dist > 0.01 else m.get_facing_direction()

	if _holding:
		if not p.is_captured_by(m):
			# Бульбик вырвался или его освободили — отпускаем и делаем паузу.
			m.grab_timer = m.grab_cooldown
			_return_to_locomotion()
			return
		# Держим: встаём вплотную к Бульбику и смотрим на него.
		var target := p.global_position - dir * HOLD_DIST
		var dxz := Vector3(target.x - m.global_position.x, 0.0, target.z - m.global_position.z)
		m.accelerate_horizontal(dxz * 8.0, m.acceleration, delta)
		m.set_facing(dir, delta, true)
		m.apply_gravity(delta)
		m.move_and_slide()
		_holding_pose()
		return

	_timer += delta
	if not p.is_down() and not p.is_captured():
		# Ловить уже некого: Бульбик встал.
		machine.transition_to(Minion.STATE_HUNT)
		return
	if not p.is_captured() and dist <= CAPTURE_RANGE:
		if p.capture_by(m):
			_holding = true
			m.velocity.x = 0.0
			m.velocity.z = 0.0
			_holding_pose()
		return
	if _timer >= APPROACH_TIMEOUT:
		m.grab_timer = m.grab_cooldown * 0.5
		machine.transition_to(Minion.STATE_HUNT)
		return

	# Подбегаем к лежащему Бульбику.
	m.accelerate_horizontal(dir * m.grab_speed, m.acceleration, delta)
	m.set_facing(dir, delta)
	m.apply_gravity(delta)
	m.move_and_slide()
	_approach_pose(Vector2(m.velocity.x, m.velocity.z).length())


func _approach_pose(speed: float) -> void:
	var m := minion
	var t := clampf(speed / m.grab_speed, 0.0, 1.0)
	_pose.reset()
	_pose.waddle_freq = lerpf(3.0, 4.6, t)
	_pose.waddle_roll = lerpf(8.0, 15.0, t)
	_pose.waddle_twist = lerpf(5.0, 8.0, t)
	_pose.hop_amp = lerpf(0.02, 0.05, t)
	_pose.tilt_fwd = 14.0
	_pose.squash = 0.94


func _holding_pose() -> void:
	_pose.reset()
	_pose.squash = 0.88
	_pose.tilt_fwd = 16.0
	_pose.waddle_freq = 7.0
	_pose.waddle_roll = 8.0
	_pose.waddle_twist = 6.0
