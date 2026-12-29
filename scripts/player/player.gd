class_name BulbikPlayer
extends CharacterBody3D
## Бульбик: физика персонажа, ввод и вызов автомата состояний.
## Сами движения описаны в scripts/player/states/*.gd.
## Чтобы добавить новое движение:
##   1) создайте наследника PlayerState в scripts/player/states/;
##   2) добавьте константу STATE_* и зарегистрируйте состояние в _setup_states();
##   3) вызывайте machine.transition_to(&"Имя") из других состояний.
## Бег и прицеливание считаются относительно камеры (CameraRig):
## без прицела Бульбик смотрит по ходу движения, с прицелом — как камера.

const STATE_IDLE := &"Idle"
const STATE_RUN := &"Run"
const STATE_JUMP := &"Jump"
const STATE_FALL := &"Fall"
const STATE_LAND := &"Land"
const STATE_THROW := &"Throw"
const STATE_CATCH := &"Catch"
const STATE_AIM := &"Aim"
const STATE_KICK := &"Kick"
const STATE_KNOCKED := &"Knocked"
const STATE_CAPTURED := &"Captured"

const IdleState := preload("res://scripts/player/states/idle_state.gd")
const RunState := preload("res://scripts/player/states/run_state.gd")
const JumpState := preload("res://scripts/player/states/jump_state.gd")
const FallState := preload("res://scripts/player/states/fall_state.gd")
const LandState := preload("res://scripts/player/states/land_state.gd")
const ThrowState := preload("res://scripts/player/states/throw_state.gd")
const CatchState := preload("res://scripts/player/states/catch_state.gd")
const AimState := preload("res://scripts/player/states/aim_state.gd")
const KickState := preload("res://scripts/player/states/kick_state.gd")
const KnockedState := preload("res://scripts/player/states/knocked_state.gd")
const CapturedState := preload("res://scripts/player/states/captured_state.gd")

const LAYER_WORLD := 1
const LAYER_MINION := 2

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
## Скорость броска (м/с). С запасом на дальность до ~12 м.
@export var throw_speed := 16.0
## Подъём только для запасного броска «вперёд-вверх», если цель не выбрана.
@export var throw_lift := 3.2

@export_group("Прицеливание")
## Скорость шага в стороны в режиме прицела (м/с).
@export var aim_move_speed := 2.0
## Дальность луча прицела (м).
@export var aim_range := 45.0
## Мягкая помощь прицеливания: конус вокруг перекрестия, в котором выбирается миньон.
@export var aim_assist_hip_deg := 6.0
@export var aim_assist_aim_deg := 9.0
## Дальше этого расстояния помощь прицеливания не работает (м).
@export var aim_assist_range := 26.0

@export_group("Падение")
## Сколько секунд Бульбик лежит, если его сбили с ног, прежде чем встать.
@export var knocked_time := 1.5

@export_group("Поимка")
## Сколько секунд миньон держит пойманного Бульбика, прежде чем отпустить.
@export var capture_time := 1.3

@export_group("Удар ногой")
## Дальность удара от центра Бульбика (м).
@export var kick_range := 1.15
## Половина угла конуса удара перед Бульбиком (градусы).
@export var kick_angle_deg := 60.0
## Сила отлёта миньона от удара.
@export var kick_force := 5.5
## Подброс миньона вверх при ударе.
@export var kick_lift := 3.2
## Рывок Бульбика вперёд в начале удара (м/с), чтобы дотянуться до убегающего миньона.
@export var kick_lunge := 3.2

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

## Точка, куда сейчас направлено перекрестие (с учётом помощи прицеливания).
var aim_point := Vector3.ZERO
var aim_valid := false
## Под перекрестием (или в конусе помощи) находится миньон.
var aim_on_minion := false
## Импульс, с которым Бульбика сбили (используется состоянием Knocked).
var knock_velocity := Vector3.ZERO
## Бульбик добежал до магазина «Сдача стеклотары»: финиш засчитан.
var reached_shop := false
## Сколько раз Бульбика сбили с ног и поймали (для счёта на экране).
var knocked_count := 0
var capture_count := 0
## Миньон, который сейчас держит Бульбика (null, если не пойман).
var captured_by_minion: Minion = null

