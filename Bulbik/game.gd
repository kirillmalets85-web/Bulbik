extends Node3D

const TIMES=["","07:00","09:00","12:00","14:00","17:00","СУПЕР ИГРА"]
const NAMES=["","Стеклянная походка","Лёд тронулся","Стеклопакет","Открыто с ноги","Обратная тара","Посадка картошки"]
const JOKES=["","Пешком быстрее. И права не нужны.","Навигатор обещал короткую дорогу.","Раз стекло не берут, будем выдавать.","Дёргал на себя. Теперь попробую собой.","Пункт приёма переехал. Теперь он — я.","Проводи Бульбика в последний путь."]
const ENDING=["","Тара цела. Пункт откроется в девять.","Открылся. Но до обеда — переучёт.","Восемь окон. Ни одного свидетеля с хорошим зрением.","Дверь открылась. Вместе с коробкой.","Тару приняли. Картошку велели посадить.","Тару сдал. Картошку посадили. До весны!"]
const GOALS=["","Три золотые крышки","Три золотые крышки","Восемь окон без промаха","Дверь с одного удара","Шесть бутылок без потерь","Шесть попаданий без промаха"]
const END=[0,56,60,23,25,20,0]
const STOPS=[15.0,36.0]
const AUTOS=[[-3.75,6],[2.96,24],[-2.3,30],[3.82,45],[-3.98,50]]
const NPC=[4.5,9.5,20.9,27,31.3,41.8,47.89,52.83]
const CARS=["3a76d6","cf3b2e","e9e5da","2f8f63","e0a52a","6d7280","8b3fb8","1b2a3a"]
const ICE=[[0,7,1.55],[-4.8,10,1.22],[4,13,2],[-1.65,16,1.64],[-5.6,19,1.32],[1.37,21,1.62],[5.52,22,1.5],[-3.3,26,2.05],[3.41,30,1.65],[-.22,32,1.11],[-5,34,1.81],[-2,38,1.92],[3.78,39,1.77],[.71,44,1.91],[-5.8,45,1.37],[5.28,48,1.6],[-2.27,50,1.67],[2.5,54,1.2]]
@onready var cam=$Camera3D
@onready var actor=$Actor
@onready var body=$Actor/Body
@onready var ui=$UI
var lv=0
var finish=0
var world
var obj={}
var mode=""
var age=0.0
var time=0.0
var elapsed=0.0
var pos=Vector2.ZERO
var vel=Vector2.ZERO
var aim=Vector2.ZERO
var target=Vector2.ZERO
var count=0
var attempts=0
var misses=0
var caps=0
var cross=-1
var flight=-1.0
var power=0.0
var delay=0.0
var shake=0.0
var reason=""
var message=""
var saved=ConfigFile.new()
var unlocked=1
var muted=false
var paused=false
var step_time=0.0
var move_touch=-1
var origin=Vector2.ZERO
var joy=Vector2.ZERO
var brake=false
var fall_x=0.0
var test=false
var sounds={}
var flakes
var minions={}
var guests={}
var cars={}

func _ready():
	test="test" in OS.get_cmdline_user_args()
	if not test:
		saved.load("user://day.cfg")
		unlocked=saved.get_value("game","next",1)
		muted=saved.get_value("game","mute",false)
	actor.scale=Vector3.ONE*1.75
	for skin in body.find_children("*","MeshInstance3D",true,false):
		var material=skin.get_active_material(0).duplicate()
		material.roughness=1.0
		material.metallic=0.0
		material.metallic_specular=0.05
		skin.material_override=material
	flakes=CPUParticles3D.new()
	var flake=SphereMesh.new()
	flake.radius=.022
	flake.height=.044
	flake.radial_segments=5
	flake.rings=3
	var snow=StandardMaterial3D.new()
	snow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	flake.material=snow
	flakes.mesh=flake
	flakes.amount=680
	flakes.lifetime=8
	flakes.preprocess=7
	flakes.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	flakes.emission_box_extents=Vector3(13,1,15)
	flakes.gravity=Vector3(.06,-.31,0)
	flakes.local_coords=true
	flakes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flakes)
	ui.init(self)
	start(0)
	if test: call_deferred("check")

func save():
	saved.set_value("game","next",unlocked)
	saved.set_value("game","mute",muted)
	if not test: saved.save("user://day.cfg")

