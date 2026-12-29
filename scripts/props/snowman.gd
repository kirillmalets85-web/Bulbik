class_name Snowman
extends StaticBody3D
## Снеговик на катке. Разрушается, если в него врезаться (Бульбик или миньон)
## или попасть бутылкой. Тогда он исчезает со снежными комками (SnowBurst),
## а через respawn_delay появляется снова. Модель собирается в _ready.

const LAYER_WORLD := 1

## Радиус, на котором Бульбик задевает снеговика (м).
@export var break_radius := 1.0
## Минимальная скорость Бульбика, чтобы снеговик развалился (м/с).
@export var push_speed := 0.5
## Сколько секунд снеговика нет, прежде чем он появится снова.
@export var respawn_delay := 8.0

var is_broken := false
var _respawn_timer := 0.0
var _pop := 0.0
var _visual_root: Node3D
var _collision: CollisionShape3D


func _ready() -> void:
	add_to_group("snowmen")
	collision_layer = LAYER_WORLD
	collision_mask = 0
	_build()


func _build() -> void:
	var snow := _mat(Color(0.94, 0.96, 1.0), 0.9)
	var coal := _mat(Color(0.08, 0.08, 0.1), 0.6)
	var carrot := _mat(Color(0.95, 0.5, 0.1), 0.7)
	var hat_mat := _mat(Color(0.12, 0.12, 0.15), 0.75)
	var scarf := _mat(Color(0.8, 0.14, 0.12), 0.85)
	var wood := _mat(Color(0.4, 0.26, 0.15), 0.85)
	var gold := _mat(Color(0.9, 0.72, 0.18), 0.45, 0.3)

	_visual_root = Node3D.new()
	_visual_root.name = "Body"
	add_child(_visual_root)

	# Три снежных кома.
	_sphere(_visual_root, 0.45, 0.92, Vector3(0.0, 0.41, 0.0), snow)
	_sphere(_visual_root, 0.32, 0.95, Vector3(0.0, 1.03, 0.0), snow)
	_sphere(_visual_root, 0.24, 0.95, Vector3(0.0, 1.46, 0.0), snow)

	# Глаза.
	_sphere(_visual_root, 0.035, 1.0, Vector3(-0.085, 1.52, -0.215), coal)
	_sphere(_visual_root, 0.035, 1.0, Vector3(0.085, 1.52, -0.215), coal)

	# Нос-морковка смотрит вперёд (-Z).
	_cyl(_visual_root, 0.008, 0.045, 0.2, 8, Vector3(0.0, 1.45, -0.30), carrot, Vector3(-PI * 0.5, 0.0, 0.0))

	# Пуговицы на среднем коме.
	for dy in [0.12, 0.0, -0.12]:
		var z := -sqrt(maxf(0.32 * 0.32 - dy * dy, 0.01)) - 0.004
		_sphere(_visual_root, 0.04, 1.0, Vector3(0.0, 1.03 + dy, z), coal)

	# Шарф.
	_cyl(_visual_root, 0.26, 0.28, 0.09, 12, Vector3(0.0, 1.28, 0.0), scarf)

	# Руки-ветки.
	var arm_r := _box(_visual_root, Vector3(0.62, 0.055, 0.055), Vector3(0.48, 1.12, 0.0), wood)
	arm_r.rotation.z = 0.3
	var arm_l := _box(_visual_root, Vector3(0.62, 0.055, 0.055), Vector3(-0.48, 1.12, 0.0), wood)
	arm_l.rotation.z = -0.3

	# Ведро на голове и золотая пуговица-звезда спереди.
	_cyl(_visual_root, 0.30, 0.30, 0.035, 14, Vector3(0.0, 1.68, 0.0), hat_mat)
	_cyl(_visual_root, 0.16, 0.19, 0.26, 14, Vector3(0.0, 1.83, 0.0), hat_mat)
	_sphere(_visual_root, 0.045, 1.0, Vector3(0.0, 1.18, -0.315), gold)

	# Столкновение: капсула по всему снеговику.
	_collision = CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.42
	shape.height = 1.6
	_collision.shape = shape
	_collision.position = Vector3(0.0, 0.8, 0.0)
	add_child(_collision)


## Сломать снеговика (вызывается бутылкой, касанием игрока или миньона).
func smash(from_velocity: Vector3 = Vector3.ZERO) -> void:
	if is_broken:
		return
	is_broken = true
	_respawn_timer = respawn_delay
	_visual_root.visible = false
	_collision.set_deferred("disabled", true)
	var push := Vector3(from_velocity.x, 0.0, from_velocity.z) * 0.35 + Vector3.UP * 1.8
	SnowBurst.spawn(get_parent(), global_position + Vector3(0.0, 0.85, 0.0), push)


func _restore() -> void:
	is_broken = false
	_visual_root.visible = true
	_visual_root.scale = Vector3.ONE
	_pop = 1.0
	_collision.set_deferred("disabled", false)


func _physics_process(delta: float) -> void:
	if is_broken:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			_restore()
		return

	# Столкновение с Бульбиком.
	var player := get_tree().get_first_node_in_group("player") as CharacterBody3D
	if player != null:
		var off := player.global_position - global_position
		var speed := Vector2(player.velocity.x, player.velocity.z).length()
		if Vector2(off.x, off.z).length() <= break_radius and absf(off.y) <= 1.4 and speed >= push_speed:
			smash(player.velocity)
			return

	# Столкновение с миньоном.
	for node in get_tree().get_nodes_in_group("minions"):
		var m := node as Node3D
		if m == null:
			continue
		var d := m.global_position - global_position
		if Vector2(d.x, d.z).length() <= 0.62 and absf(d.y) <= 1.1:
			smash(Vector3.ZERO)
			return


func _process(delta: float) -> void:
	if _pop > 0.0:
		_pop = maxf(_pop - delta * 3.0, 0.0)
		_visual_root.scale = Vector3.ONE * lerpf(1.0, 1.12, _pop)


# --- Мелкие помощники для сборки модели ---------------------------------------

func _mat(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


func _sphere(parent: Node3D, radius: float, flatten: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0 * flatten
	mesh.radial_segments = 14
	mesh.rings = 7
	mesh.material = mat
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)
	return mi


func _cyl(parent: Node3D, top_r: float, bottom_r: float, height: float, seg: int, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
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
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)
	return mi
