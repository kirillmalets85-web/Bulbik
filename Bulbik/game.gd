extends Node3D

const P=preload("res://scripts/world/props.gd")
const Bar=preload("res://scripts/bar.gd")
const Hill=preload("res://scripts/hill.gd")
const Boss=preload("res://scripts/last_orders.gd")
const Durak=preload("res://scripts/durak.gd")
const Lake=preload("res://scripts/world/lake.gd")
const ROUTES=[1,2,3,4,5,7,6,9]
const TIMES=["","07:00","09:00","12:00","14:00","17:00","00:00","19:00","БУЛЬБАР","21:00"]
const NAMES=["","Стеклянная походка","Моржи поневоле","Стеклопакет","Открыто с ноги","Обратная тара","Гроб на форсаже","Тазовый спорт","У ДНА","Дурак с миньоном"]
const JOKES=["","На зелёный! Нажми E, чтобы икотой раскидать толпу.","Три переправы. На тонком льду тормози пробелом.","Три партии окон. Мишень стоит дороже.","Зажми для разгона. Отпусти и рули в дверь.","Целься на полсекунды вперёд. Золотые вдвойне!","Обстреляй Тамаду картошкой. Берегись венков!","Сбей 30 миньонов. Трамплины разгоняют таз!","За стойкой не до карт.","Побей карту миньона или возьми. Кто первый выйдет — тот и прав."]
const ENDING=["","Пешком быстрее. И права целы.","Рыба видела всё. Рыба молчит.","Теперь это пункт приёма стеклобоя.","Постучал. Открыли вместе с коробкой.","Ни капли мимо кассы. Почти.","Похороны отменяются. Банкет оплачен!","Таз прошёл техосмотр. Горка не прошла.","Смена закрыта.","Миньон остался в дураках. Долг закрыт."]
const GOALS=["","Подбери 12 крышек","Подбери 12 крышек","Не больше 3 промахов","Уложись в 5 разбегов","Не больше 2 промахов","Победи без урона","Сбей 45 миньонов","Выйди в плюс","Возьми не больше 2 взяток"]
const END=[0,56,60,23,25,20,0,540,0,0]
const LIMIT=[0,145,156,100,80,90,80,75,0,180]
const SAVE="user://day.cfg"
const STOPS=[15.0,36.0]
const AUTOS=[[-3.75,6],[2.96,24],[-2.3,30],[3.82,45],[-3.98,50]]
const NPC=[4.5,9.5,20.9,27,31.3,41.8,47.89,52.83]
const CARS=["3a76d6","cf3b2e","e9e5da","2f8f63","e0a52a","6d7280","8b3fb8","1b2a3a"]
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
var shake=0.0
var reason=""
var message=""
var saved=ConfigFile.new()

var bank=0
var rep=0
var upgrades=[0,0,0,0]
var shifts=0
var parties=0
var reduced=false
var save_warning=false
var local_save=""
var earnings=0
var paid=0
var bonus=0
var star=false
var combo=0
var chain_time=0.0
var best_chain=0
var stage=1
var lives=3
var buzz=0.0
var safe=0.0
var checkpoint=Vector2.ZERO
var tokens=[]
var parked=[]
var lanterns=[]
var bar
var durak
var hill
var boss
var lake
var charging=false
var pressure=0.0
var door_hp=100
var bull=-1
var gold_mark
var keeper
var caught=false
var prize_ring
var launch_time=.52
var street_offset=0.0
var hiccup=0.0
var stunned={}
var pulse_ring
var pulse_pos=Vector3.ZERO
var chaser
var door_target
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
	local_save=("res://" if OS.has_feature("editor") else OS.get_executable_path().get_base_dir()+"/")+"bulbik_progress.cfg"
	if not test:
		var path=SAVE
		if FileAccess.file_exists(local_save) and (not FileAccess.file_exists(SAVE) or FileAccess.get_modified_time(local_save)>=FileAccess.get_modified_time(SAVE)):
			path=local_save
		saved.load(path)
		bank=saved.get_value("bar","bank",0)
		rep=saved.get_value("bar","rep",0)
		shifts=saved.get_value("bar","shifts",0)
		parties=saved.get_value("bar","parties",0)
		for i in 4: upgrades[i]=saved.get_value("bar","item"+str(i),0)
		muted=saved.get_value("game","mute",false)
		reduced=saved.get_value("game","reduced",false)
		AudioServer.set_bus_mute(0,muted)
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
	saved.set_value("game","mute",muted)
	saved.set_value("game","reduced",reduced)
	saved.set_value("bar","bank",bank)
	saved.set_value("bar","rep",rep)
	saved.set_value("bar","shifts",shifts)
	saved.set_value("bar","parties",parties)
	for i in 4: saved.set_value("bar","item"+str(i),upgrades[i])
	if test: return
	save_warning=not store_config(SAVE) and not store_config(local_save)

