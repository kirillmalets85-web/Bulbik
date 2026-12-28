class_name BulbikPlayer
extends CharacterBody3D
## Бульбик: физика персонажа, ввод и вызов автомата состояний.
## Сами движения описаны в scripts/player/states/*.gd.
## Чтобы добавить новое движение:
##   1) создайте наследника PlayerState в scripts/player/states/;
##   2) добавьте константу STATE_* и зарегистрируйте состояние в _setup_states();
##   3) вызывайте machine.transition_to(&"Имя") из других состояний.

const STATE_IDLE := &"Idle"
const STATE_RUN := &"Run"
const STATE_JUMP := &"Jump"
const STATE_FALL := &"Fall"
const STATE_LAND := &"Land"
const STATE_THROW := &"Throw"
const STATE_CATCH := &"Catch"

const IdleState := preload("res://scripts/player/states/idle_state.gd")
const RunState := preload("res://scripts/player/states/run_state.gd")
const JumpState := preload("res://scripts/player/states/jump_state.gd")
const FallState := preload("res://scripts/player/states/fall_state.gd")
const LandState := preload("res://scripts/player/states/land_state.gd")
const ThrowState := preload("res://scripts/player/states/throw_state.gd")
const CatchState := preload("res://scripts/player/states/catch_state.gd")

@export_group("Бег")
@export var run_speed := 3.4
@export var sprint_speed := 5.4
@export var acceleration := 22.0
@export var deceleration := 26.0
@export var air_acceleration := 10.0
@export var turn_speed := 14.0

@export_group("Прыжок")
@export var gravity := 20.0
@export var max_fall_speed := 24.0
@export var jump_velocity := 7.0
@export var double_jump_velocity := 6.2
@export var max_jumps := 2
@export var coyote_time := 0.12
@export var jump_buffer_time := 0.14
@export var land_light_speed := 2.5
@export var land_hard_speed := 8.0

@export_group("Бутылки")
@export var catch_radius := 1.7
@export var catch_height := 1.5
@export var pickup_radius := 0.55
@export var throw_speed := 9.0
@export var throw_lift := 3.2

@onready var visual: Node3D = $Visual
@onready var animator: BulbikAnimator = $Visual/BulbikVisual
@onready var carry_anchor: Node3D = $Visual/CarryAnchor
@onready var state_machine: StateMachine = $StateMachine

var input_state := PlayerInput.new()
var held_bottle: Bottle = null
var jumps_used := 0
var coyote_timer := 0.0
var jump_buffer_timer := 0.0
var spawn_point := Vector3.ZERO


func _ready() -> void:
	add_to_group("player")
	spawn_point = global_position
	_setup_states()


func _process(_delta: float) -> void:
	_update_carry_anchor()


func _setup_states() -> void:
	state_machine.context = self
	state_machine.register_states({
		STATE_IDLE: IdleState.new(),
		STATE_RUN: RunState.new(),
		STATE_JUMP: JumpState.new(),
		STATE_FALL: FallState.new(),
		STATE_LAND: LandState.new(),
		STATE_THROW: ThrowState.new(),
		STATE_CATCH: CatchState.new(),
	})
	state_machine.start(STATE_IDLE)


func _physics_process(delta: float) -> void:
	input_state.update()

	if input_state.reset_pressed:
		reset_to_spawn()
		return

	# Буфер прыжка и coyote time.
	if input_state.jump_pressed:
		jump_buffer_timer = jump_buffer_time
	elif jump_buffer_timer > 0.0:
		jump_buffer_timer = maxf(jump_buffer_timer - delta, 0.0)

	if is_on_floor() and velocity.y <= 0.0:
		coyote_timer = coyote_time
		jumps_used = 0
	elif coyote_timer > 0.0:
		coyote_timer = maxf(coyote_timer - delta, 0.0)
		if coyote_timer <= 0.0 and jumps_used == 0:
			# Сошёл с края без прыжка — воздушный прыжок остаётся только один.
			jumps_used = 1

	state_machine.physics_update(delta)

	var state := state_machine.current as PlayerState
	if state != null:
		animator.set_target(state.pose())

	_try_auto_pickup()


# --- Общие действия для состояний -------------------------------------------

func get_move_direction() -> Vector3:
	var m := input_state.move
	if m.length_squared() < 0.0001:
		return Vector3.ZERO
	return Vector3(m.x, 0.0, m.y).normalized()


func get_target_speed() -> float:
	return sprint_speed if input_state.sprint_held else run_speed


func accelerate_horizontal(target: Vector3, rate: float, delta: float) -> void:
	velocity.x = move_toward(velocity.x, target.x, rate * delta)
	velocity.z = move_toward(velocity.z, target.z, rate * delta)


func decelerate_horizontal(rate: float, delta: float) -> void:
	accelerate_horizontal(Vector3.ZERO, rate, delta)


func apply_gravity(delta: float, multiplier: float = 1.0) -> void:
	velocity.y = maxf(velocity.y - gravity * multiplier * delta, -max_fall_speed)


