extends Node3D
const P=preload("res://scripts/world/props.gd")
const Bear=preload("res://scripts/world/polar_bear.gd")
const Slope=preload("res://scripts/world/slope.gd")
const Hurdle=preload("res://scripts/world/hurdle.gd")
const ANGLE=-.155
const GOAL=100
const PERFECT=165
const LEG=540
const AIR_TIME=.94
var g
var bear
var slope
var targets=[]
var flights=[]
var rows=[]
var objects=[]
var speed=12.0
var boost=0.0
var jump=0.0
var buffer=0.0
var stumble=0.0
var spray
var steer=0.0
var phase=0.0
var drink_time=0.0
var drinks=0
var cleared=0
var gates=[]

func setup(game):
	g=game
	rotation.x=ANGLE
	slope=Slope.new()
	add_child(slope)
	slope.build(g.finish)
	slope.follow(g)
	bear=Bear.new()
	add_child(bear)
	spray=CPUParticles3D.new()
	spray.amount=96
	spray.mesh=SphereMesh.new()
	spray.mesh.radial_segments=5
	spray.mesh.rings=3
	var snow=StandardMaterial3D.new()
	snow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	snow.albedo_color=Color("d3efff")
	spray.mesh.material=snow
	spray.cast_shadow=0
	spray.lifetime=.45
	spray.direction=Vector3.BACK
	spray.spread=39
	spray.scale_amount_min=.025
	spray.scale_amount_max=.125
	spray.initial_velocity_min=1
	spray.initial_velocity_max=5
	spray.gravity=Vector3.UP*4.4
	bear.add_child(spray)
	spray.position=Vector3(0,.16,.81)
	for leg in 5:
		var offset=leg*LEG
		for j in 9:
			var d=offset+96+j*48
			var full=(j+leg)%3!=1
			gates.append([d,(leg+j)%4,full,(-1 if j%2 else 1)])
			for k in 2:
				var x=3.86*sin(j*1.87+k*.98+leg*2.64)
				rows.append([d+15+16*k,x,2+(j+leg+k)%2])
		rows.append([offset+522,0.0,4])
	fill_course()

# Создаём только небольшой участок перед игроком.
func fill_course():
	while gates and gates[0][0]<g.pos.y+116:
		var row=gates.pop_front()
		var ob=Hurdle.new()
		add_child(ob)
		ob.position=Vector3(0 if row[2] else row[3]*2,0,-row[0])
		ob.build(row[1],12.45 if row[2] else 7.6,0 if row[2] else 1.28)
		objects.append(ob)
		if not row[2]:
			var ramp=P.node(self,Vector3(-row[3]*4.31,.035,-row[0]+3.1))
			P.part(ramp,"box",Vector3(0,.19,0),Vector3(2.65,.16,2.9),"009eaf").rotation.x=.17
			for j in 3:
				for s in [-1,1]:
					P.part(ramp,"box",Vector3(s*.43,.32+.13*j,1-j*.75),Vector3(1.09,.04,.22),"fff064",true).rotation=Vector3(.16,-s*.5,0)
			ob.set_meta("ramp",ramp)
	while rows and rows[0][0]<g.pos.y+105:
		var row=rows.pop_front()
		for j in row[2]:
			var x=row[1]+1.34*(j-(row[2]-1)*.5)
			var pivot=P.node(self,Vector3(x,.04,-row[0]-.25*absf(j-1)))
			var fan=P.fan(pivot,Vector3.ZERO,1.41)
			fan.face_towards(pivot.to_global(Vector3.BACK))
			fan.snap_facing()
			targets.append([pivot,x,row[0]])

func leap():
	buffer=.17

func start_jump():
	buffer=0
	jump=AIR_TIME
	g.sound("boing")

func air():
	var u=jump/AIR_TIME
	return 4*u*(1-u)

