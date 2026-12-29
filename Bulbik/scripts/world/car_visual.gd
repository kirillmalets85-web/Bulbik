class_name CarVisual
extends Node3D
## Красивая машинка (и фургон) для улицы.
## Кузов строится из бокового профиля, выдавленного по ширине, поэтому силуэт
## настоящий автомобильный: нос, капот, лобовое стекло, крыша, заднее стекло,
## багажник. Сверху — стёкла по бортам, фары, стопы, поворотники, бамперы,
## решётка, зеркала, швы дверей, ручки, диски и тень под кузовом.
## Перед машинки — локальная -Z (как у героя и миньонов), поэтому улица просто
## поворачивает узел по направлению движения: машины больше не едут задом.
## Колёса крутятся сами: speed задаёт скорость в м/с.
##
## Отрисовок мало: кузов со всеми деталями — один меш с цветами в вершинах,
## светящиеся фары — второй (unshaded), тень — третья, колёса — по одной
## на колесо (общий меш на все машины).

## Боковой профиль легковушки: (z, y) от носа к корме, затем по низу обратно.
const CAR_PROFILE := [
	Vector2(-2.10, 0.28), Vector2(-2.13, 0.62), Vector2(-2.05, 0.85),
	Vector2(-1.45, 0.93), Vector2(-0.90, 0.97), Vector2(-0.32, 1.43),
	Vector2(0.52, 1.46), Vector2(1.00, 1.02), Vector2(1.96, 0.97),
	Vector2(2.10, 0.86), Vector2(2.13, 0.60), Vector2(2.08, 0.28),
]
## Профиль фургона: высокая будка и короткий нос.
const VAN_PROFILE := [
	Vector2(-2.30, 0.30), Vector2(-2.37, 0.72), Vector2(-2.30, 1.05),
	Vector2(-2.10, 1.18), Vector2(-1.82, 2.14), Vector2(-1.50, 2.26),
	Vector2(2.18, 2.28), Vector2(2.32, 2.14), Vector2(2.36, 1.10),
	Vector2(2.30, 0.30),
]
## Номера рёбер профиля, которые застекляются.
const CAR_GLASS := [4, 6]
const VAN_GLASS := [3]

const GLASS := Color(0.063, 0.114, 0.169)
const TIRE := Color(0.043, 0.043, 0.055)
const RIM := Color(0.725, 0.753, 0.780)
const CHROME := Color(0.843, 0.859, 0.878)
const TRIM := Color(0.098, 0.106, 0.122)
const PLATE := Color(0.925, 0.933, 0.902)
const LIGHT_W := Color(1.0, 0.984, 0.902)
const LIGHT_R := Color(1.0, 0.165, 0.118)
const AMBER := Color(1.0, 0.604, 0.039)

## Фургон вместо легковушки: выше, длиннее, с рейлингом на крыше.
var van := false
## Цвет кузова. Каждая машина на улице получает свой.
var paint := Color(0.184, 0.435, 0.816)
## Скорость движения в м/с: от неё крутятся колёса (0 — стоим).
var speed := 0.0

static var body_material: StandardMaterial3D
static var glow_material: StandardMaterial3D
static var shadow_material: StandardMaterial3D
static var wheel_mesh: Mesh

var _wheels: Array[Node3D] = []
var _radius := 0.36


func _ready() -> void:
	_build()


func _build() -> void:
	var body := SurfaceTool.new()
	body.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glow := SurfaceTool.new()
	glow.begin(Mesh.PRIMITIVE_TRIANGLES)
	if van:
		_build_van(body, glow)
	else:
		_build_car(body, glow)
	var shell := MeshInstance3D.new()
	shell.name = "Body"
	shell.mesh = body.commit()
	shell.material_override = _body()
	add_child(shell)
	var lamps := MeshInstance3D.new()
	lamps.name = "Lights"
	lamps.mesh = glow.commit()
	lamps.material_override = _glow()
	lamps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lamps)
	_build_shadow()
	_build_wheels()


## Мягкая тень-пятно под кузовом (как у прежних машин в сценах).
func _build_shadow() -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 1.0
	disc.radial_segments = 18
	disc.rings = 1
	var node := MeshInstance3D.new()
	node.name = "Shadow"
	node.mesh = disc
	node.material_override = _shadow()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var size := Vector2(1.10, 2.45) if van else Vector2(0.96, 2.06)
	node.scale = Vector3(size.x, 0.004, size.y)
	node.position = Vector3(0.0, 0.021, 0.0)
	add_child(node)