func store_config(path):
	var temp=path+".tmp"
	var dir=DirAccess.open(path.get_base_dir())
	if dir and dir.get_space_left()<65536: return false
	if saved.save(temp)!=OK: return false
	if FileAccess.get_file_as_string(temp).replace("\r","").strip_edges()!=saved.encode_to_text().strip_edges(): return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(path))==OK

func rank_id():
	return int(rep>=12)+int(rep>=35)+int(rep>=75)+int(rep>=150)

func income_boost():
	return 10*upgrades[2]+5*rank_id()+5*mini(3,parties)

func next_route():
	return ROUTES[(ROUTES.find(lv)+1)%ROUTES.size()]

func start(level):
	if world:
		remove_child(world)
		world.queue_free()
	bar=null
	durak=null
	hill=null
	boss=null
	lake=null
	obj.clear()
	parked.clear()
	lanterns.clear()
	tokens.clear()
	lv=level
	finish=END[level]
	world=load("res://data/day%d.scn"%(0 if lv>=7 else lv)).instantiate()
	if lv>=7:
		for n in world.get_children():
			if n.name not in ["bag","bottle","blob"]: n.free()
	add_child(world)
	for o in world.find_children("*","Node3D",true,false):
		if not o is GeometryInstance3D: obj[String(o.name)]=o
	stage=1
	lives=3+int(rank_id()>=2)
	earnings=0
	paid=0
	bonus=0
	combo=0
	best_chain=0
	chain_time=0
	star=false
	buzz=0
	safe=0
	door_hp=100
	charging=false
	pressure=0
	power=0
	caught=false
	launch_time=.52
	checkpoint=Vector2.ZERO
	street_offset=randf_range(0,2)
	hiccup=0
	stunned.clear()
	dress_world()
	var env=Environment.new()
	var tint=Color(["ffdbab","ffddba","cdeaff","fff4d6","ffe1b4","ffba98","9294e0","ffd0ba","ffdcbb","ffd2a6"][lv])
	env.background_mode=Environment.BG_COLOR
	env.background_color=tint if lv!=8 else Color("271d41")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b6c8fc") if lv!=8 else Color("ffc5bf")
	env.ambient_light_energy=.42 if lv!=8 else .56
	if lv==9:
		env.ambient_light_color=Color("ffd9c0")
		env.ambient_light_energy=.72
	env.fog_enabled=lv not in [8,9]
	env.fog_light_color=tint
	env.fog_density=.007 if lv else .018
	cam.environment=env
	$Sun.light_color=tint
	$Sun.light_energy=.52 if lv==9 else .46 if lv!=6 else .42
	flakes.visible=lv not in [8,9]
	flakes.speed_scale=1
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
	shake=0.0
	reason=""
	paused=false
	body.set_process(true)
	reset_touch()
	actor.rotation=Vector3.ZERO

	match lv:
		1,2:
			if lv==2:
				lake=Lake.new()
				world.add_child(lake)
			build_route()
		3:
			keeper=P.fan(world,Vector3(0,0,-finish+1.55),1.85)
			keeper.visible=false
			gold_mark=P.cap(world,Vector3.ZERO)
			reset_panes()
		4:
			door_target=P.cap(obj.door,Vector3(0,1.85,.45))
			door_target.scale=Vector3.ONE*1.34
		5:
			prize_ring=P.part(obj.supply,"ring",Vector3(0,-.083,0),Vector3(.35,1.72,.35),"ffdf23",true)
			prize_ring.hide()
		6:
			boss=Boss.new()
			world.add_child(boss)
			boss.setup(self)
		7:
			hill=Hill.new()
			world.add_child(hill)
			hill.setup(self)
		8:
			bar=Bar.new()
			world.add_child(bar)
			bar.setup(self)
		9:
			durak=Durak.new()
			world.add_child(durak)
			durak.setup(self)
	change("menu" if lv==0 else "bar" if lv==8 else "drink")
	pose()
	if lv: sound("bell" if lv in [6,8] else "glass")

func change(next):
	mode=next
	age=0.0
	message=""
	reset_touch()
	ui.refresh()

func reward(amount,streak=true):
	if streak:
		combo=combo+1 if chain_time>0 else 1
		chain_time=5.0
		best_chain=maxi(combo,best_chain)
	amount+=mini(3,int(combo/4.0)) if streak and lv!=7 else int(streak and combo>=8)
	earnings+=amount
	ui.coin(amount)

func drop_combo():
	combo=0
	chain_time=0