func start(level):
	if world:
		remove_child(world)
		world.queue_free()
	lv=level
	finish=END[level]
	world=load("res://data/day%d.scn"%lv).instantiate()
	add_child(world)
	obj.clear()
	for o in world.find_children("*","Node3D",true,false):
		if not o is GeometryInstance3D: obj[String(o.name)]=o
	dress_world()
	var env=Environment.new()
	var tint=Color(["ffdbab","ffddba","bfeaff","fff4d6","ffe1b4","ffa780","9891cc"][lv])
	env.background_mode=Environment.BG_COLOR
	env.background_color=tint
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b6c8fc") if lv!=6 else Color("918dca")
	env.ambient_light_energy=0.39
	env.fog_enabled=true
	env.fog_light_color=tint
	env.fog_density=0.007 if lv!=0 else 0.018
	cam.environment=env
	$Sun.light_color=tint
	$Sun.light_energy=.42 if lv!=6 else .32
	pos=Vector2.ZERO
	vel=Vector2.ZERO
	time=0.0
	elapsed=0.0
	count=0
	caps=0
	attempts=0
	misses=0
	cross=-1
	flight=-1.0
	delay=0.0
	shake=0.0
	reason=""
	paused=false
	body.set_process(true)
	reset_touch()
	actor.rotation=Vector3.ZERO
	change("menu" if lv==0 else "funeral" if lv==6 else "drink")
	pose()
	if lv: sound("bell" if lv==6 else "glass")

func change(next):
	mode=next
	age=0.0
	message=""
	ui.refresh()

func finish_level():
	var perfect=caps==3 if lv<=2 else attempts==8 if lv==3 else attempts==1 if lv==4 else misses==0
	if perfect: saved.set_value("stars",str(lv),true)
	saved.set_value("best",str(lv),minf(elapsed,saved.get_value("best",str(lv),99999.0)))
	unlocked=maxi(unlocked,mini(lv+1,6))
	save()
	sound("bell" if lv==6 else "glass")
	change("done")

func fail(cause):
	reason=cause
	change("crash")
	if cause=="red":
		obj.van.position=Vector3(pos.x-9,0,-pos.y+(-1.1 if pos.y<15 or pos.y>25 and pos.y<36 else 1.1))
		sound("horn")
	else: smash()

func smash():
	var water=reason=="hole"
	shake=0.32
	sound("splash" if water else "break")
	ui.pop("Буль-буль" if water else "ДЗЫНЬ!")
	burst(Vector3(pos.x,0.43,-pos.y),Color.SKY_BLUE if water else Color.AQUAMARINE)

func burst(at,col):
	var cloud=CPUParticles3D.new()
	var piece=BoxMesh.new()
	piece.size=Vector3(0.065,0.2,0.045)
	var material=StandardMaterial3D.new()
	material.albedo_color=col
	piece.material=material
	cloud.mesh=piece
	cloud.amount=38
	cloud.one_shot=true
	cloud.explosiveness=1
	cloud.direction=Vector3(0,1,0.6)
	cloud.spread=77
	cloud.initial_velocity_min=2
	cloud.initial_velocity_max=8
	cloud.angular_velocity_max=760
	cloud.gravity=Vector3.DOWN*17
	world.add_child(cloud)
	cloud.position=at
	cloud.finished.connect(cloud.queue_free)
	cloud.restart()

func sound(kind):
	if muted or test: return
	if not sounds.has(kind):
		var params={"step":[110,0.15,0.5],"glass":[1750,0.35,0.01],"gulp":[200,0.69,0.04],"horn":[345,0.69,0.04],"break":[1650,0.76,0.76],"splash":[350,0.84,0.6],"thud":[117,0.41,0.38],"bell":[228,2.25,0.001],"wood":[124,0.59,0.75]}[kind]
		var wav=AudioStreamWAV.new()
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate=22050
		var bytes=PackedByteArray()
		var size=int(params[1]*22050)
		bytes.resize(size*2)
		var phase=0.0
		for i in size:
			var u=float(i)/size
			var pulse=fmod(u*5,1.0) if kind=="gulp" else u
			phase+=TAU*params[0]/22050*(0.54+2*pulse if kind=="gulp" else 1.0)
			var tone=sin(phase)+0.46*sin(phase*1.498)+0.22*sin(phase*3.11)
			var sample=lerpf(tone,randf_range(-1,1),params[2])*exp(-pulse*4)*minf(i/40.0,1)
			bytes.encode_s16(i*2,int(sample*10500))
		wav.data=bytes
		sounds[kind]=wav
	var p=AudioStreamPlayer.new()
	add_child(p)
	p.stream=sounds[kind]
	p.pitch_scale=randf_range(.94,1.06)
	p.finished.connect(p.queue_free)
	p.play()

