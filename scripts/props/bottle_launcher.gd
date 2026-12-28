class_name BottleLauncher
extends Node3D
## «Фонтан» бутылок: раз в interval секунд подбрасывает бутылки в сторону
## зоны aim_point, чтобы их можно было ловить (Q) или подбирать.

@export var bottle_scene: PackedScene
@export var interval := 3.5
@export var max_bottles := 3
@export var aim_point := Vector3(0.0, 0.0, 2.5)
@export var spread := 2.6
@export var flight_time := 1.7
@export var gravity := 20.0

var _timer := 0.0


func _ready() -> void:
	_timer = interval * 0.4


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = interval
	_try_launch()


func _try_launch() -> void:
	if bottle_scene == null:
		return
	var world := get_parent()
	if world == null:
		return
	if _count_active_bottles() >= max_bottles:
		return
	var bottle := bottle_scene.instantiate() as Bottle
	if bottle == null:
		return
	bottle.respawn_at_home = false
	bottle.mode = Bottle.Mode.FLYING
	world.add_child(bottle)
	bottle.global_position = global_position + Vector3(randf_range(-0.2, 0.2), 0.2, randf_range(-0.2, 0.2))
	var target := aim_point + Vector3(randf_range(-spread, spread), 0.0, randf_range(-spread, spread))
	var start := bottle.global_position
	var t := maxf(flight_time, 0.4)
	var v := (target - start) / t
	v.y += 0.5 * gravity * t
	bottle.launch(v, Vector3(randf_range(-4.0, 4.0), randf_range(-2.0, 2.0), randf_range(-4.0, 4.0)))


func _count_active_bottles() -> int:
	var count := 0
	for node in get_tree().get_nodes_in_group("bottles"):
		var bottle := node as Bottle
		if bottle != null and not bottle.respawn_at_home and not bottle.is_queued_for_deletion():
			count += 1
	return count