func update(dt,axis):
	boost-=dt
	stumble=maxf(0,stumble-dt)
	var old_jump=jump
	jump=maxf(0,jump-dt)
	if jump==0 and old_jump>0:
		g.shake=.078
		g.sound("step")
	if buffer>0 and jump==0: start_jump()
	buffer-=dt
	var brake=g.brake or axis.y<-.4
	var pace=14.0+1.37*(g.stage-1)+maxf(0,axis.y)*2.5
	speed=move_toward(speed,7 if stumble>.14 else 11 if brake else pace+5.6 if boost>0 else pace,dt*14)
	phase=fmod(phase+dt*(7.4+speed*.385),TAU)
	var sway=(sin(g.time*2.48)+.55*sin(g.time*4.24))*g.buzz*3.35
	steer=lerpf(steer,axis.x,1-exp(-dt*(12-7.9*g.buzz)))
	g.pos.x=clampf(g.pos.x+(steer*10+sway*(.45 if brake else 1))*dt,-5.54,5.54)
	g.pos.y=minf(g.finish,g.pos.y+speed*dt)
	var leg=mini(5,1+floori(g.pos.y/LEG))
	if g.stage!=leg:
		g.stage=leg
		drink_time=0
		g.ui.pop(Slope.NAMES[leg-1])
	drink_time+=dt
	if drink_time>=.79 and drink_time-dt<.79: g.sound("gulp")
	if drink_time>=1.66 and drinks<leg:
		drinks=leg
		g.sound("glass")
	g.buzz=move_toward(g.buzz,drinks*.2,dt*.31)
	slope.follow(g)
	fill_course()
	g.message=""
	for ob in objects.duplicate():
		var d=-ob.position.z-g.pos.y
		var ramp=ob.get_meta("ramp") if ob.has_meta("ramp") else null
		if d< -11:
			if ramp: ramp.queue_free()
			ob.queue_free()
			objects.erase(ob)
			continue
		if ob.cleared: continue
		ob.animate(g.time)
		if ramp and ramp.visible and absf(d-3.1)<1.1 and absf(ramp.position.x-g.pos.x)<1.51 and jump==0:
			start_jump()
			boost=2.4
			g.sound("zoom")
			g.reward(3,false)
			g.ui.pop("ТУРБОМИШКА!")
			ramp.hide()
		if d>0 and d<speed*1.4:
			g.message="ПРЫГАЙ!" if d<speed*.75 else Hurdle.TITLES[ob.kind]
		if d<=.67:
			ob.cleared=true
			if absf(ob.position.x-g.pos.x)>ob.span*.5+.47: continue
			if air()>.51:
				cleared+=1
				g.reward(2)
				speed+=1.5
				g.sound("pop")
			else:
				speed=7
				boost=0
				g.shake=.34
				g.drop_combo()
				g.misses+=1
				g.sound("thud")
				stumble=.65
				ob.hide()
				g.burst(to_global(ob.position+Vector3.UP),Color.TOMATO)
	for j in range(targets.size()-1,-1,-1):
		var entry=targets[j]
		var npc=entry[0]
		var d=-npc.position.z-g.pos.y
		if d< -9:
			targets.remove_at(j)
			npc.queue_free()
			continue
		npc.position.x=clampf(entry[1]+sin(g.time*2+entry[2])*(g.stage-1)*.43,-5.85,5.85)
		if absf(d)<1.25 and air()<.79 and absf(npc.position.x-g.pos.x)<(1.7 if boost>0 else 1.19):
			g.count+=1
			g.reward(2 if boost>0 else 1)
			g.shake=.065
			g.sound("boing")
			flights.append([npc,Vector3(randf_range(-5,5),randf_range(6,10),-speed*.57)])
			targets.remove_at(j)
			npc.get_child(0).get_node("Shadow").hide()
			if g.count==GOAL: g.ui.pop("СОТНЯ!  ТЕПЕРЬ ДО ФИНИША")
			elif g.count==PERFECT: g.ui.pop("★  МЕДВЕЖИЙ РЕКОРД!")
			elif g.count%10==0: g.ui.pop("СТРАЙК!  ×%d"%g.count)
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
	var lift=air()
	var hit=sin(PI*stumble/.65)
	var sip=smoothstep(.21,.78,drink_time)-smoothstep(1.70,2.19,drink_time)
	var loc=Vector3(g.pos.x,lift*2.25,-g.pos.y)
	spray.emitting=lift<.17
	bear.position=loc
	bear.rotation=Vector3(lift*(jump-.47)*.86-hit*.26,-steer*.31,hit*.21*sin(g.time*18))
	bear.gallop(phase,lift,steer,hit,g.time)
	var seat=bear.seat
	g.actor.global_position=seat.to_global(Vector3(0,-.29+.045*sin(phase-.7),.07))
	g.actor.global_basis=seat.global_basis.scaled(Vector3.ONE*1.75)
	p.leg_fwd_l=61
	p.leg_fwd_r=61
	p.knee_l=60
	p.knee_r=60
	p.arm_down_l=37-56*lift
	p.arm_down_r=lerpf(p.arm_down_l,81,sip)
	p.arm_fwd_l=46+7*sin(phase)
	p.arm_fwd_r=lerpf(p.arm_fwd_l,130,sip)
	p.elbow_r=22-33*sip
	p.tilt_fwd=11+5*sin(phase)-29*sip+hit*24
	p.head_nod=-17*sip
	p.spine_twist=-12*sip
	g.obj.bottle.visible=drink_time<2.27
	g.flakes.position=g.actor.position+Vector3(0,4,-12)
	var view=0.0 if g.reduced else smoothstep(0,.57,drink_time)-smoothstep(1.84,2.88,drink_time)
	var angle=-view*2.32
	var eye=Vector3(lerpf(-g.pos.x*.21,0,view)+sin(angle)*lerpf(7.6,6.22,view),lerpf(5.05,2.56,view),cos(angle)*lerpf(7.6,6.22,view))
	var focus=Vector3(-g.pos.x*.41,.7,-7.3).lerp(Vector3(0,1.63,-.22),view)
	var base=Vector3(g.pos.x,view*loc.y,-g.pos.y)
	g.camera_at(to_global(base+eye),to_global(base+focus),lerpf(61+clampf(boost,0,1)*5,44,view),1.04)
	return sip
