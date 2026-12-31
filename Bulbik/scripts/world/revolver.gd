extends Node3D
## Начало координат в рукояти, ствол вдоль -Z. Барабан и курок независимы.
const P=preload("res://scripts/world/props.gd")
const STEEL="46536a"
const BLUE="20223b"
const BRASS="ebb557"
const EDGE="a5b6c4"
var cylinder
var hammer
var muzzle
var flash
var light
var rounds=[]

func tube(parent,at,width,length,color):
	var n=P.part(parent,"cyl",at,Vector3(width,length,width),color)
	n.rotation.x=PI/2
	return n

func _ready():
	var handle=P.node(self)
	handle.rotation.x=-.31
	P.part(handle,"box",Vector3.ZERO,Vector3(.118,.337,.151),BLUE)
	P.part(handle,"ball",Vector3(0,-.132,.012),Vector3(.134,.13,.185),"753632")
	for s in [-1,1]:
		P.part(handle,"ball",Vector3(s*.052,-.028,.003),Vector3(.052,.31,.161),"983d27")
		P.part(handle,"ball",Vector3(s*.079,-.018,.004),Vector3(.018,.033,.033),BRASS)
	P.part(handle,"box",Vector3(0,-.163,.011),Vector3(.147,.037,.19),BRASS)
	P.part(self,"ring",Vector3(0,.057,-.157),Vector3(.18,.31,.235),BRASS).rotation.z=PI/2
	P.part(self,"box",Vector3(0,.083,-.143),Vector3(.032,.084,.023),STEEL).rotation.x=.26
	P.part(self,"box",Vector3(0,.21,-.052),Vector3(.163,.196,.187),STEEL)
	P.part(self,"box",Vector3(0,.118,-.208),Vector3(.122,.054,.306),BRASS)
	P.part(self,"box",Vector3(0,.323,-.21),Vector3(.146,.052,.428),STEEL)
	P.part(self,"box",Vector3(0,.307,-.59),Vector3(.106,.046,.466),EDGE)
	P.part(self,"box",Vector3(0,.217,-.362),Vector3(.158,.206,.069),STEEL)
	P.part(self,"box",Vector3(0,.355,-.739),Vector3(.033,.057,.074),BRASS)
	P.part(self,"box",Vector3(0,.357,-.064),Vector3(.064,.048,.058),BLUE)
	hammer=P.node(self,Vector3(0,.235,.013))
	P.part(hammer,"box",Vector3(0,.043,.052),Vector3(.055,.134,.052),BRASS).rotation.x=.77
	for j in 4:
		P.part(hammer,"box",Vector3(0,.089,.068+.014*j),Vector3(.065,.013,.008),EDGE)
	tube(self,Vector3(0,.257,-.604),.124,.465,STEEL)
	tube(self,Vector3(0,.18,-.548),.066,.342,BLUE)
	for z in [-.41,-.752,-.811]:
		tube(self,Vector3(0,.257,z),.139,.024,BRASS)
	tube(self,Vector3(0,.257,-.837),.10,.006,EDGE)
	tube(self,Vector3(0,.257,-.842),.075,.006,"08091a")
	cylinder=P.node(self,Vector3(0,.215,-.229))
	tube(cylinder,Vector3.ZERO,.246,.211,BLUE)
	for side in [-1,1]:
		tube(cylinder,Vector3(0,0,side*.105),.25,.016,BRASS)
		tube(cylinder,Vector3(0,0,side*.116),.074,.019,EDGE)
	for j in 6:
		var n=P.node(cylinder)
		n.rotation.z=j*TAU/6
		tube(n,Vector3(0,.102,0),.060,.164,EDGE)
		tube(n,Vector3(0,.081,-.115),.061,.013,"110e24")
		rounds.append(tube(n,Vector3(0,.081,-.123),.046,.01,"f3974c"))
	muzzle=P.node(self,Vector3(0,.257,-.85))
	flash=P.node(muzzle)
	for i in 9:
		var ray=P.node(flash)
		ray.rotation.z=i*TAU/9
		var spark=P.part(ray,"cone",Vector3(0,.109,-.15),Vector3(.13,.53,.13),"ffae29",true)
		spark.rotation.x=-.85
	P.part(flash,"ball",Vector3(0,0,-.16),Vector3(.34,.34,.64),"fffad3",true)
	light=OmniLight3D.new()
	light.light_color=Color("ffbc4c")
	light.omni_range=5
	light.light_energy=4.5
	flash.add_child(light)
	flash.hide()

func spin(t):
	var u=clampf((t-.92)/1.32,0,1)
	cylinder.rotation.z=TAU*4*(1-pow(1-u,2.3))
	cylinder.position.x=(smoothstep(.62,.96,t)-smoothstep(2.12,2.38,t))*.242
	hammer.rotation.x=.86*(smoothstep(2.24,2.64,t)-smoothstep(2.94,3.0,t))