var _camera_rig: CameraRig = null


func _ready() -> void:
	add_to_group("player")
	spawn_point = global_position
	_setup_states()


func _process(_delta: float) -> void:
	_update_carry_anchor()
	_update_aim()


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
		STATE_AIM: AimState.new(),
		STATE_KICK: KickState.new(),
		STATE_KNOCKED: KnockedState.new(),
		STATE_CAPTURED: CapturedState.new(),
	})
	state_machine.start(STATE_IDLE)


func _physics_process(delta: float) -> void:
	var cam := get_camera_rig()
	var tc := get_tree().get_first_node_in_group("touch_controls") as TouchControls
	var touch_move := tc.move_vec if tc != null else Vector2.ZERO
	var allow_mouse := cam == null or (cam.is_mouse_captured() and cam.capture_guard <= 0.0)
	input_state.update(touch_move, allow_mouse)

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


# --- Камера и общие действия для состояний -----------------------------------

func get_camera_rig() -> CameraRig:
	if _camera_rig == null or not is_instance_valid(_camera_rig):
		_camera_rig = get_tree().get_first_node_in_group("camera_rig") as CameraRig
	return _camera_rig


## Попадание бутылки: Бульбик роняет то, что держал, отлетает и падает.
func hit_by_bottle(bottle_velocity: Vector3, speed: float) -> void:
	if is_down() or is_captured() or reached_shop:
		return
	var dir := Vector3(bottle_velocity.x, 0.0, bottle_velocity.z)
	if dir.length_squared() < 0.0001:
		dir = -get_facing_direction()
	dir = dir.normalized()
	var push := clampf(speed * 0.45, 2.2, 5.5)
	knock_down(dir * push + Vector3.UP * 2.6)


## Сбить Бульбика с ног (бутылка или рывок миньона): он роняет бутылку,
## отлетает и лежит knocked_time секунд. На финише Бульбика не сбить.
func knock_down(impulse: Vector3) -> void:
	if is_down() or is_captured() or reached_shop:
		return
	if held_bottle != null:
		held_bottle.place_in_world(get_parent(), carry_anchor.global_position)
		held_bottle = null
	knocked_count += 1
	knock_velocity = impulse
	velocity = impulse
	state_machine.transition_to(STATE_KNOCKED)


## Миньон поймал Бульбика: он вырывается capture_time секунд и не может бежать.
func capture_by(minion: Minion) -> bool:
	if minion == null or is_captured() or reached_shop:
		return false
	if held_bottle != null:
		held_bottle.place_in_world(get_parent(), carry_anchor.global_position)
		held_bottle = null
	velocity.x = 0.0
	velocity.z = 0.0
	captured_by_minion = minion
	capture_count += 1
	state_machine.transition_to(STATE_CAPTURED)
	return true


## Отпустить Бульбика (миньон отпустил или его сбили).
func release_capture() -> void:
	captured_by_minion = null
	if state_machine.current_name == STATE_CAPTURED:
		note_landing()
		state_machine.transition_to(STATE_IDLE)


func is_down() -> bool:
	return state_machine.current_name == STATE_KNOCKED


func is_captured() -> bool:
	return state_machine.current_name == STATE_CAPTURED


func is_captured_by(minion: Minion) -> bool:
	return state_machine.current_name == STATE_CAPTURED and captured_by_minion == minion


## Удар ногой: роняет стоящих миньонов в пределах kick_range и конуса
## kick_angle_deg перед Бульбиком. Возвращает число задетых миньонов.
func kick_minions() -> int:
	var forward := get_facing_direction()
	var cos_limit := cos(deg_to_rad(kick_angle_deg))
	var hits := 0
	for node in get_tree().get_nodes_in_group("minions"):
		var m := node as Minion
		if m == null or m.is_down():
			continue
		var to := m.global_position - global_position
		if absf(to.y) > 1.0:
			continue
		to.y = 0.0
		var dist := to.length()
		if dist > kick_range:
			continue
		var dir := to / dist if dist > 0.01 else forward
		if forward.dot(dir) < cos_limit:
			continue
		var power := kick_force + Vector2(velocity.x, velocity.z).length() * 0.35
		m.knock_down(dir * power + Vector3.UP * kick_lift)
		hits += 1
	return hits