func streets():
	for j in 2:
		var timer=fmod(time+j*2.55,8.0)
		var green=timer>=3.65
		for k in 2:
			var index=str(j*2+k)
			obj["lamp"+index+"0"].visible=not green
			obj["lamp"+index+"1"].visible=green
			for n in 2:
				var car=obj["car"+str(j*4+k*2+n)]
				car.visible=not green and cross!=j and reason!="red"
				car.position.x=(1 if k==0 else -1)*(timer*12-22+n*18)
	for i in 8:
		var t=time*(.38+i%3*.089)+1.62+i*1.48
		var npc=obj["npc"+str(i)]
		npc.position.x=lerpf(-2.1 if i==0 else -.58 if i==4 else -5.16,5.16,.5+.5*sin(t))
		var minion=minions.get("npc"+str(i))
		if minion:
			# Перед миньона смотрит туда, куда он идёт, а не наоборот.
			minion.set_travel(signf(cos(t)),clampf(absf(cos(t))*1.3,.35,1.0))

## Одеты все уровни сразу: старые запечённые прохожие и коробки-машины
## заменяются на миньонов и новые машинки, а сами узлы npc/car/van/guest
## остаются на месте — по ним считаются столкновения и светофоры.
func dress_world():
	minions.clear()
	guests.clear()
	cars.clear()
	for i in 8:
		var node=obj.get("npc"+str(i))
		if node==null: continue
		clear_children(node)
		node.rotation=Vector3.ZERO
		var minion=MinionWalker.new()
		minion.name="Minion"
		minion.height=1.24+float(i%3)*.06
		minion.phase=float(i)*.83
		node.add_child(minion)
		minions["npc"+str(i)]=minion
	for i in 6:
		var node=obj.get("guest"+str(i))
		if node==null: continue
		clear_children(node)
		node.rotation=Vector3.ZERO
		var minion=MinionWalker.new()
		minion.name="Guest"
		minion.height=1.18+float(i%2)*.06
		minion.phase=1.7+float(i)*.61
		minion.bow=5.0
		node.add_child(minion)
		guests["guest"+str(i)]=minion
	for i in 8:
		var node=obj.get("car"+str(i))
		if node==null: continue
		clear_children(node)
		# Чётные пары (k=0) едут вправо, остальные влево — так же, как в streets().
		node.rotation.y=-PI/2 if i/2%2==0 else PI/2
		var car=CarVisual.new()
		car.name="Car"
		car.paint=Color(CARS[i%len(CARS)])
		car.speed=12.0
		node.add_child(car)
		cars["car"+str(i)]=car
	var van=obj.get("van")
	if van!=null:
		clear_children(van)
		van.rotation.y=-PI/2
		var car=CarVisual.new()
		car.name="Van"
		car.van=true
		car.paint=Color("e2a347")
		car.speed=22.0
		van.add_child(car)

func clear_children(node):
	for child in node.get_children():
		# Убираем запись только если она указывает именно на этого ребёнка:
		# имена вроде "shadow" могут встречаться у разных объектов.
		if obj.get(String(child.name))==child: obj.erase(String(child.name))
		node.remove_child(child)
		child.free()

