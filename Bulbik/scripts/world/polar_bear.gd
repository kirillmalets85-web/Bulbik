extends Node3D
## Местные оси совпадают с Бульбиком. Нос направлен вдоль -Z.
const P=preload("res://scripts/world/props.gd")
const FUR="fffaf0"
const SHADE="dce8f3"
const INK="202638"
var back
var head
var legs=[]
var eyes=[]
var tail
var seat
var shadow

# Эллиптические сечения вдоль спины: z, высота центра, ширина и высота (радиусы).
func coat(parent,sections):
	var surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides=24
	for i in sections.size():
		var s=sections[i]
		for j in sides:
			var a=TAU*j/sides
			var light=smoothstep(-.97,.26,sin(a))
			surface.set_color(Color(SHADE).lerp(Color(FUR),light))
			surface.add_vertex(Vector3(cos(a)*s[2],s[1]+sin(a)*s[3],s[0]))
			if i==0: continue
			var x=(i-1)*sides+j
			var y=(i-1)*sides+(j+1)%sides
			for index in [x,x+sides,y,y,x+sides,y+sides]: surface.add_index(index)
	surface.generate_normals()
	var skin=MeshInstance3D.new()
	skin.mesh=surface.commit()
	var material=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.vertex_color_is_srgb=true
	material.roughness=.91
	skin.material_override=material
	parent.add_child(skin)

func _ready():
	back=P.node(self,Vector3.UP*1.12)
	coat(back,[[-1.57,.32,.01,.01],[-1.33,.26,.42,.45],[-1.03,.14,.54,.62],
		[-.76,.065,.63,.72],[-.47,-.01,.655,.70],[.04,-.06,.62,.675],
		[.47,-.06,.65,.69],[.81,-.03,.62,.645],[1.08,-.075,.47,.52],
		[1.24,-.08,.31,.37],[1.32,-.08,.01,.01]])
	tail=P.part(back,"ball",Vector3(0,.01,1.31),Vector3(.26,.27,.33),FUR)
	head=P.node(back,Vector3(0,.37,-1.28))
	coat(head,[[-.93,-.10,.015,.015],[-.86,-.09,.22,.155],[-.68,-.06,.305,.23],
		[-.54,.005,.396,.34],[-.34,.045,.505,.44],[-.13,.04,.51,.465],
		[.08,.02,.445,.39],[.28,-.01,.25,.28],[.36,0,.01,.01]])
	P.part(head,"ball",Vector3(0,-.025,-.901),Vector3(.35,.212,.184),INK)
	P.part(head,"ball",Vector3(-.047,.025,-.975),Vector3(.093,.04,.025),"8993a6")
	P.part(head,"ball",Vector3(0,-.238,-.729),Vector3(.325,.082,.298),INK)
	P.part(head,"ball",Vector3(0,-.276,-.782),Vector3(.143,.06,.19),"ec7780")
	for s in [-1,1]:
		var ear=P.node(head,Vector3(.345*s,.398,-.105))
		ear.rotation.z=-s*.35
		P.part(ear,"ball",Vector3.ZERO,Vector3(.27,.288,.16),FUR)
		P.part(ear,"ball",Vector3(0,.009,-.052),Vector3(.17,.19,.08),"8f817e")
		var eye=P.node(head,Vector3(.27*s,.12,-.598))
		eyes.append(eye)
		P.part(eye,"ball",Vector3.ZERO,Vector3(.106,.126,.098),INK)
		P.part(eye,"ball",Vector3(-.014,.023,-.044),Vector3.ONE*.033,"ffffff",true)
		P.part(head,"ball",Vector3(.28*s,.227,-.532),Vector3(.16,.038,.066),"665859").rotation.z=.24*s
		for j in 3:
			P.part(head,"ball",Vector3(s*(.139+.044*j),-.133+.035*(j%2),-.842+.027*j),Vector3.ONE*.025,"8f817e")
	# Красный вальтрап с золотым кантом и нагрудная упряжь.
	seat=P.node(back,Vector3(0,.60,.13))
	P.part(seat,"ball",Vector3.ZERO,Vector3(1.23,.23,1.13),"913349")
	P.part(seat,"ball",Vector3.UP*.068,Vector3(.92,.19,.86),"543449")
	for s in [-1,1]:
		var pad=P.node(seat,Vector3(.538*s,-.21,0))
		pad.rotation.z=-s*.82
		P.part(pad,"box",Vector3.ZERO,Vector3(.62,.104,1.03),"ecb04a")
		P.part(pad,"box",Vector3.UP*.026,Vector3(.55,.102,.948),"b52a3f")
		P.part(pad,"box",Vector3.UP*.094,Vector3(.62,.046,.143),"573340")
		P.part(pad,"cyl",Vector3(.16*s,.124,0),Vector3(.19,.066,.19),"ffc34a")
		P.part(back,"ball",Vector3(.519*s,.09,-1),Vector3(.114,1.12,.175),"b42c3e").rotation.x=-.5
		P.part(back,"ball",Vector3(.566*s,.049,-.97),Vector3(.11,.20,.205),"ffc549")
	for front in [true,false]:
		for s in [-1,1]:
			var hip=P.node(self,Vector3(.407*s,1.12,-.795 if front else .76))
			var knee=P.node(hip,Vector3.DOWN*.53)
			var foot=P.node(knee,Vector3.DOWN*.47)
			P.part(hip,"ball",Vector3(0,-.135,0),Vector3(.53,.99,.66 if front else .78),FUR)
			P.part(knee,"ball",Vector3(0,-.14,.018),Vector3(.391,.72,.429),SHADE)
			P.part(foot,"ball",Vector3(0,.03,-.109),Vector3(.425,.291,.581),FUR)
			P.part(foot,"ball",Vector3(0,-.068,-.129),Vector3(.335,.108,.402),"535263")
			for j in range(-1,2):
				P.part(foot,"ball",Vector3(j*.108,-.018,-.371+abs(j)*.031),Vector3(.05,.07,.124),INK)
			legs.append([hip,knee,foot,front,s])
	shadow=P.part(get_parent(),"ball",Vector3.ZERO,Vector3(1.72,.018,3.26),"859db9")

