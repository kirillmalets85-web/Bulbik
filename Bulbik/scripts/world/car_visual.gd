class_name CarVisual
extends Node3D
const TIRE := Color(0.043, 0.043, 0.055)
const RIM := Color("34455a")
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
	_build_coach(body,glow)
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


# Кузов и остекление собраны из поперечных колец со скруглениями.
# У фургона и легковушки общие оптика, молдинги, диски и двухцветная окраска.
func _build_coach(st,glow):
	var w=1.0 if van else .935
	var length=2.31 if van else 2.09
	var glass=Color("29536a")
	var cream=Color("fff1d1")
	var lo=.98 if van else .94
	var front=-1.98 if van else -1.17
	var back=2.18 if van else 1.44
	var roof=2.13 if van else 1.57
	var ring=[]
	for row in [[.24,w-.1,length-.11,.24,paint.darkened(.44)],[.37,w,length-.03,.26,paint.darkened(.21)],[.72,w+.014,length,.3,paint],[lo-.05,w-.025,length-.06,.34,paint],[lo,w-.07,length-.17,.29,paint.lightened(.08)]]:
		var next=_loop(row[0],row[1],-row[2],row[2],row[3])
		if not ring.is_empty(): _band(st,ring,next,row[4])
		ring=next
	_cap(st,ring,paint)
	ring=_loop(lo+.002,w-.055,front,back,.22)
	var top=_loop(roof,w-.18,front+(.28 if van else .62),back-(.1 if van else .49),.19)
	for i in ring.size():
		var j=(i+1)%ring.size()
		var a=ring[i]
		var b=ring[j]
		var c=top[j]
		var d=top[i]
		var col=glass if i%5==4 else cream
		var norm=Vector3(a.x,0,a.z).normalized()
		_quad(st,a,b,b.lerp(c,.78),a.lerp(d,.78),col,norm)
		_quad(st,a.lerp(d,.78),b.lerp(c,.78),c,d,col.lightened(.13),norm)
		if i%5==4 and absf(a.x-b.x)<.01:
			for u in ([.3,.65] if van else [.51]):
				_quad(st,a.lerp(b,u-.022),a.lerp(b,u+.022),d.lerp(c,u+.022),d.lerp(c,u-.022),TRIM,Vector3(signf(a.x),0,0))
	var lip=_loop(roof+.045,w-.135,top[14].z-.055,top[4].z+.055,.24)
	var crown=_loop(roof+.125,w-.24,top[14].z+.04,top[4].z-.04,.24)
	_band(st,top,lip,cream)
	_band(st,lip,crown,cream)
	_cap(st,crown,cream)
	for side in [-1,1]:
		_box(st,Vector3(0,.4,side*length),Vector3(w*1.93,.135,.145),CHROME)
		_box(st,Vector3(0,.434,side*(length+.08)),Vector3(.55,.16,.02),PLATE)
		var x=w*side
		_box(st,Vector3(x,.62,0),Vector3(.043,.037,3.37),cream)
		_box(st,Vector3(x,.825,-.14),Vector3(.03,.04,.21),CHROME)
		_box(st,Vector3(x,.825,.88),Vector3(.03,.04,.21),CHROME)
		_box(st,Vector3(x,1.05,front+.31),Vector3(.24,.084,.13),TRIM)
		_box(st,Vector3(x*1.12,1.075,front+.31),Vector3(.18,.14,.22),paint)
		_cyl(st,Vector3(x*.69,.707,-length+.01),.185,.11,"z",CHROME,18)
		_cyl(glow,Vector3(x*.69,.707,-length-.049),.148,.015,"z",LIGHT_W,18)
		_cyl(glow,Vector3(x*.69,.725,length),.13,.067,"z",LIGHT_R,14)
		_cyl(glow,Vector3(x*.69,.562,length),.047,.079,"z",AMBER,12)
	_box(st,Vector3(0,.663,-length-.005),Vector3(.83,.226,.026),TRIM)
	for y in [.61,.67,.73]:
		_box(st,Vector3(0,y,-length-.026),Vector3(.81,.018,.021),CHROME)
	_cyl(st,Vector3(0,.67,-length-.04),.092,.035,"z",Color("ffb423"),12)
	if van:
		for z in [-.65,.7]:
			_box(st,Vector3(0,roof+.18,z),Vector3(1.69,.06,.09),TRIM)

func _loop(y,w,front,back,r):
	var pts=[]
	for i in 4:
		for j in 5:
			var a=i*PI*.5+j*PI/8
			pts.append(Vector3((w-r)*(1 if i in [0,3] else -1)+r*cos(a),y,(back-r if i<2 else front+r)+r*sin(a)))
	return pts

func _band(st,a,b,col):
	for i in a.size():
		var j=(i+1)%a.size()
		_quad(st,a[i],a[j],b[j],b[i],col,Vector3(a[i].x,0,a[i].z))

func _cap(st,a,col):
	for i in a.size():
		_tri(st,a[i],a[(i+1)%a.size()],Vector3(0,a[i].y,0),col,Vector3.UP)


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
	_vertex(st, c, col, n)
	_vertex(st, b, col, n)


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
		_cyl(st, Vector3.ZERO, 0.43, 0.68, "x", CHROME, 16)
		for i in 6:
			var a=i*PI/3
			_cyl(st,Vector3(0,sin(a)*.53,cos(a)*.53),.068,.66,"x",CHROME,6)
		wheel_mesh = st.commit()
	return wheel_mesh