func walk(dt,axis):
	var slow=brake or Input.is_physical_key_pressed(KEY_SPACE)
	var speed=1.68 if slow else 5.62 if lv==2 else 6.48 if Input.is_physical_key_pressed(KEY_SHIFT) else 4.78
	var desired=axis*speed
	desired.x+=(sin(time*2.38)+sin(time*1.3)*.47)*lv*.324*axis.length()*(.22 if slow else 1.0)
	var friction=(7.6 if slow else 2.07) if lv==2 else 12.4-lv*1.68
	vel=vel.lerp(desired,1-exp(-dt*friction))
	var old=pos
	pos+=vel*dt
	var limit=6.75 if lv==2 else 5.57 if lv==1 else 5.01
	pos.x=clampf(pos.x,-limit,limit)
	pos.y=clampf(pos.y,0,finish-1.11)
	if vel.length()>.15:
		actor.rotation.y=lerp_angle(actor.rotation.y,atan2(-vel.x,vel.y),1-exp(-13*dt))
		if step_time<=0:
			sound("step")
			step_time=.29
	message=""
	if lv<=2:
		for i in 3:
			var cap=obj["cap"+str(i)]
			cap.rotation.y=time*2.4
			if cap.visible and pos.distance_to(Vector2(cap.position.x,-cap.position.z))<.89:
				cap.hide()
				caps+=1
				sound("glass")
				ui.pop("КРЫШКА %d / 3"%caps)
	if lv==1:
		for i in 2:
			var r=pos.y-STOPS[i]
			var t=fmod(time+i*2.55,8.0)
			if cross==i:
				pos.x=clampf(pos.x,-2.38,2.38)
				if abs(r)>3.9: cross=-1
				continue
			if r>=-11 and r< -3.4: message=("СТОЙ!  %d с"%ceil(3.65-t)) if t<3.65 else "ИДИ!  %d с"%ceil(8-t)
			if abs(r)<=4 and abs(pos.x)>2.38:
				if abs(old.y-STOPS[i])>=4:
					pos.y=old.y
					vel.y=0
					message="Переход по центру"
				else: pos.x=clampf(pos.x,-2.38,2.38)
			if abs(r)<=3.4:
				if t<3.65: return fail("red")
				cross=i
				message=""
		for a in AUTOS:
			if abs(pos.x-a[0])<1.34 and abs(pos.y-a[1])<2.42: return fail("car")
		for i in 8:
			if pos.distance_to(Vector2(obj["npc"+str(i)].position.x,NPC[i]))<.78: return fail("person")
	elif lv==2:
		for h in ICE:
			if pos.distance_to(Vector2(h[0],h[1]))<h[2]+.11: return fail("hole")
	else:
		if pos.y>3.42 and pos.y<8.59 and abs(pos.x)>2.65:
			if abs(old.x)<=2.65: pos.x=old.x
			else: pos.y=old.y
		var line=finish-[0,0,0,9,14,8][lv]
		if pos.y>=line-1.06:
			pos.y=line-1.06
			message="Подойди по центру"
			if abs(pos.x)<(1.46 if lv==3 else 2.45):
				vel=Vector2.ZERO
				pos.x=0
				actor.rotation.y=0
				if lv==3:
					aim=Vector2(-2.6,4.26)
					change("football")
				if lv==4:
					pos.y=line
					change("charge")
				if lv==5:
					pos.y=finish-4.3
					aim=Vector2(0,1)
					change("catch")
	if lv<=2 and pos.y>finish-2.16:
		if abs(pos.x)<1.65:
			vel=Vector2.ZERO
			change("success")
		else: message="К двери!"

func cursor():
	return Vector2(aim.x+(.47 if lv==3 else .53)*sin(time*3.51)+.12*sin(time*4.38),aim.y+.34*cos(time*3.61) if lv==3 else 1.01)

func runner(t):
	return 3.25*sin(t*1.39)+.68*sin(t*3.55)

func meter():
	return .5+.5*(sin(age*4.7-PI/2) if lv==4 else sin(age*3.36+.36*sin(age*1.47)))

func action():
	if paused: return
	match mode:
		"drink":
			if age>.55: age=maxf(1.91,age)
		"football","catch":
			if flight<0 and age>.15:
				flight=0
				attempts+=1
				target=cursor()
				sound("thud")
		"charge":
			attempts+=1
			power=meter()
			vel=Vector2(0,5.5+6*power)
			change("ram")
		"funeral":
			if age<2.25 or delay>0: return
			delay=.34
			if abs(meter()-.5)<.19:
				count+=1
				sound("bell" if count<=3 else "thud")
				if count>3: burst(Vector3.ZERO,Color.SADDLE_BROWN)
				if count==6: change("buried")
			else:
				misses+=1
				ui.pop("МИМО ТАКТА")

