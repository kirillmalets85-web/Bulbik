class_name FootballGoal
extends Area3D
## Футбольные ворота: стойки, перекладина, сетка и подсчёт голов.
## Открытая сторона смотрит в сторону поля (+Z), сетка — назад (-Z).
## Гол засчитывается, когда летящая бутылка пересекает створ ворот.

signal goal_scored(goals: int)

const NET_SHADER := preload("res://shaders/net.gdshader")
const LAYER_WORLD := 1
const LAYER_BOTTLE := 4
## Половина расстояния между стойками (м), высота и глубина ворот (м).
const HALF_WIDTH := 3.3
const HEIGHT := 2.3
const DEPTH := 1.6
const POST_RADIUS := 0.09

var goal_count := 0
var _scored: Dictionary = {}
var _white: StandardMaterial3D


func _ready() -> void:
	add_to_group("football_goal")
	collision_layer = 0
	collision_mask = LAYER_BOTTLE
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_white = StandardMaterial3D.new()
	_white.albedo_color = Color(0.96, 0.97, 0.98)
	_white.roughness = 0.35
	_build_frame()
	_build_net()
	_build_goal_area()


## Стойки, перекладина, опоры и твёрдая сетка (коллизии ловят бутылки).
func _build_frame() -> void:
	var body := StaticBody3D.new()
	body.name = "Frame"
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	add_child(body)

	for side in [-1.0, 1.0]:
		var x: float = side * HALF_WIDTH
		_cyl_mesh(body, POST_RADIUS, HEIGHT, Vector3(x, HEIGHT * 0.5, 0.0), _white)
		_cyl_collision(body, POST_RADIUS, HEIGHT, Vector3(x, HEIGHT * 0.5, 0.0))
		# Задняя опора.
		_cyl_mesh(body, 0.05, HEIGHT * 0.55, Vector3(x, HEIGHT * 0.275, -DEPTH), _white)
		_cyl_collision(body, 0.05, HEIGHT * 0.55, Vector3(x, HEIGHT * 0.275, -DEPTH))

	# Перекладина.
	var bar_len := HALF_WIDTH * 2.0 + POST_RADIUS * 2.0
	var bar_rot := Vector3(0.0, 0.0, PI * 0.5)
	_cyl_mesh(body, POST_RADIUS, bar_len, Vector3(0.0, HEIGHT, 0.0), _white, bar_rot)
	_cyl_collision(body, POST_RADIUS, bar_len, Vector3(0.0, HEIGHT, 0.0), bar_rot)

	# Задняя и боковые стенки сетки — твёрдые, чтобы бутылка разбивалась о сетку.
	_box_collision(body, Vector3(HALF_WIDTH * 2.0 + 0.2, HEIGHT, 0.08), Vector3(0.0, HEIGHT * 0.5, -DEPTH - 0.04))
	for side in [-1.0, 1.0]:
		_box_collision(body, Vector3(0.08, HEIGHT, DEPTH), Vector3(side * (HALF_WIDTH + 0.04), HEIGHT * 0.5, -DEPTH * 0.5))


## Полупрозрачная сетка: задняя стенка, боковины и верх.
func _build_net() -> void:
	var net := Node3D.new()
	net.name = "Net"
	add_child(net)

	_quad(net, Vector2(HALF_WIDTH * 2.0, HEIGHT), Vector3(0.0, HEIGHT * 0.5, -DEPTH), Vector3.ZERO, _net_mat(Vector2(22.0, 8.0)))
	for side in [-1.0, 1.0]:
		_quad(net, Vector2(DEPTH, HEIGHT), Vector3(side * HALF_WIDTH, HEIGHT * 0.5, -DEPTH * 0.5), Vector3(0.0, PI * 0.5, 0.0), _net_mat(Vector2(5.0, 8.0)))
	_quad(net, Vector2(HALF_WIDTH * 2.0, DEPTH), Vector3(0.0, HEIGHT, -DEPTH * 0.5), Vector3(-PI * 0.5, 0.0, 0.0), _net_mat(Vector2(22.0, 5.0)))


## Область, пересечение которой летящей бутылкой даёт гол.
func _build_goal_area() -> void:
	var shape := BoxShape3D.new()
	shape.size = Vector3(HALF_WIDTH * 2.0 - 0.12, HEIGHT - 0.1, DEPTH - 0.1)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = Vector3(0.0, (HEIGHT - 0.1) * 0.5, -DEPTH * 0.5 - 0.08)
	add_child(cs)


func _on_body_entered(body: Node) -> void:
	var bottle := body as Bottle
	if bottle == null or not bottle.visible or bottle.mode != Bottle.Mode.FLYING:
		return
	if _scored.has(bottle):
		return
	_scored[bottle] = true
	goal_count += 1
	goal_scored.emit(goal_count)


func _on_body_exited(body: Node) -> void:
	var bottle := body as Bottle
	if bottle != null:
		_scored.erase(bottle)


# --- Помощники ----------------------------------------------------------------

func _net_mat(cells: Vector2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = NET_SHADER
	m.set_shader_parameter("cells", cells)
	return m


func _quad(parent: Node3D, size: Vector2, pos: Vector3, rot: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = size
	mesh.material = mat
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _cyl_mesh(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 1
	mesh.material = mat
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)


func _cyl_collision(body: StaticBody3D, radius: float, height: float, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	cs.shape = shape
	cs.position = pos
	cs.rotation = rot
	body.add_child(cs)


func _box_collision(body: StaticBody3D, size: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.position = pos
	body.add_child(cs)
