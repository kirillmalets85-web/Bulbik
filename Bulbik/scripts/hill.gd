extends Node3D
const P=preload("res://scripts/world/props.gd")
const ANGLE=-.215
const GOAL=30
const PERFECT=45
var g
var tub
var targets=[]
var flights=[]
var objects=[]
var speed=10.0
var boost=0.0
var jump=0.0
var spin=0.0
var spray
var steer=0.0

func setup(game):
	g=game
	rotation.x=ANGLE
	var props=P.node(self)
	var length=g.finish
	P.part(props,"box",Vector3(0,-.35,-length*.5),Vector3(120,.66,length+80),"eef9ff")
	P.part(props,"box",Vector3(0,-.1,-length*.5),Vector3(13.1,.21,length+48),"b7d5f2")
	for side in [-1,1]:
		for x in [1.87,3.82,5.74]:
			P.part(props,"box",Vector3(side*x,.011,-length*.5),Vector3(.042,.009,length+32),"effbff")
		for i in 78:
			var z=9-i*7.5
			var x=side*6.67
			P.part(props,"box",Vector3(x,.25,z),Vector3(.46,.7,7.52),"ed4d4b" if i%2 else "fff7d7")
			P.part(props,"box",Vector3(x,.64,z),Vector3(.52,.14,7.55),"ffffff")
			var tree=Vector3(side*randf_range(9,15),0,z)
			var h=randf_range(3.9,8.0)
			P.part(props,"cyl",tree+Vector3.UP,Vector3(.63,2.5,.63),"593747")
			for j in 3:
				var w=h*(.63-j*.12)
				P.part(props,"cone",tree+Vector3.UP*h*(.37+j*.21),Vector3(w,h*.5,w),"226267")
				P.part(props,"cone",tree+Vector3.UP*h*(.43+j*.21),Vector3(w*.94,h*.48,w*.94),"fffaff")
			if i%2==1:
				P.part(props,"ball",Vector3(side*23,-1,z),Vector3(18,15,22),"92adc9")
				var cliff=Vector3(side*(25.0+8.0*sin(i)),0,z)
				var peak=17+9*sin(i*1.3)
				P.part(props,"cone",cliff,Vector3(24,peak*2,24),"7587b0")
				P.part(props,"cone",cliff+Vector3.UP*peak*.81,Vector3(10,peak*.68,10),"edf4ff")
			for j in 3:
				P.part(props,"ball",Vector3(side*(7.58+.21*j),.04,z+j*2.2),Vector3(2.55,1.53,2.92),"e9f5ff")
			if i%3==0:
				P.part(props,"cyl",Vector3(x,1.7,z),Vector3(.13,3.4,.13),"4c465d")
				P.part(props,"box",Vector3(x-side*.56,3.05,z),Vector3(1.22,.71,.11),"ffb021" if i%2 else "ee2957")
	for i in 4:
		var at=Vector3(0,0,-[6,180,360,540][i])
		for side in [-1,1]:
			P.part(props,"cyl",at+Vector3(side*6.23,2.1,0),Vector3(.42,4.2,.42),"15314d")
		P.part(props,"box",at+Vector3.UP*4.34,Vector3(13.25,1.1,.34),"bd213c")
		P.sign3(props,at+Vector3(0,4.34,.18),["КУБОК ТАЗА","ТОРМОЗА ОТКАЗАЛИ","МАМА, Я ЛЕЧУ!","ФИНИШ"][i],"ffe777",.013)
	for i in 45:
		var d=17+i*11.6
		var x=randf_range(-4.4,4.4)
		var n=1 if i%3==0 else 2 if i%3==1 else 3
		for j in n:
			var loc=Vector3(x+1.22*(j-(n-1)*.5),.04,-d-absf(j-1)*.33)
			var pivot=P.node(self,loc)
			var fan=P.fan(pivot,Vector3.ZERO,1.41)
			fan.face_towards(pivot.to_global(Vector3.BACK))
			fan.snap_facing()
			targets.append([pivot,loc.x,i])
		if i%2==0:
			var kind="ramp" if i%4==0 else "barrel"
			var spot=Vector3(clampf(x*.72,-4,4) if kind=="ramp" else randf_range(-4.7,4.7),0,-d+5.1)
			var ob=P.node(self,spot)
			if kind=="ramp":
				P.part(ob,"box",Vector3(0,.19,0),Vector3(3,.16,2.9),"009eaf").rotation.x=.17
				for j in 3:
					for s in [-1,1]:
						P.part(ob,"box",Vector3(s*.43,.32+.13*j,1-j*.75),Vector3(1.09,.04,.22),"fff064",true).rotation=Vector3(.16,-s*.5,0)
			else:
				P.part(ob,"cyl",Vector3.UP*.63,Vector3(1.24,1.26,1.24),"cb2d3d")
				for y in [.18,.64,1.14]:
					P.part(ob,"cyl",Vector3.UP*y,Vector3(1.27,.14,1.27),"fff4c6")
			objects.append([ob,kind])
	P.batch(props)
	tub=P.node(self)
	P.part(tub,"cyl",Vector3.UP*.24,Vector3(1.39,.42,1.68),"ce302d")
	P.part(tub,"ring",Vector3.UP*.44,Vector3(1.7,1.4,2),"ffce30")
	P.part(tub,"cyl",Vector3.UP*.455,Vector3(1.34,.06,1.64),"762340")
	for side in [-1,1]:
		P.part(tub,"box",Vector3(.56*side,.093,0),Vector3(.14,.14,2.27),"394580")
	P.sign3(tub,Vector3(0,.33,.89),"ТАЗ  01","ffffff",.003)
	spray=CPUParticles3D.new()
	spray.amount=110
	spray.mesh=SphereMesh.new()
	spray.mesh.radial_segments=5
	spray.mesh.rings=3
	spray.lifetime=.45
	spray.direction=Vector3.BACK
	spray.spread=39
	spray.scale_amount_min=.025
	spray.scale_amount_max=.125
	spray.initial_velocity_min=1
	spray.initial_velocity_max=5
	spray.gravity=Vector3.UP*4.4
	tub.add_child(spray)
	spray.position=Vector3(0,.2,.7)
	tub.hide()