func shoot(dt):
	if flight<0: return
	var prev=flight
	flight+=dt
	var u=clampf((flight-.18)/.47,0,1)
	var start_pt=Vector3(.41,.34,9-finish)
	var end_pt=Vector3(target.x,target.y,.45-finish)
	if flight<.65:
		obj.ball.position=start_pt.lerp(end_pt,u)+Vector3.UP*3.8*u*(1-u)
	else:
		if prev<.65:
			var hit=false
			for i in 8:
				var pane=obj["pane"+str(i)]
				if pane.visible and abs(pane.position.x-target.x)<1.12 and abs(pane.position.y-target.y)<1.02:
					pane.hide()
					obj["edge"+str(i)].show()
					count+=1
					hit=true
					shake=.16
					burst(end_pt,Color.LIGHT_CYAN)
					break
			sound("break" if hit else "thud")
			ui.pop("ХРУСТЬ!" if hit else "ШТАНГА!")
			if count==8:
				obj.ball.hide()
				obj.shadow.hide()
				change("success")
		var v=clampf((flight-.65)/.59,0,1)
		obj.ball.position=end_pt.lerp(start_pt,v)+Vector3.UP*abs(sin(TAU*v))*.66*(1-v)
		if v>=1: flight=-1
	obj.ball.rotate_x(-dt*14)
	obj.shadow.position=Vector3(obj.ball.position.x,.02,obj.ball.position.z)

func ram(dt,axis):
	vel.x=lerpf(vel.x,axis.x*5.9+2.45*sin(age*4.12+.63)+.94,1-exp(-5.21*dt))
	pos+=vel*dt
	pos.x=clampf(pos.x,-4,4)
	if step_time<=0:
		sound("step")
		step_time=.16
	if pos.y>=finish-1.02:
		shake=.33
		vel=Vector2.ZERO
		if abs(pos.x)<1.26:
			count=mini(3,count+(3 if power>.91 else 2 if power>.62 else 1))
			for i in count: obj["board"+str(i)].hide()
			burst(Vector3(0,1.5,1-finish),Color.PERU)
			sound("wood")
			ui.pop("С ПЕТЕЛЬ!" if count==3 else "ТРЕСК!")
		else:
			sound("thud")
			ui.pop("КОСЯК!")
		fall_x=pos.x
		change("success" if count==3 else "rebound")

func catch_bottle(dt):
	var old=pos.x
	pos.x=runner(age)
	vel.x=(pos.x-old)/dt
	actor.rotation.y=PI+clampf(vel.x*.06,-.48,.48)
	if flight>=0:
		var prev=flight
		flight+=dt
		if prev<.52 and flight>=.52:
			if abs(pos.x-target.x)<1.02:
				count+=1
				sound("glass")
				ui.pop("МОЯ!")
				if count==6: change("success")
			else:
				misses+=1
				sound("break")
				burst(Vector3(target.x,.6,.48-pos.y),Color.AQUAMARINE)
				ui.pop("ВДРЕБЕЗГИ!")
				if misses>=5:
					reason="miss"
					change("lost")
		if flight>.92: flight=-1
	var ready=flight<0
	obj.supply.visible=flight<.52
	var u=clampf(flight/.52,0,1)
	obj.supply.position=arc(u,target.x)
	obj.supply.rotation=Vector3(TAU*u,-.32,.34)
	for i in 10:
		var point=obj["arc"+str(i)]
		point.visible=ready
		point.position=arc((i+1)/11.0,cursor().x)

func arc(u,x):
	return Vector3(lerpf(1.31,x,u),lerpf(1.19,1.09,u)+4.05*u*(1-u),lerpf(7.45,.48,u)-pos.y)

func tick(dt,axis):
	if mode=="chapters": return
	age+=dt
	time+=dt
	delay-=dt
	step_time-=dt
	shake*=exp(-6*dt)
	if lv==1: streets()
	if mode in ["walk","football","charge","ram","rebound","catch","funeral"]: elapsed+=dt
	if mode in ["football","catch"]:
		aim+=axis*dt*Vector2(7.37,5.13)
		aim=aim.clamp(Vector2(-6.55,.41),Vector2(6.55,5.54))
	match mode:
		"drink":
			if age-dt<.55 and age>=.55: sound("gulp")
			if age>=2.29:
				obj.house.hide()
				pos.y=.1
				actor.rotation.y=0
				change("walk")
		"walk": walk(dt,axis)
		"football": shoot(dt)
		"ram": ram(dt,axis)
		"rebound":
			var v=smoothstep(0,1,age)
			pos=Vector2(fall_x*(1-v),finish-lerpf(1.03,14,v))
			if age>1.1: change("charge")
		"catch": catch_bottle(dt)
		"crash":
			if reason=="red":
				obj.van.position.x=pos.x-9+age*22
				if age-dt<.302 and age>=.302: smash()
			if age>1.89: change("lost")
		"success","buried":
			if age>(2.85 if lv==6 else 1.38): finish_level()

