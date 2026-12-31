extends Node3D
const P=preload("res://scripts/world/props.gd")
const Avenue=preload("res://scripts/world/avenue.gd")
const Hurdle=preload("res://scripts/world/hurdle.gd")
const AIR_TIME=.86
const MAX_AMMO=4
var g
var avenue
var crowd=[]
var hurdles=[]
var bottles=[]
var shots=[]
var ammo=0
var jump=0.0
var buffer=0.0
var windup=0.0
var pickup=0.0
var throwing
var aiming
var marker
var score=0
var last_block=0

func setup(game):
	g=game
	avenue=Avenue.new()
	add_child(avenue)
	avenue.build(g)
	marker=P.part(self,"ring",Vector3.ZERO,Vector3(1.45,.53,1.45),"ff6142",true)
	marker.hide()
	for i in 8:
		crowd.append([g.obj["npc"+str(i)],g.minions["npc"+str(i)],g.NPC[i]])
	for i in 4:
		for d in [8,27.8,41,47.6]:
			var at=61*i+d
			var pivot=P.node(self,Vector3(0,0,-at))
			crowd.append([pivot,P.fan(pivot,Vector3.ZERO,1.24+.06*(i%3)),at])
		var car=CarVisual.new()
		car.paint=Color(g.CARS[(i+4)%8])
		add_child(car)
		car.position=Vector3(3.96*(1 if i%2 else -1),0,-61*i-31)
		car.rotation.y=PI if i%2 else 0
		g.parked.append(car)
	# Общая точка поворота для полёта. У самого прохожего есть своя анимация.
	var chase=P.node(self,Vector3(0,0,-287.9))
	g.chaser.reparent(chase,false)
	g.chaser.position=Vector3.ZERO
	crowd.append([chase,g.chaser,287.9])

func reset_flight():
	jump=0
	buffer=0
	windup=0
	pickup=0
	aiming=null
	marker.hide()
	for shot in shots: shot.node.queue_free()
	shots.clear()

func build(stage):
	reset_flight()
	last_block=0
	for n in hurdles+bottles: n.queue_free()
	hurdles.clear()
	bottles.clear()
	g.stunned.clear()
	g.chaser.visible=stage>1
	for i in g.parked.size():
		var side=1 if (i+stage)%3>0 else -1
		g.parked[i].position.x=(g.AUTOS[i][0] if i<5 else 3.96)*side
	var coins=[]
	for i in 5:
		var start=i*61
		for z in ([2.2,18,37.5,50.8] if i<4 else [2,23,42]):
			var x=0 if z<3 else 1.66*sin(i*3+z+stage)
			var bottle=g.obj.bottle.duplicate()
			add_child(bottle)
			bottle.position=Vector3(x,.36,-start-z)
			bottle.scale=Vector3.ONE*1.67
			bottle.show()
			P.part(bottle,"ring",Vector3.DOWN*.19,Vector3(.69,.48,.69),"45ffcc",true)
			bottles.append(bottle)
		if i<4:
			var steps=[15,34.4,54] if stage==1 else [14.6,21.2,34.4,54] if stage==2 else [14.6,21.2,34.4,47.6,54]
			var partner=crowd[11+i*4]
			partner[2]=start+(27.8 if stage==3 else 47.6)
			partner[0].position.z=-partner[2]
			for j in steps.size():
				var ob=Hurdle.new()
				add_child(ob)
				var full=j%2==0
				var shift=1 if (i+j+stage)%2 else -1
				if abs(steps[j]-31)<4:
					full=false
					shift=-signf(g.parked[i+5].position.x)
				ob.position=Vector3(0 if full else shift*1.68,0,-start-steps[j])
				ob.build(i+j+stage-1,11.56 if full else 6.4,1.32 if not full and stage>1 else 0.0)
				hurdles.append(ob)
		for z in [5,11,18,25,31,38,44,51]:
			var x=1.84*sin(i*2+stage+z*.25)
			for car in g.parked:
				if absf(car.position.z+start+z)<2.95 and absf(car.position.x-x)<1.8: x=0
			coins.append(Vector2(x,start+z))
	return coins

func air():
	var u=jump/AIR_TIME
	return 4*u*(1-u)

func leap():
	buffer=.16

func toss():
	if windup>.01: return
	if ammo==0:
		g.ui.pop("ПОДБЕРИ БУТЫЛКУ!")
		return
	aiming=find_target(g.pos)
	if not aiming:
		g.ui.pop("НЕКОГО СБИВАТЬ!")
		return
	ammo-=1
	throwing=aiming
	windup=.48
	g.sound("zoom")

func find_target(from,range_m=14.0):
	var best
	var nearest=range_m
	for row in crowd:
		var n=row[0]
		if not row[1].visible or g.stunned.get(n,0)>g.time: continue
		if shots.any(func(s): return s.target==n): continue
		var delta=Vector2(n.position.x,row[2])-from
		if delta.y< -1.3: continue
		var dist=delta.length()+.18*absf(delta.x)
		if dist<nearest:
			best=n
			nearest=dist
	return best

func launch(at,n,ricochet=false):
	var bottle=g.obj.bottle.duplicate()
	add_child(bottle)
	bottle.position=at
	bottle.show()
	var duration=clampf(at.distance_to(n.position)/28,.17,.43)
	shots.append({"node":bottle,"start":at,"target":n,"age":0.0,"duration":duration,"bounce":ricochet})

