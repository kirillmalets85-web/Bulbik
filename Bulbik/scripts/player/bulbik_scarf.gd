class_name BulbikScarf
extends Node3D
## Жёлтый шарф Бульбика: воротник-кольцо, узел и два конца с бахромой.
##
## Два конца висят спереди (их видно в меню, где герой стоит лицом к камере),
## а третий конец-накидка свисает по спине — её видно в игре, где камера
## смотрит Бульбику в спину.
##
## Меш строится сразу в пространстве модели героя: +X — перёд, +Y — вверх,
## +Z — вправо (так же, как кости Mixamo в этой модели). Поэтому шарф не нужно
## масштабировать — его достаточно прикрепить к кости груди, а
## bulbik_animator.gd сам подставит позу кости, чтобы шарф наклонялся вместе
## с корпусом (в позе меню, беге, на похоронах — везде).
##
## Концы шарфа лежат в отдельном узле и качаются: вокруг узла, а не вокруг
## центра модели, поэтому они висят, как настоящая ткань.

## Центр воротника в пространстве модели (чуть ниже шеи).
const CENTER := Vector3(0.0254, 0.525, -0.002)
## Точка узла на груди — вокруг неё качаются передние концы.
const PIVOT := Vector3(0.2754, 0.503, -0.002)
## Точка под воротником на спине — вокруг неё качается накидка.
const PIVOT_BACK := Vector3(-0.2246, 0.535, -0.002)

const YELLOW := Color(0.98, 0.80, 0.13)
const DARK := Color(0.86, 0.63, 0.07)
const KNOT_COLOR := Color(0.95, 0.74, 0.10)

## Спина конца шарфа: (z — назад, y — вверх) в локальных координатах.
const SPINE_A := [
	Vector2(-0.226, -0.005), Vector2(-0.246, -0.070), Vector2(-0.257, -0.130),
	Vector2(-0.263, -0.190), Vector2(-0.261, -0.250), Vector2(-0.249, -0.305),
	Vector2(-0.230, -0.350),
]
const WIDTHS_A := [0.118, 0.118, 0.115, 0.112, 0.108, 0.104, 0.098]
const XS_A := [0.0, -0.006, -0.012, -0.020, -0.028, -0.034, -0.038]
const SPINE_B := [
	Vector2(-0.230, 0.000), Vector2(-0.252, -0.060), Vector2(-0.266, -0.110),
	Vector2(-0.272, -0.160), Vector2(-0.270, -0.205), Vector2(-0.257, -0.250),
]
const WIDTHS_B := [0.112, 0.112, 0.109, 0.106, 0.102, 0.096]
const XS_B := [0.0, 0.008, 0.014, 0.020, 0.026, 0.030]
## Накидка на спине — шире и свисает от воротника вниз.
const SPINE_C := [
	Vector2(0.248, 0.015), Vector2(0.262, -0.035), Vector2(0.278, -0.080),
	Vector2(0.292, -0.125), Vector2(0.300, -0.170), Vector2(0.298, -0.215),
	Vector2(0.288, -0.255),
]
const WIDTHS_C := [0.130, 0.132, 0.130, 0.126, 0.120, 0.112, 0.104]
const XS_C := [0.0, -0.014, -0.026, -0.034, -0.040, -0.042, -0.040]

static var cloth: StandardMaterial3D

var _tails: Node3D
var _drape: Node3D
var _time := 0.0


func _ready() -> void:
	build()


func build() -> void:
	if _tails != null:
		return
	var collar := SurfaceTool.new()
	collar.begin(Mesh.PRIMITIVE_TRIANGLES)
	_collar(collar)
	_knot(collar)
	var collar_node := MeshInstance3D.new()
	collar_node.name = "Collar"
	collar_node.mesh = collar.commit()
	collar_node.material_override = _cloth()
	add_child(collar_node)
	# Передние концы: два, качаются вокруг узла на груди.
	var front := SurfaceTool.new()
	front.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tail(front, -0.086, SPINE_A, WIDTHS_A, XS_A, 0.30, PIVOT)
	_tail(front, 0.078, SPINE_B, WIDTHS_B, XS_B, -0.26, PIVOT)
	_tails = _hang("Tails", PIVOT, front.commit())
	# Накидка на спине качается вокруг своей точки под воротником.
	var back := SurfaceTool.new()
	back.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tail(back, 0.0, SPINE_C, WIDTHS_C, XS_C, -0.18, PIVOT_BACK)
	_drape = _hang("Drape", PIVOT_BACK, back.commit())