## Идёт ли прицеливание (включая бросок из прицела).
func is_aiming() -> bool:
	var st := state_machine.current_name
	return input_state.aim_held or st == STATE_AIM or st == STATE_THROW


## Направление «вперёд» для прицела и броска: по камере, а без неё — по взгляду.
func get_aim_forward() -> Vector3:
	var cam := get_camera_rig()
	if cam != null:
		return cam.get_forward()
	return get_facing_direction()


## Плавно повернуть Бульбика туда, куда смотрит камера.
func face_aim_direction(delta: float, rate_mult: float = 1.6) -> void:
	var f := get_aim_forward()
	var target_yaw := atan2(-f.x, -f.z)
	visual.rotation.y = lerp_angle(visual.rotation.y, target_yaw, 1.0 - exp(-turn_speed * rate_mult * delta))


## Направление движения из ввода: на ПК WASD относительно камеры,
## на телефоне — вектор джойстика, тоже относительно камеры.
func get_move_direction() -> Vector3:
	var m := input_state.move
	if m.length_squared() < 0.0001:
		return Vector3.ZERO
	var cam := get_camera_rig()
	if cam == null:
		return Vector3(m.x, 0.0, m.y).normalized()
	var dir := cam.get_right() * m.x + cam.get_forward() * (-m.y)
	if dir.length_squared() < 0.0001:
		return Vector3.ZERO
	return dir.normalized()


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


## Новый забег: Бульбик на старте, миньоны на своих местах, финиш открыт.
func reset_to_spawn() -> void:
	if held_bottle != null:
		held_bottle.place_in_world(get_parent(), carry_anchor.global_position)
		held_bottle = null
	captured_by_minion = null
	reached_shop = false
	knocked_count = 0
	capture_count = 0
	velocity = Vector3.ZERO
	global_position = spawn_point
	visual.rotation.y = 0.0
	jump_buffer_timer = 0.0
	coyote_timer = 0.0
	jumps_used = 0
	for node in get_tree().get_nodes_in_group("minions"):
		var m := node as Minion
		if m != null:
			m.reset_to_home()
	var shop := get_tree().get_first_node_in_group("recycle_shop") as RecycleShop
	if shop != null:
		shop.reset()
	var cam := get_camera_rig()
	if cam != null:
		cam.reset_view()
	if state_machine.current_name != STATE_IDLE:
		state_machine.transition_to(STATE_IDLE)
	else:
		state_machine.current.enter({})


# --- Прицеливание и бросок ---------------------------------------------------

## Перекрестие всегда смотрит в центр экрана. Здесь каждый кадр считаем,
## куда попадёт бросок: луч из камеры + мягкая помощь по миньонам рядом с лучом.
func _update_aim() -> void:
	aim_valid = false
	aim_on_minion = false
	var cam := get_viewport().get_camera_3d()
	if cam == null or not cam.is_inside_tree():
		return
	var screen_center := get_viewport().get_visible_rect().size * 0.5
	var origin := cam.project_ray_origin(screen_center)
	var dir := cam.project_ray_normal(screen_center)
	aim_valid = true

	var space := get_world_3d().direct_space_state
	var point := origin + dir * 30.0
	var direct: Minion = null
	if space != null:
		var q := PhysicsRayQueryParameters3D.create(origin, origin + dir * aim_range, LAYER_WORLD | LAYER_MINION)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			point = hit.position
			direct = hit.collider as Minion

	var assist := _find_assist_target(origin, dir)
	if assist != null:
		aim_on_minion = true
		point = _assist_point(assist, origin)
	elif direct != null:
		aim_on_minion = true
		if not direct.is_down():
			point = _assist_point(direct, origin)
	aim_point = point