func finish_level(won=true):
	if mode in ["lost","done"]: return
	star=won and [false,caps>=12,caps>=12,misses<=3,attempts<=5,misses<=2,misses==0,count>=Hill.PERFECT,false,misses<=2][lv]
	if star: saved.set_value("session_stars",str(lv),true)
	if won:
		saved.set_value("best_run",str(lv),minf(elapsed,saved.get_value("best_run",str(lv),99999.0)))
		bonus=20+int(star)*20+mini(12,int((LIMIT[lv]-elapsed)/5.0))
		if not saved.has_section_key("cleared",str(lv)): bonus+=20
		saved.set_value("cleared",str(lv),true)
	paid=roundi((earnings+bonus)*(1.0+.01*income_boost()))
	bank+=paid
	saved.set_value("income",str(lv),maxi(paid,saved.get_value("income",str(lv),0)))
	save()
	sound("bell" if won else "thud")
	change("done" if won else "lost")

func fail(cause):
	if safe>0: return
	reason=cause
	lives-=1
	drop_combo()
	vel=Vector2.ZERO
	change("crash")
	if cause=="red":
		obj.van.position=Vector3(pos.x-9,0,-pos.y-.7)
		sound("horn")
	elif cause=="hole":
		lake.splash(pos)
		sound("splash")
		shake=.23
		ui.pop("Я НЕ ПЕЛЬМЕНЬ!")
	else: smash()

func smash():
	shake=.32
	sound("break")
	ui.pop("ДЗЫНЬ!")
	burst(Vector3(pos.x,.43,-pos.y),Color.AQUAMARINE)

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
		var params={"step":[110,0.15,0.5],"glass":[1750,0.35,0.01],"gulp":[200,0.69,0.04],"horn":[345,0.69,0.04],"break":[1650,0.76,0.76],"splash":[350,0.84,0.6],"thud":[117,0.41,0.38],"bell":[228,2.25,0.001],"wood":[124,0.59,0.75],"pop":[410,.16,.06],"fizz":[670,.34,.48],"boing":[180,.35,.025],"zoom":[88,.55,.12]}[kind]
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
			phase+=TAU*params[0]/22050*(0.54+2*pulse if kind=="gulp" else .55+sin(u*4)*2.3 if kind=="boing" else .35+u*2.4 if kind in ["pop","zoom"] else 1.0)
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


func signal_time(j):
	return fposmod(time+(j*2.55)+street_offset,8.0)

func shout():
	if hiccup>0: return
	hiccup=3.8
	pulse_pos=Vector3(pos.x,.12,-pos.y)
	sound("boing")
	ui.pop("И-И-ИК!")
	for i in 8:
		var npc=obj["npc"+str(i)]
		if npc.position.distance_to(pulse_pos)<4.8:
			if not stunned.has(npc): reward(2)
			stunned[npc]=time+1.85

func streets():
	var u=clampf((3.8-hiccup)*2.2,0,1)
	pulse_ring.visible=u<1
	pulse_ring.position=pulse_pos
	pulse_ring.scale=Vector3(.1+u*9.5,.05+(1-u)*1.9,.1+u*9.5)
	for j in 2:
		var t=signal_time(j)
		for k in 2:
			var heads=lanterns[j*2+k]
			heads[0].visible=t<3.15
			heads[1].visible=(t>=3.15 and t<4) or t>=7.45
			heads[2].visible=t>=4 and t<7.45
			for n in 2:
				var car=obj["car"+str(j*4+k*2+n)]
				car.visible=t<3.5 and cross!=j and reason!="red"
				car.position.x=(1 if k==0 else -1)*(t*12-22+n*14)
	for i in 8:
		var t=time*(.36+i%3*.089+stage*.053)+1.62+i*1.48+street_offset
		var npc=obj["npc"+str(i)]
		var left=-5.16
		var right=5.16
		for auto in parked:
			if abs(auto.position.z+NPC[i])<2.82:
				if auto.position.x<0: left=auto.position.x+1.66
				else: right=auto.position.x-1.66
		npc.position.x=lerpf(left,right,.5+.5*sin(t))
		var remaining=maxf(stunned.get(npc,0.0)-time,0.0)
		npc.position.y=sin(PI*remaining/1.85)*3.58
		npc.rotation.z=TAU*remaining/1.85
		var minion=minions["npc"+str(i)]
		minion.set_travel(signf(cos(t)),clampf(absf(cos(t))*1.3,.35,1.0))
	if stage>1:
		chaser.position.x=3.36*sin(time*(.8+.18*stage))-signf(parked[3].position.x)*1.28
		chaser.set_travel(signf(cos(time*(.8+.18*stage))))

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

	if lv in [0,1,3,4,5]:
		var sites=AUTOS if lv==1 else [[4.25,3.77]] if lv==0 else [[-4.15,6],[4.15,6]]
		for i in sites.size():
			var site=sites[i]
			var car=CarVisual.new()
			car.paint=Color(CARS[(i+lv)%CARS.size()])
			world.add_child(car)
			car.position=Vector3(site[0],0,-site[1])
			car.rotation.y=-1.15 if lv==0 else PI if i%2==0 else 0.0
			parked.append(car)
	if lv in [3,4,5]:
		for side in [-1,1]:
			for j in 4:
				var watcher=P.fan(world,Vector3(5.41*side,0,4-finish+j*1.7),randf_range(1.38,1.77))
				watcher.face_towards(Vector3(0,1,9-finish))
				watcher.snap_facing()
				guests[guests.size()]=watcher
	if lv==1:
		for i in 4:
			var post=obj["lamp"+str(i)+"0"].position
			var lights=[]
			for j in 3:
				var loc=post+Vector3(0,.15-j*.525,0)
				P.part(world,"cyl",loc,Vector3(.49,.1,.49),"273044").rotation.x=PI/2
				var lamp=P.part(world,"ball",loc+Vector3.BACK*.04,Vector3(.43,.43,.15),["ff3e27","ffce0a","31ff91"][j],true)
				lights.append(lamp)
			lanterns.append(lights)
			for j in 2: obj["lamp"+str(i)+str(j)].hide()
		chaser=P.fan(world,Vector3(0,0,-43.9),1.68)
		chaser.hide()
		pulse_ring=P.part(world,"ring",Vector3.ZERO,Vector3.ONE,"ffca3a",true)
		pulse_ring.hide()

