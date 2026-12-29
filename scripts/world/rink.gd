class_name Rink
extends Node3D
## Летний футбольный стадион: зелёное поле с белой разметкой, ворота с сеткой
## на одной стороне, забор по периметру, деревья и угловые флажки.
## Всё строится в _ready, чтобы сцена оставалась компактной,
## а коллизии (слой 1 — «мир») ловили бутылки и не пускали за забор.

const GOAL_SCRIPT := preload("res://scripts/world/football_goal.gd")
const LAYER_WORLD := 1
const FENCE_HALF := 17.0
## Половины сторон поля (м).
const PITCH_HALF_X := 11.0
const PITCH_HALF_Z := 14.0
## Линия ворот на северной стороне поля (z). Ворота смотрят на юг (+Z).
const GOAL_Z := -PITCH_HALF_Z
## Позиции летних деревьев вокруг поля: [x, z, масштаб, вариант].
const TREES := [
	[-14.6, -10.5, 1.0, 0], [14.6, -10.5, 1.05, 1],
	[-14.6, 0.0, 0.95, 2], [14.6, 0.0, 1.0, 3],
	[-14.6, 10.5, 1.1, 4], [14.6, 10.5, 0.98, 5],
	[-14.4, -15.6, 0.9, 6], [14.4, -15.6, 0.95, 7],
]

var _grass_ground: StandardMaterial3D
var _board: StandardMaterial3D
var _green: StandardMaterial3D
var _white: StandardMaterial3D
var _blue: StandardMaterial3D
var _red: StandardMaterial3D
var _yellow: StandardMaterial3D
var _trunk: StandardMaterial3D
var _leaf: StandardMaterial3D
var _leaf_light: StandardMaterial3D


func _ready() -> void:
	_make_materials()
	_build_ground()
	_build_fence()
	_build_goal()
	_build_trees()
	_build_corner_flags()


func _make_materials() -> void:
	_grass_ground = _mat(Color(0.2, 0.44, 0.16), 0.95)
	_board = _mat(Color(0.93, 0.95, 0.97), 0.8)
	_green = _mat(Color(0.1, 0.5, 0.24), 0.75)
	_white = _mat(Color(0.95, 0.96, 0.97), 0.7)
	_blue = _mat(Color(0.14, 0.36, 0.78), 0.7)
	_red = _mat(Color(0.85, 0.2, 0.16), 0.7)
	_yellow = _mat(Color(0.98, 0.82, 0.2), 0.7)
	_trunk = _mat(Color(0.4, 0.26, 0.14), 0.9)
	_leaf = _mat(Color(0.14, 0.42, 0.16), 0.9)
	_leaf_light = _mat(Color(0.24, 0.55, 0.2), 0.9)


# --- Земля и поле -------------------------------------------------------------

func _build_ground() -> void:
	var ground := _shape_body(self, "Ground")
	var ground_size := Vector3(90.0, 0.6, 90.0)
	_box(ground, ground_size, Vector3(0.0, -0.3, 0.0), _grass_ground)
	_box_collision(ground, ground_size, Vector3(0.0, -0.3, 0.0))

	# Газон с разметкой — тонкая плита чуть выше земли (коллизия у земли).
	var pitch := _shape_body(self, "Pitch")
	var grass_mat := ShaderMaterial.new()
	grass_mat.shader = preload("res://shaders/grass.gdshader")
	var pitch_size := Vector3((PITCH_HALF_X + 0.12) * 2.0, 0.04, (PITCH_HALF_Z + 0.12) * 2.0)
	_box(pitch, pitch_size, Vector3(0.0, -0.01, 0.0), grass_mat)


# --- Забор по периметру -------------------------------------------------------

func _build_fence() -> void:
	var fence := _shape_body(self, "Fence")
	var span := (FENCE_HALF + 0.15) * 2.0
	for i in 4:
		var yaw := i * PI * 0.5
		var side := Node3D.new()
		side.name = "Side%d" % i
		side.rotation.y = yaw
		add_child(side)
		var z := -FENCE_HALF
		# Белые щиты, зелёная перекладина сверху и синяя полоса внизу.
		_box(side, Vector3(span, 0.8, 0.16), Vector3(0.0, 0.48, z), _board)
		_box(side, Vector3(span, 0.16, 0.26), Vector3(0.0, 0.96, z), _green)
		_box(side, Vector3(span, 0.14, 0.24), Vector3(0.0, 0.1, z), _blue)
		# Столбы.
		for k in 7:
			var px := lerpf(-span * 0.5 + 0.5, span * 0.5 - 0.5, float(k) / 6.0)
			_box(side, Vector3(0.22, 1.02, 0.28), Vector3(px, 0.55, z), _board)
			_box(side, Vector3(0.3, 0.1, 0.34), Vector3(px, 1.12, z), _green)
		# Коллизия стороны.
		var basis := Basis(Vector3.UP, yaw)
		var col_pos := basis * Vector3(0.0, 0.0, z) + Vector3(0.0, 0.58, 0.0)
		_box_collision(fence, Vector3(span + 0.3, 1.16, 0.3), col_pos, basis)


