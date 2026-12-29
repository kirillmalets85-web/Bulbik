extends Node3D
const P=preload("res://scripts/world/props.gd")
var g
var toastmaster
var hazards=[]
var potatoes=[]
var charge=0.0
var volley=2.3
var barrel
var flame=[]
var marquee
var orbit=0.0
var shield
var invulnerable=0.0
var lane=0
var salvo=0

func setup(game):
	g=game
	hide()
	g.obj.grave.hide()
	g.obj.stone.hide()
	for i in 6:
		var guest=g.obj["guest"+str(i)]
		guest.position=Vector3((-1 if i%2==0 else 1)*5.35,.12,-i*1.39)
		g.guests["guest"+str(i)].face_towards(Vector3(0,0,0))
		g.guests["guest"+str(i)].snap_facing()
	toastmaster=P.node(self,Vector3(0,.28,-8))
	shield=P.part(toastmaster,"ring",Vector3(0,2.1,0),Vector3(5.3,2,5.3),"ff2f75",true)
	shield.rotation.x=PI/2
	shield.hide()
	var fan=P.fan(toastmaster,Vector3.ZERO,3.84)
	fan.face_towards(Vector3.ZERO)
	fan.snap_facing()
	P.part(toastmaster,"cyl",Vector3(0,3.76,0),Vector3(2.05,.15,2.05),"231435")
	P.part(toastmaster,"cyl",Vector3(0,4.19,0),Vector3(1.48,.97,1.48),"49205c")
	P.part(toastmaster,"cyl",Vector3(0,3.98,0),Vector3(1.5,.25,1.5),"f84e75")
	marquee=P.sign3(toastmaster,Vector3(0,5.04,0),"ТАМАДА","ffde4c",.009)
	for side in [-1,1]:
		for j in 10:
			P.part(self,"ball",Vector3(4.77*side,.37,-9+j*1.4),Vector3.ONE*.27,["ff3e6b","ffc43b","3bfdd7"][j%3],true)
		var jets=P.node(self)
		P.part(jets,"cyl",Vector3.ZERO,Vector3(.38,1.59,.38),"ff9f35").rotation.x=PI/2
		P.part(jets,"cone",Vector3(0,0,1.12),Vector3(.37,.94,.37),"37fffa",true).rotation.x=PI/2
		flame.append(jets)
	barrel=P.node(self)
	P.part(barrel,"cyl",Vector3(0,.98,-1.28),Vector3(.52,1.8,.52),"423554").rotation.x=PI/2
	P.part(barrel,"cyl",Vector3(0,.98,-2.04),Vector3(.63,.34,.63),"ffd735").rotation.x=PI/2

func begin():
	show()
	g.obj.grave.show()
	g.obj.grave.scale*=.78
	g.lives=5+int(g.rank_id()>=2)
	g.pos.x=0
	g.ui.pop("НЕ ДОЖДЁТЕСЬ!")

func fire():
	if charge>0 or invulnerable>0: return
	charge=.49
	var potato=P.part(self,"ball",Vector3(g.pos.x,1.37,.35),Vector3(.53,.45,.72),"ffc055")
	potatoes.append(potato)
	g.sound("pop")

func send_wreath(x):
	var n=P.node(self,Vector3(x,1,-7.24))
	P.part(n,"ring",Vector3.ZERO,Vector3(1.54,1.74,1.54),"237044").rotation.x=PI/2
	for i in 10:
		P.part(n,"ball",Vector3(.64*cos(i*TAU/10),.65*sin(i*TAU/10),.12),Vector3.ONE*.29,"fa3051" if i%2 else "ffcd31",true)
	P.part(n,"box",Vector3(0,0,.24),Vector3(1.64,.25,.09),"19182b").rotation.z=.48
	var line=P.part(self,"box",Vector3(x,.22,-2.2),Vector3(.17,.056,10.6),"ff4065",true)
	hazards.append([n,line,-.55])

