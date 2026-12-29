extends MinionState
## Побег: миньон «прячется» от Бульбика — убегает в противоположную сторону,
## огибает край площадки, а если путь перекрыт или страшно — подпрыгивает.
## Когда Бульбик далеко (calm_radius), миньон успокаивается.

var _jump_cooldown := 0.0
var _time := 0.0


func enter(_msg: Dictionary = {}) -> void:
	super.enter()
	_time = 0.0
	_jump_cooldown = minion.rng.randf_range(0.5, 1.1)


func physics_update(delta: float) -> void:
	var m := minion
	_time += delta
	_jump_cooldown = maxf(_jump_cooldown - delta, 0.0)

	var dir := m.get_flee_direction()
	m.accelerate_horizontal(dir * m.flee_speed, m.acceleration, delta)
	m.set_facing(dir, delta)
	m.apply_gravity(delta)
	m.move_and_slide()

	var speed := Vector2(m.velocity.x, m.velocity.z).length()
	_update_pose(speed)

	if m.is_on_floor():
		# Путь перекрыт (ящик, стенка) — перепрыгиваем. Сосед-миньон — не преграда.
		if m.is_blocked_by_world() and _jump_cooldown <= 0.0:
			machine.transition_to(Minion.STATE_JUMP, {"dir": dir})
			return
		# Испуганный подскок, когда Бульбик совсем близко.
		if _jump_cooldown <= 0.0 and m.is_player_near(4.5):
			var jitter := Vector3(m.rng.randf_range(-0.35, 0.35), 0.0, m.rng.randf_range(-0.35, 0.35))
			machine.transition_to(Minion.STATE_JUMP, {"dir": (dir + jitter).normalized()})
			return
		if not m.is_player_near(m.calm_radius):
			machine.transition_to(Minion.STATE_IDLE)
			return
	else:
		machine.transition_to(Minion.STATE_FALL)
		return

	# Если миньона прижали к преграде и он стоит на месте — разворачиваем вбок.
	if speed < 0.6 and m.is_blocked_by_world() and _time > 0.6:
		_time = 0.0
		var side := Vector3(-dir.z, 0.0, dir.x)
		m.velocity.x = side.x * m.flee_speed
		m.velocity.z = side.z * m.flee_speed


func _update_pose(speed: float) -> void:
	var m := minion
	var t := clampf(speed / m.flee_speed, 0.0, 1.0)
	_pose.reset()
	_pose.waddle_freq = lerpf(3.0, 4.6, t)
	_pose.waddle_roll = lerpf(8.0, 15.0, t)
	_pose.waddle_twist = lerpf(5.0, 9.0, t)
	_pose.hop_amp = lerpf(0.02, 0.055, t)
	_pose.tilt_fwd = lerpf(3.0, 10.0, t)
	_pose.squash = 1.0
	_pose.fall_down = 0.0
