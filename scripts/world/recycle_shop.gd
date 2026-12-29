class_name RecycleShop
extends Area3D
## Магазин «Сдача стеклотары» в конце улицы: фасад с вывеской, витринами,
## дверью и зоной у входа. Когда Бульбик добегает до двери, магазин
## засчитывает финиш (сигнал bulbik_arrived): Бульбика больше нельзя сбить
## или поймать, а миньоны прекращают охоту. Сброс забега (R) вызывает
## reset() и снова включает финиш.

signal bulbik_arrived
signal run_reset

const LAYER_WORLD := 1
const LAYER_PLAYER := 1
## Размеры магазина (м): ширина во всю улицу между домами, высота, глубина.
const WIDTH := 16.0
const HEIGHT := 5.2
const DEPTH := 6.0
## Зона у входа (локально от фасада z = 0): здесь засчитывается финиш.
const TRIGGER_SIZE := Vector3(4.6, 2.6, 1.6)
const TRIGGER_CENTER := Vector3(0.0, 1.3, 0.9)

var arrived := false

var _wall: StandardMaterial3D
var _roof: StandardMaterial3D
var _green: StandardMaterial3D
var _white: StandardMaterial3D
var _glass: StandardMaterial3D
var _door_glass: StandardMaterial3D
var _gold: StandardMaterial3D
var _bottle_green: StandardMaterial3D
var _mat: StandardMaterial3D


func _ready() -> void:
	add_to_group("recycle_shop")
	collision_layer = 0
	collision_mask = LAYER_PLAYER
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)
	_make_materials()
	_build_shop()
	_build_trigger()


## Точка входа в магазин (мировой x, z) — для счёта расстояния на экране.
func arrival_point() -> Vector2:
	return Vector2(global_position.x + TRIGGER_CENTER.x, global_position.z + TRIGGER_CENTER.z)


## Новый забег: финиш снова открыт.
func reset() -> void:
	arrived = false
	run_reset.emit()


func _on_body_entered(body: Node) -> void:
	var player := body as BulbikPlayer
	if player == null or arrived or player.reached_shop:
		return
	arrived = true
	player.reached_shop = true
	bulbik_arrived.emit()


func _make_materials() -> void:
	_wall = _make_mat(Color(0.94, 0.88, 0.75), 0.9)
	_roof = _make_mat(Color(0.42, 0.24, 0.18), 0.85)
	_green = _make_mat(Color(0.08, 0.36, 0.22), 0.75)
	_white = _make_mat(Color(0.95, 0.95, 0.93), 0.7)
	_glass = _make_mat(Color(0.32, 0.54, 0.7), 0.2, 0.1)
	_door_glass = _make_mat(Color(0.38, 0.64, 0.8), 0.2, 0.1)
	_gold = _make_mat(Color(0.96, 0.8, 0.25), 0.4, 0.3)
	_bottle_green = _make_mat(Color(0.2, 0.62, 0.3), 0.15, 0.1)
	_mat = _make_mat(Color(0.72, 0.24, 0.2), 0.9)


func _build_shop() -> void:
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	add_child(body)

	# Стены, крыша и цоколь.
	var main_size := Vector3(WIDTH, HEIGHT, DEPTH)
	var main_pos := Vector3(0.0, HEIGHT * 0.5, -DEPTH * 0.5)
	_box(body, main_size, main_pos, _wall)
	_box_collision(body, main_size, main_pos)
	_box(body, Vector3(WIDTH + 0.7, 0.38, DEPTH + 0.6), Vector3(0.0, HEIGHT + 0.19, -DEPTH * 0.5), _roof)
	_box(body, Vector3(WIDTH + 0.06, 0.52, 0.12), Vector3(0.0, 0.26, 0.03), _green)

	# Вывеска: белая рамка, зелёное поле и надпись.
	_box(body, Vector3(11.0, 1.75, 0.1), Vector3(0.0, 4.05, 0.03), _white)
	_box(body, Vector3(10.6, 1.38, 0.12), Vector3(0.0, 4.05, 0.07), _green)
	var sign_label := Label3D.new()
	sign_label.name = "Sign"
	sign_label.text = "СДАЧА СТЕКЛОТАРЫ"
	sign_label.font_size = 96
	sign_label.pixel_size = 0.0072
	sign_label.outline_size = 14
	sign_label.modulate = Color(1.0, 0.95, 0.66)
	sign_label.outline_modulate = Color(0.03, 0.16, 0.08)
	sign_label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	sign_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sign_label.position = Vector3(0.0, 4.05, 0.15)
	body.add_child(sign_label)

	# Витрины слева и справа от двери с зелёными бутылками на них.
	for side in [-1.0, 1.0]:
		var wx: float = side * 4.7
		_box(body, Vector3(4.8, 2.35, 0.08), Vector3(wx, 1.95, 0.03), _white)
		_box(body, Vector3(4.4, 1.95, 0.1), Vector3(wx, 1.95, 0.07), _glass)
		_box(body, Vector3(0.08, 1.95, 0.12), Vector3(wx, 1.95, 0.09), _white)
		_box(body, Vector3(4.4, 0.08, 0.12), Vector3(wx, 1.95, 0.09), _white)
		for k in [-1.35, 0.0, 1.35]:
			var bx: float = wx + k
			_cyl(body, 0.125, 0.145, 0.62, 10, Vector3(bx, 1.4, 0.16), _bottle_green)
			_cyl(body, 0.05, 0.06, 0.26, 8, Vector3(bx, 1.83, 0.16), _bottle_green)
			_cyl(body, 0.058, 0.058, 0.05, 8, Vector3(bx, 1.975, 0.16), _gold)

	# Дверь по центру, козырёк и коврик у входа.
	_box(body, Vector3(1.95, 2.6, 0.08), Vector3(0.0, 1.3, 0.03), _white)
	_box(body, Vector3(1.55, 2.3, 0.1), Vector3(0.0, 1.15, 0.07), _door_glass)
	_box(body, Vector3(0.07, 0.34, 0.08), Vector3(0.55, 1.15, 0.14), _gold)
	var awning := _box(body, Vector3(2.7, 0.09, 1.05), Vector3(0.0, 2.92, 0.45), _green)
	awning.rotation.x = deg_to_rad(18.0)
	_box(self, Vector3(2.4, 0.025, 1.3), Vector3(0.0, 0.045, 1.2), _mat)


func _build_trigger() -> void:
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = TRIGGER_SIZE
	cs.shape = shape
	cs.position = TRIGGER_CENTER
	add_child(cs)


# --- Помощники -----------------------------------------------------------------

func _make_mat(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)
	return mi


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


func _box_collision(body: StaticBody3D, size: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.position = pos
	body.add_child(cs)