func gallop(phase,air,lean,hit,clock):
	var bob=sin(phase)*.105
	back.position.y=1.145+bob*(1-air)-hit*.12
	back.rotation=Vector3(.105*cos(phase)+air*.13,0,-lean*.085)
	head.rotation=Vector3(-.10*cos(phase)-hit*.25,sin(phase*.5)*.05-lean*.13,-.08*lean)
	for eye in eyes: eye.scale.y=.11 if fmod(clock,3.75)<.104 else 1.0
	tail.rotation.x=cos(phase)*.45
	tail.position.x=.085*sin(phase)
	for leg in legs:
		var front=leg[3]
		var t=phase+(.0 if front else 2.65)+leg[4]*.46
		var lift=maxf(0,sin(t))
		var dir=1 if front else -1
		var swing=.73*cos(t)+dir*(.22+lift*.17)
		leg[0].position.y=back.position.y+(.074 if front else -.074)*cos(phase)
		leg[0].rotation.x=lerpf(swing,dir*.94,air)
		leg[1].rotation.x=-dir*lerpf(.32+.82*lift,1.19,air)
		leg[2].rotation.x=-leg[0].rotation.x-leg[1].rotation.x+.42*lift
		# Подошва касается склона в опорной фазе шага.
		var height=to_local(leg[2].global_position).y
		leg[0].position.y+=maxf(.12-height, (.12-height)*maxf(0,-sin(t))*(1-air))
	shadow.position=Vector3(position.x,.026,position.z)
	shadow.rotation.y=rotation.y
	shadow.scale.x=1.72-air*.54
