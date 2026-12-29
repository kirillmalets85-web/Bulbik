class_name BottleField
extends Node3D
## 50 бутылок, расставленных по футбольному полю. Из них берёт бутылки Бульбик:
## разбитая, упавшая или пойманная вратарём бутылка возвращается на своё место
## через respawn_delay. Места расставляются один раз по фиксированному зерну,
## чтобы бутылки не появлялись у ворот и на старте Бульбика.

@export var bottle_scene: PackedScene
@export var bottle_count := 50
@export var respawn_delay := 8.0
## Высота земли (верх газона).
@export var ground_y := 0.0
## Половины области расстановки по сторонам поля (м).
@export var area_half_x := 10.3
@export var area_half_z := 12.6
## Центр области по z: бутылки не появляются у самых ворот, чтобы не мешать вратарям.
@export var area_center_z := 0.4

const PLACEMENT_SEED := 20261229
## Минимальное расстояние между бутылками (м).
const MIN_GAP := 0.95
## Круглые зоны, где бутылки не ставим: [x, z, радиус] — старт Бульбика.
const BLOCK_CIRCLES := [
	[0.0, -2.0, 1.0],
]


func _ready() -> void:
	if bottle_scene == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = PLACEMENT_SEED
	var grass_phys := PhysicsMaterial.new()
	grass_phys.friction = 0.75
	grass_phys.bounce = 0.05

	var placed: Array[Vector2] = []
	var tries := 0
	while placed.size() < bottle_count and tries < 6000:
		tries += 1
		var p := Vector2(
			rng.randf_range(-area_half_x, area_half_x),
			rng.randf_range(area_center_z - area_half_z, area_center_z + area_half_z)
		)
		if _is_free(p, placed):
			placed.append(p)
			_spawn_bottle(p, grass_phys)


func _is_free(p: Vector2, placed: Array[Vector2]) -> bool:
	for c in BLOCK_CIRCLES:
		if p.distance_to(Vector2(c[0], c[1])) < float(c[2]):
			return false
	for other in placed:
		if p.distance_to(other) < MIN_GAP:
			return false
	return true


func _spawn_bottle(p: Vector2, grass_phys: PhysicsMaterial) -> void:
	var bottle := bottle_scene.instantiate() as Bottle
	if bottle == null:
		return
	bottle.respawn_at_home = true
	bottle.respawn_delay = respawn_delay
	add_child(bottle)
	bottle.physics_material_override = grass_phys
	bottle.global_position = Vector3(p.x, ground_y + 0.1, p.y)
	bottle.rotation = Vector3(0.0, randf_range(0.0, TAU), 0.0)
	bottle.home_transform = bottle.global_transform
