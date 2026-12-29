class_name CityStreet
extends Node3D
## Улица города: дорога с разметкой, тротуары, дома по обе стороны,
## деревья и фонари. В конце улицы стоит магазин «Сдача стеклотары»
## (scripts/world/recycle_shop.gd), к которому бежит Бульбик.
## Всё строится в _ready, чтобы сцена оставалась компактной, а коллизии
## (слой 1 — «мир») держат героев на улице и ловят бутылки.

const SHOP_SCRIPT := preload("res://scripts/world/recycle_shop.gd")
const LAYER_WORLD := 1
## Верх дороги и тротуаров (м): на нём стоят Бульбик, миньоны и бутылки.
const GROUND_Y := 0.03
## Половина ширины дороги (м). Тротуары идут до WALK_HALF, дальше дома.
const ROAD_HALF := 4.0
const WALK_HALF := 8.0
## Старт Бульбика (z) и фасад магазина в конце улицы (z).
const START_Z := 30.0
const SHOP_Z := -44.0
## Дом-стена за спиной Бульбика закрывает улицу с его конца.
const BACK_WALL_Z := 42.0

## Деревья на тротуарах: [x, z, масштаб, вариант].
const TREES := [
	[-6.4, 35.0, 0.95, 0], [6.4, 29.0, 1.0, 1],
	[-6.4, 18.0, 1.0, 2], [6.4, 12.0, 0.94, 3],
	[-6.4, 1.0, 1.02, 4], [6.4, -5.0, 0.96, 5],
	[-6.4, -16.0, 0.98, 6], [6.4, -22.0, 1.0, 7],
	[-6.4, -31.0, 0.94, 0], [6.4, -36.5, 0.96, 1],
]
## Фонари вдоль дороги: [x, z, сторона].
const LAMPS := [
	[7.1, 38.0, 1.0], [-7.1, 24.0, -1.0], [7.1, 10.0, 1.0],
	[-7.1, -4.0, -1.0], [7.1, -18.0, 1.0], [-7.1, -32.0, -1.0],
]

var _ground_mat: StandardMaterial3D
var _roof: StandardMaterial3D
var _plinth: StandardMaterial3D
var _glass: StandardMaterial3D
var _door: StandardMaterial3D
var _pole: StandardMaterial3D
var _lamp: StandardMaterial3D
var _trunk: StandardMaterial3D
var _leaf: StandardMaterial3D
var _leaf_light: StandardMaterial3D
var _house_mats: Array[StandardMaterial3D] = []


func _ready() -> void:
	_make_materials()
	_build_ground()
	_build_houses()
	_build_shop()
	_build_trees()
	_build_lamps()


func _make_materials() -> void:
	_ground_mat = _mat(Color(0.27, 0.4, 0.2), 0.95)
	_roof = _mat(Color(0.4, 0.27, 0.2), 0.85)
	_plinth = _mat(Color(0.45, 0.44, 0.42), 0.9)
	_glass = _mat(Color(0.32, 0.5, 0.66), 0.25, 0.1)
	_door = _mat(Color(0.43, 0.28, 0.17), 0.8)
	_pole = _mat(Color(0.22, 0.25, 0.28), 0.5, 0.4)
	_lamp = _mat(Color(1.0, 0.95, 0.78), 0.4)
	_trunk = _mat(Color(0.4, 0.26, 0.14), 0.9)
	_leaf = _mat(Color(0.14, 0.42, 0.16), 0.9)
	_leaf_light = _mat(Color(0.24, 0.55, 0.2), 0.9)
	_house_mats = [
		_mat(Color(0.93, 0.85, 0.69), 0.9),
		_mat(Color(0.87, 0.61, 0.48), 0.9),
		_mat(Color(0.72, 0.8, 0.87), 0.9),
		_mat(Color(0.9, 0.9, 0.86), 0.9),
		_mat(Color(0.82, 0.73, 0.58), 0.9),
		_mat(Color(0.65, 0.75, 0.64), 0.9),
		_mat(Color(0.91, 0.78, 0.56), 0.9),
	]


# --- Земля и покрытие улицы ---------------------------------------------------

func _build_ground() -> void:
	var ground := _shape_body(self, "Ground")
	var ground_size := Vector3(120.0, 0.6, 180.0)
	_box(ground, ground_size, Vector3(0.0, -0.3, 0.0), _ground_mat)
	_box_collision(ground, ground_size, Vector3(0.0, GROUND_Y - 0.3, 0.0))

	# Покрытие улицы (шейдер): дорога, тротуары, площадь у магазина.
	var street_mat := ShaderMaterial.new()
	street_mat.shader = preload("res://shaders/street.gdshader")
	_box(self, Vector3(40.0, 0.03, 100.0), Vector3(0.0, GROUND_Y - 0.015, -1.0), street_mat)


# --- Дома по обе стороны улицы ------------------------------------------------

