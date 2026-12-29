class_name Minion
extends CharacterBody3D
## Миньон: убегает от Бульбика, прыгает, падает от толчка или бутылки.
## Устройство повторяет Бульбика: физика и восприятие здесь,
## а каждое движение — отдельное состояние в scripts/minion/states/.
## Чтобы добавить новое поведение:
##   1) создайте наследника MinionState в scripts/minion/states/;
##   2) добавьте константу STATE_* и зарегистрируйте состояние в _setup_states();
##   3) вызывайте state_machine.transition_to(&"Имя") из других состояний.

const STATE_IDLE := &"MinionIdle"
const STATE_STARTLED := &"MinionStartled"
const STATE_FLEE := &"MinionFlee"
const STATE_JUMP := &"MinionJump"
const STATE_FALL := &"MinionFall"
const STATE_LAND := &"MinionLand"
const STATE_KNOCKED := &"MinionKnocked"
const STATE_GETUP := &"MinionGetUp"
const STATE_KEEPER := &"MinionKeeper"

const IdleState := preload("res://scripts/minion/states/idle_state.gd")
const StartledState := preload("res://scripts/minion/states/startled_state.gd")
const FleeState := preload("res://scripts/minion/states/flee_state.gd")
const JumpState := preload("res://scripts/minion/states/jump_state.gd")
const FallState := preload("res://scripts/minion/states/fall_state.gd")
const LandState := preload("res://scripts/minion/states/land_state.gd")
const KnockedState := preload("res://scripts/minion/states/knocked_state.gd")
const GetUpState := preload("res://scripts/minion/states/getup_state.gd")
const KeeperState := preload("res://scripts/minion/states/keeper_state.gd")

## Слой столкновений миньона. Держим отдельно от земли (слой 1),
## чтобы Бульбик мог проходить сквозь миньона и толкать его,
## а бутылки ловили касание через contact_monitor.
## Соседние миньоны сталкиваются друг с другом (слой 2 в маске),
## чтобы их модели и текстуры не налезали одна на другую.
const LAYER_MINION := 2
const LAYER_WORLD := 1
## Расстояние, на котором миньоны начинают обходить друг друга (м).
const SEPARATION_RADIUS := 1.2

@export_group("Движение")
@export var flee_speed := 3.9
@export var acceleration := 22.0
@export var deceleration := 24.0
@export var turn_speed := 12.0
@export var gravity := 20.0
@export var max_fall_speed := 24.0
@export var jump_velocity := 5.6

@export_group("Поведение")
## С какого расстояния миньон замечает Бульбика и пускается наутёк.
@export var alert_radius := 6.5
## На каком расстоянии миньон успокаивается и перестаёт убегать.
@export var calm_radius := 10.5
## Радиус касания Бульбика: при сближении миньон падает.
@export var contact_radius := 0.52
## Сколько секунд миньон лежит, прежде чем встать.
@export var knocked_time := 2.6
## Сколько секунд миньон «замирает» от испуга, прежде чем убежать.
@export var startle_time := 0.32
## Дальше этого расстояния от центра площадки миньон не забегает.
@export var flee_bounds := 14.0

@export_group("Вратарь")
## Миньон-вратарь стоит в воротах и ловит бутылки Бульбика.
@export var is_goalkeeper := true
## Скорость перебежки по линии ворот (м/с).
@export var keeper_speed := 2.0
@export var keeper_acceleration := 20.0
## Половина ширины зоны, которую вратарь закрывает у своих ворот (м).
@export var keeper_zone := 0.8
## Дальше этого расстояния от центра ворот вратарь не отходит (м).
@export var keeper_limit_x := 2.95
## Скорость прыжка вратаря (м/с).
@export var keeper_jump_velocity := 6.0
## Задержка реакции на новый бросок (с, случайно в этих пределах):
## иногда вратарь не успевает среагировать, и тогда можно забить.
@export var keeper_reaction_min := 0.2
@export var keeper_reaction_max := 0.5
## Радиус, в котором вратарь ловит пролетающую бутылку (м).
@export var keeper_catch_radius := 0.42
## Половина высоты, в которой вратарь ловит бутылку от центра тела (м).
@export var keeper_catch_height := 0.8

@export_group("Броски бутылок")
## Скорость броска бутылки (м/с).
@export var throw_speed := 15.0
## Ближе этого расстояния миньон бутылку не бросает (м).
@export var throw_min_range := 2.2
## Дальше этого расстояния миньон бутылку не бросает (м).
@export var throw_max_range := 10.0
## Пауза между бросками (с, случайно в этих пределах).
@export var throw_cooldown_min := 1.6
@export var throw_cooldown_max := 3.2
## В каком радиусе миньон ищет лежащую бутылку (м).
@export var bottle_search_radius := 8.0
## Разброс прицела миньона (м) — чтобы не каждый бросок попадал.
@export var throw_aim_error := 0.3

var throw_cooldown := 0.0
## Сколько бутылок поймал вратарь.
var keeper_saves := 0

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
	throw_cooldown = rng.randf_range(0.8, 2.0)
	_find_player()
	_setup_states()
	if is_goalkeeper:
		state_machine.start(STATE_KEEPER)


func _find_player() -> void:
	player = get_tree().get_first_node_in_group("player") as BulbikPlayer


