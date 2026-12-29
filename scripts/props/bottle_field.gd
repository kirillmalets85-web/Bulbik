class_name BottleField
extends Node3D
## 50 бутылок, расставленных по улице. Из них берут бутылки Бульбик и миньоны:
## разбитая, упавшая или улетевшая бутылка возвращается на своё место
## через respawn_delay. Места расставляются один раз по фиксированному зерну,
## чтобы бутылки не появлялись на старте Бульбика и у входа в магазин.

@export var bottle_scene: PackedScene
@export var bottle_count := 50
@export var respawn_delay := 8.0
## Высота покрытия улицы (верх дороги и тротуаров).
@export var ground_y := 0.03
## Половина ширины полосы, где лежат бутылки: вся улица от дома до дома (м).
@export var area_half_x := 7.2
## Половина длины улицы, где лежат бутылки (м).
@export var area_half_z := 33.0
## Центр полосы по z: от входа в магазин до старта Бульбика.
@export var area_center_z := -7.0

const PLACEMENT_SEED := 20261230
## Минимальное расстояние между бутылками (м).
const MIN_GAP := 1.3
## Круглые зоны, где бутылки не ставим: [x, z, радиус] — старт и вход в магазин.
const BLOCK_CIRCLES := [
	[0.0, 30.0, 2.2],
	[0.0, -41.5, 3.0],
]


func _ready() -> void:
	if bottle_scene == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = PLACEMENT_SEED
	var road_phys := PhysicsMaterial.new()
	road_phys.friction = 0.7
	road_phys.bounce = 0.08

	var placed: Array[Vector2] = []
	var tries := 0
	while placed.size() < bottle_count and tries < 12000:
		tries += 1
		var p := Vector2(
			rng.randf_range(-area_half_x, area_half_x),
			rng.randf_range(area_center_z - area_half_z, area_center_z + area_half_z)
		)
		if _is_free(p, placed):
			placed.append(p)
			_spawn_bottle(p, road_phys)


func _is_free(p: Vector2, placed: Array[Vector2]) -> bool:
	for c in BLOCK_CIRCLES:
		if p.distance_to(Vector2(c[0], c[1])) < float(c[2]):
			return false
	for other in placed:
		if p.distance_to(other) < MIN_GAP:
			return false
	return true


func _spawn_bottle(p: Vector2, road_phys: PhysicsMaterial) -> void:
	var bottle := bottle_scene.instantiate() as Bottle
	if bottle == null:
		return
	bottle.respawn_at_home = true
	bottle.respawn_delay = respawn_delay
	add_child(bottle)
	bottle.physics_material_override = road_phys
	bottle.global_position = Vector3(p.x, ground_y + 0.1, p.y)
	bottle.rotation = Vector3(0.0, randf_range(0.0, TAU), 0.0)
	bottle.home_transform = bottle.global_transform
