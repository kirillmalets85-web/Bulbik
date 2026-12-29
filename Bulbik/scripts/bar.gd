extends Node3D
const P=preload("res://scripts/world/props.gd")
const NAMES=["Огурец","Драник","Рассол"]
const COLORS=["b6ef50","ffc755","65edee"]
const TITLES=["Подвал","Рюмочная","Бар района","Клуб «У Дна»","Дворец похмелья"]
const ITEMS=["Холодильник","Караоке","Золотая касса","Магнит для тары"]
const PERKS=["+1,2 с терпения гостям","+25% славы за смену","+10% бульбаксов с вылазок","Шире подбор и ловля бутылок"]
const COSTS=[42,60,75,45]
const LIMIT=40.0
var g
var lanes=[]
var lane=1
var shots=[]
var waiting=-1
var throw_time=0.0
var gain=0
var tipped=0
var prev_rank=0
var banquet=false
var target=0
var price_paid=0
var won=false
const BILLS=[120,200,300]
const QUOTAS=[10,14,18]

func bill():
	return BILLS[mini(g.parties,2)]

func quota():
	return QUOTAS[mini(g.parties,2)]

var best=0
var selected
var disco
var patrons=[]
var last_axis=0
var decors
var trophies
var bulbs=[]

func price(i):
	return COSTS[i]*(1+g.upgrades[i])

func fee():
	return 0 if g.shifts==0 else 15

func buy(i):
	if g.mode!="shop" or i<0 or i>3 or g.upgrades[i]>=3 or g.bank<price(i): return
	g.bank-=price(i)
	g.upgrades[i]+=1
	g.sound("glass")
	g.save()
	decorate()
	g.ui.refresh()
	g.ui.pop("УСТАНОВЛЕНО!")

