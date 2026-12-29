extends MinionState
## Рывок: миньон бросается на Бульбика. Если задел его на бегу —
## Бульбик падает, а миньон сразу переходит к ловле (STATE_GRAB).
## Если промахнулся — через короткое время снова бежит в погоню.

const DURATION := 0.42

var _timer := 0.0
var _dir := Vector3.FORWARD


func enter(msg: Dictionary = {}) -> void:
	super.enter()
	_timer = 0.0
	_dir = msg.get("dir", minion.get_facing_direction())
	_dir.y = 0.0
	if _dir.length_squared() < 0.0001:
		_dir = minion.get_facing_direction()
	_dir = _dir.normalized()
	minion.tackle_timer = minion.tackle_cooldown
	minion.velocity.x = _dir.x * minion.tackle_speed
	minion.velocity.z = _dir.z * minion.tackle_speed
	minion.set_facing(_dir, 0.0, true)
	_update_pose()


func physics_update(delta: float) -> void:
	var m := minion
	var p := m.player
	_timer += delta

	if p != null and not p.is_down() and not p.is_captured() and not p.reached_shop:
		var to := p.global_position - m.global_position
		var dy := to.y
		to.y = 0.0
		if to.length() <= m.tackle_hit_radius and absf(dy) < 1.1:
			var push_dir := to.normalized() if to.length_squared() > 0.0001 else _dir
			p.knock_down(push_dir * 4.4 + Vector3.UP * 2.4)
			m.grab_timer = 0.0
			machine.transition_to(Minion.STATE_GRAB)
			return

	m.apply_gravity(delta)
	m.decelerate_horizontal(m.deceleration * 0.16, delta)
	m.move_and_slide()

	var speed := Vector2(m.velocity.x, m.velocity.z).length()
	if _timer >= DURATION or (_timer > 0.12 and speed < 0.9):
		if p != null and p.is_down() and m.distance_to_player() <= m.grab_range + 0.5:
			machine.transition_to(Minion.STATE_GRAB)
		else:
			machine.transition_to(Minion.STATE_HUNT)
		return
	_update_pose()


func _update_pose() -> void:
	_pose.reset()
	_pose.squash = 0.9
	_pose.tilt_fwd = 24.0
	_pose.waddle_freq = 8.0
	_pose.waddle_roll = 9.0
	_pose.waddle_twist = 5.0
	_pose.hop_amp = 0.03