func impact(n,bounce):
	if g.stunned.get(n,0)>g.time: return
	g.stunned[n]=g.time+2.25
	g.sound("boing")
	g.shake=.104
	score+=1
	g.reward(6 if bounce else 3)
	g.ui.pop("ДВОЙНОЕ ДНО!" if bounce else ["БУЛЬ В ЛОБ!","СТЕКЛОБОЙ!","ТАРА ПРИНЯТА!"][score%3])
	var hit=n.position+Vector3.UP*.94
	if not bounce:
		var next=find_target(Vector2(hit.x,-hit.z),8.8)
		if next:
			launch(hit,next,true)
			return
	g.sound("break")
	g.burst(hit,Color.AQUAMARINE)

func update(dt):
	avenue.follow(g.pos.y)
	for i in crowd.size():
		var row=crowd[i]
		var npc=row[0]
		var d=row[2]-g.pos.y
		npc.visible=d<54 and d> -12
		row[1].set_process(npc.visible)
		if not npc.visible: continue
		var t=g.time*(.42+i%3*.089+g.stage*.058)+1.62+i*1.48+g.street_offset
		var left=-5.16
		var right=5.16
		for car in g.parked:
			if absf(car.position.z+row[2])<2.82:
				if car.position.x<0: left=car.position.x+1.66
				else: right=car.position.x-1.66
		var f=clampf((g.stunned.get(npc,0.0)-g.time)/2.25,0,1)
		npc.position.x=lerpf(left,right,.5+.5*sin(t))
		npc.position.y=4.36*absf(sin(f*PI*1.55))*minf(1.0,(1-f)*4)*minf(1.0,f*3)
		npc.rotation=Vector3(TAU*2*f,0,TAU*f)
		row[1].get_node("Shadow").visible=f==0
		row[1].set_travel(signf(cos(t)),clampf(absf(cos(t))*1.3,.35,1.0))
	for ob in hurdles:
		ob.visible=absf(ob.position.z+g.pos.y)<48
		if ob.visible: ob.animate(g.time)
	if g.mode!="walk":
		marker.hide()
		return
	var old_jump=jump
	jump=maxf(0,jump-dt)
	if old_jump>0 and jump==0: g.sound("step")
	if jump==0 and buffer>0:
		jump=AIR_TIME
		buffer=0
		g.sound("boing")
	buffer-=dt
	pickup-=dt
	var prev=windup
	windup=maxf(0,windup-dt)
	if prev>.28 and windup<=.28:
		launch(g.body.get_right_hand_position(),throwing)
	for s in shots.duplicate():
		s.age+=dt
		var u=minf(1,s.age/s.duration)
		s.node.position=s.start.lerp(s.target.position+Vector3.UP*.98,u)+Vector3.UP*4*u*(1-u)
		s.node.rotation=Vector3(TAU*u*1.7,0,3*u)
		if u>=1:
			shots.erase(s)
			s.node.queue_free()
			impact(s.target,s.bounce)
	aiming=find_target(g.pos) if ammo>0 else null
	marker.visible=aiming!=null
	if aiming: marker.position=Vector3(aiming.position.x,.055,aiming.position.z)
	for bottle in bottles:
		if not bottle.visible: continue
		var d=-bottle.position.z-g.pos.y
		if absf(d)>26: continue
		bottle.rotation.y=sin(g.time*2+d)
		bottle.position.y=.365+.038*sin(g.time*4+d)
		if ammo<MAX_AMMO and air()<.34 and Vector2(bottle.position.x-g.pos.x,d).length()<1.14:
			bottle.hide()
			ammo+=1
			pickup=.33
			g.sound("glass")
			if ammo==1: g.ui.pop("БУТЫЛКА  +1")

func collide():
	var block=clampi(floori(g.pos.y/61),0,4)
	if block>last_block:
		last_block=block
		g.ui.pop(["","РЫНОК «ДНО»","ЛЫЖНАЯ БАЗА","БАННЫЙ ПЕРЕУЛОК","ФИНИШНАЯ ПРЯМАЯ"][block])
		g.lives=mini(g.lives+1,3+int(g.rank_id()>=2))
	for pt in [19.0,39.0,66.5,81.0,101.0,127.0,141.0,162.0,188.5,202.0,223.0,244.0,263.5,284.5]:
		if g.pos.y>pt and pt>g.checkpoint.y: g.checkpoint=Vector2(0,pt)
	for ob in hurdles:
		var d=-ob.position.z-g.pos.y
		if absf(g.pos.x-ob.position.x)>ob.span*.5+.28: continue
		if d>1 and d<6.3: g.message="ПРЫЖОК  •  "+Hurdle.TITLES[ob.kind]
		if absf(d)<.48:
			if air()<.54:
				g.fail("hurdle")
				return
			if not ob.cleared:
				ob.cleared=true
				g.reward(2)
	if air()>.53: return
	for row in crowd:
		if row[1].visible and g.stunned.get(row[0],0)<=g.time and g.pos.distance_to(Vector2(row[0].position.x,row[2]))<.74:
			g.fail("person")
			return

func pose(p):
	if g.mode!="walk": return
	var f=air()
	g.actor.position.y=f*1.98
	p.cycle_leg*=1-f
	p.leg_fwd_r=f*66
	p.leg_fwd_l=f*36
	p.knee_r=54*f
	p.knee_l=88*f
	p.arm_down_l=44-f*59
	p.arm_down_r=48-f*67
	p.tilt_fwd+=18*maxf(0,sin(pickup/.33*PI)) if pickup>0 else 0
	if ammo>0 or windup>0:
		g.obj.bottle.visible=windup==0 or windup>.28
		p.cycle_arm*=.38
		p.arm_fwd_r=45
	if windup>0:
		var t=.48-windup
		var pull=smoothstep(0,.12,t)-smoothstep(.12,.225,t)
		var follow=smoothstep(.12,.225,t)-smoothstep(.24,.48,t)
		p.spine_twist=-31*pull+34*follow
		p.arm_fwd_r+=-114*pull+106*follow
		p.tilt_fwd+=17*follow
		p.elbow_r=43*pull
