extends Node3D
## Четыре квартала до старой площади. Последние 56 м сохраняют оригинальную сцену приёмки.
const P=preload("res://scripts/world/props.gd")
const TITLES=[["ХЛЕБ ДА СОЛЬ","СДАЁТСЯ ДИВАН"],["РЫНОК «ДНО»","СВЕЖАЯ СЕЛЁДКА"],["ЛЫЖИ НАПРОКАТ","СБОРНАЯ ДВОРА"],["КАРАОКЕ","БАНЯ № 5"]]
const COLORS=["b84347","158b84","385690","ab3b67"]
var blocks=[]

func build(g):
	for n in g.world.get_children():
		if n is MultiMeshInstance3D or n.name in ["door"] or n.name.begins_with("pane") or n.name.begins_with("edge") or n.name.begins_with("lamp") or n.name.begins_with("car"):
			n.position.z-=244
	for i in 8: g.obj["npc"+str(i)].position.z=-g.NPC[i]
	for j in 4: block(j)
	var pavement=MeshInstance3D.new()
	pavement.mesh=PlaneMesh.new()
	pavement.mesh.size=Vector2(12,254)
	var mat=StandardMaterial3D.new()
	mat.albedo_texture=preload("res://data/t0.png")
	mat.uv1_scale=Vector3(2,38.86,1)
	pavement.material_override=mat
	add_child(pavement)
	pavement.position=Vector3(0,-.003,-114.5)
	P.part(self,"box",Vector3(0,-.19,-117),Vector3(145,.28,280),"eff3ff")
	for j in range(2,4):
		var d=g.STOPS[j]
		var cross=P.node(self,Vector3(0,0,-d))
		P.part(cross,"box",Vector3(0,.005,0),Vector3(62,.024,6.24),"686580")
		for i in 7:
			P.part(cross,"box",Vector3(0,.024,(i-3)*.92),Vector3(5.12,.018,.54),"fff4ce")
		for s in [-1,1]:
			for z in [-3.82,3.82]:
				P.part(cross,"box",Vector3(s*4.47,.84,z),Vector3(3.81,.16,.13),"e64744")
				for k in 6:
					P.part(cross,"box",Vector3(s*(2.62+k*.66),.43,z),Vector3(.10,.86,.11),"2d3952")
			var post=Vector3(s*2.97,2.6,4.1)
			P.part(cross,"cyl",post-Vector3.UP*1.41,Vector3(.13,2.35,.13),"33445e")
			P.part(cross,"box",post,Vector3(.71,1.81,.31),"25263b")
			P.part(cross,"box",post+Vector3.UP*.91,Vector3(.77,.14,.42),"ffffff")
			g.add_lights(post+Vector3(0,.36, .18)+cross.position)
		for i in 4:
			var car=CarVisual.new()
			car.paint=Color(g.CARS[(j+i)%8])
			car.speed=12.0
			add_child(car)
			car.rotation.y=-PI/2 if i<2 else PI/2
			car.position.z=-d+(-1.56 if i<2 else 1.56)
			g.obj["car"+str(4*j+i)]=car
		P.batch(cross)

func block(id):
	var n=P.node(self,Vector3(0,0,-61*id))
	blocks.append(n)
	var col=COLORS[id]
	for side in [-1,1]:
		for j in 4:
			var x=side*14.53
			var z=-8.2-j*14.55
			var h=6.9+2.63*((j+side+4+id)%4)
			var base=Vector3(x,0,z)
			var paint=["9d6867","637da1","679487","c88358","787192"][(j+id+side+5)%5]
			P.part(n,"box",base+Vector3.UP*h*.5,Vector3(9,h,13.72),paint)
			for y in [3.37,h]:
				P.part(n,"box",base+Vector3.UP*y,Vector3(9.51,.36,14.16),"f1fbff")
			for k in 5:
				for floor_id in floori(h/2.7):
					var at=base+Vector3(-4.54*side,1.68+floor_id*2.65,(k-2)*2.57)
					P.part(n,"box",at,Vector3(.14,1.8,1.67),"414457")
					P.part(n,"box",at-Vector3.RIGHT*.075*side,Vector3(.06,1.6,1.44),"ffc972" if (k+j+floor_id+id)%3 else "928faf",true)
					P.part(n,"box",at-Vector3.RIGHT*.11*side,Vector3(.064,1.7,.081),"664349")
					P.part(n,"box",at-Vector3(.13*side,.9,0),Vector3(.5,.15,1.88),"f3f9ff")
			if j%2==id%2:
				var sign=base+Vector3(-4.97*side,3.28,0)
				P.part(n,"box",sign,Vector3(.34,1.13,9.5),col)
				P.sign3(n,sign-Vector3.RIGHT*.19*side,TITLES[id][int(side>0)],"ffec9f",.011).rotation.y=-side*PI/2
				for k in 13:
					P.part(n,"box",sign+Vector3(-side*.54,-.7,(k-6)*.72),Vector3(1.51,.14,.72),"ffefd6" if k%2 else col).rotation.z=.26*side
			var tree=Vector3(side*7.53,0,z+3.6)
			P.part(n,"cyl",tree+Vector3.UP,Vector3(.48,2,.48),"733e38")
			for k in 3:
				for snow in 2:
					var w=2.6-k*.53-snow*.18
					P.part(n,"cone",tree+Vector3.UP*(1.7+k*.91+snow*.24),Vector3(w,2.57,w),"e8f8ff" if snow else "246357")
			for k in 5:
				P.part(n,"ball",Vector3(side*6.8,.04,z+k*2.4-4.8),Vector3(1.74,.72,2.56),"f8faff")
			if id==1:
				var stall=Vector3(side*7.82,0,z-1)
				P.part(n,"box",stall+Vector3.UP*.52,Vector3(2.32,1.04,4.57),"aa5737")
				for k in 7:
					P.part(n,"box",stall+Vector3(0,2.28,(k-3)*.69),Vector3(2.85,.14,.69),col if k%2 else "fff3d7").rotation.z=side*.26
					P.part(n,"ball",stall+Vector3(0,1.17,(k-3)*.52),Vector3(.8,.4,.43),"9ac936" if k%2 else "e34b33")
				for s in [-1,1]: P.part(n,"cyl",stall+Vector3(0,1.38,s*2),Vector3(.09,2,.09),"75453b")
		for j in 3:
			var at=Vector3(6.3*side,0,-9-j*21)
			P.part(n,"cyl",at+Vector3.UP*2.6,Vector3(.113,5.2,.113),"31415a")
			P.part(n,"ball",at+Vector3.UP*5.3,Vector3.ONE*.51,"ffdb79",true)
	for j in 3:
		for k in range(-7,8):
			var pt=Vector3(.9*k,4.55+.015*k*k,-9-j*21)
			P.part(n,"box",pt,Vector3(.94,.036,.036),"272343").rotation.z=.033*k
			P.part(n,"ball",pt-Vector3.UP*.114,Vector3(.18,.24,.18),["ef4e46","ffbf39","28d9cb"][(k+9+j)%3],true)
	P.batch(n)

func follow(distance):
	for i in 4: blocks[i].visible=distance>i*61-90 and distance<(i+1)*61+12