func set_facing(direction: Vector3, delta: float, instant: bool = false) -> void:
	if direction.length_squared() < 0.0001:
		return
	var target_yaw := atan2(-direction.x, -direction.z)
	if instant:
		visual.rotation.y = target_yaw
	else:
		visual.rotation.y = lerp_angle(visual.rotation.y, target_yaw, 1.0 - exp(-turn_speed * delta))


func get_facing_direction() -> Vector3:
	var forward := -visual.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		return Vector3.FORWARD
	return forward.normalized()


func try_ground_jump() -> bool:
	if jump_buffer_timer <= 0.0:
		return false
	if not (is_on_floor() or coyote_timer > 0.0):
		return false
	velocity.y = jump_velocity
	jump_buffer_timer = 0.0
	coyote_timer = 0.0
	jumps_used = 1
	return true


func try_air_jump() -> bool:
	if jump_buffer_timer <= 0.0 or jumps_used >= max_jumps:
		return false
	velocity.y = double_jump_velocity
	jump_buffer_timer = 0.0
	jumps_used += 1
	return true


func note_landing() -> void:
	jumps_used = 0
	coyote_timer = coyote_time


func reset_to_spawn() -> void:
	if held_bottle != null:
		held_bottle.place_in_world(get_parent(), carry_anchor.global_position)
		held_bottle = null
	velocity = Vector3.ZERO
	global_position = spawn_point
	visual.rotation.y = 0.0
	jump_buffer_timer = 0.0
	coyote_timer = 0.0
	jumps_used = 0
	if state_machine.current_name != STATE_IDLE:
		state_machine.transition_to(STATE_IDLE)
	else:
		state_machine.current.enter({})


# --- Бутылки ----------------------------------------------------------------

## Точка удержания следует за правой кистью, чтобы бутылка двигалась вместе с рукой.
func _update_carry_anchor() -> void:
	var hand := animator.get_right_hand_position()
	carry_anchor.global_position = hand + Vector3(0.0, 0.07, 0.0)


func take_bottle(bottle: Bottle) -> bool:
	if held_bottle != null or bottle == null:
		return false
	held_bottle = bottle
	bottle.attach_to(carry_anchor)
	return true


func throw_held_bottle() -> void:
	if held_bottle == null:
		return
	var forward := get_facing_direction()
	var origin := carry_anchor.global_position + forward * 0.16 + Vector3.UP * 0.06
	var launch := forward * throw_speed + Vector3.UP * throw_lift
	var bottle := held_bottle
	held_bottle = null
	bottle.launch_from(get_parent(), origin, launch)


## Ближайшая бутылка, которую можно поймать в воздухе или подобрать с земли.
func find_catch_target() -> Bottle:
	if held_bottle != null:
		return null
	var best: Bottle = null
	var best_score := INF
	var center := global_position + Vector3.UP * 0.55
	for node in get_tree().get_nodes_in_group("bottles"):
		var bottle := node as Bottle
		if bottle == null or bottle == held_bottle or bottle.is_queued_for_deletion():
			continue
		if bottle.mode == Bottle.Mode.CARRIED:
			continue
		var offset := bottle.global_position - center
		var horizontal := Vector2(offset.x, offset.z).length()
		var score := INF
		if bottle.mode == Bottle.Mode.FLYING:
			if horizontal <= catch_radius and absf(offset.y) <= catch_height:
				score = horizontal + absf(offset.y) * 0.5
		elif bottle.mode == Bottle.Mode.RESTING:
			if horizontal <= pickup_radius * 1.6 and offset.y >= -0.9 and offset.y <= 1.0:
				score = horizontal + 1.0
		if score < best_score:
			best_score = score
			best = bottle
	return best


func can_catch_flying() -> bool:
	if held_bottle != null:
		return false
	var center := global_position + Vector3.UP * 0.55
	for node in get_tree().get_nodes_in_group("bottles"):
		var bottle := node as Bottle
		if bottle == null or bottle.mode != Bottle.Mode.FLYING or bottle.is_queued_for_deletion():
			continue
		var offset := bottle.global_position - center
		var horizontal := Vector2(offset.x, offset.z).length()
		if horizontal <= catch_radius and absf(offset.y) <= catch_height:
			return true
	return false


func _try_auto_pickup() -> void:
	if held_bottle != null:
		return
	if state_machine.current_name == STATE_CATCH or state_machine.current_name == STATE_THROW:
		return
	var center := global_position + Vector3.UP * 0.45
	for node in get_tree().get_nodes_in_group("bottles"):
		var bottle := node as Bottle
		if bottle == null or bottle.mode != Bottle.Mode.RESTING or bottle.is_queued_for_deletion():
			continue
		var offset := bottle.global_position - center
		if Vector2(offset.x, offset.z).length() <= pickup_radius and absf(offset.y) <= 0.9:
			take_bottle(bottle)
			return