func clear_children(node):
	for child in node.get_children():
		# Убираем запись только если она указывает именно на этого ребёнка:
		# имена вроде "shadow" могут встречаться у разных объектов.
		if obj.get(String(child.name))==child: obj.erase(String(child.name))
		node.remove_child(child)
		child.free()


func build_route():
	for token in tokens: token.free()
	tokens.clear()
	for i in 3: obj["cap"+str(i)].hide()
	var points=[]
	if lv==1:
		chaser.visible=stage>1
		stunned.clear()
		hiccup=0
		for i in parked.size():
			var side=1 if (i+stage)%3>0 else -1
			parked[i].position.x=AUTOS[i][0]*side
		for d in [3,7,10,15,21,25,29,36,43,48,52]:
			var x=randf_range(-3.9,3.9) if d not in STOPS else 0
			for car in parked:
				if abs(car.position.z+d)<3.0 and abs(x-car.position.x)<2.1: x=-signf(car.position.x)*1.3
			points.append(Vector2(x,d))
	else:
		points=lake.build(stage)
	for pt in points:
		tokens.append(P.cap(world,Vector3(pt.x,.73,-pt.y)))
	cam.environment.fog_light_color=Color(["ffedd6","ffbe93","d0c9ff"][stage-1]) if lv==1 else Color(["bcdeff","a6e5ed","f8b5cd"][stage-1])
	$Sun.light_color=cam.environment.fog_light_color

func collect():
	for token in tokens:
		if not token.visible: continue
		token.rotation.y=.66*sin(3*time+token.position.z)
		token.position.y=.74+.11*sin(4*time+token.position.x)
		if pos.distance_to(Vector2(token.position.x,-token.position.z))<.92+.09*upgrades[3]:
			token.hide()
			caps+=1
			reward(4)
			sound("pop")