func camera_at(eye,focus,fov,ratio=1.0):
	var size=get_viewport().get_visible_rect().size
	cam.fov=rad_to_deg(2*atan(tan(deg_to_rad(fov*.5))*maxf(1,ratio*size.y/size.x)))
	cam.position=eye+Vector3(sin(time*91),cos(time*83)*.64,0)*shake
	cam.look_at(focus)

func pose():
	var z=-pos.y
	var p=PoseTarget.new()
	var run=clampf(vel.length()/5,0,1) if mode in ["walk","ram","catch"] else 0
	p.cycle_speed=lerpf(1.5,3.1,run)
	p.cycle_leg=42*run
	p.cycle_knee=53*run
	p.cycle_arm=29*run
	p.cycle_bob=.035*run
	p.tilt_roll=sin(time*2.9)*lv*1.32
	p.tilt_fwd=run*9
	p.bob_amp=.009
	p.bob_freq=.84
	flakes.position=Vector3(0,9,z-10)
	actor.position=Vector3(pos.x,0,z)
	actor.visible=true
	obj.bottle.visible=lv==0 or mode=="drink"
	obj.bag.visible=lv>0 and lv<6 and mode!="drink" and mode!="crash" and mode!="lost" and mode!="catch"
	obj.blob.visible=lv!=6
	obj.blob.position=Vector3(pos.x,.019,z)
	$Sun.rotation_degrees=Vector3(-53,-38 if mode!="drink" else 135,0)
	var sip=0.0
	if lv==0 or mode=="drink":
		sip=smoothstep(.19,.64,age)-smoothstep(1.41,1.99,age) if lv else 0.0
		p.arm_down_r=23+41*sip
		p.arm_fwd_r=86+45*sip
		p.elbow_r=22+31*sip
		p.arm_down_l=50+6*sin(time*2)
		p.tilt_fwd=-14*sip
		p.head_nod=-17*sip
		if lv==0:
			var size=get_viewport().get_visible_rect().size
			var tall=size.x<size.y
			actor.rotation.y=PI-.074+.085*sin(time*.87)
			actor.position.x=.08 if tall else .49*maxf(1.55,size.x/size.y)
			obj.blob.position.x=actor.position.x
			camera_at(Vector3(0,1.14,3.24),Vector3(0,.9,0),62 if tall else 38.8,.56 if tall else 1.55)
		else:
			actor.rotation.y=0
			camera_at(Vector3(0,1.24,-4.28+.39*smoothstep(0,2,age)),Vector3(0,1,0),43,1.1)
	elif lv==6:
		funeral_pose()
	elif lv<=2 or mode=="walk":
		var near=smoothstep(finish-12,finish-3,pos.y) if lv<=2 else 0
		camera_at(Vector3(pos.x*.8,(7.35 if lv==2 else 5.94)-near*2.14,z+6.58),Vector3(pos.x*.65,.54+near*1.85,z-(5.42 if lv==2 else 4.33)),56,.93)
		if mode in ["crash","lost"]:
			var f=1.0 if mode=="lost" else smoothstep(0,.66,age-(.302 if reason=="red" else 0.0))
			p.fall_down=f
			if reason=="hole":
				actor.position.y=-f*2.3
				obj.blob.hide()
			if reason=="red":
				actor.position+=Vector3(f*3.26,sin(f*PI)*2.96,0)
				actor.rotation.z=f*TAU
	elif lv==3:
		var kick=smoothstep(.12,.24,flight)-smoothstep(.24,.44,flight)
		p.leg_fwd_r=kick*106-28*(smoothstep(0,.12,flight)-smoothstep(.24,.44,flight))
		p.knee_r=70*(smoothstep(0,.12,flight)-smoothstep(.12,.24,flight))
		actor.position.x=-.44+.64*kick
		actor.position.z-=.56*kick
		camera_at(Vector3(0,2.53,19.54-finish),Vector3(0,1.87,-finish),34.1,1.4)
	elif lv==4:
		p.tilt_roll-=vel.x*2
		if mode=="rebound": p.fall_down=sin(clampf(age,0,1)*PI)*.88
		if count>=3:
			obj.door.visible=age<.4 and mode!="done"
			obj.door.rotation.x=-1.72*smoothstep(0,.4,age)
			actor.rotation.y=PI
			p.fall_down=.77
		camera_at(Vector3(pos.x*.67,2.94-clampf((pos.y-finish+14)/13.0,0,1)*.82,z+5.46),Vector3(0,1.59,z-6),56,1.03)
	elif lv==5:
		var grab=smoothstep(.39,.52,flight)-smoothstep(.66,.9,flight)
		p.arm_fwd_l=grab*85
		p.arm_fwd_r=grab*85
		p.elbow_r=grab*78
		p.elbow_l=grab*78
		obj.bottle.visible=flight>=.52 and flight<.85 and abs(target.x-pos.x)<1.6
		camera_at(Vector3(0,1.93,z+10.38),Vector3(0,2.13,z),43,1.42)
	if mode=="walk": p.arm_down_l=44
	body.set_target(p)
	obj.bag.position=body.get_bone_global_position(&"LeftHand")+Vector3.UP*.05
	obj.bag.rotation=Vector3(sin(time*12)*run*.21,actor.rotation.y,0)
	obj.bottle.position=body.get_right_hand_position()+actor.basis.z*-.058
	obj.bottle.rotation=Vector3(0,0 if lv==0 or lv==5 and mode!="drink" else PI,.14-2.14*sip)
	if sip>0:
		var mouth=body.get_bone_global_position(&"Head")+Vector3(0,-.24,-.54)
		obj.bottle.position=obj.bottle.position.lerp(mouth-obj.bottle.basis.y*.35,sip)