func _build_wheels() -> void:
	_radius = 0.40 if van else 0.36
	var half_x := 0.98 if van else 0.90
	var half_z := 1.52 if van else 1.34
	var mesh := _wheel()
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var wheel := MeshInstance3D.new()
			wheel.name = "Wheel"
			wheel.mesh = mesh
			wheel.material_override = _body()
			wheel.position = Vector3(sx * half_x, _radius, sz * half_z)
			wheel.scale = Vector3.ONE * _radius
			add_child(wheel)
			_wheels.append(wheel)


func _process(delta: float) -> void:
	if _wheels.is_empty() or absf(speed) < 0.01:
		return
	# Катим колесо вперёд по -Z: верх колеса идёт вперёд, значит крутим в минус.
	var spin := -speed / maxf(_radius, 0.01) * delta
	for wheel in _wheels:
		wheel.rotation.x += spin


# --- Легковушка -------------------------------------------------------------

func _build_car(body: SurfaceTool, glow: SurfaceTool) -> void:
	var dark := paint.darkened(0.55)
	var seam := paint.darkened(0.42)
	_extrude(body, CAR_PROFILE, CAR_GLASS, false)
	# Полоса стёкол по борту: нижняя кромка по подоконнику, верхняя по крыше.
	var band := [
		Vector2(-0.36, 1.37), Vector2(0.02, 1.40), Vector2(0.40, 1.40),
		Vector2(0.62, 1.36), Vector2(0.80, 1.22), Vector2(0.92, 1.06),
	]
	for sx: float in [-1.0, 1.0]:
		var sill := sx * (_half_width(1.0, false) + 0.006)
		for i in band.size() - 1:
			var z0: float = band[i].x
			var t0: float = band[i].y
			var z1: float = band[i + 1].x
			var t1: float = band[i + 1].y
			_quad(body, Vector3(sill, 1.00, z0), Vector3(sill, 1.00, z1),
				Vector3(sx * (_half_width(t1, false) + 0.006), t1, z1),
				Vector3(sx * (_half_width(t0, false) + 0.006), t0, z0),
				GLASS, Vector3(sx, 0.0, 0.0))
		# Стойка между передним и задним стеклом.
		_box(body, Vector3(sx * (_half_width(1.0, false) + 0.012), 1.19, 0.235),
			Vector3(0.02, 0.40, 0.075), paint)
	# Порог, бамперы, решётка.
	_box(body, Vector3(0.0, 0.32, 0.0), Vector3(1.82, 0.10, 3.50), dark)
	_box(body, Vector3(0.0, 0.42, -2.12), Vector3(1.86, 0.20, 0.16), TRIM)
	_box(body, Vector3(0.0, 0.42, 2.12), Vector3(1.86, 0.20, 0.16), TRIM)
	_box(body, Vector3(0.0, 0.66, -2.155), Vector3(1.12, 0.16, 0.05), TRIM)
	# Фары, поворотники и стопы светятся.
	for sx: float in [-1.0, 1.0]:
		_box(glow, Vector3(sx * 0.60, 0.79, -2.115), Vector3(0.44, 0.15, 0.08), LIGHT_W)
		_box(glow, Vector3(sx * 0.86, 0.79, -2.10), Vector3(0.10, 0.13, 0.07), AMBER)
		_box(glow, Vector3(sx * 0.64, 0.79, 2.115), Vector3(0.40, 0.15, 0.07), LIGHT_R)
		_box(glow, Vector3(sx * 0.20, 0.79, 2.12), Vector3(0.16, 0.14, 0.07), LIGHT_R)
	# Номера.
	_box(body, Vector3(0.0, 0.52, -2.215), Vector3(0.52, 0.13, 0.03), PLATE)
	_box(body, Vector3(0.0, 0.52, 2.215), Vector3(0.52, 0.13, 0.03), PLATE)
	# Зеркала, швы дверей, ручки, хром по подоконнику.
	for sx: float in [-1.0, 1.0]:
		_box(body, Vector3(sx * 0.90, 0.99, -0.60), Vector3(0.12, 0.05, 0.08), paint)
		_box(body, Vector3(sx * 1.00, 1.01, -0.64), Vector3(0.15, 0.09, 0.07), paint)
		for z: float in [-0.30, 0.92]:
			_box(body, Vector3(sx * 0.902, 0.62, z), Vector3(0.02, 0.36, 0.016), seam)
		_box(body, Vector3(sx * 0.905, 0.74, -0.10), Vector3(0.03, 0.045, 0.16), CHROME)
		_box(body, Vector3(sx * 0.905, 0.74, 0.74), Vector3(0.03, 0.045, 0.16), CHROME)
		_box(body, Vector3(sx * 0.903, 0.945, -0.05), Vector3(0.02, 0.025, 2.20), CHROME)
	# Выхлоп и антенна.
	_cyl(body, Vector3(0.55, 0.30, 2.10), 0.05, 0.10, "z", CHROME, 8)
	_cyl(body, Vector3(-0.55, 1.58, 1.35), 0.012, 0.28, "y", TRIM, 6)