func setup(game):
	g=game
	var room=P.node(self)
	# Потолок и вторая гирлянда видны также на высоком экране.
	P.part(room,"box",Vector3(0,6.04,-.7),Vector3(20,.15,12),"392138")
	for z in [-4,-1,2,5]:
		P.part(room,"box",Vector3(0,5.85,z),Vector3(20,.29,.23),"672f38")
		for j in 15:
			var x=j-7
			var y=5.52+.21*cos(j*.86)
			P.part(room,"cyl",Vector3(x,(5.7+y)*.5,z),Vector3(.025,5.7-y,.025),"191420")
			P.part(room,"ball",Vector3(x,y,z),Vector3(.14,.19,.14),["ffd246","f86f50","3de9e2"][j%3],true)
	for j in 26:
		P.part(room,"box",Vector3(j*.75-9.375,-.12,-1),Vector3(.73,.23,17),["804334","653533","713939"][j%3])
	P.part(room,"box",Vector3(0,3,-6.2),Vector3(21,7,.38),"352040")
	for i in 21:
		P.part(room,"box",Vector3(i-10,2.7,-5.94),Vector3(.91,6,.14),"4e2942" if i%2 else "602f45")
		bulbs.append(P.part(self,"ball",Vector3(i-10,4.43+.4*cos(i*1.24),-4.9),Vector3.ONE*.21,["ff447b","ffdc65","39eee3"][i%3],true))
	P.part(room,"box",Vector3(0,3.27,-5.64),Vector3(8.42,1.88,.32),"291936")
	for side in [-1,1]:
		P.part(room,"box",Vector3(side*4.06,3.27,-5.21),Vector3(.05,1.65,.03),"ffaf38",true)
		P.part(room,"box",Vector3(0,3.27+side*.81,-5.21),Vector3(8.17,.05,.03),"ffaf38",true)
	P.part(room,"box",Vector3(0,3.27,-5.38),Vector3(8.13,1.58,.23),"ad2857")
	P.sign3(room,Vector3(0,3.26,-5.15),"★   БУЛЬБАР   •   У ДНА   ★","fff59a",.0096)
	for side in [-1,1]:
		for j in 3:
			P.part(room,"box",Vector3(6*side,.87+j*1.05,-5.33),Vector3(3.42,.16,.74),"c56c40")
			for k in 7:
				var x=6*side+(.47*k-1.4)
				var col=["269d80","e06c24","30afb5"][(j+k)%3]
				P.part(room,"cyl",Vector3(x,1.17+j*1.05,-5.29),Vector3(.24,.48,.24),col)
				P.part(room,"cyl",Vector3(x,1.48+j*1.05,-5.29),Vector3(.12,.22,.12),col)
				P.part(room,"cyl",Vector3(x,1.13+j*1.05,-5.29),Vector3(.25,.17,.25),"ffd38c")
		for z in [-3.2,.0,3.2]:
			P.part(room,"cyl",Vector3(6*side,.45,z),Vector3(.28,.92,.28),"351e30")
			P.part(room,"cyl",Vector3(6*side,.86,z),Vector3(1.73,.15,1.73),"c47a39")
			P.snack(room,1,Vector3(6*side,.99,z+.12))
			P.snack(room,2,Vector3(6*side+.42,1.14,z-.13))
			var fan=P.fan(self,Vector3(6*side,0,z-.91),1.47)
			fan.face_towards(Vector3.ZERO)
			patrons.append(fan)
	for j in 3:
		var x=(j-1)*2.91
		P.part(room,"box",Vector3(x,.51,.16),Vector3(2.91,1.02,1.51),"803b38")
		P.part(room,"box",Vector3(x,1.08,.16),Vector3(2.88,.19,1.73),"dd8944")
		P.part(room,"box",Vector3(x,.83,.93),Vector3(2.76,.06,.1),"ffb934",true)
		for plank in 6:
			P.part(room,"box",Vector3(x-1.18+.47*plank,.43,.93),Vector3(.43,.69,.04),"a94d30" if plank%2 else "8a3c28")
		P.part(room,"cyl",Vector3(x,1.19,.2),Vector3(.92,.04,.92),"5e303a")
		var npc=P.fan(self,Vector3(x,0,-1.68),1.88)
		var tag=P.sign3(self,Vector3(x,2.49,-1.46),"","ffffff",.008)
		var bg=P.part(self,"box",Vector3(x,2.1,-1.48),Vector3(2.05,.16,.12),"271836")
		var patience=P.part(self,"box",Vector3(x,2.1,-1.39),Vector3(1.98,.1,.04),"a1f650",true)
		bg.hide()
		patience.hide()
		lanes.append({"npc":npc,"x":x,"text":tag,"patience":patience,"bg":bg,"order":-1,"left":.2,"max":1.0})
	selected=P.part(self,"ring",Vector3(0,1.23,.2),Vector3(1.14,1,1.14),"ffef56",true)
	selected.hide()
	P.batch(room)
	decorate()

