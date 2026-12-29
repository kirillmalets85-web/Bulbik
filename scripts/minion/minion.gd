class_name Minion
extends CharacterBody3D
## Миньон-охотник: догоняет Бульбика на улице, сбивает его с ног рывком,
## ловит (хватает и держит) и кидает в него бутылки. Если в миньона попали
## бутылкой или ударом ноги, он падает и на время выбывает из охоты.
## Устройство то же, что у Бульбика: физика здесь, а движения —
## отдельные состояния в scripts/minion/states/.
## Чтобы добавить поведение:
##   1) создайте наследника MinionState в scripts/minion/states/;
##   2) добавьте константу STATE_* и зарегистрируйте состояние в _setup_states();
##   3) вызывайте state_machine.transition_to(&"Имя") из других состояний.

const STATE_IDLE := &"MinionIdle"
const STATE_HUNT := &"MinionHunt"
const STATE_TACKLE := &"MinionTackle"
const STATE_GRAB := &"MinionGrab"
const STATE_FALL := &"MinionFall"
const STATE_LAND := &"MinionLand"
const STATE_KNOCKED := &"MinionKnocked"
const STATE_GETUP := &"MinionGetUp"

const IdleState := preload("res://scripts/minion/states/idle_state.gd")
const HuntState := preload("res://scripts/minion/states/hunt_state.gd")
const TackleState := preload("res://scripts/minion/states/tackle_state.gd")
const GrabState := preload("res://scripts/minion/states/grab_state.gd")
const FallState := preload("res://scripts/minion/states/fall_state.gd")
const LandState := preload("res://scripts/minion/states/land_state.gd")
const KnockedState := preload("res://scripts/minion/states/knocked_state.gd")
const GetUpState := preload("res://scripts/minion/states/getup_state.gd")

## Слой столкновений миньона. Держим отдельно от земли (слой 1),
## чтобы миньоны не толкали Бульбика телом: его сбивают рывком и бутылкой.
## Соседние миньоны сталкиваются друг с другом (слой 2 в маске),
## чтобы их модели не налезали одна на другую.
const LAYER_MINION := 2
const LAYER_WORLD := 1
## Расстояние, на котором миньоны начинают обходить друг друга (м).
const SEPARATION_RADIUS := 1.2

@export_group("Движение")
@export var hunt_speed := 3.7
@export var acceleration := 22.0
@export var deceleration := 24.0
@export var turn_speed := 12.0
@export var gravity := 20.0
@export var max_fall_speed := 24.0

@export_group("Охота")
## С какого расстояния миньон замечает Бульбика и начинает охоту (м).
@export var alert_radius := 24.0
## На каком расстоянии миньон делает рывок, чтобы сбить Бульбика (м).
@export var tackle_range := 1.55
## Скорость рывка (м/с).
@export var tackle_speed := 8.5
## Радиус, в котором рывок сбивает Бульбика (м).
@export var tackle_hit_radius := 0.95
## Пауза между рывками (с).
@export var tackle_cooldown := 2.6
## На каком расстоянии миньон хватает лежащего Бульбика (м).
@export var grab_range := 1.35
## Скорость подбега к лежащему Бульбику (м/с).
@export var grab_speed := 4.6
## Пауза после того, как миньон отпустил Бульбика (с).
@export var grab_cooldown := 1.6
## Сколько секунд миньон лежит после падения (с).
@export var knocked_time := 2.6

@export_group("Броски бутылок")
## Скорость броска бутылки (м/с).
@export var throw_speed := 15.0
## Ближе этого расстояния миньон бутылку не бросает (м).
@export var throw_min_range := 2.6
## Дальше этого расстояния миньон бутылку не бросает (м).
@export var throw_max_range := 11.0
## Пауза между бросками (с, случайно в этих пределах).
@export var throw_cooldown_min := 2.4
@export var throw_cooldown_max := 4.2
## В каком радиусе миньон ищет лежащую бутылку (м).
@export var bottle_search_radius := 9.0
## Разброс прицела миньона (м) — чтобы не каждый бросок попадал.
@export var throw_aim_error := 0.45

var throw_cooldown := 0.0
## Пауза до следующего рывка и до следующей ловли (с).
var tackle_timer := 0.0
var grab_timer := 0.0
## Сколько бутылок миньон уже бросил (для счёта на экране).
var throws_count := 0