# --- Фургон -----------------------------------------------------------------

func _build_van(body: SurfaceTool, glow: SurfaceTool) -> void:
	var seam := paint.darkened(0.45)
	_extrude(body, VAN_PROFILE, VAN_GLASS, true)
	# Боковые окна: кабина и два окна будки.
	var sill := 0.985 + 0.006
	for sx: float in [-1.0, 1.0]:
		for span: Vector2 in [Vector2(-2.02, -1.10), Vector2(-0.98, -0.10), Vector2(0.02, 1.40)]:
			_quad(body, Vector3(sx * sill, 1.35, span.x), Vector3(sx * sill, 1.35, span.y),
				Vector3(sx * sill, 1.95, span.y), Vector3(sx * sill, 1.95, span.x),
				GLASS, Vector3(sx, 0.0, 0.0))
	# Задние двери.
	_box(body, Vector3(0.0, 1.30, 2.34), Vector3(0.03, 1.50, 0.02), seam)
	for sx: float in [-1.0, 1.0]:
		_box(body, Vector3(sx * 0.18, 1.25, 2.36), Vector3(0.10, 0.06, 0.03), CHROME)
	# Бамперы.
	_box(body, Vector3(0.0, 0.45, -2.36), Vector3(2.00, 0.22, 0.18), TRIM)
	_box(body, Vector3(0.0, 0.45, 2.36), Vector3(2.00, 0.22, 0.18), TRIM)
	# Фары и стопы.
	for sx: float in [-1.0, 1.0]:
		_box(glow, Vector3(sx * 0.66, 0.92, -2.335), Vector3(0.42, 0.20, 0.08), LIGHT_W)
		_box(glow, Vector3(sx * 0.72, 1.02, 2.35), Vector3(0.34, 0.28, 0.06), LIGHT_R)
	# Рейлинг на крыше.
	for z: float in [-0.40, 1.10]:
		_box(body, Vector3(0.0, 2.34, z), Vector3(1.72, 0.06, 0.08), TRIM)
	for sx: float in [-1.0, 1.0]:
		_box(body, Vector3(sx * 0.80, 2.34, 0.35), Vector3(0.07, 0.06, 1.50), TRIM)


# --- Геометрия --------------------------------------------------------------

## Выдавить профиль по ширине. Рёбра из glass красятся стеклом и чуть уже,
## боковины — треугольниками от центра профиля (профиль выпуклый).
func _extrude(st: SurfaceTool, profile: Array, glass: Array, is_van: bool) -> void:
	var n := profile.size()
	var cy := 0.0
	var cz := 0.0
	for p: Vector2 in profile:
		cy += p.y
		cz += p.x
	cy /= n
	cz /= n
	for side: float in [-1.0, 1.0]:
		for i in n:
			var a: Vector2 = profile[i]
			var b: Vector2 = profile[(i + 1) % n]
			_tri(st, Vector3(side * _half_width(a.y, is_van), a.y, a.x),
				Vector3(side * _half_width(b.y, is_van), b.y, b.x),
				Vector3(side * _half_width(cy, is_van), cy, cz),
				paint, Vector3(side, 0.0, 0.0))
	for i in n:
		var a: Vector2 = profile[i]
		var b: Vector2 = profile[(i + 1) % n]
		var wa := _half_width(a.y, is_van)
		var wb := _half_width(b.y, is_van)
		var glazed := glass.has(i)
		var col := paint
		var ga := wa
		var gb := wb
		if glazed:
			col = GLASS
			ga -= 0.075
			gb -= 0.075
		# Наружу от центра профиля — так нормали рёбер всегда смотрят от кузова.
		var mid := (a + b) * 0.5
		var hint := Vector3(0.0, mid.y - cy, mid.x - cz)
		if hint.length_squared() < 0.0001:
			hint = Vector3(0.0, 1.0, 0.0)
		hint = hint.normalized()
		_quad(st, Vector3(-ga, a.y, a.x), Vector3(-gb, b.y, b.x),
			Vector3(gb, b.y, b.x), Vector3(ga, a.y, a.x), col, hint)
		# Стекло чуть уже кузова, поэтому по бокам — узкие стойки,
		# иначе между стеклом и бортом видна щель внутрь салона.
		if glazed:
			for side: float in [-1.0, 1.0]:
				_quad(st, Vector3(side * ga, a.y, a.x), Vector3(side * gb, b.y, b.x),
					Vector3(side * wb, b.y, b.x), Vector3(side * wa, a.y, a.x), paint, hint)


## Полуширина кузова на высоте y: книзу машина шире, крыша уже.
func _half_width(y: float, is_van: bool) -> float:
	if is_van:
		if y < 0.9:
			return 1.0
		if y < 2.0:
			return 0.985
		return 0.955
	if y <= 0.95:
		return 0.90
	return 0.90 - 0.16 * clampf((y - 0.95) / 0.52, 0.0, 1.0)