func _build_houses() -> void:
	var body := _shape_body(self, "Houses")
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261230
	for side in [-1.0, 1.0]:
		var z := BACK_WALL_Z + 0.5
		while z > SHOP_Z + 3.0:
			var length := rng.randf_range(6.5, 9.5)
			if z - length < SHOP_Z:
				length = z - SHOP_Z
			if length < 3.5:
				break
			var depth := rng.randf_range(8.0, 10.0)
			var height := rng.randf_range(4.2, 7.0)
			_build_house(body, side, z - length * 0.5, length, depth, height, rng)
			z -= length + 0.25

	# Дом-стена поперёк улицы за спиной Бульбика.
	var wall_size := Vector3(WALK_HALF * 2.0 + 0.4, 5.6, 4.0)
	var wall_pos := Vector3(0.0, 2.8, BACK_WALL_Z + 2.0)
	_box(body, wall_size, wall_pos, _house_mats[3])
	_box(body, Vector3(wall_size.x + 0.5, 0.3, wall_size.z + 0.4), wall_pos + Vector3(0.0, 2.95, 0.0), _roof)
	_box_collision(body, wall_size, wall_pos)


func _build_house(body: StaticBody3D, side: float, center_z: float, length: float, depth: float, height: float, rng: RandomNumberGenerator) -> void:
	var mat: StandardMaterial3D = _house_mats[rng.randi_range(0, _house_mats.size() - 1)]
	var cx := side * (WALK_HALF + depth * 0.5)
	var body_size := Vector3(depth, height, length - 0.16)
	var body_pos := Vector3(cx, height * 0.5, center_z)
	_box(body, body_size, body_pos, mat)
	_box(body, Vector3(depth + 0.5, 0.32, length + 0.05), Vector3(cx, height + 0.16, center_z), _roof)
	_box(body, Vector3(depth + 0.08, 0.45, length - 0.16), Vector3(cx, 0.225, center_z), _plinth)
	_box_collision(body, Vector3(depth, height, length), body_pos)

	# Окна и дверь на фасаде, который смотрит на улицу.
	var face_x := side * (WALK_HALF - 0.02)
	var columns := maxi(2, int(length / 2.4))
	var spacing := length / float(columns)
	var door_col := columns / 2
	var upper_rows := 1 if height > 5.0 else 0
	for i in columns:
		var wz := center_z - length * 0.5 + spacing * (float(i) + 0.5)
		if i == door_col:
			_box(body, Vector3(0.14, 2.05, 1.0), Vector3(face_x, 1.025, wz), _door)
		else:
			_box(body, Vector3(0.12, 0.95, 1.15), Vector3(face_x, 1.85, wz), _glass)
		for r in upper_rows:
			_box(body, Vector3(0.12, 0.95, 1.15), Vector3(face_x, 3.65, wz), _glass)


# --- Магазин в конце улицы ----------------------------------------------------

func _build_shop() -> void:
	var shop: Node3D = SHOP_SCRIPT.new()
	shop.name = "RecycleShop"
	shop.position = Vector3(0.0, 0.0, SHOP_Z)
	add_child(shop)


# --- Деревья на тротуарах -----------------------------------------------------

func _build_trees() -> void:
	for entry in TREES:
		_build_tree(Vector3(entry[0], GROUND_Y, entry[1]), entry[2], entry[3])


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

	_cyl(vis, 0.14, 0.22, 1.6, 8, Vector3(0.0, 0.8, 0.0), _trunk)
	var light_mat := _leaf_light if variant % 2 == 0 else _leaf
	_sphere(vis, 1.0, 0.92, Vector3(0.0, 2.05, 0.0), _leaf, 10, 5)
	_sphere(vis, 0.78, 0.95, Vector3(0.3, 2.68, 0.1), light_mat, 10, 5)
	_sphere(vis, 0.7, 0.95, Vector3(-0.36, 2.55, -0.18), _leaf, 10, 5)
	_sphere(vis, 0.64, 0.95, Vector3(0.0, 3.08, -0.08), light_mat, 10, 5)
	_cyl_collision(tree, 0.26 * scale_f, 2.4 * scale_f, Vector3(0.0, 1.2 * scale_f, 0.0))


# --- Фонари -------------------------------------------------------------------

func _build_lamps() -> void:
	var node := Node3D.new()
	node.name = "Lamps"
	add_child(node)
	for entry in LAMPS:
		var x: float = entry[0]
		var z: float = entry[1]
		var side: float = entry[2]
		var base := Vector3(x, GROUND_Y, z)
		_cyl(node, 0.055, 0.08, 3.8, 8, base + Vector3(0.0, 1.9, 0.0), _pole)
		# Кронштейн и плафон над дорогой.
		_box(node, Vector3(0.95, 0.07, 0.07), base + Vector3(-side * 0.42, 3.7, 0.0), _pole)
		_box(node, Vector3(0.36, 0.14, 0.24), base + Vector3(-side * 0.85, 3.62, 0.0), _lamp)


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