func funeral_pose():
	var r=age if mode=="buried" else 3.0 if mode=="done" else 0.0
	var travel=1-smoothstep(0,2.18,age) if mode=="funeral" else 0.0
	var lower=clampf((count-clampf(delay*3,0,1))/3.0,0,1)
	obj.grave.position=Vector3(.16*travel*sin(time*6),1.26-lower*1.4-maxi(0,count-3)*.35,-7.3*travel)
	obj.grave.visible=count<6
	obj.lid.visible=lower>.67
	obj.lid.position.y=.68+3.6*(1-smoothstep(.67,1,lower))
	for i in 6:
		var guest=obj["guest"+str(i)]
		guest.position.z=.39-floor(i/2.0)*1.58-7.3*travel
		var minion=guests.get("guest"+str(i))
		if minion: minion.face_towards(obj.grave.global_position)
	actor.position=obj.grave.position+Vector3(0,.85,.86)
	actor.quaternion=Basis(Vector3.LEFT,Vector3.FORWARD,Vector3.DOWN).get_rotation_quaternion()
	actor.visible=lower<.99
	obj.earth.visible=count>=4
	obj.earth.scale=Vector3(1,.63+maxi(0,count-4)*.47,clampf((count-3)/3.0,.01,1))
	obj.stone.position.y=-2.5*(1-smoothstep(0,1.31,r))
	camera_at(Vector3(2.36,4.93,6.66).lerp(Vector3(0,2.21,3.81),smoothstep(0,2.4,r)),Vector3(0,.56+.44*smoothstep(0,2,r),obj.grave.position.z-r*.52),45,1.15)

func _physics_process(dt):
	if paused or test: return
	var axis=Vector2(float(held(KEY_D,KEY_RIGHT))-float(held(KEY_A,KEY_LEFT)),float(held(KEY_W,KEY_UP))-float(held(KEY_S,KEY_DOWN)))
	tick(dt,(axis+joy).limit_length())
	pose()
	ui.update_hud()

func held(k,k2):
	return Input.is_physical_key_pressed(k) or Input.is_physical_key_pressed(k2)

func reset_touch():
	joy=Vector2.ZERO
	move_touch=-1
	brake=false

func pause_game():
	if lv and not mode in ["done","lost"]:
		paused=not paused
		reset_touch()
		body.set_process(not paused)
	world.process_mode=Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT
	ui.refresh()

func point(where):
	var hit=Plane(Vector3.BACK,-finish+.33 if lv==3 else -pos.y+.45).intersects_ray(cam.project_ray_origin(where),cam.project_ray_normal(where))
	if hit!=null: aim=Vector2(hit.x,hit.y)