## Ближайший к лучу стоящий миньон в пределах конуса помощи.
func _find_assist_target(origin: Vector3, dir: Vector3) -> Minion:
	var aiming := input_state.aim_held or state_machine.current_name == STATE_AIM
	var best_angle := deg_to_rad(aim_assist_aim_deg if aiming else aim_assist_hip_deg)
	var best: Minion = null
	var space := get_world_3d().direct_space_state
	for node in get_tree().get_nodes_in_group("minions"):
		var m := node as Minion
		if m == null or m.is_down():
			continue
		var center := m.global_position + Vector3(0.0, 0.42, 0.0)
		var dist := origin.distance_to(center)
		if dist > aim_assist_range or dist < 0.5:
			continue
		var predicted := _assist_point(m, origin)
		var angle := dir.angle_to(predicted - origin)
		if angle > best_angle:
			continue
		# Помощь не работает сквозь стены и ящики.
		if space != null:
			var q := PhysicsRayQueryParameters3D.create(origin, center, LAYER_WORLD)
			q.exclude = [get_rid()]
			if not space.intersect_ray(q).is_empty():
				continue
		best_angle = angle
		best = m
	return best


## Точка упреждения: куда миньон добежит за время полёта бутылки.
func _assist_point(m: Minion, origin: Vector3) -> Vector3:
	var center := m.global_position + Vector3(0.0, 0.42, 0.0)
	var flight := origin.distance_to(center) / maxf(throw_speed, 1.0)
	return center + Vector3(m.velocity.x, 0.0, m.velocity.z) * flight


## Вектор скорости бутылки, чтобы она попала в точку прицела aim_point.
func compute_throw_velocity(origin: Vector3, fallback_dir: Vector3) -> Vector3:
	var target := aim_point if aim_valid else origin + fallback_dir * 8.0
	var delta := target - origin
	var flat := Vector3(delta.x, 0.0, delta.z)
	var x := flat.length()
	var v := throw_speed
	var g := gravity
	if x < 0.5:
		return fallback_dir * v + Vector3.UP * throw_lift
	var y := delta.y
	var v2 := v * v
	# Решение баллистики для настильной траектории (малый угол).
	var disc := v2 * v2 - g * (g * x * x + 2.0 * y * v2)
	if disc < 0.0:
		# Цель дальше максимальной дальности — бросаем под 45° в её сторону.
		return flat / x * v * 0.7071 + Vector3.UP * v * 0.7071
	var tan_theta := (v2 - sqrt(disc)) / (g * x)
	var cos_theta := 1.0 / sqrt(1.0 + tan_theta * tan_theta)
	var sin_theta := tan_theta * cos_theta
	return flat / x * (v * cos_theta) + Vector3.UP * (v * sin_theta)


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
	var forward := get_aim_forward()
	var origin := carry_anchor.global_position + forward * 0.14 + Vector3.UP * 0.05
	var launch := compute_throw_velocity(origin, forward)
	var bottle := held_bottle
	held_bottle = null
	bottle.launch_from(get_parent(), origin, launch, self)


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
		if not bottle.visible or bottle.mode == Bottle.Mode.CARRIED:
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
		if not bottle.visible:
			continue
		var offset := bottle.global_position - center
		var horizontal := Vector2(offset.x, offset.z).length()
		if horizontal <= catch_radius and absf(offset.y) <= catch_height:
			return true
	return false


func _try_auto_pickup() -> void:
	if held_bottle != null:
		return
	if state_machine.current_name == STATE_CATCH or state_machine.current_name == STATE_THROW or is_down() or is_captured():
		return
	var center := global_position + Vector3.UP * 0.45
	for node in get_tree().get_nodes_in_group("bottles"):
		var bottle := node as Bottle
		if bottle == null or bottle.mode != Bottle.Mode.RESTING or bottle.is_queued_for_deletion():
			continue
		if not bottle.visible:
			continue
		var offset := bottle.global_position - center
		if Vector2(offset.x, offset.z).length() <= pickup_radius and absf(offset.y) <= 0.9:
			take_bottle(bottle)
			return
