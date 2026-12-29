extends MinionState
## Вратарь: миньон стоит в воротах, следит за Бульбиком и летящими бутылками,
## перебегает по линии ворот в свою зону, прыгает за высокими мячами
## и ловит бутылки, которые летят в створ. Цель — меньше голов.

var _jump_cooldown := 0.0
## Задержка реакции: вратарь замечает новый бросок не сразу.
var _react := 0.0
var _threat_id := 0


func enter(_msg: Dictionary = {}) -> void:
	super.enter()
	_jump_cooldown = 0.0
	_react = 0.0
	_threat_id = 0
	_pose.squash = 0.93
	_pose.tilt_fwd = 8.0


func physics_update(delta: float) -> void:
	var m := minion
	_jump_cooldown = maxf(_jump_cooldown - delta, 0.0)
	var line_z := m.home_position.z

	# 1. Ищем самую опасную летящую бутылку: она пересечёт линию ворот раньше всех.
	var threat: Bottle = null
	var threat_time := INF
	var threat_x := 0.0
	var threat_y := 0.5
	for node in m.get_tree().get_nodes_in_group("bottles"):
		var bottle := node as Bottle
		if bottle == null or bottle.is_queued_for_deletion():
			continue
		if bottle.mode != Bottle.Mode.FLYING or not bottle.visible:
			continue
		var pos := bottle.global_position
		var vel := bottle.linear_velocity
		if vel.z > -0.5 or pos.z <= line_z - 0.2:
			continue
		var t := (line_z - pos.z) / vel.z
		if t < 0.0 or t > 1.4:
			continue
		var cross_x := pos.x + vel.x * t
		if absf(cross_x) > FootballGoal.HALF_WIDTH + 0.6:
			continue
		if t < threat_time:
			threat_time = t
			threat = bottle
			threat_x = cross_x
			threat_y = pos.y + vel.y * t - 0.5 * m.gravity * t * t

	# Новый бросок вратарь замечает не сразу (иногда чуть быстрее, иногда медленнее).
	if threat != null and threat.get_instance_id() != _threat_id:
		_threat_id = threat.get_instance_id()
		_react = m.rng.randf_range(m.keeper_reaction_min, m.keeper_reaction_max)
	_react = maxf(_react - delta, 0.0)

	# 2. Куда бежать по линии: в свою зону к точке удара, иначе — за Бульбиком.
	var home_x := m.home_position.x
	var min_x := maxf(home_x - m.keeper_zone, -m.keeper_limit_x)
	var max_x := minf(home_x + m.keeper_zone, m.keeper_limit_x)
	var target_x := home_x
	if threat != null:
		if _react <= 0.0:
			if threat_x >= min_x - 0.7 and threat_x <= max_x + 0.7:
				# Бутылка летит в его зону — бежит наперехват.
				target_x = clampf(threat_x, min_x, max_x)
			else:
				# Страховка: немного смещается в сторону удара.
				target_x = clampf(lerpf(home_x, clampf(threat_x, -m.keeper_limit_x, m.keeper_limit_x), 0.3), min_x, max_x)
	elif m.player != null:
		# Без броска вратари перестраиваются по Бульбику.
		var px := clampf(m.player.global_position.x, -m.keeper_limit_x, m.keeper_limit_x)
		target_x = clampf(lerpf(home_x, px, 0.35), min_x, max_x)

	# 3. Движение по линии + возврат на свою линию по z.
	var dx := target_x - m.global_position.x
	var want_x := 0.0
	if absf(dx) > 0.06:
		want_x = clampf(dx * 8.0, -m.keeper_speed, m.keeper_speed)
	var want_z := clampf(line_z - m.global_position.z, -1.0, 1.0) * 3.0
	m.accelerate_horizontal(Vector3(want_x, 0.0, want_z), m.keeper_acceleration, delta)

	# 4. Прыжок за высоким мячом, который летит в его зону.
	if threat != null and _react <= 0.0 and _jump_cooldown <= 0.0 and m.is_on_floor():
		if threat_time < 0.55 and absf(threat_x - m.global_position.x) < 0.9 and threat_y > 1.1:
			m.velocity.y = m.keeper_jump_velocity
			_jump_cooldown = 0.9

	m.apply_gravity(delta)
	m.move_and_slide()

	# 5. Смотрим на Бульбика.
	if m.player != null:
		var to := m.player.global_position - m.global_position
		to.y = 0.0
		if to.length_squared() > 0.0001:
			m.set_facing(to.normalized(), delta, to.length() < 1.0)
	else:
		m.set_facing(Vector3(0.0, 0.0, 1.0), delta)

	# 6. Ловим бутылку, которая пролетает рядом.
	var center := m.global_position + Vector3(0.0, 0.62, 0.0)
	for node in m.get_tree().get_nodes_in_group("bottles"):
		var b := node as Bottle
		if b == null or b.is_queued_for_deletion():
			continue
		if b.mode != Bottle.Mode.FLYING or not b.visible:
			continue
		var d := b.global_position - center
		if Vector2(d.x, d.z).length() <= m.keeper_catch_radius and absf(d.y) <= m.keeper_catch_height:
			if m.catch_bottle(b):
				break

	_update_pose(absf(m.velocity.x))


func _update_pose(speed: float) -> void:
	_pose.reset()
	if minion.is_on_floor():
		# Стойка вратаря: чуть присел, руки наготове.
		_pose.squash = 0.93
		_pose.tilt_fwd = 8.0
		if speed > 0.4:
			_pose.waddle_freq = 4.2
			_pose.waddle_roll = 11.0
			_pose.waddle_twist = 6.0
			_pose.hop_amp = 0.04
		else:
			_pose.hop_amp = 0.012
			_pose.waddle_freq = 2.2
			_pose.tilt_roll = 3.0
	else:
		# Прыжок: вытянулся вверх.
		_pose.squash = 1.12
		_pose.tilt_fwd = -4.0
		_pose.tilt_roll = 5.0
