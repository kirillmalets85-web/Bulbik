extends Node3D
const P=preload("res://scripts/world/props.gd")
var holes=[]
var checks=[]
var sheet
var water=ShaderMaterial.new()
var waves=[]
var fish=[]
var pulse=0.0
var splash_at=Vector3.ZERO
var sink=Vector3.ZERO

func build(stage):
	if sheet: sheet.free()
	sheet=P.node(self)
	water.shader=preload("res://scripts/world/water.gdshader")
	holes.clear()
	waves.clear()
	checks.clear()
	fish.clear()
	var tokens=[]
	var lane=0.0
	var sign_x=[-1,1].pick_random()
	# Два смещённых пролома в ряду. Между ними всегда остаётся проход.
	for i in 12:
		var d=6.3+i*4.23
		if i in [4,8]:
			checks.append(Vector2(lane,d-2.1))
			for side in [-1,1]:
				P.part(sheet,"cyl",Vector3(side*7.14,1,-d+2.1),Vector3(.09,2,.09),"c43a21")
				P.part(sheet,"box",Vector3(side*6.86,1.87,-d+2.1),Vector3(.63,.36,.06),"febb30")
		var delta=sign_x*randf_range(1.8,2.4+.24*stage)
		lane=clampf(lane+delta,-3.2,3.2)
		if abs(lane)>2.4 or randf()<.7: sign_x=-sign_x
		var gap=1.97-.16*stage
		for side in [-1,1]:
			var r=randf_range(1.16,1.76)+.06*stage
			var x=lane+side*(r+gap)
			if abs(x)>6.7 or (stage==1 and i%3==0 and side==sign_x): continue
			var h=Vector3(x,d+randf_range(-.35,.35),r)
			holes.append(h)
			make_hole(h,holes.size())
		tokens.append(Vector2(lane,d))
	P.batch(sheet)
	return tokens

func make_hole(h,index):
	var c=Vector3(h.x,.074,-h.y)
	var r=h.z
	var pool=P.part(sheet,"cyl",c,Vector3(2*r,.038,2*r),"0e4968")
	pool.material_override=water
	P.part(sheet,"ring",c,Vector3(2.21*r,.77,2.21*r),"7ac4de")
	P.part(sheet,"ring",c+Vector3.UP*.017,Vector3(2.11*r,.54,2.11*r),"e1fafe")
	for k in 15:
		var a=k*TAU/15
		var out=Vector3(cos(a),0,sin(a))
		var shard=P.part(sheet,"box",c+out*(r+.06),Vector3(randf_range(.12,.33),randf_range(.06,.19),randf_range(.17,.45)),["c9f5ff","9bdbee","e3faff"][k%3])
		shard.rotation=Vector3(randf_range(-.36,.36),-a,.22)
		if k%4==0:
			var crack=P.part(sheet,"box",c+out*(r+.43)-Vector3.UP*.046,Vector3(.68,.009,.038),"68b7d5")
			crack.rotation.y=-a
	if index%3!=0: return
	var trout=P.node(sheet,c)
	P.part(trout,"ball",Vector3.ZERO,Vector3(.58,.24,.16),"ed7725")
	P.part(trout,"cone",Vector3(-.32,0,0),Vector3(.31,.24,.08),"ffb12b").rotation.z=-PI/2
	P.part(trout,"ball",Vector3(.15,.04,.061),Vector3.ONE*.07,"12263d")
	fish.append([trout,c])

func splash(pos):
	pulse=0.0
	sink=Vector3(pos.x,0,-pos.y)
	for h in holes:
		var center=Vector3(h.x,0,-h.y)
		if center.distance_to(sink)<=h.z+.05:
			sink=center
			break
	splash_at=Vector3(pos.x,.14,-pos.y).lerp(sink+Vector3.UP*.14,.55)
	for w in waves: w.queue_free()
	waves.clear()
	for i in 4:
		waves.append(P.part(sheet,"ring",splash_at,Vector3.ONE,"bafaff",true))
	for i in 2:
		var spray=CPUParticles3D.new()
		var drop=SphereMesh.new()
		drop.radial_segments=6
		drop.rings=3
		drop.radius=.054 if i else .092
		drop.height=drop.radius*(2 if i else 3.7)
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color("e2fbff" if i else "58d6ff")
		drop.material=mat
		spray.mesh=drop
		spray.amount=94
		spray.lifetime=1.16
		spray.one_shot=true
		spray.explosiveness=.92
		spray.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
		spray.emission_sphere_radius=.36
		spray.direction=Vector3.UP
		spray.spread=55
		spray.initial_velocity_min=2
		spray.initial_velocity_max=7.7 if i else 5.5
		spray.gravity=Vector3.DOWN*15
		spray.scale_amount_min=.28
		spray.scale_amount_max=1.35
		sheet.add_child(spray)
		spray.position=splash_at
		spray.finished.connect(spray.queue_free)
		spray.restart()

func update(t,dt):
	water.set_shader_parameter("clock",t)
	for i in fish.size():
		var u=clampf(fposmod(t+i*2.41,4.3)-2.7,0,1)
		var f=fish[i][0]
		f.visible=u>0 and u<1
		f.position=fish[i][1]+Vector3(u*1.3-.65,sin(u*PI)*1.05-.12,0)
		f.rotation.z=1.31*cos(u*PI)
	pulse+=dt
	for i in waves.size():
		var u=clampf(pulse-i*.17,0,1)
		waves[i].visible=u>0 and u<1
		waves[i].scale=Vector3(.5+u*3.1,.44*(1-u)+.01,.5+u*3.1)

func dunk(g,p):
	var t=g.age
	g.actor.position=g.actor.position.lerp(sink,smoothstep(0,.49,t))
	g.actor.position.y=.36*sin(PI*clampf(t*2.4,0,1))-1.4*smoothstep(.28,.83,t)+.74*sin(PI*smoothstep(.82,1.6,t))-1.3*smoothstep(1.4,1.92,t)
	g.actor.rotation.y=PI*smoothstep(0,.49,t)
	g.actor.rotation.z=.29*sin(13*t)
	p.fall_down=0
	p.arm_down_r=-23+48*sin(t*25)
	p.arm_down_l=-23-48*sin(t*25)
	p.cycle_leg=55
	p.cycle_speed=4
	p.head_nod=-18
	var zoom=smoothstep(0,.55,t)
	g.cam.fov-=zoom*14
	g.cam.look_at(Vector3(g.pos.x*.65,.54,-g.pos.y-5.42).lerp(sink+Vector3.UP*.32,zoom))