func _unhandled_input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_ESCAPE,KEY_P:
				if mode=="chapters": change("menu")
				else: pause_game()
			KEY_M: ui.command("mute")
			KEY_R:
				if lv: start(lv)
			KEY_SPACE,KEY_ENTER:
				if paused: pause_game()
				elif mode=="menu": ui.command("play")
				elif mode=="done": start((lv+1)%7)
				elif mode=="lost": start(lv)
				else: action()
	if paused: return
	if e is InputEventScreenTouch:
		if not e.pressed and move_touch==e.index: reset_touch()
		elif e.pressed and mode in ["walk","ram","charge"] and e.position.x<get_viewport().get_visible_rect().size.x*.47:
			move_touch=e.index
			origin=e.position
	if e is InputEventScreenDrag and move_touch==e.index:
		joy=((e.position-origin)*Vector2(1,-1)/85).limit_length()
	if e is InputEventMouseMotion and mode in ["football","catch"]: point(e.position)
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed:
		if mode in ["football","catch"]: point(e.position)
		action()

func simulate(seconds,axis=Vector2.ZERO):
	for j in roundi(seconds*90):
		tick(1.0/90,axis)
	pose()
	ui.update_hud()

func check():
	start(1)
	simulate(2.31)
	pos.y=11.59
	time=1
	vel.y=4
	simulate(.5,Vector2.UP)
	assert(reason=="red")
	simulate(2)
	assert(mode=="lost")
	start(1)
	simulate(2.31)
	pos=Vector2(2.96,24)
	simulate(.02)
	assert(reason=="car")
	start(1)
	simulate(2.31)
	pos=Vector2(obj.npc0.position.x,4.5)
	simulate(.02)
	assert(reason=="person")
	start(1)
	simulate(2.31)
	for j in 2500:
		if mode!="walk": break
		var dir=Vector2(0,1)
		for k in 2:
			if pos.y>STOPS[k]-4.18 and pos.y<STOPS[k]-3.4 and fmod(time+k*2.55,8)<3.65: dir.y=0
		var lane=1.92 if pos.y>27.3 and pos.y<32.8 else 0.0
		dir.x=clampf((lane-pos.x)*1.55,-.74,.74)
		tick(1.0/90,dir.limit_length())
	simulate(2)
	print("CHECK city ",mode," ",pos," ",reason)
	assert(mode=="done")
	start(2)
	simulate(2.31)
	simulate(2,Vector2.DOWN)
	assert(reason=="hole")
	start(2)
	simulate(2.4)
	for pt in [[-2.55,6],[-2.45,8],[.66,13],[.74,16],[-1.41,20],[-.97,24],[.12,27],[-2.33,31],[-2.2,31.5],[1.19,35],[1.06,39],[-2.04,43],[-2.05,45],[.31,49],[.43,51],[-.32,55],[0,59]]:
		for j in 350:
			if mode!="walk" or pos.y>=pt[1]: break
			var vx=clampf((pt[0]-pos.x)*2.2,-3.2,3.2)
			tick(1.0/90,Vector2((vx-(sin(time*2.38)+sin(time*1.3)*.47)*.5)/5.62,.53))
	simulate(2)
	print("CHECK lake ",mode," ",pos)
	assert(mode=="done")
	for i in range(3,7):
		start(i)
		simulate(2.4)
		if i<6: simulate(4,Vector2.DOWN)
		if i==3:
			for j in 8:
				point(cam.unproject_position(obj["pane"+str(j)].position))
				action()
				simulate(1.4)
		if i==4:
			for j in 150:
				if meter()>.94: break
				simulate(.02)
			action()
			for j in 210:
				if mode!="ram": break
				tick(1.0/90,Vector2(clampf(-pos.x*.88-vel.x*.085,-1,1),0))
		if i==5:
			for j in 6:
				aim.x=runner(age+.52)
				action()
				simulate(1.02)
		if i==6:
			for j in 1500:
				if mode!="funeral": break
				if abs(meter()-.5)<.165: action()
				tick(1.0/90,Vector2.ZERO)
		simulate(3)
		print("CHECK ",lv," ",mode," ",count)
		assert(mode=="done")
	print("PASS")
	get_tree().quit()
