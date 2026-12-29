extends MinionState
## Охота: миньон бежит за Бульбиком, на бегу кидает в него бутылки
## (см. Minion._update_throwing). Сблизившись, делает рывок, чтобы сбить
## Бульбика с ног, а если Бульбик уже лежит рядом — ловит его.
## Пока Бульбика держит другой миньон, этот стоит рядом и ждёт.


func physics_update(delta: float) -> void:
	var m := minion
	var p := m.player
	if p == null or not m.can_hunt():
		machine.transition_to(Minion.STATE_IDLE)
		return

	var to := p.global_position - m.global_position
	to.y = 0.0
	var dist := to.length()
	var dir := to.normalized() if dist > 0.01 else m.get_facing_direction()

	# 1. Бульбика уже поймал другой миньон — стоим рядом и ждём.
	if p.is_captured():
		if dist > 1.9:
			m.accelerate_horizontal(dir * m.hunt_speed * 0.7, m.acceleration, delta)
		else:
			m.decelerate_horizontal(m.deceleration, delta)
		m.set_facing(dir, delta)
		m.apply_gravity(delta)
		m.move_and_slide()
		_update_pose(Vector2(m.velocity.x, m.velocity.z).length())
		return

	# 2. Рывок (сбить с ног) или ловля, если Бульбик уже лежит.
	if p.is_down():
		if dist <= m.grab_range + 0.35 and m.grab_timer <= 0.0:
			machine.transition_to(Minion.STATE_GRAB)
			return
	elif dist <= m.tackle_range and absf(p.global_position.y - m.global_position.y) < 1.2 and m.tackle_timer <= 0.0 and m.is_on_floor():
		machine.transition_to(Minion.STATE_TACKLE, {"dir": dir})
		return

	# 3. Бежим к Бульбику, обходя соседей-миньонов.
	var move := dir + m.get_minion_separation(1.5) * 0.9
	if move.length_squared() > 0.0001:
		move = move.normalized()
	m.accelerate_horizontal(move * m.hunt_speed, m.acceleration, delta)
	m.set_facing(dir, delta)
	m.apply_gravity(delta)
	m.move_and_slide()
	_update_pose(Vector2(m.velocity.x, m.velocity.z).length())


func _update_pose(speed: float) -> void:
	var m := minion
	var t := clampf(speed / m.hunt_speed, 0.0, 1.0)
	_pose.reset()
	_pose.waddle_freq = lerpf(3.0, 4.8, t)
	_pose.waddle_roll = lerpf(8.0, 16.0, t)
	_pose.waddle_twist = lerpf(5.0, 9.0, t)
	_pose.hop_amp = lerpf(0.02, 0.06, t)
	_pose.tilt_fwd = lerpf(4.0, 12.0, t)
	_pose.squash = 1.0