func walk(dt,axis):
	var slow=brake or Input.is_physical_key_pressed(KEY_SPACE)
	var speed=1.85 if slow else 6.1 if lv==2 else 7.3 if Input.is_physical_key_pressed(KEY_SHIFT) else 5.6
	var desired=axis*speed
	desired.x+=(sin(time*2.38)+sin(time*1.3)*.47)*buzz*1.18*axis.length()*(.15 if slow else 1.0)
	var friction=(8.4 if slow else 2.65) if lv==2 else 11.5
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
	if lv<=2: collect()
	if lv==1:
		for i in 2:
			var r=pos.y-STOPS[i]
			var t=signal_time(i)
			if cross==i:
				pos.x=clampf(pos.x,-2.38,2.38)
				if abs(r)>3.95: cross=-1
				continue
			if r>=-11 and r< -3.4:
				message="СТОЙ!  %d с"%ceil(4-t) if t<3.15 else "ЖЁЛТЫЙ • ЖДИ!" if t<4 or t>=7.45 else "ИДИ!  %d с"%ceil(7.45-t)
			if abs(r)<=4 and abs(pos.x)>2.38:
				if abs(old.y-STOPS[i])>=4:
					pos.y=old.y
					vel.y=0
					message="Переход по центру"
				else: pos.x=clampf(pos.x,-2.38,2.38)
			if abs(r)<=3.4:
				if t<4 or t>=7.45:
					if safe>0:
						pos.y=old.y
						return
					return fail("red")
				cross=i
				message=""
		for car in parked:
			if abs(pos.x-car.position.x)<1.29 and abs(pos.y+car.position.z)<2.41: return fail("car")
		for i in 8:
			var npc=obj["npc"+str(i)]
			if stunned.get(npc,0)<=time and pos.distance_to(Vector2(npc.position.x,NPC[i]))<.74: return fail("person")
		if stage>1 and pos.distance_to(Vector2(chaser.position.x,43.9))<.88: return fail("person")
		if pos.y>19.5 and checkpoint.y<19: checkpoint=Vector2(0,19.5)
		if pos.y>40.5 and checkpoint.y<40: checkpoint=Vector2(0,40.5)
	elif lv==2:
		for h in lake.holes:
			if pos.distance_to(Vector2(h.x,h.y))<h.z+.04: return fail("hole")
		for pt in lake.checks:
			if pos.y>pt.y and pt.y>checkpoint.y: checkpoint=pt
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
			reward(8,false)
			change("success" if stage==3 else "delivery")
		else: message="К двери!"


func cursor():
	var wobble=.17+.51*buzz
	return Vector2(aim.x+wobble*sin(time*3.51)+.1*sin(time*4.38),aim.y+wobble*.62*cos(time*3.61) if lv==3 else 1.01)

func runner(t):
	return (3.35*sin(t*(1.0+.22*stage))+.68*sin(t*3.55))

func meter():
	return clampf(pressure/.94,0,1)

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
			charging=true
		"boss": boss.fire()
		"durak": durak.action()
		"walk":
			if lv==1: shout()

func release_charge():
	if not charging or paused or mode!="charge": return
	charging=false
	attempts+=1
	power=meter()
	pressure=0
	vel=Vector2(0,6.6+6*power)
	change("ram")
	sound("zoom")

func reset_panes():
	for i in 8:
		obj["pane"+str(i)].show()
		obj["edge"+str(i)].hide()
	keeper.visible=stage>=2
	mark_window()

func mark_window():
	var left=[]
	for i in 8:
		if obj["pane"+str(i)].visible: left.append(i)
	if left.is_empty():
		gold_mark.hide()
	else:
		bull=left.pick_random()
		gold_mark.position=obj["pane"+str(bull)].position+Vector3.BACK*.27
		gold_mark.show()

func shoot(dt):
	gold_mark.rotation.z=.26*sin(time*4)
	keeper.position.x=5.44*sin(time*(.54+stage*.16))
	keeper.position.y=(1.1+1.05*sin(time*2.83)) if stage==3 else .37
	keeper.set_travel(cos(time*(.54+stage*.16)))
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
			var blocked=keeper.visible and abs(target.x-keeper.position.x)<.81 and abs(target.y-keeper.position.y-1)<1.03
			for i in 8:
				var pane=obj["pane"+str(i)]
				if not blocked and pane.visible and abs(pane.position.x-target.x)<1.12 and abs(pane.position.y-target.y)<1.02:
					pane.hide()
					obj["edge"+str(i)].show()
					count+=1
					hit=true
					shake=.13
					burst(end_pt,Color.LIGHT_CYAN)
					reward(6 if i==bull else 2)
					ui.pop("В ЯБЛОЧКО!" if i==bull else "ХРУСТЬ!")
					if i==bull: mark_window()
					break
			if not hit:
				misses+=1
				drop_combo()
				ui.pop("ВРАТАРЬ!" if blocked else "ШТАНГА!")
			sound("break" if hit else "thud")
			if hit and count%8==0:
				obj.ball.hide()
				obj.shadow.hide()
				change("success" if stage==3 else "glazier")
				return
		var v=clampf((flight-.65)/.46,0,1)
		obj.ball.position=end_pt.lerp(start_pt,v)+Vector3.UP*abs(sin(TAU*v))*.66*(1-v)
		if v>=1: flight=-1
	obj.ball.rotate_x(-dt*14)
	obj.shadow.position=Vector3(obj.ball.position.x,.02,obj.ball.position.z)

