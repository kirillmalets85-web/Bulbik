class_name Bottle
extends RigidBody3D
## Бутылка: лежит, летит, находится в руках у Бульбика или разбита.
## Режимы: RESTING (лежит / ждёт возвращения), FLYING (летит после броска), CARRIED (в руках).
## Летящая бутылка при ударе о твёрдый предмет (земля, ящик, рампа) или о миньона
## разбивается: в точке удара появляются осколки (BottleShards), а сама бутылка скрывается.
## Если respawn_at_home — через respawn_delay бутылка возвращается на стартовое место,
## иначе (бутылки из «фонтана») сразу удаляется.

enum Mode { RESTING, FLYING, CARRIED }

## Если true — после отдыха (или разбития) бутылка возвращается на стартовое место,
## иначе удаляется (бутылки из «фонтана»).
@export var respawn_at_home := false
## Сколько секунд лежать (или быть разбитой), прежде чем вернуться домой или исчезнуть.
@export var respawn_delay := 5.0
## Сколько секунд лететь почти без движения, чтобы считаться упавшей.
@export var settle_time := 0.4

const LAYER_WORLD := 1
const LAYER_MINION := 2
const LAYER_BOTTLE := 4
## Минимальная скорость бутылки, при которой удар разбивает её (и роняет миньона).
const BREAK_SPEED := 2.0
## Через сколько секунд пойманная вратарём бутылка вернётся на своё место.
const CATCH_RETURN_TIME := 2.5
const FLY_HIT_SPEED := BREAK_SPEED
## Слои, с которыми сталкивается бутылка: мир и миньоны.
const FLY_MASK := LAYER_WORLD | LAYER_MINION

var mode: Mode = Mode.RESTING
var home_transform := Transform3D.IDENTITY
var _rest_timer := 0.0
var _flight_timer := 0.0
## Скорость бутылки до шага физики — по ней определяем силу удара.
var _hit_velocity := Vector3.ZERO
var _shatter_pending := false
## Кто бросил бутылку: с ним бутылка не сталкивается (чтобы не попасть в себя).
var _shooter: PhysicsBody3D = null


func _ready() -> void:
	add_to_group("bottles")
	home_transform = global_transform
	collision_layer = LAYER_BOTTLE
	collision_mask = FLY_MASK
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)
	_freeze_at_rest()
	if mode == Mode.FLYING:
		freeze = false
		contact_monitor = true


## Летящая бутылка коснулась тела: миньона роняет, о твёрдый предмет (или миньона) — разбивается.
func _on_body_entered(body: Node) -> void:
	if mode != Mode.FLYING:
		return
	var speed := _hit_velocity.length()
	if speed < BREAK_SPEED:
		return
	if body is Minion:
		var minion := body as Minion
		# Вратарь ловит бутылку, а не падает от неё.
		if minion.catch_bottle(self):
			return
		minion.hit_by_bottle(_hit_velocity, speed)
		_request_shatter()
	elif body is BulbikPlayer:
		# Бутылка миньона попала в Бульбика — он падает.
		(body as BulbikPlayer).hit_by_bottle(_hit_velocity, speed)
		_request_shatter()
	elif body is StaticBody3D:
		# Снеговики и другие хрупкие предметы ломаются от бутылки.
		if body.has_method("smash"):
			body.smash(_hit_velocity)
		_request_shatter()


func _physics_process(delta: float) -> void:
	if mode == Mode.FLYING:
		_hit_velocity = linear_velocity
	match mode:
		Mode.FLYING:
			_flight_timer += delta
			if _is_slow():
				_rest_timer += delta
				if _rest_timer >= settle_time:
					_settle()
			else:
				_rest_timer = 0.0
			# Страховка: бутылка не должна лететь бесконечно.
			if _flight_timer > 15.0:
				_settle()
		Mode.RESTING:
			_rest_timer += delta
			if _rest_timer >= respawn_delay:
				if respawn_at_home:
					_return_home()
				else:
					queue_free()
		Mode.CARRIED:
			pass


func _is_slow() -> bool:
	return linear_velocity.length_squared() < 0.05 or sleeping


func _freeze_at_rest() -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true
	# Пока бутылка лежит, столкновения не отслеживаем — так дешевле для 50 бутылок.
	# Отложенно: эту функцию вызывают и из обработчика столкновений.
	set_deferred("contact_monitor", false)


func _settle() -> void:
	mode = Mode.RESTING
	_rest_timer = 0.0
	_shatter_pending = false
	collision_layer = LAYER_BOTTLE
	collision_mask = FLY_MASK
	_set_shooter(null)
	_freeze_at_rest()


