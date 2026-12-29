class_name BottleShards
extends Node3D
## Осколки разбитой бутылки: несколько стеклянных треугольничков
## разлетаются от места удара, падают, отскакивают и растворяются.
## Сами исчезают через LIFETIME секунд — сцена их не хранит.

const SHARD_COUNT := 10
const LIFETIME := 0.9
const GRAVITY := 20.0

var _shards: Array[Dictionary] = []
var _age := 0.0
var _rest_local_y := -0.5


## Создать осколки в точке world_position с учётом скорости бутылки в момент удара.
static func spawn(world_parent: Node, world_position: Vector3, velocity: Vector3) -> void:
	if world_parent == null or not world_parent.is_inside_tree():
		return
	var shards := BottleShards.new()
	world_parent.add_child(shards)
	shards.global_position = world_position
	shards._build(velocity)


func _build(velocity: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	# Высота поверхности под осколками (земля или верх ящика).
	var rest_y := 0.015
	var space := get_world_3d().direct_space_state
	if space != null:
		var from := global_position + Vector3.UP * 0.06
		var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 6.0, 1)
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			rest_y = hit.position.y + 0.012
	_rest_local_y = rest_y - global_position.y

	var prism := PrismMesh.new()
	prism.size = Vector3(0.06, 0.09, 0.024)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.93, 0.83, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.12
	mat.metallic = 0.25
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	prism.material = mat

	for i in SHARD_COUNT:
		var mi := MeshInstance3D.new()
		mi.mesh = prism
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var dir := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(0.25, 1.0), rng.randf_range(-1.0, 1.0)).normalized()
		var speed := rng.randf_range(1.3, 3.4)
		var sc := rng.randf_range(0.6, 1.4)
		add_child(mi)
		mi.position = Vector3(rng.randf_range(-0.03, 0.03), rng.randf_range(-0.02, 0.04), rng.randf_range(-0.03, 0.03))
		mi.rotation = Vector3(rng.randf_range(0.0, TAU), rng.randf_range(0.0, TAU), rng.randf_range(0.0, TAU))
		mi.scale = Vector3.ONE * sc
		_shards.append({
			"node": mi,
			"vel": velocity * 0.3 + dir * speed,
			"spin": Vector3(rng.randf_range(-14.0, 14.0), rng.randf_range(-14.0, 14.0), rng.randf_range(-14.0, 14.0)),
			"base_scale": Vector3.ONE * sc,
		})


func _process(delta: float) -> void:
	_age += delta
	var fade := clampf((LIFETIME - _age) / 0.3, 0.0, 1.0)
	for s in _shards:
		var node: MeshInstance3D = s["node"]
		var vel: Vector3 = s["vel"]
		var spin: Vector3 = s["spin"]
		vel.y -= GRAVITY * delta
		var pos := node.position + vel * delta
		if pos.y < _rest_local_y:
			pos.y = _rest_local_y
			vel.y = absf(vel.y) * 0.3
			vel.x *= 0.55
			vel.z *= 0.55
			spin *= 0.4
		s["vel"] = vel
		s["spin"] = spin
		node.position = pos
		node.rotation += spin * delta
		var base: Vector3 = s["base_scale"]
		node.scale = base * fade
	if _age >= LIFETIME:
		queue_free()