func ram(dt,axis):
	vel.x=lerpf(vel.x,axis.x*5.9+(1.6+buzz)*sin(age*4.12+count*1.67)+.42,1-exp(-5.21*dt))
	pos+=vel*dt
	pos.x=clampf(pos.x,-4,4)
	if step_time<=0:
		sound("step")
		step_time=.16
	if pos.y<finish-1.02: return
	shake=.16+power*.19
	vel=Vector2.ZERO
	if abs(pos.x)<1.31:
		count+=1
		var center=abs(pos.x-door_target.position.x)<.56
		var damage=17+roundi(4*power)
		door_hp=maxi(0,door_hp-damage)
		for i in 3: obj["board"+str(i)].visible=door_hp>[78,48,18][i]
		door_target.position.x=[-.65,.65,0.0][count%3]
		door_target.position.y=1.28+randf()*.82
		burst(Vector3(0,1.5,1-finish),Color.PERU)
		reward(6+roundi(power*4)+int(center)*5)
		sound("wood")
		ui.pop("С ПЕТЕЛЬ!" if door_hp==0 else ("ПО ЗАМКУ! " if center else "ТРЕСК! ")+"−%d"%damage)
	else:
		misses+=1
		drop_combo()
		sound("thud")
		ui.pop("КОСЯК!")
	fall_x=pos.x
	change("success" if door_hp==0 else "rebound")

func catch_bottle(dt):
	var old=pos.x
	pos.x=runner(age)
	vel.x=(pos.x-old)/dt
	actor.rotation.y=PI+clampf(vel.x*.06,-.48,.48)
	if flight>=0:
		var prev=flight
		flight+=dt
		if prev<launch_time and flight>=launch_time:
			caught=abs(pos.x-target.x)<1.05+.04*upgrades[3]
			if caught:
				count+=1
				sound("glass")
				reward(8 if count%5==0 else 4)
				ui.pop("ЗОЛОТАЯ!" if count%5==0 else "МОЯ!")
				if count==15: change("success")
			else:
				misses+=1
				drop_combo()
				sound("break")
				burst(Vector3(target.x,.6,.48-pos.y),Color.AQUAMARINE)
				ui.pop("ВДРЕБЕЗГИ!")
				if misses>=8+int(rank_id()>=2):
					reason="miss"
					finish_level(false)
		if flight>launch_time+.38:
			flight=-1
			stage=mini(3,1+int(count/5.0))
			launch_time=[0,.52,.61,.43][stage]
	var ready=flight<0
	prize_ring.visible=count%5==4
	obj.supply.visible=flight<launch_time
	var u=clampf(flight/launch_time,0,1)
	obj.supply.position=arc(u,target.x)
	obj.supply.rotation=Vector3(TAU*u,-.32,.34)
	for i in 10:
		var point=obj["arc"+str(i)]
		point.visible=ready
		point.position=arc((i+1)/11.0,cursor().x)

func arc(u,x):
	var hand=1.31 if stage==1 else -1.47 if stage==2 else 2.1*sin(time*2)
	return Vector3(lerpf(hand,x,u),lerpf(1.19,1.09,u)+(4.05+stage*.48)*u*(1-u),lerpf(7.45,.48,u)-pos.y)


func tick(dt,axis):
	if mode=="chapters": return
	age+=dt
	time+=dt
	hiccup-=dt
	safe-=dt
	chain_time-=dt
	if chain_time<=0: combo=0
	step_time-=dt
	shake*=exp(-6*dt)
	if lv==1: streets()
	if lv==2: lake.update(time,dt)
	if lv==8:
		bar.update(dt,axis)
		return
	if lv==9 and mode not in ["drink","menu","chapters"]:
		if mode in ["durak","success"]:
			elapsed+=dt
			buzz=move_toward(buzz,clampf(.08+.8*count/15.0+elapsed/LIMIT[lv]*1.55,buzz,1),dt*.12)
			if mode=="durak" and elapsed>=LIMIT[lv]:
				reason="timeout"
				finish_level(false)
				return
		durak.update(dt,axis)
		return
	if mode in ["walk","football","charge","ram","rebound","catch","boss","hill"]:
		elapsed+=dt
		var progress=[0,(stage-1+pos.y/56)/3,(stage-1+pos.y/60)/3,count/24.0,count/5.0,count/15.0,count/18.0,pos.y/540.0][lv]
		buzz=move_toward(buzz,clampf(.08+.8*maxf(progress,elapsed/LIMIT[lv]*1.55)+elapsed*.003,buzz,1),dt*.12)
		if elapsed>=LIMIT[lv]:
			reason="timeout"
			finish_level(false)
			return
	if mode in ["football","catch"]:
		aim+=axis*dt*Vector2(7.37,5.13)
		aim=aim.clamp(Vector2(-6.55,.41),Vector2(6.55,5.54))
	match mode:
		"drink":
			if age-dt<.55 and age>=.55: sound("gulp")
			if age>=2.29:
				if obj.has("house"): obj.house.hide()
				pos.y=.1
				actor.rotation.y=0
				change("hill" if lv==7 else "boss" if lv==6 else "durak" if lv==9 else "walk")
				if lv==6: boss.begin()
				if lv==9: durak.begin()
		"walk": walk(dt,axis)
		"delivery":
			if age>1.32:
				stage+=1
				lives=mini(lives+1,3+int(rank_id()>=2))
				checkpoint=Vector2.ZERO
				pos=Vector2.ZERO
				actor.rotation.y=0
				street_offset+=.68
				build_route()
				change("walk")
		"football": shoot(dt)
		"glazier":
			if age>1.2:
				stage+=1
				reset_panes()
				flight=-1
				obj.ball.show()
				obj.shadow.show()
				obj.ball.position=Vector3(.41,.34,9-finish)
				obj.shadow.position=Vector3(.41,.02,9-finish)
				change("football")
		"charge":
			if charging: pressure=minf(1,pressure+dt)
		"ram": ram(dt,axis)
		"rebound":
			var v=smoothstep(0,1,age)
			pos=Vector2(fall_x*(1-v),finish-lerpf(1.03,14,v))
			if age>1.1: change("charge")
		"catch": catch_bottle(dt)
		"hill": hill.update(dt,axis)
		"boss": boss.update(dt,axis)
		"crash":
			if reason=="red":
				obj.van.position.x=pos.x-9+age*22
				if age-dt<.302 and age>=.302: smash()
			if age>2.08:
				if lives<=0:
					finish_level(false)
				else:
					pos=checkpoint
					actor.rotation=Vector3.ZERO
					safe=1.5
					cross=-1
					reason=""
					if lv==1: obj.van.position.x=-30
					change("walk")
		"success":
			if age>(2.85 if lv==6 else 1.38): finish_level()

