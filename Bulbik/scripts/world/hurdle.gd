extends Node3D
## Общая линия отталкивания и препятствия для улицы и склона.
const P=preload("res://scripts/world/props.gd")
const TITLES=["УТИНЫЙ ПЕРЕХОД","СОСИСКА СУДЬБЫ","ЗУБЫ ТЁЩИ","БУМАЖНЫЙ КРИЗИС"]
var kind
var span
var moving=[]
var cleared=false
var origin_x=0.0
var sweep=0.0
var phase=0.0

func build(id,width,drift=0.0):
	kind=id%4
	span=width
	sweep=drift
	origin_x=position.x
	phase=-position.z*.4
	var num=roundi(width/1.45)
	P.part(self,"box",Vector3(0,.16,0),Vector3(width,.29,.48),"ae2444")
	for j in num:
		var x=width*((j+.5)/num-.5)
		P.part(self,"box",Vector3(x,.16,.25),Vector3(.53,.22,.025),"ffe0a1",true).rotation.z=.42
		var pivot=P.node(self,Vector3(x,.28,0))
		match kind:
			0:
				moving.append(pivot)
				P.part(pivot,"ball",Vector3(0,.31,0),Vector3(1.19,.68,.77),"ffb720")
				P.part(pivot,"ball",Vector3(.22,.66,.04),Vector3(.704,.69,.681),"ffcf1c")
				P.part(pivot,"ball",Vector3(.33,.61,.38),Vector3(.48,.163,.31),"f4561e")
				for side in [-1,1]:
					P.part(pivot,"ball",Vector3(.235+.149*side,.747,.336),Vector3.ONE*.094,"221632")
					P.part(pivot,"ball",Vector3(-.22,.345,.30*side),Vector3(.56,.31,.22),"ffe659").rotation.z=-.24
			1:
				P.part(pivot,"ball",Vector3(0,.29,0),Vector3(1.68,.72,.64),"db5039")
				P.part(pivot,"ball",Vector3(0,.22,.17),Vector3(1.65,.53,.54),"ffac47")
				for s in [-1,1]:
					P.part(pivot,"box",Vector3(s*.34,.65,0),Vector3(.75,.071,.085),"fff144").rotation.y=.36*s
			2:
				var jaw=P.node(pivot,Vector3(0,.60,-.19))
				moving.append(jaw)
				for top in [false,true]:
					var n=jaw if top else pivot
					P.part(n,"ball",Vector3(0,.1,.19 if top else 0),Vector3(1.31,.31,.73),"f04369")
					for k in 5:
						P.part(n,"box",Vector3((k-2)*.214,-.065 if top else .277,(.42 if top else .25)-absf(k-2)*.054),Vector3(.20,.23,.20),"fff7db")
			3:
				for s in [-1,1]:
					var roll=P.node(pivot,Vector3(.33*s,.4,0))
					moving.append(roll)
					P.part(roll,"cyl",Vector3.ZERO,Vector3(.78,.641,.78),"fff6eb").rotation.z=PI/2
					P.part(roll,"cyl",Vector3.ZERO,Vector3(.28,.652,.28),"915646").rotation.z=PI/2
					P.part(roll,"box",Vector3(0,.26,.33),Vector3(.59,.54,.034),"fffffa").rotation.x=-.36
		P.part(self,"box",Vector3(x,.036,1.18),Vector3(width/num*.84,.017,.21),"ffb92b",true)
	P.batch(self)

func animate(t):
	var a=t*4+phase
	position.x=origin_x+sweep*sin(t*1.95+phase)
	for i in moving.size():
		var n=moving[i]
		match kind:
			0: n.rotation.z=.18*sin(a+i*.8)
			2: n.rotation.x=-.44-.43*sin(a*1.55+i)
			3: n.rotation.x=a+i