func decorate():
	if decors: decors.free()
	decors=P.node(self)
	for i in 4:
		var x=[-4.55,4.55,-4.55,4.55][i]
		var z=-2.27 if i<2 else 1.25
		var lv=g.upgrades[i]
		if lv==0: continue
		var h=1.15+lv*.25
		P.part(decors,"box",Vector3(x,h*.5,z),Vector3(1.08,h,1.04),["71c2cf","372745","fda628","cd2954"][i])
		for j in lv:
			P.part(decors,"box",Vector3(x,.25+j*.22,z+.54),Vector3(.91,.08,.09),"ffe7a1",true)
		if i==0:
			P.part(decors,"box",Vector3(x+.34,h*.64,z+.63),Vector3(.079,.33,.13),"273652")
			P.part(decors,"box",Vector3(x,h*.69,z+.53),Vector3(.85,.57,.1),"eeffff")
		if i==1:
			P.part(decors,"cyl",Vector3(x,h*.71,z+.55),Vector3(.68,.08,.68),"ef3e80").rotation.x=PI/2
		if i==2:
			P.cap(decors,Vector3(x,h+.34,z))
			for j in 4:
				P.part(decors,"box",Vector3(x-.31+.204*j,h-.19,z+.55),Vector3(.16,.17,.13),"593839")
				P.part(decors,"box",Vector3(x-.31+.204*j,h-.17,z+.66),Vector3(.105,.085,.03),"fff2d4",true)
		if i==3:
			P.part(decors,"ring",Vector3(x,h+.14,z),Vector3.ONE*.84,"47cdd4").rotation.x=PI/2
			P.part(decors,"box",Vector3(x,h-.44,z+.532),Vector3(.87,.53,.06),"25304d")
			P.sign3(decors,Vector3(x,h-.44,z+.583),"ТАРА","5ffbcd",.0038)
	trophies=P.node(decors)
	for trophy in mini(3,g.parties):
		var pos=Vector3((trophy-1)*.91,1.25,.66)
		P.part(trophies,"cyl",pos,Vector3(.48,.09,.48),"402451")
		P.part(trophies,"cyl",pos+Vector3.UP*.15,Vector3(.12,.29,.12),"ffda4b")
		P.part(trophies,"ball",pos+Vector3.UP*.32,Vector3(.47,.32,.47),"ffcd33",true)
		for side in [-1,1]:
			P.part(trophies,"ring",pos+Vector3(.23*side,.33,0),Vector3.ONE*.25,"ffbc23").rotation.x=PI/2
	disco=P.node(decors,Vector3(0,4.57,-2.04))
	if g.rank_id()>=1 or g.upgrades[1]>0:
		P.part(disco,"ball",Vector3.ZERO,Vector3.ONE*.81,"ffc648")
		for i in 12:
			P.part(disco,"box",Vector3(.4*cos(i*PI/6),0,.4*sin(i*PI/6)),Vector3.ONE*.12,"fffacf",true)
	for i in g.rank_id():
		for s in [-1,1]:
			P.part(decors,"box",Vector3((.61+i*.95)*s,.5,.97),Vector3(.65,.31,.07),"ff507b",true)
			P.sign3(decors,Vector3((.61+i*.95)*s,.51,1.03),"★","ffe168",.0056)

func open_shift(party=false):
	if party and (g.mode!="party" or g.rep<35): return
	if not party and g.mode!="bar": return
	price_paid=bill() if party else fee()
	if g.bank<price_paid: return
	banquet=party
	target=quota() if party else 0
	g.bank-=price_paid
	g.shifts+=1
	prev_rank=g.rank_id()
	g.save()
	g.age=0
	for i in 3: order(i,2-i)
	g.change("shift")
	g.sound("bell")

func order(i,extra=0):
	var row=lanes[i]
	row.order=randi_range(0,2)
	row.second=(row.order+randi_range(1,2))%3 if banquet else -1
	row.max=maxf(4.0,8.3-g.age*.098-g.rank_id()*.21)+1.2*g.upgrades[0]+extra
	row.left=row.max
	if banquet: row.left*=.84
	row.max=row.left
	row.text.text=str(row.order+1)+"  "+NAMES[row.order]
	row.text.modulate=Color(COLORS[row.order])
	if banquet: row.text.text=str(row.order+1)+"  ›  "+str(row.second+1)

func pick_lane(at):
	var best_dist=INF
	for i in 3:
		var dx=abs(g.cam.unproject_position(lanes[i].npc.global_position).x-at.x)
		if dx<best_dist:
			best_dist=dx
			lane=i
	waiting=-1

func serve(kind):
	if g.mode!="shift" or g.paused or lanes[lane].order<0: return
	waiting=kind

