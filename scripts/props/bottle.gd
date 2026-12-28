class_name Bottle
extends RigidBody3D
## Бутылка: лежит, летит, находится в руках у Бульбика.
## Режимы: RESTING (лежит/ждёт), FLYING (летит после броска), CARRIED (в руках).

enum Mode { RESTING, FLYING, CARRIED }

## Если true — после отдыха бутылка возвращается на стартовое место,
## иначе удаляется (бутылки из «фонтана»).
@export var respawn_at_home := false
## Сколько секунд лежать, прежде чем вернуться домой или исчезнуть.
@export var respawn_delay := 5.0
## Сколько секунд лететь почти без движения, чтобы считаться упавшей.
@export var settle_time := 0.4

const LAYER_WORLD := 1
const LAYER_BOTTLE := 4

var mode: Mode = Mode.RESTING
var home_transform := Transform3D.IDENTITY
var _rest_timer := 0.0
var _flight_timer := 0.0


func _ready() -> void:
	add_to_group("bottles")
	home_transform = global_transform
	collision_layer = LAYER_BOTTLE
	collision_mask = LAYER_WORLD
	_freeze_at_rest()
	if mode == Mode.FLYING:
		freeze = false


func _physics_process(delta: float) -> void:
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


func _settle() -> void:
	mode = Mode.RESTING
	_rest_timer = 0.0
	collision_layer = LAYER_BOTTLE
	collision_mask = LAYER_WORLD
	_freeze_at_rest()


## Запустить бутылку из точки (использует «фонтан» бутылок).
func launch(velocity: Vector3, spin: Vector3 = Vector3.ZERO) -> void:
	mode = Mode.FLYING
	_rest_timer = 0.0
	_flight_timer = 0.0
	collision_layer = LAYER_BOTTLE
	collision_mask = LAYER_WORLD
	freeze = false
	sleeping = false
	linear_velocity = velocity
	angular_velocity = spin


## Взять бутылку в руки: бутылка становится ребёнком точки удержания.
func attach_to(anchor: Node3D) -> void:
	mode = Mode.CARRIED
	_rest_timer = 0.0
	collision_layer = 0
	collision_mask = 0
	_freeze_at_rest()
	if get_parent() != anchor:
		reparent(anchor, false)
	transform = Transform3D.IDENTITY


## Бросить бутылку из рук в мир.
func launch_from(world_parent: Node3D, origin: Vector3, velocity: Vector3) -> void:
	mode = Mode.FLYING
	_rest_timer = 0.0
	_flight_timer = 0.0
	collision_layer = LAYER_BOTTLE
	collision_mask = LAYER_WORLD
	if get_parent() != world_parent:
		reparent(world_parent, false)
	global_transform = Transform3D(Basis.IDENTITY, origin)
	rotation = Vector3(randf_range(-0.6, 0.6), randf_range(0.0, TAU), randf_range(-0.6, 0.6))
	freeze = false
	sleeping = false
	linear_velocity = velocity
	angular_velocity = Vector3(randf_range(-5.0, 5.0), randf_range(-5.0, 5.0), randf_range(-5.0, 5.0))


## Аккуратно положить бутылку в мир (например, при сбросе игрока).
func place_in_world(world_parent: Node3D, origin: Vector3) -> void:
	mode = Mode.RESTING
	_rest_timer = 0.0
	if get_parent() != world_parent:
		reparent(world_parent, false)
	global_transform = Transform3D(Basis.IDENTITY, origin)
	collision_layer = LAYER_BOTTLE
	collision_mask = LAYER_WORLD
	_freeze_at_rest()


func _return_home() -> void:
	_rest_timer = 0.0
	global_transform = home_transform
	_settle()
