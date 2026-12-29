extends MinionState
## Подъём после падения: миньон встаёт со спины, приседает и снова убегает
## (или успокаивается, если Бульбик далеко).

const DURATION := 0.5

var _timer := 0.0


func enter(_msg: Dictionary = {}) -> void:
	super.enter()
	_timer = 0.0
	_pose.fall_down = 1.0


func physics_update(delta: float) -> void:
	var m := minion
	m.apply_gravity(delta)
	m.decelerate_horizontal(m.deceleration, delta)
	m.move_and_slide()

	_timer += delta
	var t := clampf(_timer / DURATION, 0.0, 1.0)
	var up := smoothstep(0.0, 1.0, t)
	_pose.reset()
	_pose.fall_down = 1.0 - up
	# Небольшое приседание в середине подъёма.
	_pose.squash = 1.0 - 0.16 * sin(t * PI)
	_pose.tilt_fwd = lerpf(-8.0, 0.0, up)

	if _timer >= DURATION:
		if m.is_goalkeeper:
			machine.transition_to(Minion.STATE_KEEPER)
		elif m.wants_to_flee():
			machine.transition_to(Minion.STATE_FLEE)
		else:
			machine.transition_to(Minion.STATE_IDLE)