## Запомнить, кто бросил бутылку: с ним она не сталкивается.
func _set_shooter(body: PhysicsBody3D) -> void:
	if _shooter != null and is_instance_valid(_shooter):
		remove_collision_exception_with(_shooter)
	_shooter = body
	if _shooter != null and is_instance_valid(_shooter):
		add_collision_exception_with(_shooter)


## Разбить бутылку: меняем режим сразу, а физику и осколки делаем отложенно,
## чтобы не менять состояние тела прямо внутри обработчика столкновения.
func _request_shatter() -> void:
	if mode != Mode.FLYING:
		return
	mode = Mode.RESTING
	_rest_timer = 0.0
	_shatter_pending = true
	call_deferred("_complete_shatter")


func _complete_shatter() -> void:
	if not _shatter_pending:
		return
	_shatter_pending = false
	var world := get_parent()
	if world != null:
		BottleShards.spawn(world, global_position, _hit_velocity)
	_set_shooter(null)
	_freeze_at_rest()
	collision_layer = 0
	collision_mask = 0
	visible = false
	if not respawn_at_home:
		queue_free()


## Вратарь поймал бутылку: она исчезает и скоро вернётся на своё место.
func catch_in_hands() -> void:
	if mode != Mode.FLYING:
		return
	mode = Mode.RESTING
	_flight_timer = 0.0
	_shatter_pending = false
	_rest_timer = maxf(respawn_delay - CATCH_RETURN_TIME, 0.0)
	_set_shooter(null)
	_freeze_at_rest()
	collision_layer = 0
	collision_mask = 0
	visible = false
	if not respawn_at_home:
		queue_free()


## Запустить бутылку из точки (использует «фонтан» бутылок).
func launch(velocity: Vector3, spin: Vector3 = Vector3.ZERO) -> void:
	mode = Mode.FLYING
	_rest_timer = 0.0
	_flight_timer = 0.0
	_shatter_pending = false
	visible = true
	collision_layer = LAYER_BOTTLE
	collision_mask = FLY_MASK
	contact_monitor = true
	freeze = false
	sleeping = false
	linear_velocity = velocity
	angular_velocity = spin


## Взять бутылку в руки: бутылка становится ребёнком точки удержания.
func attach_to(anchor: Node3D) -> void:
	mode = Mode.CARRIED
	_rest_timer = 0.0
	_shatter_pending = false
	visible = true
	collision_layer = 0
	collision_mask = 0
	_set_shooter(null)
	_freeze_at_rest()
	if get_parent() != anchor:
		reparent(anchor, false)
	transform = Transform3D.IDENTITY


## Бросить бутылку из рук в мир.
func launch_from(world_parent: Node3D, origin: Vector3, velocity: Vector3, shooter: PhysicsBody3D = null) -> void:
	mode = Mode.FLYING
	_rest_timer = 0.0
	_flight_timer = 0.0
	_shatter_pending = false
	visible = true
	collision_layer = LAYER_BOTTLE
	collision_mask = FLY_MASK
	contact_monitor = true
	if get_parent() != world_parent:
		reparent(world_parent, false)
	global_transform = Transform3D(Basis.IDENTITY, origin)
	rotation = Vector3(randf_range(-0.6, 0.6), randf_range(0.0, TAU), randf_range(-0.6, 0.6))
	# Не сталкиваемся с тем, кто бросил.
	_set_shooter(shooter)
	freeze = false
	sleeping = false
	linear_velocity = velocity
	angular_velocity = Vector3(randf_range(-5.0, 5.0), randf_range(-5.0, 5.0), randf_range(-5.0, 5.0))


## Аккуратно положить бутылку в мир (например, при сбросе игрока).
func place_in_world(world_parent: Node3D, origin: Vector3) -> void:
	mode = Mode.RESTING
	_rest_timer = 0.0
	_shatter_pending = false
	visible = true
	if get_parent() != world_parent:
		reparent(world_parent, false)
	global_transform = Transform3D(Basis.IDENTITY, origin)
	collision_layer = LAYER_BOTTLE
	collision_mask = FLY_MASK
	_set_shooter(null)
	_freeze_at_rest()


func _return_home() -> void:
	_rest_timer = 0.0
	_shatter_pending = false
	visible = true
	collision_layer = LAYER_BOTTLE
	collision_mask = FLY_MASK
	global_transform = home_transform
	rotation = Vector3.ZERO
	_settle()