func update(dt,axis):
	boost-=dt
	spin=maxf(0,spin-dt)
	jump=maxf(0,jump-dt)
	var brake=g.brake or Input.is_physical_key_pressed(KEY_SPACE)
	speed=move_toward(speed,23 if boost>0 else 9 if brake else 12+g.pos.y*.012,dt*9)
	steer=lerpf(steer,axis.x,1-exp(-dt*8))
	g.pos.x=clampf(g.pos.x+(steer*10+sin(g.time*2.56)*g.buzz)*dt,-5.65,5.65)
	g.pos.y+=speed*dt
	g.stage=mini(3,1+int(g.pos.y/180))
	for row in objects:
		var ob=row[0]
		if not ob.visible: continue
		if abs(ob.position.z+g.pos.y)>.97: continue
		if row[1]=="ramp" and abs(ob.position.x-g.pos.x)<1.88:
			jump=.81
			boost=2.45
			g.sound("zoom")
			g.reward(3,false)
			g.ui.pop("ПОЛНЫЙ ТАЗ!")
			ob.hide()
		elif row[1]=="barrel" and jump<=0 and abs(ob.position.x-g.pos.x)<1.24:
			speed=6
			boost=0
			g.shake=.36
			g.drop_combo()
			g.sound("thud")
			spin=.61
			ob.hide()
			g.burst(to_global(ob.position+Vector3.UP),Color.TOMATO)
	for j in range(targets.size()-1,-1,-1):
		var entry=targets[j]
		var npc=entry[0]
		var d=-npc.position.z-g.pos.y
		npc.visible=d<94 and d>-7
		if not npc.visible: continue
		npc.position.x=clampf(entry[1]+sin(g.time*2+entry[2])*(g.stage-1)*.65,-5.89,5.89)
		if abs(d)<1.03 and abs(npc.position.x-g.pos.x)<(1.67 if boost>0 else 1.17):
			npc.position.y=jump*1.28
			g.count+=1
			g.reward(3 if boost>0 else 2)
			g.shake=.08
			g.sound("boing")
			flights.append([npc,Vector3(randf_range(-5,5),randf_range(6,10),-speed*.57)])
			targets.remove_at(j)
			npc.get_child(0).get_node("Shadow").hide()
			if g.count%5==0: g.ui.pop("СТРАЙК!  ×%d"%g.count)
	for j in range(flights.size()-1,-1,-1):
		var f=flights[j]
		f[1].y-=dt*17
		f[0].position+=dt*f[1]
		f[0].rotation.x-=dt*9
		f[0].rotation.z+=dt*6
		if f[0].position.y<-.8:
			f[0].queue_free()
			flights.remove_at(j)
	if g.pos.y>=g.finish:
		if g.count>=GOAL: g.change("success")
		else:
			g.reason="few"
			g.finish_level(false)

func pose(p):
	var loc=Vector3(g.pos.x,sin(jump/.81*PI)*1.35,-g.pos.y)
	tub.show()
	tub.position=loc
	tub.rotation.y=-steer*.31+TAU*spin/.61
	g.actor.position=to_global(loc+Vector3.UP*.45)
	g.actor.rotation=Vector3(ANGLE,tub.rotation.y,-steer*.24)
	p.leg_fwd_l=82
	p.leg_fwd_r=82
	p.arm_down_l=-18 if jump>0 else 19
	p.arm_down_r=p.arm_down_l
	p.tilt_fwd=13
	p.hips_height=-.08
	g.flakes.position=g.actor.position+Vector3(0,4,-12)
	g.camera_at(to_global(Vector3(g.pos.x*.8,4.18,-g.pos.y+6.58)),to_global(Vector3(g.pos.x*.46,.21,-g.pos.y-6.8)),65 if boost>0 else 58,1.04)