# --- Ворота --------------------------------------------------------------------

func _build_goal() -> void:
	var goal: Node3D = GOAL_SCRIPT.new()
	goal.name = "Goal"
	goal.position = Vector3(0.0, 0.0, GOAL_Z)
	add_child(goal)


# --- Летние деревья -----------------------------------------------------------

func _build_trees() -> void:
	for entry in TREES:
		_build_tree(Vector3(entry[0], 0.0, entry[1]), entry[2], entry[3])


func _build_tree(pos: Vector3, scale_f: float, variant: int) -> void:
	var tree := StaticBody3D.new()
	tree.name = "Tree%d" % variant
	tree.collision_layer = LAYER_WORLD
	tree.collision_mask = 0
	tree.position = pos
	add_child(tree)

	var vis := Node3D.new()
	vis.scale = Vector3.ONE * scale_f
	tree.add_child(vis)

	# Ствол.
	_cyl(vis, 0.17, 0.26, 1.7, 8, Vector3(0.0, 0.85, 0.0), _trunk)

	# Крона из нескольких зелёных шаров (светлее сверху).
	var light_mat := _leaf_light if variant % 2 == 0 else _leaf
	_sphere(vis, 1.15, 0.92, Vector3(0.0, 2.25, 0.0), _leaf, 10, 5)
	_sphere(vis, 0.88, 0.95, Vector3(0.35, 2.95, 0.12), light_mat, 10, 5)
	_sphere(vis, 0.78, 0.95, Vector3(-0.42, 2.8, -0.2), _leaf, 10, 5)
	_sphere(vis, 0.72, 0.95, Vector3(0.0, 3.4, -0.1), light_mat, 10, 5)

	# Коллизия: ствол.
	_cyl_collision(tree, 0.3 * scale_f, 2.6 * scale_f, Vector3(0.0, 1.3 * scale_f, 0.0))


# --- Угловые флажки -----------------------------------------------------------

func _build_corner_flags() -> void:
	var flags := Node3D.new()
	flags.name = "CornerFlags"
	add_child(flags)
	var idx := 0
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var base := Vector3(sx * PITCH_HALF_X, 0.0, sz * PITCH_HALF_Z)
			_cyl(flags, 0.022, 0.03, 1.45, 6, base + Vector3(0.0, 0.725, 0.0), _white)
			var flag := _box(flags, Vector3(0.34, 0.22, 0.02), base + Vector3(sx * 0.18, 1.34, 0.0), _red if idx % 2 == 0 else _yellow)
			flag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			idx += 1


# --- Помощники -----------------------------------------------------------------

func _mat(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


func _shape_body(parent: Node3D, node_name: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	parent.add_child(body)
	return body


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, basis: Basis = Basis.IDENTITY) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	mi.mesh = mesh
	mi.transform = Transform3D(basis, pos)
	parent.add_child(mi)
	return mi


func _box_collision(body: StaticBody3D, size: Vector3, pos: Vector3, basis: Basis = Basis.IDENTITY) -> void:
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.transform = Transform3D(basis, pos)
	body.add_child(cs)


func _cyl_collision(body: StaticBody3D, radius: float, height: float, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	cs.shape = shape
	cs.position = pos
	body.add_child(cs)


func _cyl(parent: Node3D, top_r: float, bottom_r: float, height: float, seg: int, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_r
	mesh.bottom_radius = bottom_r
	mesh.height = height
	mesh.radial_segments = seg
	mesh.rings = 1
	mesh.material = mat
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)
	return mi


func _sphere(parent: Node3D, radius: float, flatten: float, pos: Vector3, mat: Material, seg: int = 12, rings: int = 6) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0 * flatten
	mesh.radial_segments = seg
	mesh.rings = rings
	mesh.material = mat
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)
	return mi