func _box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color) -> void:
	var h := size * 0.5
	var v: Array[Vector3] = []
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				v.append(center + Vector3(sx * h.x, sy * h.y, sz * h.z))
	# Индексы: (sx>0)*4 + (sy>0)*2 + (sz>0).
	_quad(st, v[0], v[1], v[3], v[2], col, Vector3.LEFT)
	_quad(st, v[4], v[6], v[7], v[5], col, Vector3.RIGHT)
	_quad(st, v[0], v[4], v[5], v[1], col, Vector3.DOWN)
	_quad(st, v[2], v[3], v[7], v[6], col, Vector3.UP)
	_quad(st, v[0], v[2], v[6], v[4], col, Vector3.FORWARD)
	_quad(st, v[1], v[5], v[7], v[3], col, Vector3.BACK)


func _cyl(st: SurfaceTool, center: Vector3, radius: float, height: float, axis: String, col: Color, segs: int) -> void:
	var half := height * 0.5
	var dir := _axis(axis)
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var p0 := _ring(center, radius, a0, axis, -half)
		var p1 := _ring(center, radius, a1, axis, -half)
		var q0 := _ring(center, radius, a0, axis, half)
		var q1 := _ring(center, radius, a1, axis, half)
		_quad(st, p0, p1, q1, q0, col, _radial((a0 + a1) * 0.5, axis))
		_tri(st, center - dir * half, p0, p1, col, -dir)
		_tri(st, center + dir * half, q0, q1, col, dir)


func _axis(axis: String) -> Vector3:
	if axis == "x":
		return Vector3.RIGHT
	if axis == "y":
		return Vector3.UP
	return Vector3.BACK


func _ring(center: Vector3, radius: float, angle: float, axis: String, t: float) -> Vector3:
	var c := cos(angle) * radius
	var s := sin(angle) * radius
	if axis == "x":
		return center + Vector3(t, s, c)
	if axis == "y":
		return center + Vector3(c, t, s)
	return center + Vector3(c, s, t)


func _radial(angle: float, axis: String) -> Vector3:
	var c := cos(angle)
	var s := sin(angle)
	if axis == "x":
		return Vector3(0.0, s, c)
	if axis == "y":
		return Vector3(c, 0.0, s)
	return Vector3(c, s, 0.0)


## Треугольник с плоской нормалью; порядок вершин разворачивается так,
## чтобы нормаль смотрела в сторону hint. Так не важно, как обходится контур.
func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, hint: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-12:
		return
	if n.dot(hint) < 0.0:
		var swap := b
		b = c
		c = swap
		n = -n
	n = n.normalized()
	_vertex(st, a, col, n)
	_vertex(st, b, col, n)
	_vertex(st, c, col, n)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, hint: Vector3) -> void:
	_tri(st, a, b, c, col, hint)
	_tri(st, a, c, d, col, hint)


func _vertex(st: SurfaceTool, point: Vector3, col: Color, normal: Vector3) -> void:
	st.set_color(col)
	st.set_normal(normal)
	st.add_vertex(point)


# --- Материалы и общий меш колеса -------------------------------------------

func _body() -> StandardMaterial3D:
	if body_material == null:
		body_material = StandardMaterial3D.new()
		body_material.vertex_color_use_as_albedo = true
		body_material.vertex_color_is_srgb = true
		body_material.roughness = 0.48
		body_material.metallic = 0.0
		# Зеркалим на всякий случай: у низкополигональных мешей это дешевле,
		# чем поймать дырку от неверного обхода вершин.
		body_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return body_material


func _glow() -> StandardMaterial3D:
	if glow_material == null:
		glow_material = StandardMaterial3D.new()
		glow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow_material.vertex_color_use_as_albedo = true
		glow_material.vertex_color_is_srgb = true
		glow_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return glow_material


func _shadow() -> StandardMaterial3D:
	if shadow_material == null:
		shadow_material = StandardMaterial3D.new()
		shadow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		shadow_material.albedo_color = Color(0.0, 0.0, 0.0, 0.30)
		shadow_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return shadow_material


## Одно колесо на все машины: покрышка, диск и колпак. Радиус 1 — узел
## колеса масштабируется до нужного радиуса.
func _wheel() -> Mesh:
	if wheel_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_cyl(st, Vector3.ZERO, 1.0, 0.62, "x", TIRE, 18)
		_cyl(st, Vector3.ZERO, 0.62, 0.64, "x", RIM, 14)
		_cyl(st, Vector3.ZERO, 0.30, 0.67, "x", CHROME, 12)
		wheel_mesh = st.commit()
	return wheel_mesh