func toss():
	var row=lanes[lane]
	var ok=waiting==row.order
	var plate=P.snack(self,waiting,Vector3(g.pos.x,1.44,1.8))
	shots.append([plate,0.0])
	if ok and row.second>=0:
		row.order=row.second
		row.second=-1
		row.text.text=str(row.order+1)+"  "+NAMES[row.order]
		row.text.modulate=Color(COLORS[row.order])
		g.sound("glass")
		waiting=-1
		throw_time=.18
		return
	if ok:
		g.count+=1
		g.combo=g.combo+1 if g.chain_time>0 else 1
		g.chain_time=3.2
		best=maxi(best,g.combo)
		g.sound("pop")
		row.text.text="ЕЩЁ!" if g.combo<4 else "×"+str(g.combo)+" !"
		row.order=-1
		row.left=1.62
		row.text.modulate=Color("ffcf32")
	else:
		g.sound("thud")
		g.drop_combo()
		g.misses+=1
		row.left=maxf(.3,row.left-1.5)
		g.ui.pop("НЕ ТО!")
	waiting=-1
	throw_time=.35

func update(dt,axis):
	disco.rotation.y+=dt*2.75
	trophies.visible=g.mode!="shift"
	for i in bulbs.size(): bulbs[i].scale=Vector3.ONE*(.2+.07*sin(g.time*4+i))
	selected.scale=Vector3.ONE*(1.3+.14*sin(g.time*9))
	for i in patrons.size():
		patrons[i].position.y=.16*abs(sin(g.time*4+i))
	for row in lanes:
		row.bg.visible=g.mode=="shift" and row.order>=0
		row.patience.visible=row.bg.visible
	selected.visible=g.mode=="shift"
	if g.mode!="shift": return
	if g.age>=LIMIT:
		gain=roundi((g.count+floori(best/3.0))*(1+.25*g.upgrades[1]))
		tipped=g.count+maxi(0,best-3)
		won=banquet and g.count>=target
		if won:
			g.parties+=1
			gain+=30
			tipped+=roundi(price_paid*.5)
		g.bank+=tipped
		g.rep+=gain
		var record="banquet_record" if banquet else "record"
		g.saved.set_value("bar",record,maxi(g.count,g.saved.get_value("bar",record,0)))
		g.save()
		g.change("shift_end")
		g.sound("bell")
		return
	var step=roundi(axis.x)
	if step!=0 and step!=last_axis:
		lane=clampi(lane+step,0,2)
		waiting=-1
	last_axis=step
	selected.position.x=lanes[lane].x
	g.pos.x=move_toward(g.pos.x,lanes[lane].x,dt*12)
	throw_time-=dt
	if waiting>=0 and throw_time<=0 and is_equal_approx(g.pos.x,lanes[lane].x):
		if lanes[lane].order>=0: toss()
		else: waiting=-1
	for i in 3:
		var row=lanes[i]
		row.left-=dt
		if row.order<0:
			row.npc.position.z=-1.68-1.16*sin(row.left*PI/1.62)
			row.npc.position.y=.32*abs(sin(row.left*6))
			if row.left<0: order(i)
		else:
			row.npc.position=Vector3(row.x,0,-1.68)
			row.patience.scale.x=maxf(.02,1.98*row.left/row.max)
			if row.left<0:
				g.misses+=1
				g.drop_combo()
				g.sound("thud")
				row.order=-1
				row.text.text="УШЁЛ!"
				row.left=1.62
	for j in range(shots.size()-1,-1,-1):
		var a=shots[j]
		a[1]+=dt*2.36
		a[0].position.z=1.8-3.4*a[1]
		a[0].position.y=1.4+sin(PI*a[1])*.76
		a[0].rotation.x=a[1]*TAU
		if a[1]>1:
			a[0].queue_free()
			shots.remove_at(j)

func pose(p):
	var working=g.mode=="shift"
	g.actor.position=Vector3(g.pos.x,0,2.03)
	g.actor.rotation.y=0 if working else PI-.24
	p.arm_down_l=39
	p.arm_fwd_r=42+maxf(0,throw_time)*250
	p.tilt_roll=sin(g.time*5)*6
	g.camera_at(Vector3(0,4.46 if working else 3.78,9.61),Vector3(0,1.38 if working else 1.0,-.65),49,1.24)