## Повесить готовый меш на точку вращения: вершины построены относительно
## pivot, поэтому узел ставится в pivot и качается вокруг него, как ткань.
func _hang(node_name: String, pivot: Vector3, mesh: Mesh) -> Node3D:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = node_name
	mesh_node.mesh = mesh
	mesh_node.material_override = _cloth()
	var swing := Node3D.new()
	swing.name = node_name + "Sway"
	swing.position = pivot
	add_child(swing)
	swing.add_child(mesh_node)
	return swing


## Лёгкое покачивание концов. Скорость дыхания, а не бега: шарф не должен
## развеваться, как флаг, — герой всё-таки идёт по улице.
func _process(delta: float) -> void:
	if _tails == null:
		return
	_time += delta
	_tails.rotation = Vector3(
		sin(_time * 2.3) * 0.045,
		0.0,
		sin(_time * 1.7 + 0.7) * 0.075
	)
	if _drape != null:
		_drape.rotation = Vector3(
			sin(_time * 2.0 + 1.3) * 0.05,
			0.0,
			sin(_time * 1.6 + 2.1) * 0.045
		)


# --- Детали шарфа -----------------------------------------------------------

## Воротник: кольцо вокруг шеи, полосатое, слегка сплюснутое спереди.
func _collar(st: SurfaceTool) -> void:
	var big := 0.232
	var tube := 0.042
	var tube_v := 0.040
	var squash := 0.90
	var segs := 36
	var tsegs := 10
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		for j in tsegs:
			var b0 := TAU * j / tsegs
			var b1 := TAU * (j + 1) / tsegs
			var col := YELLOW if i / 2 % 2 == 0 else DARK
			if j == 0 or j == tsegs - 1:
				col = YELLOW
			var am := (a0 + a1) * 0.5
			var bm := (b0 + b1) * 0.5
			# Наружу от средней линии кольца: подсказка для нормалей.
			var hint := _dir(Vector3(
				cos(bm) * cos(am), sin(bm) * 0.95, cos(bm) * sin(am)))
			_quad(st, _ring(a0, b0, big, tube, tube_v, squash),
				_ring(a1, b0, big, tube, tube_v, squash),
				_ring(a1, b1, big, tube, tube_v, squash),
				_ring(a0, b1, big, tube, tube_v, squash), col, hint)


func _ring(a: float, b: float, big: float, tube: float, tube_v: float, squash: float) -> Vector3:
	var rr := big + tube * cos(b)
	var yy := tube_v * sin(b)
	return _model(Vector3(rr * cos(a), yy, rr * sin(a) * squash))


## Узел: маленькая сплюснутая сфера под подбородком.
func _knot(st: SurfaceTool) -> void:
	var knot := Vector3(0.0, -0.022, -0.250)
	var radius := 0.050
	var rings := 6
	var segs := 10
	var center := _model(knot)
	for i in rings:
		var p0 := PI * i / rings
		var p1 := PI * (i + 1) / rings
		for j in segs:
			var a0 := TAU * j / segs
			var a1 := TAU * (j + 1) / segs
			var q0 := _sphere(knot, radius, p0, a0)
			var q1 := _sphere(knot, radius, p0, a1)
			var q2 := _sphere(knot, radius, p1, a1)
			var q3 := _sphere(knot, radius, p1, a0)
			_quad(st, q0, q1, q2, q3, KNOT_COLOR, (q0 + q1 + q2 + q3) * 0.25 - center)


func _sphere(center: Vector3, radius: float, p: float, a: float) -> Vector3:
	return _model(center + Vector3(
		radius * sin(p) * cos(a),
		radius * 0.8 * cos(p),
		radius * sin(p) * sin(a)))


