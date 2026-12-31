extends Node3D
const P=preload("res://scripts/world/props.gd")
const FLAGS=["f3384a","2195a8","f7921e","8647b3","225b9e"]
const SKY=["ffe0c1","bcf1ff","ffe9a3","ffc1c8","acc7ff"]
const NAMES=["ПЕРВЫЙ ПОШЁЛ","ЛЕДОВЫЙ КАТОК","ДАЧНЫЙ СЕКТОР","РОЗОВЫЙ ШТОРМ","ПОЛЯРНАЯ НОЧЬ","ФИНИШ"]
const CHUNK=90
var sections=[]
var gates=[]
var index=-1

func build(length):
	var base=P.node(self)
	P.part(base,"box",Vector3(0,-.35,-length*.5),Vector3(170,.66,length+380),"eef9ff")
	for i in 6:
		var gate=P.node(self,Vector3(0,0,-i*540))
		gates.append(gate)
		var col=FLAGS[i%5]
		for s in [-1,1]:
			P.part(gate,"cyl",Vector3(s*6.24,3.03,0),Vector3(.33,6.1,.33),"243258")
			for h in 6:
				P.part(gate,"cyl",Vector3(s*6.24,.35+h,0),Vector3(.37,.45,.37),col)
		P.part(gate,"box",Vector3(0,5.83,0),Vector3(13.4,1.32,.4),col)
		P.part(gate,"box",Vector3(0,6.55,0),Vector3(13.47,.19,.53),"ffffff")
		P.sign3(gate,Vector3(0,5.84,.24),NAMES[i],"fff7b6",.014)
		P.batch(gate)
	# В каждом районе видны только ближайшие секции.
	for i in 5:
		var chunk=P.node(self)
		chunk.hide()
		sections.append(chunk)
		var col=FLAGS[i]
		var ice=["b7d5f2","8acfdf","cbdcf0","e7c6ed","9cacdc"][i]
		P.part(chunk,"box",Vector3(0,-.1,-45),Vector3(13.1,.21,90),ice)
		for side in [-1,1]:
			for x in [1.87,3.82,5.74]:
				P.part(chunk,"box",Vector3(side*x,.011,-45),Vector3(.048,.009,90),"effbff")
			for j in 12:
				var z=-3.75-j*7.5
				var x=side*6.67
				P.part(chunk,"box",Vector3(x,.25,z),Vector3(.46,.7,7.5),col if j%2 else "fff7d7")
				P.part(chunk,"box",Vector3(x,.64,z),Vector3(.52,.14,7.5),"ffffff")
				var tree=Vector3(side*randf_range(9,15),0,z)
				var h=randf_range(3.9,8.0)
				if i==1 or i==4 and j%3==0:
					for k in 3:
						var shard=P.part(chunk,"cone",tree+Vector3(k-1,h*.5,0),Vector3(1.8,h+k,1.85),"74c9ec" if k%2 else "cbf7ff")
						shard.rotation.z=(k-1)*.26
				elif i==2 and j%3==0:
					tree.x=13*side
					P.part(chunk,"box",tree+Vector3.UP*1.54,Vector3(5,3.12,5),"994741")
					P.part(chunk,"cone",tree+Vector3.UP*4.36,Vector3(8.5,3.5,8.5),"fffdf3")
					for k in [-1,1]:
						P.part(chunk,"box",tree+Vector3(-2.51*side,1.72,k*1.12),Vector3(.07,1.38,1.17),"ffcf61",true)
				else:
					P.part(chunk,"cyl",tree+Vector3.UP,Vector3(.63,2.5,.63),"593747")
					for k in 3:
						var w=h*(.63-k*.12)
						P.part(chunk,"cone",tree+Vector3.UP*h*(.37+k*.21),Vector3(w,h*.5,w),"226267" if i!=3 else "885080")
						P.part(chunk,"cone",tree+Vector3.UP*h*(.43+k*.21),Vector3(w*.94,h*.48,w*.94),"fffaff")
				if j%2==1:
					var cliff=Vector3(side*randf_range(28,35),0,z)
					var peak=randf_range(14,28)
					P.part(chunk,"cone",cliff,Vector3(30,peak*2,30),"7587b0")
					P.part(chunk,"cone",cliff+Vector3.UP*peak*.81,Vector3(11,peak*.74,11),"edf4ff")
				for k in 3:
					P.part(chunk,"ball",Vector3(side*(7.58+.21*k),.04,z+k*2.2),Vector3(2.55,1.53,2.92),"e9f5ff")
				if j%3==0:
					P.part(chunk,"cyl",Vector3(x,1.7,z),Vector3(.13,3.4,.13),"4c465d")
					P.part(chunk,"box",Vector3(x-side*.56,3.05,z),Vector3(1.22,.71,.11),col)
					P.part(chunk,"ball",Vector3(x,3.52,z),Vector3.ONE*.32,"ffdb48",true)
		P.batch(chunk)
	# Четыре повторения секции используют общие меши.
	for i in 5:
		for j in 3:
			var copy=sections[i].duplicate()
			add_child(copy)
			sections.append(copy)

func follow(g):
	var idx=floori(g.pos.y/CHUNK)
	if idx!=index:
		index=idx
		for n in sections: n.hide()
		for k in range(idx-1,idx+3):
			var area=clampi(floori(k/6.0),0,4)
			var n=sections[area+posmod(k,4)*5]
			n.show()
			n.position.z=-CHUNK*k
		for gate in gates: gate.visible=absf(gate.position.z+g.pos.y)<235
	var i=g.stage-1
	var tint=Color(SKY[maxi(i-1,0)]).lerp(Color(SKY[i]),smoothstep(0,52,g.pos.y-i*540))
	g.cam.environment.background_color=tint
	g.cam.environment.fog_light_color=tint
	g.cam.environment.fog_density=.014
	g.get_node("Sun").light_color=tint
	g.get_node("Sun").light_energy=.34
	g.cam.environment.ambient_light_energy=.39
	g.cam.environment.ambient_light_color=Color("c4d6f8")