@onready var visual: MinionAnimator = $Visual
@onready var state_machine: StateMachine = $StateMachine

var player: BulbikPlayer = null
var home_position := Vector3.ZERO
## Импульс, с которым миньона сбили (используется состоянием Knocked).
var knock_velocity := Vector3.ZERO
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("minions")
	rng.randomize()
	collision_layer = LAYER_MINION
	collision_mask = LAYER_WORLD | LAYER_MINION
	home_position = global_position
	throw_cooldown = rng.randf_range(0.8, 2.2)
	tackle_timer = rng.randf_range(0.0, 0.6)
	_find_player()
	_setup_states()


func _find_player() -> void:
	player = get_tree().get_first_node_in_group("player") as BulbikPlayer


func _setup_states() -> void:
	state_machine.context = self
	state_machine.register_states({
		STATE_IDLE: IdleState.new(),
		STATE_HUNT: HuntState.new(),
		STATE_TACKLE: TackleState.new(),
		STATE_GRAB: GrabState.new(),
		STATE_FALL: FallState.new(),
		STATE_LAND: LandState.new(),
		STATE_KNOCKED: KnockedState.new(),
		STATE_GETUP: GetUpState.new(),
	})
	state_machine.start(STATE_IDLE)


func _physics_process(delta: float) -> void:
	if player == null:
		_find_player()

	tackle_timer = maxf(tackle_timer - delta, 0.0)
	grab_timer = maxf(grab_timer - delta, 0.0)

	state_machine.physics_update(delta)

	var state := state_machine.current as MinionState
	if state != null:
		visual.set_target(state.pose())

	if not is_down() and state_machine.current_name == STATE_HUNT:
		_update_throwing(delta)


# --- Броски бутылок в Бульбика ---------------------------------------------

## На бегу миньон раз в несколько секунд берёт лежащую рядом бутылку
## и бросает в Бульбика. Бросает только пока Бульбик на ногах и не пойман.
func _update_throwing(delta: float) -> void:
	if player == null:
		return
	throw_cooldown = maxf(throw_cooldown - delta, 0.0)
	if throw_cooldown > 0.0:
		return
	if player.is_down() or player.is_captured() or player.reached_shop:
		throw_cooldown = 0.3
		return
	var dist := distance_to_player()
	if dist < throw_min_range or dist > throw_max_range:
		throw_cooldown = 0.25
		return
	var bottle := _find_bottle_to_throw()
	if bottle == null:
		throw_cooldown = 0.5
		return

	# Смотрим на Бульбика и целимся с упреждением в центр его тела.
	var to_player := player.global_position - global_position
	to_player.y = 0.0
	if to_player.length_squared() > 0.0001:
		set_facing(to_player.normalized(), 0.0, true)
	var origin := global_position + Vector3(0.0, 0.72, 0.0) + get_facing_direction() * 0.34
	var body_center := player.global_position + Vector3(0.0, 0.45, 0.0)
	var flight := origin.distance_to(body_center) / maxf(throw_speed, 1.0)
	var target := body_center + Vector3(player.velocity.x, 0.0, player.velocity.z) * flight * 0.7
	target += Vector3(rng.randf_range(-throw_aim_error, throw_aim_error), 0.0, rng.randf_range(-throw_aim_error, throw_aim_error))
	var velocity := _ballistic_velocity(origin, target, throw_speed)
	if velocity == Vector3.ZERO:
		throw_cooldown = 0.4
		return
	var world_parent := bottle.get_parent() as Node3D
	if world_parent == null:
		return
	bottle.launch_from(world_parent, origin, velocity, self)
	throws_count += 1
	throw_cooldown = rng.randf_range(throw_cooldown_min, throw_cooldown_max)


## Ближайшая лежащая бутылка на улице, которую можно взять для броска.
func _find_bottle_to_throw() -> Bottle:
	var best: Bottle = null
	var best_dist := INF
	for node in get_tree().get_nodes_in_group("bottles"):
		var bottle := node as Bottle
		if bottle == null or bottle.is_queued_for_deletion():
			continue
		if not bottle.visible or bottle.mode != Bottle.Mode.RESTING:
			continue
		var offset := bottle.global_position - global_position
		offset.y = 0.0
		var d := offset.length()
		if d > bottle_search_radius or d >= best_dist:
			continue
		best_dist = d
		best = bottle
	return best