func update(dt,axis):
	charge-=dt
	volley-=dt
	orbit+=dt*(.77+.21*g.stage)
	g.pos.x=clampf(g.pos.x+dt*axis.x*8.75,-4.1,4.1)
	toastmaster.position.x=3.57*sin(orbit)
	toastmaster.position.y=.21+abs(sin(g.time*3))*.46
	toastmaster.rotation.z=.11*sin(g.time*4)
	# Стрельба при удержании и автоматический залп при совмещении по горизонтали.
	if abs(g.pos.x-toastmaster.position.x)<1.13 or Input.is_physical_key_pressed(KEY_SPACE): fire()
	if invulnerable>0:
		invulnerable-=dt
		if volley<=0 and salvo<3:
			lane=[-3,3,0][(salvo+g.stage)%3]
			for x in [-3,0,3]:
				if x!=lane: send_wreath(x)
			g.sound("horn")
			volley=1.45
			salvo+=1
		g.message="ВЛЕВО!" if lane==-3 else "ВПРАВО!" if lane==3 else "В ЦЕНТР!"
		if invulnerable<=0:
			shield.hide()
			marquee.show()
			volley=1.12
			g.message=""
	elif volley<=0:
		send_wreath(g.pos.x)
		if g.stage>=2: send_wreath(g.pos.x+(-3.38 if g.pos.x>0 else 3.38))
		if g.stage==3 and abs(g.pos.x)<1.1: send_wreath(g.pos.x+(3.38 if g.pos.x>0 else -3.38))
		volley=2.53-.35*g.stage
		g.sound("fizz")
	for j in range(potatoes.size()-1,-1,-1):
		var a=potatoes[j]
		a.position.z-=dt*23
		a.rotation.x-=dt*12
		a.position.y=1.34+1.28*sin(-a.position.z/8*PI)
		if a.position.z< -7.05:
			if invulnerable<=0 and abs(a.position.x-toastmaster.position.x)<1.31:
				g.burst(a.position,Color.GOLD)
				g.count+=1
				g.reward(4)
				g.shake=.07
				g.sound("boing")
				if g.count in [6,12]:
					invulnerable=4.88
					shield.show()
					marquee.hide()
					salvo=0
					volley=0
					g.stage=mini(3,g.stage+1)
					marquee.text="ГДЕ БАЯН?!" if g.stage==2 else "ПЛАТИТЕ ЗА ЗАЛ!"
					g.ui.pop("ЗАЛП ВЕНКАМИ!")
				if g.count>=18:
					for f in potatoes: f.hide()
					for h in hazards:
						h[0].hide()
						h[1].hide()
					g.change("success")
					g.sound("zoom")
					return
			a.queue_free()
			potatoes.remove_at(j)
	for j in range(hazards.size()-1,-1,-1):
		var attack=hazards[j]
		attack[2]+=dt
		var ring=attack[0]
		ring.rotation.z+=dt*4.8
		if attack[2]<0: continue
		attack[1].hide()
		ring.position.z+=dt*(6.7+g.stage*1.05)
		if abs(ring.position.z-2.1)<.94 and abs(g.pos.x-ring.position.x)<1.14 and g.safe<=0:
			g.safe=1.02
			g.lives-=1
			g.misses+=1
			g.drop_combo()
			g.shake=.37
			g.sound("thud")
			g.ui.pop("ВЕНОК НА ВЫРОСТ!")
			if g.lives==0:
				g.reason="wreath"
				g.finish_level(false)
				return
		if ring.position.z>4:
			ring.queue_free()
			attack[1].queue_free()
			hazards.remove_at(j)

func pose(p):
	var t=g.age if g.mode=="success" else 2.85 if g.mode=="done" else 0.0
	var lift=smoothstep(.25,2.5,t)
	if t>0:
		toastmaster.position.y=sin(minf(t,1)*PI)*5-5*smoothstep(.9,1.4,t)
		toastmaster.rotation.z=t*8
	g.obj.grave.position=Vector3(g.pos.x,.41+.07*sin(g.time*6)+lift*9,2.48-lift*14)
	g.actor.position=g.obj.grave.position+Vector3(0,.36,0)
	p.leg_fwd_l=76
	p.leg_fwd_r=76
	p.arm_fwd_l=59
	p.arm_fwd_r=59
	p.tilt_fwd=11-maxf(charge,0)*76
	barrel.position=g.obj.grave.position
	for i in 2:
		flame[i].position=barrel.position+Vector3(-.71+i*1.42,.33,.4)
		flame[i].scale.z=1.05+.13*sin(g.time*22)+lift*1.7
	for i in 6:
		g.obj["guest"+str(i)].position.y=.15+absf(sin(g.time*4+i))*.59
	g.camera_at(Vector3(0,6.18,10.1),Vector3(0,1.2+lift*5,-2.66),54,1.36)

