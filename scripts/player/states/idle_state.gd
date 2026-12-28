extends PlayerState
## Покой: Бульбик стоит, слегка «дышит». Можно прыгнуть, бросить или поймать.


func enter(_msg: Dictionary = {}) -> void:
	super.enter()
	_pose.bob_amp = 0.012
	_pose.bob_freq = 1.3
	_pose.knee_l = 6.0
	_pose.knee_r = 6.0
	_pose.hips_height = -0.005


func physics_update(delta: float) -> void:
	var p := player
	p.apply_gravity(delta)
	p.decelerate_horizontal(p.deceleration, delta)
	p.move_and_slide()

	if _check_ground_actions():
		return
	if p.get_move_direction().length_squared() > 0.01:
		machine.transition_to(BulbikPlayer.STATE_RUN)
