class_name SnowBurst
extends Node3D
## Снежные комки от разрушенного снеговика: разлетаются в стороны,
## падают, отскакивают от льда и исчезают. Сами удаляются через LIFETIME.

const PIECE_COUNT := 16
const LIFETIME := 1.0
const GRAVITY := 18.0
## Высота поверхности, на которую падают комки (лёд катка).
const REST_Y := 0.045

var _pieces: Array[Dictionary] = []
var _age := 0.0
var _rest_local_y := -0.5


## Создать облако снега в точке world_position с начальным толчком velocity.
static func spawn(world_parent: Node, world_position: Vector3, velocity: Vector3) -> void:
	if world_parent == null or not world_parent.is_inside_tree():
		return
	var burst := SnowBurst.new()
	world_parent.add_child(burst)
	burst.global_position = world_position
	burst._build(velocity)


func _build(velocity: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_rest_local_y = REST_Y - global_position.y

	var snow_mat := StandardMaterial3D.new()
	snow_mat.albedo_color = Color(0.94, 0.97, 1.0, 1.0)
	snow_mat.roughness = 0.95
	var mesh := SphereMesh.new()
	mesh.radius = 0.075
	mesh.height = 0.13
	mesh.radial_segments = 6
	mesh.rings = 3
	mesh.material = snow_mat

	for i in PIECE_COUNT:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var dir := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(0.2, 1.0), rng.randf_range(-1.0, 1.0)).normalized()
		var speed := rng.randf_range(1.4, 3.6)
		var sc := rng.randf_range(0.6, 1.5)
		add_child(mi)
		mi.position = Vector3(rng.randf_range(-0.25, 0.25), rng.randf_range(-0.3, 0.35), rng.randf_range(-0.25, 0.25))
		mi.rotation = Vector3(rng.randf_range(0.0, TAU), rng.randf_range(0.0, TAU), rng.randf_range(0.0, TAU))
		mi.scale = Vector3.ONE * sc
		_pieces.append({
			"node": mi,
			"vel": velocity * 0.4 + dir * speed,
			"spin": Vector3(rng.randf_range(-10.0, 10.0), rng.randf_range(-10.0, 10.0), rng.randf_range(-10.0, 10.0)),
			"base_scale": Vector3.ONE * sc,
		})


func _process(delta: float) -> void:
	_age += delta
	var fade := clampf((LIFETIME - _age) / 0.3, 0.0, 1.0)
	for p in _pieces:
		var node: MeshInstance3D = p["node"]
		var vel: Vector3 = p["vel"]
		var spin: Vector3 = p["spin"]
		vel.y -= GRAVITY * delta
		var pos := node.position + vel * delta
		if pos.y < _rest_local_y:
			pos.y = _rest_local_y
			vel.y = absf(vel.y) * 0.3
			vel.x *= 0.55
			vel.z *= 0.55
			spin *= 0.4
		p["vel"] = vel
		p["spin"] = spin
		node.position = pos
		node.rotation += spin * delta
		var base: Vector3 = p["base_scale"]
		node.scale = base * fade
	if _age >= LIFETIME:
		queue_free()