func camera_at(eye,focus,fov,ratio=1.0):
	var size=get_viewport().get_visible_rect().size
	cam.fov=rad_to_deg(2*atan(tan(deg_to_rad(fov*.5))*maxf(1,ratio*size.y/size.x)))
	cam.position=eye+Vector3(sin(time*91),cos(time*83)*.64,0)*shake*(.25 if reduced else 1.0)
	cam.look_at(focus)
	if not reduced: cam.rotate_z(.022*buzz*sin(time*1.9))

func pose():
	var z=-pos.y
	var p=PoseTarget.new()
	var run=clampf(vel.length()/5,0,1) if mode in ["walk","ram","catch"] else 0
	p.cycle_speed=lerpf(1.5,3.1,run)
	p.cycle_leg=42*run
	p.cycle_knee=53*run
	p.cycle_arm=29*run
	p.cycle_bob=.035*run
	p.tilt_roll=sin(time*2.9)*buzz*7.0
	p.tilt_fwd=run*9
	p.bob_amp=.009
	p.bob_freq=.84
	flakes.position=Vector3(0,9,z-10)
	actor.position=Vector3(pos.x,0,z)
	actor.visible=safe<=0 or fmod(time,.18)<.13
	obj.bottle.visible=lv==0 or (mode=="drink" and lv!=9)
	obj.bag.visible=lv>0 and lv<6 and mode!="drink" and mode!="crash" and mode!="lost" and mode!="catch"
	obj.blob.visible=lv<6 or mode=="drink"
	obj.blob.position=Vector3(pos.x,.019,z)
	$Sun.rotation_degrees=Vector3(-53,-38 if mode!="drink" else 135,0)
	var sip=0.0
	if lv==8:
		bar.pose(p)
	elif lv==9:
		durak.pose(p)
	elif lv==0 or mode=="drink":
		sip=smoothstep(.19,.64,age)-smoothstep(1.41,1.99,age) if lv else 0.0
		p.arm_down_r=23+58*sip
		p.arm_fwd_r=86+44*sip
		p.elbow_r=22-33*sip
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
		boss.pose(p)
	elif lv==7:
		hill.pose(p)
	elif lv<=2 or mode=="walk":
		var near=smoothstep(finish-12,finish-3,pos.y) if lv<=2 else 0
		camera_at(Vector3(pos.x*.8,(7.35 if lv==2 else 5.94)-near*2.14,z+6.58),Vector3(pos.x*.65,.54+near*1.85,z-(5.42 if lv==2 else 4.33)),56,.93)
		if mode in ["crash","lost"]:
			var f=1.0 if mode=="lost" else smoothstep(0,.66,age-(.302 if reason=="red" else 0.0))
			p.fall_down=f
			if reason=="hole":
				lake.dunk(self,p)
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
		if mode=="charge":
			p.tilt_fwd+=meter()*26
			p.squash=1-.17*meter()
		if mode=="rebound": obj.door.rotation.x=-.08*sin(age*41)*exp(-age*6)
		if door_hp<=0:
			obj.door.visible=age<.4 and mode!="done"
			obj.door.rotation.x=-1.72*smoothstep(0,.4,age)
			actor.rotation.y=PI
			p.fall_down=.77
		camera_at(Vector3(pos.x*.67,2.94-clampf((pos.y-finish+14)/13.0,0,1)*.82,z+5.46),Vector3(0,1.59,z-6),56,1.03)
	elif lv==5:
		var grab=smoothstep(-.13,0,flight-launch_time)-smoothstep(.14,.37,flight-launch_time)
		p.arm_fwd_l=grab*85
		p.arm_fwd_r=grab*85
		p.elbow_r=grab*78
		p.elbow_l=grab*78
		obj.bottle.visible=caught and flight>=launch_time and flight<launch_time+.33
		camera_at(Vector3(0,1.93,z+10.38),Vector3(0,2.13,z),43,1.42)
	if mode=="walk": p.arm_down_l=44
	body.set_target(p)
	obj.bag.position=body.get_bone_global_position(&"LeftHand")+Vector3.UP*.05
	obj.bag.rotation=Vector3(sin(time*12)*run*.21,actor.rotation.y,0)
	obj.bottle.position=body.get_right_hand_position()+actor.basis.z*-.058
	obj.bottle.rotation=Vector3(0,0 if lv==0 or lv==5 and mode!="drink" else PI,.14-1.98*sip)
	if sip>0:
		# Местная ось +Y кончается верхней гранью пробки. Учтён масштаб меша 1.28.
		var lips=body.mouth_position()
		obj.bottle.rotation.y=PI-.26*sip
		obj.bottle.position=obj.bottle.position.lerp(lips-obj.bottle.basis.y*.3575,sip)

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
	if mode not in ["bar","menu","chapters","shop","party","shift_end","done","lost","success"]:
		paused=not paused
		charging=false
		pressure=0
		reset_touch()
		body.set_process(not paused)
		world.process_mode=Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT
		flakes.speed_scale=0 if paused else 1
		ui.refresh()