## Скорость броска, чтобы бутылка попала в target (настильная траектория).
## Если цель слишком далеко — возвращает Vector3.ZERO.
func _ballistic_velocity(origin: Vector3, target: Vector3, speed: float) -> Vector3:
	var delta := target - origin
	var flat := Vector3(delta.x, 0.0, delta.z)
	var x := flat.length()
	if x < 0.4:
		return Vector3.ZERO
	var v2 := speed * speed
	var disc := v2 * v2 - gravity * (gravity * x * x + 2.0 * delta.y * v2)
	if disc < 0.0:
		return Vector3.ZERO
	var tan_theta := (v2 - sqrt(disc)) / (gravity * x)
	var cos_theta := 1.0 / sqrt(1.0 + tan_theta * tan_theta)
	var sin_theta := tan_theta * cos_theta
	return flat / x * (speed * cos_theta) + Vector3.UP * (speed * sin_theta)


## Можно ли ещё охотиться: Бульбик на улице и ещё не добежал до магазина.
func can_hunt() -> bool:
	return player != null and not player.reached_shop


## Попадание бутылкой: направление берём из скорости полёта бутылки.
func hit_by_bottle(bottle_velocity: Vector3, speed: float) -> void:
	if is_down():
		return
	var dir := Vector3(bottle_velocity.x, 0.0, bottle_velocity.z)
	if dir.length_squared() < 0.0001:
		dir = get_facing_direction()
	dir = dir.normalized()
	var push := clampf(speed * 0.55, 2.5, 6.0)
	knock_down(dir * push + Vector3.UP * 3.2)


## Сбить миньона с ног: он отлетает, выпускает Бульбика и некоторое время лежит.
func knock_down(impulse: Vector3) -> void:
	if is_down():
		return
	if player != null and player.is_captured_by(self):
		player.release_capture()
	knock_velocity = impulse
	velocity = impulse
	state_machine.transition_to(STATE_KNOCKED)


func is_down() -> bool:
	return state_machine.current_name == STATE_KNOCKED or state_machine.current_name == STATE_GETUP


## Вернуть миньона на стартовое место (новый забег, клавиша R).
func reset_to_home() -> void:
	if player != null and player.is_captured_by(self):
		player.release_capture()
	global_position = home_position
	velocity = Vector3.ZERO
	knock_velocity = Vector3.ZERO
	throw_cooldown = rng.randf_range(0.8, 2.2)
	tackle_timer = 0.0
	grab_timer = 0.0
	throws_count = 0
	visual.rotation.y = 0.0
	if state_machine.current_name != STATE_IDLE:
		state_machine.transition_to(STATE_IDLE)
	else:
		state_machine.current.enter({})


func distance_to_player() -> float:
	if player == null:
		return INF
	return Vector2(player.global_position.x - global_position.x, player.global_position.z - global_position.z).length()


func is_player_near(radius: float) -> bool:
	return player != null and distance_to_player() <= radius


# --- Общие действия для состояний -------------------------------------------

func apply_gravity(delta: float) -> void:
	velocity.y = maxf(velocity.y - gravity * delta, -max_fall_speed)


func accelerate_horizontal(target: Vector3, rate: float, delta: float) -> void:
	velocity.x = move_toward(velocity.x, target.x, rate * delta)
	velocity.z = move_toward(velocity.z, target.z, rate * delta)


func decelerate_horizontal(rate: float, delta: float) -> void:
	accelerate_horizontal(Vector3.ZERO, rate, delta)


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


## Вектор расталкивания от соседних миньонов: чем ближе сосед,
## тем сильнее отталкивание (в метрах, 0 — соседей рядом нет).
func get_minion_separation(radius: float = SEPARATION_RADIUS) -> Vector3:
	var push := Vector3.ZERO
	for node in get_tree().get_nodes_in_group("minions"):
		if node == self:
			continue
		var other := node as Minion
		if other == null:
			continue
		var diff := global_position - other.global_position
		diff.y = 0.0
		var d := diff.length()
		if d >= radius:
			continue
		if d < 0.05:
			# Стоят совсем рядом — расходимся в случайную устойчивую сторону.
			var id := float(get_instance_id())
			diff = Vector3(cos(id), 0.0, sin(id))
			d = 1.0
		push += diff / d * ((radius - d) / radius)
	return push
