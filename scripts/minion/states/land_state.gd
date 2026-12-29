extends MinionState
## Приземление: короткое сжатие и возврат к обычной форме.

var _timer := 0.0
var _duration := 0.2
var _depth := 0.78


func enter(msg: Dictionary = {}) -> void:
	super.enter()
	var impact: float = msg.get("impact", 4.0)
	_depth = clampf(0.84 - impact * 0.012, 0.68, 0.84)
	_duration = 0.2
	_timer = _duration
	_apply_pose(0.0)


func physics_update(delta: float) -> void:
	var m := minion
	m.apply_gravity(delta)
	m.decelerate_horizontal(m.deceleration * 0.5, delta)
	m.move_and_slide()

	_timer -= delta
	var t := 1.0 - clampf(_timer / _duration, 0.0, 1.0)
	_apply_pose(smoothstep(0.0, 1.0, t))

	if _timer > 0.0:
		return
	if m.is_goalkeeper:
		machine.transition_to(Minion.STATE_KEEPER)
	elif m.wants_to_flee():
		machine.transition_to(Minion.STATE_FLEE)
	else:
		machine.transition_to(Minion.STATE_IDLE)


func _apply_pose(t: float) -> void:
	var relax := 1.0 - t
	_pose.reset()
	_pose.squash = lerpf(1.06, _depth, relax)
	_pose.tilt_fwd = lerpf(0.0, 6.0, relax)
	_pose.tilt_roll = 0.0