## Конец шарфа: лента из сечений по спинному контуру плюс бахрома.
func _tail(st: SurfaceTool, side_x: float, spine: Array, widths: Array, xs: Array, twist: float, origin: Vector3) -> void:
	var points: Array[Vector3] = []
	for i in spine.size():
		var p: Vector2 = spine[i]
		var x: float = side_x + xs[i]
		points.append(Vector3(x, p.y, p.x))
	var rings: Array = []
	var half := 0.030 * 0.5
	for i in points.size():
		var t: Vector3
		if i == 0:
			t = points[1] - points[0]
		elif i == points.size() - 1:
			t = points[i] - points[i - 1]
		else:
			t = points[i + 1] - points[i - 1]
		t = Vector3(0.0, t.y, t.z).normalized()
		var n := Vector3(0.0, -t.z, t.y)
		if n.z > 0.0:
			n = -n
		var w: float = widths[i] * 0.5
		var tw := twist * (float(i) / float(points.size() - 1))
		var ax := Vector3(cos(tw), 0.0, sin(tw))
		var c: Vector3 = points[i]
		rings.append([[
			c + ax * w + n * half, c - ax * w + n * half,
			c - ax * w - n * half, c + ax * w - n * half,
		], n, ax])
	for i in rings.size() - 1:
		var r0: Array = rings[i][0]
		var r1: Array = rings[i + 1][0]
		var n0: Vector3 = rings[i][1]
		var a0: Vector3 = rings[i][2]
		var col := YELLOW if i / 2 % 2 == 0 else DARK
		_quad(st, _rel(r0[0], origin), _rel(r1[0], origin), _rel(r1[1], origin),
			_rel(r0[1], origin), col, _dir(n0))
		_quad(st, _rel(r0[3], origin), _rel(r0[2], origin), _rel(r1[2], origin),
			_rel(r1[3], origin), col, _dir(-n0))
		_quad(st, _rel(r0[0], origin), _rel(r0[3], origin), _rel(r1[3], origin),
			_rel(r1[0], origin), col, _dir(a0))
		_quad(st, _rel(r0[1], origin), _rel(r1[1], origin), _rel(r1[2], origin),
			_rel(r0[2], origin), col, _dir(-a0))
	# Бахрома: пять коротких полосок на конце.
	var base: Vector3 = points[points.size() - 1]
	var wid: float = widths[widths.size() - 1]
	var fingers := 5
	for f in fingers:
		var fx := (float(f) / float(fingers - 1) - 0.5) * wid * 0.9
		var length := 0.055 - 0.012 * absf(float(f) - float(fingers - 1) * 0.5)
		var x0 := side_x + fx - wid / (fingers * 2.2)
		var x1 := side_x + fx + wid / (fingers * 2.2)
		var z0 := base.z - 0.004
		var y0 := base.y
		var y1 := base.y - length
		_quad(st, _rel(Vector3(x0, y0, z0), origin), _rel(Vector3(x1, y0, z0), origin),
			_rel(Vector3(x1, y1, z0 - 0.012), origin),
			_rel(Vector3(x0, y1, z0 - 0.012), origin),
			DARK, _dir(Vector3(0.0, 0.0, 1.0)))


# --- Координаты: локальные -> модельные -------------------------------------

## Локальные оси шарфа (x — вправо, y — вверх, z — назад) в оси модели
## (+X — перёд, +Y — вверх, +Z — вправо).
func _model(p: Vector3) -> Vector3:
	return Vector3(-p.z + CENTER.x, p.y + CENTER.y, p.x + CENTER.z)


## То же для направления.
func _dir(d: Vector3) -> Vector3:
	return Vector3(-d.z, d.y, d.x)


## Точка для концов: модельные координаты минус точка вращения.
func _rel(p: Vector3, origin: Vector3) -> Vector3:
	return _model(p) - origin


# --- Треугольники -----------------------------------------------------------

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


func _cloth() -> StandardMaterial3D:
	if cloth == null:
		cloth = StandardMaterial3D.new()
		cloth.vertex_color_use_as_albedo = true
		cloth.vertex_color_is_srgb = true
		cloth.roughness = 0.6
		cloth.emission_enabled = true
		cloth.emission = Color(0.95, 0.78, 0.18)
		cloth.emission_energy_multiplier = 0.12
		cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	return cloth