func _setup_states() -> void:
	state_machine.context = self
	state_machine.register_states({
		STATE_IDLE: IdleState.new(),
		STATE_STARTLED: StartledState.new(),
		STATE_FLEE: FleeState.new(),
		STATE_JUMP: JumpState.new(),
		STATE_FALL: FallState.new(),
		STATE_LAND: LandState.new(),
		STATE_KNOCKED: KnockedState.new(),
		STATE_GETUP: GetUpState.new(),
		STATE_KEEPER: KeeperState.new(),
	})
	state_machine.start(STATE_IDLE)


func _physics_process(delta: float) -> void:
	if player == null:
		_find_player()

	state_machine.physics_update(delta)

	var state := state_machine.current as MinionState
	if state != null:
		visual.set_target(state.pose())

	if not is_down() and not is_goalkeeper:
		_check_player_contact()
		_update_throwing(delta)


# --- Броски бутылок в Бульбика ---------------------------------------------

## Миньон раз в несколько секунд берёт лежащую рядом бутылку и бросает в Бульбика.
func _update_throwing(delta: float) -> void:
	if player == null:
		return
	throw_cooldown = maxf(throw_cooldown - delta, 0.0)
	if throw_cooldown > 0.0:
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
	throw_cooldown = rng.randf_range(throw_cooldown_min, throw_cooldown_max)


## Ближайшая лежащая бутылка на катке, которую можно взять для броска.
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


## Касание Бульбика: миньон падает и отлетает от него.
func _check_player_contact() -> void:
	if player == null:
		return
	var offset := global_position - player.global_position
	var horizontal := Vector2(offset.x, offset.z).length()
	if horizontal > contact_radius or absf(offset.y) > 0.9:
		return
	var away := Vector3(offset.x, 0.0, offset.z)
	if away.length_squared() < 0.0001:
		away = player.get_facing_direction()
	away = away.normalized()
	var player_speed := Vector2(player.velocity.x, player.velocity.z).length()
	var impulse := away * (2.6 + player_speed * 0.6) + Vector3.UP * 3.0
	knock_down(impulse)


## Вратарь поймал бутылку: она исчезает, а сейв идёт в счёт.
func catch_bottle(bottle: Bottle) -> bool:
	if not is_goalkeeper or is_down() or bottle == null:
		return false
	if bottle.mode != Bottle.Mode.FLYING:
		return false
	keeper_saves += 1
	bottle.catch_in_hands()
	return true


## Попадание бутылкой: направление берём из скорости полёта бутылки.
func hit_by_bottle(bottle_velocity: Vector3, speed: float) -> void:
	if is_down() or is_goalkeeper:
		return
	var dir := Vector3(bottle_velocity.x, 0.0, bottle_velocity.z)
	if dir.length_squared() < 0.0001:
		dir = -global_transform.basis.z
	dir = dir.normalized()
	var push := clampf(speed * 0.55, 2.5, 6.0)
	knock_down(dir * push + Vector3.UP * 3.2)


## Сбить миньона с ног: он отлетает и некоторое время лежит.
func knock_down(impulse: Vector3) -> void:
	if is_down():
		return
	knock_velocity = impulse
	velocity = impulse
	state_machine.transition_to(STATE_KNOCKED)


func is_down() -> bool:
	return state_machine.current_name == STATE_KNOCKED or state_machine.current_name == STATE_GETUP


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


## Упирается ли миньон именно в мир (ящик, стену), а не в другого миньона.
## Нужно для прыжка через преграду: сосед-миньон — не повод прыгать.
func is_blocked_by_world() -> bool:
	for i in get_slide_collision_count():
		if get_slide_collision(i).get_collider() is StaticBody3D:
			return true
	return false


## Направление побега: прочь от Бульбика, с оглядкой на край площадки
## (чтобы не забежать за границу и не застрять в углу) и с обходом
## соседних миньонов, чтобы не налезать на них.
func get_flee_direction() -> Vector3:
	var away := Vector3.FORWARD
	if player != null:
		away = global_position - player.global_position
		away.y = 0.0
		if away.length_squared() > 0.0001:
			away = away.normalized()
		else:
			away = -get_facing_direction()

	var separate := get_minion_separation() * 1.1
	var edge := Vector3.ZERO
	var bound := flee_bounds
	if absf(global_position.x) > bound - 2.0:
		edge.x = clampf(-global_position.x / bound, -1.0, 1.0) * (absf(global_position.x) - (bound - 2.0)) * 0.5
	if absf(global_position.z) > bound - 2.0:
		edge.z = clampf(-global_position.z / bound, -1.0, 1.0) * (absf(global_position.z) - (bound - 2.0)) * 0.5
	if edge.length_squared() < 0.0001:
		var dir_free := away + separate
		if dir_free.length_squared() < 0.0001:
			return away
		return dir_free.normalized()

	# У границы добавляем увод к центру и обход вдоль края.
	var inward := Vector3(-global_position.x, 0.0, -global_position.z).normalized()
	var tangent := Vector3(-away.z, 0.0, away.x)
	if tangent.dot(inward) < 0.0:
		tangent = -tangent
	var weight := clampf(edge.length(), 0.0, 1.0)
	var dir := away * (1.0 - weight * 0.5) + tangent * (weight * 0.7) + inward * (weight * 0.5) + separate
	if dir.length_squared() < 0.0001:
		return inward
	return dir.normalized()


## Куда миньону встать после подъёма: вратарь возвращается в ворота,
## остальные решают по близости Бульбика.
func wants_to_flee() -> bool:
	return is_player_near(alert_radius)