func point(where):
	var hit=Plane(Vector3.BACK,-finish+.33 if lv==3 else -pos.y+.45).intersects_ray(cam.project_ray_origin(where),cam.project_ray_normal(where))
	if hit!=null: aim=Vector2(hit.x,hit.y)


# Отпускание мыши может попасть на кнопку интерфейса после начала разбега.
func _input(e):
	if charging and e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:
		release_charge()

func _unhandled_input(e):
	if e is InputEventKey and not e.echo:
		if not e.pressed:
			if e.physical_keycode in [KEY_SPACE,KEY_ENTER]: release_charge()
			return
		match e.physical_keycode:
			KEY_ESCAPE,KEY_P:
				match mode:
					"chapters","bar": start(0)
					"shop","party","shift_end": start(8)
					"done","lost": ui.command("chapters")
					_: pause_game()
			KEY_E:
				if mode=="walk" and lv==1: action()
			KEY_M: ui.command("mute")
			KEY_R:
				if lv in ROUTES and not paused: start(lv)
			KEY_1,KEY_2,KEY_3:
				if mode=="shift" and not paused: bar.serve(e.physical_keycode-KEY_1)
			KEY_SPACE,KEY_ENTER:
				if paused: pause_game()
				elif mode=="menu": ui.command("chapters")
				elif mode=="done": start(next_route())
				elif mode=="lost": start(lv)
				elif mode=="bar": bar.open_shift()
				elif mode=="shift_end": start(8)
				else: action()
	if paused: return
	if e is InputEventScreenTouch:
		if not e.pressed and move_touch==e.index:
			joy=Vector2.ZERO
			move_touch=-1
		elif e.pressed and mode in ["walk","ram","charge","hill","boss","shift"] and e.position.x<get_viewport().get_visible_rect().size.x*.47:
			move_touch=e.index
			origin=e.position
	if e is InputEventScreenDrag and move_touch==e.index:
		joy=((e.position-origin)*Vector2(1,-1)/85).limit_length()
	if e is InputEventMouseMotion and mode in ["football","catch"]: point(e.position)
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if not e.pressed: return
		if mode=="durak": durak.click(e.position)
		elif mode=="shift": bar.pick_lane(e.position)
		elif mode in ["football","catch"]:
			point(e.position)
			action()
		elif not (mode in ["charge","walk"] and DisplayServer.is_touchscreen_available()): action()

func simulate(seconds,axis=Vector2.ZERO):
	for j in roundi(seconds*90):
		tick(1.0/90,axis)
	pose()
	ui.update_hud()


func check():
	await preload("res://scripts/session_test.gd").new().run(self)

