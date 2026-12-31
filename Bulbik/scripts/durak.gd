extends Node3D
const P=preload("res://scripts/world/props.gd")
# Подкидной дурак один на один: Бульбик против миньона.
# Сцена, правила и интерфейс разделены: этот скрипт строит комнату и карты,
# хранит колоду и руки, а наружу отдаёт только update(), pose(), play(), take() и click().
const RANKS=["","","","","","","6","7","8","9","10","В","Д","К","Т"]
const SUITS=["ЧЕРВИ","БУБНЫ","ПИКИ","ТРЕФЫ"]
const RED="d32c3c"
const DARK="22294a"
const CARD_SCALE=1.1
const HAND_SIZE=6

var g
var deck=[]
var player_hand=[]
var minion_hand=[]
var table=[]
var trump=0
var attacker="player"
var turn=""
var wait=0.0
var discard=0
var player_won=false
var views={}
var minion
var lamp_glow
var hop=0.0

func setup(game):
	g=game
	var props=P.node(self)
	# Пол и ковёр под столом.
	for i in 17:
		P.part(props,"box",Vector3(i*.86-6.88,-.13,0),Vector3(.84,.26,11.8),["8a5238","774530","93593c"][i%3])
	P.part(props,"box",Vector3(0,.015,.5),Vector3(4.9,.03,5.9),"9c3b4c")
	P.part(props,"box",Vector3(0,.022,.5),Vector3(4.2,.03,5.2),"d09244")
	P.part(props,"box",Vector3(0,.028,.5),Vector3(3.9,.03,4.9),"a63f52")
	# Стены и панели.
	P.part(props,"box",Vector3(0,2.35,-5.9),Vector3(13.9,4.9,.3),"4a2c55")
	for i in 9:
		P.part(props,"box",Vector3(i*1.55-6.2,2.55,-5.72),Vector3(1.33,3.9,.1),"573469" if i%2 else "4f2e60")
	P.part(props,"box",Vector3(0,.62,-5.68),Vector3(13.4,1.24,.16),"6b3a45")
	P.part(props,"box",Vector3(0,1.28,-5.66),Vector3(13.4,.14,.22),"d79a46")
	for side in [-1,1]:
		P.part(props,"box",Vector3(side*6.9,2.35,0),Vector3(.3,4.9,11.9),"3d2448")
		P.part(props,"box",Vector3(side*6.72,.62,0),Vector3(.16,1.24,11.6),"5e3242")
		P.part(props,"box",Vector3(side*6.7,1.28,0),Vector3(.22,.14,11.6),"d79a46")
	# Потолок только над задней половиной: свет падает на стол спереди.
	P.part(props,"box",Vector3(0,4.76,-2.4),Vector3(13.9,.22,7.0),"2c1a3a")
	for z in [-4.9,-2.4,.1]:
		P.part(props,"box",Vector3(0,4.58,z),Vector3(13.6,.24,.3),"53294a")
	# Гирлянда на задней стене.
	for j in 19:
		var x=j-9.0
		var y=4.16+.24*cos(j*.8)
		P.part(props,"cyl",Vector3(x,(4.48+y)*.5,-5.2),Vector3(.024,4.48-y,.024),"1c1428")
		P.part(props,"ball",Vector3(x,y,-5.2),Vector3(.15,.2,.15),["ffd246","f86f50","3de9e2"][j%3],true)
	# Вывеска.
	P.part(props,"box",Vector3(0,2.14,-5.66),Vector3(4.6,1.14,.18),"241433")
	P.part(props,"box",Vector3(0,2.14,-5.56),Vector3(4.34,.92,.12),"8f2350")
	for side in [-1,1]:
		P.part(props,"box",Vector3(side*2.15,2.14,-5.5),Vector3(.055,1.0,.08),"ffb03a",true)
		P.part(props,"box",Vector3(0,2.14+side*.44,-5.5),Vector3(4.34,.055,.08),"ffb03a",true)
	P.sign3(props,Vector3(0,2.13,-5.47),"★  ДУРАК  •  БУЛЬБИК  ★","fff59a",.0054)
	# Афиши по бокам.
	for side in [-1,1]:
		P.part(props,"box",Vector3(side*5.15,2.6,-5.68),Vector3(1.5,1.95,.12),"e5c57d")
		P.part(props,"box",Vector3(side*5.15,2.6,-5.6),Vector3(1.26,1.71,.1),"7c2d4c")
	P.sign3(props,Vector3(-5.15,2.66,-5.54),"БИТО!","ffe07a",.0072)
	P.sign3(props,Vector3(5.15,2.66,-5.54),"БЕРИ!","ffb46b",.0072)
	# Лампа над правым краем стола, чтобы не закрывать миньона.
	P.part(props,"cyl",Vector3(2.28,3.6,-.1),Vector3(.045,2.1,.045),"1a1326")
	var shade=P.part(props,"cone",Vector3(2.28,2.58,-.1),Vector3(1.2,.52,1.2),"ff9f38")
	shade.rotation.x=PI
	P.part(props,"cyl",Vector3(2.28,2.85,-.1),Vector3(.19,.13,.19),"ffd467")
	lamp_glow=P.part(self,"ball",Vector3(2.28,2.3,-.1),Vector3(.32,.32,.32),"fff1b0",true)
	# Стол.
	P.part(props,"cyl",Vector3(0,.42,0),Vector3(.5,.84,.5),"6b3a2b")
	P.part(props,"cyl",Vector3(0,.06,0),Vector3(1.3,.12,1.3),"552c24")
	P.part(props,"cyl",Vector3(0,.87,0),Vector3(3.5,.14,3.5),"2f7d55")
	P.part(props,"ring",Vector3(0,.9,0),Vector3(3.74,1.2,3.74),"c98b43")
	P.part(props,"ring",Vector3(0,.945,0),Vector3(1.25,.28,1.25),"e8c15a",true)
	P.batch(props)
	minion=P.fan(self,Vector3(0,0,-2.66),1.64)
	minion.bow=2.0
	minion.face_towards(Vector3(0,0,4.0))
	minion.snap_facing()

func begin():
	deck=[]
	var next_id=0
	for suit in 4:
		for rank in range(6,15):
			deck.append({"rank":rank,"suit":suit,"id":next_id})
			next_id+=1
	deck.shuffle()
	player_hand=[]
	minion_hand=[]
	table=[]
	discard=0
	player_won=false
	hop=0.0
	for i in HAND_SIZE:
		player_hand.append(deck.pop_back())
		minion_hand.append(deck.pop_back())
	trump=deck[0].suit
	attacker="player"
	turn="player_attack"
	wait=0.0
	sort_hands()
	for key in views.keys():
		views[key].node.queue_free()
	views.clear()
	g.message="ТВОЙ ХОД — АТАКУЙ"
	g.ui.pop("ДАМА ПИК!")
	sync(0.0)

func suit_name(s):
	return SUITS[s]

func card_less(a,b):
	var ta=1 if a.suit==trump else 0
	var tb=1 if b.suit==trump else 0
	if ta!=tb: return ta<tb
	if a.suit!=b.suit: return a.suit<b.suit
	return a.rank<b.rank

func sort_hands():
	player_hand.sort_custom(card_less)

func beats(card,other):
	if card.suit==other.suit: return card.rank>other.rank
	return card.suit==trump

func lowest_index(hand):
	if hand.is_empty(): return -1
	var best=0
	for i in hand.size():
		var c=hand[i]
		var b=hand[best]
		var ctr=1 if c.suit==trump else 0
		var btr=1 if b.suit==trump else 0
		if ctr<btr or (ctr==btr and c.rank<b.rank): best=i
	return best

func find_beat(hand,attack):
	var best=-1
	for i in hand.size():
		var c=hand[i]
		if not beats(c,attack): continue
		if best<0:
			best=i
			continue
		var b=hand[best]
		var ctr=1 if c.suit==trump else 0
		var btr=1 if b.suit==trump else 0
		if ctr<btr or (ctr==btr and c.rank<b.rank): best=i
	return best

func draw_up():
	while player_hand.size()<HAND_SIZE and deck.size()>0:
		player_hand.append(deck.pop_back())
	while minion_hand.size()<HAND_SIZE and deck.size()>0:
		minion_hand.append(deck.pop_back())
	sort_hands()

func play(index):
	if g.mode!="durak" or index<0 or index>=player_hand.size(): return false
	if turn=="player_attack":
		if not table.is_empty(): return false
		var card=player_hand.pop_at(index)
		table.append([card,null])
		turn="minion_defend"
		wait=.82
		g.message="МИНЬОН ДУМАЕТ…"
		g.sound("pop")
		return true
	if turn=="player_defend":
		var attack=table[0][0]
		var card=player_hand[index]
		if not beats(card,attack):
			g.sound("thud")
			g.ui.pop("НЕ БЬЁТ!")
			return false
		player_hand.remove_at(index)
		table[0][1]=card
		g.sound("pop")
		resolve_beat("player")
		return true
	return false

func take():
	if g.mode!="durak" or turn!="player_defend": return false
	player_hand.append(table[0][0])
	table.clear()
	draw_up()
	g.misses+=1
	g.drop_combo()
	g.sound("thud")
	g.ui.pop("БЕРУ!")
	attacker="minion"
	after_round()
	return true

func action():
	take()

func resolve_beat(defender):
	table.clear()
	discard+=2
	draw_up()
	if defender=="player":
		attacker="player"
		g.count+=1
		g.reward(4)
		g.ui.pop("БИТО!")
		g.sound("glass")
	else:
		attacker="minion"
		hop=1.0
		g.sound("thud")
		g.ui.pop("ОТБИЛСЯ!")
	after_round()

func minion_attack():
	var index=lowest_index(minion_hand)
	var card=minion_hand.pop_at(index)
	table.append([card,null])
	turn="player_defend"
	g.message="ПОБЕЙ ИЛИ ВОЗЬМИ"
	hop=1.0
	g.sound("pop")

func minion_defend():
	var attack=table[0][0]
	var index=find_beat(minion_hand,attack)
	if index>=0:
		var card=minion_hand.pop_at(index)
		table[0][1]=card
		g.sound("pop")
		resolve_beat("minion")
		return
	minion_hand.append(attack)
	table.clear()
	draw_up()
	hop=1.0
	g.count+=1
	g.reward(5)
	g.ui.pop("МИНЬОН БЕРЁТ!")
	g.sound("boing")
	after_round()

func after_round():
	if check_end(): return
	if attacker=="player":
		turn="player_attack"
		g.message="ТВОЙ ХОД — АТАКУЙ"
		wait=0.0
	else:
		turn="minion_attack"
		g.message="МИНЬОН АТАКУЕТ"
		wait=.85

func check_end():
	var player_empty=player_hand.is_empty()
	var minion_empty=minion_hand.is_empty()
	if player_empty:
		end_game(true)
		return true
	if minion_empty:
		end_game(false)
		return true
	return false

func end_game(won):
	turn="over"
	player_won=won
	g.message=""
	if won:
		g.sound("bell")
		g.ui.pop("МИНЬОН В ДУРАКАХ!")
		g.change("success")
	else:
		g.reason="durak"
		g.finish_level(false)

func update(dt,axis):
	if turn=="over":
		animate(dt)
		sync(dt)
		if g.mode=="success" and g.age>1.38: g.finish_level()
		return
	wait-=dt
	if wait<=0:
		if turn=="minion_attack": minion_attack()
		elif turn=="minion_defend": minion_defend()
	animate(dt)
	sync(dt)

func animate(dt):
	hop=maxf(0.0,hop-dt*2.8)
	if is_instance_valid(minion):
		minion.position.y=.32*sin(clampf(hop,0.0,1.0)*PI)
	if is_instance_valid(lamp_glow):
		lamp_glow.scale=Vector3.ONE*(.44+.035*sin(g.time*3.4))

func click(screen_pos):
	if g.mode!="durak" or turn not in ["player_attack","player_defend"]: return
	var best=-1
	var best_dist=1e9
	var radius=60.0
	for i in player_hand.size():
		var v=views.get("p"+str(player_hand[i].id))
		if v==null: continue
		var center=g.cam.unproject_position(v.node.global_position)
		var edge=g.cam.unproject_position(v.node.global_position+v.node.global_transform.basis.x*.32)
		var d=center.distance_to(screen_pos)
		radius=maxf(34.0,center.distance_to(edge)*1.55)
		if d<radius and d<best_dist:
			best_dist=d
			best=i
	if best>=0: play(best)

func add_suit(parent,suit,at,col):
	var e=P.node(parent,at)
	match suit:
		0:
			P.part(e,"ball",Vector3(-.06,0,-.04),Vector3(.17,.016,.17),col)
			P.part(e,"ball",Vector3(.06,0,-.04),Vector3(.17,.016,.17),col)
			P.part(e,"box",Vector3(0,0,.045),Vector3(.215,.016,.215),col).rotation.y=PI/4
		1:
			P.part(e,"box",Vector3.ZERO,Vector3(.26,.016,.26),col).rotation.y=PI/4
		2:
			P.part(e,"box",Vector3(0,0,-.03),Vector3(.23,.016,.23),col).rotation.y=PI/4
			P.part(e,"ball",Vector3(-.06,0,.04),Vector3(.16,.016,.16),col)
			P.part(e,"ball",Vector3(.06,0,.04),Vector3(.16,.016,.16),col)
			P.part(e,"box",Vector3(0,0,.15),Vector3(.06,.016,.16),col)
		3:
			P.part(e,"ball",Vector3(0,0,-.075),Vector3(.145,.016,.145),col)
			P.part(e,"ball",Vector3(-.075,0,.025),Vector3(.145,.016,.145),col)
			P.part(e,"ball",Vector3(.075,0,.025),Vector3(.145,.016,.145),col)
			P.part(e,"box",Vector3(0,0,.15),Vector3(.055,.016,.17),col)

func build_card(card):
	var n=Node3D.new()
	var col=RED if card.suit<2 else DARK
	P.part(n,"box",Vector3.ZERO,Vector3(.64,.036,.92),"fff4df")
	P.part(n,"box",Vector3(0,.014,0),Vector3(.58,.02,.86),"fffdf6")
	var corner=P.node(n,Vector3(-.2,.032,-.3))
	var top=P.sign3(corner,Vector3.ZERO,RANKS[card.rank],col,.0031)
	top.rotation.x=-PI/2
	add_suit(n,card.suit,Vector3(0,.03,.07),col)
	n.scale=Vector3.ONE*CARD_SCALE
	return n

func build_back():
	var n=Node3D.new()
	P.part(n,"box",Vector3.ZERO,Vector3(.64,.036,.92),"22397a")
	P.part(n,"box",Vector3(0,.018,0),Vector3(.54,.014,.82),"e8c56a")
	P.part(n,"box",Vector3(0,.024,0),Vector3(.48,.014,.76),"2f4f9e")
	P.part(n,"box",Vector3(0,.034,0),Vector3(.2,.014,.2),"f0cf7e").rotation.y=PI/4
	for sx in [-1,1]:
		for sz in [-1,1]:
			P.part(n,"box",Vector3(sx*.17,.033,sz*.27),Vector3(.08,.012,.08),"f0cf7e").rotation.y=PI/4
	n.scale=Vector3.ONE*CARD_SCALE
	return n

func sync(dt):
	var want={}
	var count=player_hand.size()
	var step=minf(.68,4.3/maxf(1.0,float(count-1))) if count>1 else .68
	var defend=turn=="player_defend" and not table.is_empty()
	for i in count:
		var card=player_hand[i]
		var off=i-(count-1)*.5
		var lift=.1 if defend and beats(card,table[0][0]) else 0.0
		want["p"+str(card.id)]={"card":card,"up":true,"pos":Vector3(.1+off*step,.88+.06*cos(off*.62)+lift,2.12-.05*absf(off)),"rot":Vector3(.78,-off*.08,-off*.07)}
	if not table.is_empty():
		want["ta"]={"card":table[0][0],"up":true,"pos":Vector3(-.36,1.01,-.3),"rot":Vector3(.3,.07,0)}
		if table[0][1]!=null:
			want["td"]={"card":table[0][1],"up":true,"pos":Vector3(.36,1.05,-.3),"rot":Vector3(.32,-.1,0)}
	var backs=minion_hand.size()
	for i in backs:
		var card=minion_hand[i]
		var off=i-(backs-1)*.5
		want["m"+str(card.id)]={"card":card,"up":false,"pos":Vector3(1.05+off*.25,1.12-absf(off)*.02,-2.05),"rot":Vector3(.78,off*.08,-off*.06)}
	for j in mini(3,maxi(0,deck.size()-1)):
		want["deck"+str(j)]={"card":null,"up":false,"pos":Vector3(1.6,.956+j*.045,.04),"rot":Vector3(0,.03*j,0)}
	if deck.size()>0:
		want["trump"]={"card":deck[0],"up":true,"pos":Vector3(2.04,.962,.2),"rot":Vector3(.06,PI/2,0)}
	var keep={}
	for key in want:
		var target=want[key]
		var view=views.get(key)
		var id=target.card.id if target.card!=null else -1
		if view==null or view.id!=id or view.up!=target.up:
			if view!=null: view.node.queue_free()
			var node=build_card(target.card) if target.up else build_back()
			add_child(node)
			node.position=target.pos
			node.rotation=target.rot
			view={"node":node,"pos":target.pos,"rot":target.rot,"id":id,"up":target.up}
			views[key]=view
		else:
			view.pos=target.pos
			view.rot=target.rot
		keep[key]=true
	for key in views.keys():
		if not keep.has(key):
			views[key].node.queue_free()
			views.erase(key)
	if dt>0:
		var k=1.0-exp(-dt*16.0)
		for key in views:
			var view=views[key]
			view.node.position=view.node.position.lerp(view.pos,k)
			view.node.rotation=view.node.rotation.lerp(view.rot,k)

func pose(p):
	var celebrating=player_won and g.mode in ["success","done"]
	var sad=not player_won and g.mode in ["lost"]
	g.actor.position=Vector3(-2.3,0,1.04)
	g.actor.rotation.y=-1.12
	p.arm_down_l=-16 if celebrating else 32
	p.arm_down_r=-16 if celebrating else 32
	p.arm_fwd_l=28 if celebrating else 58
	p.arm_fwd_r=28 if celebrating else 58
	p.tilt_roll=sin(g.time*(5.0 if celebrating else 3.4))*(9 if celebrating else 4)
	p.tilt_fwd=15 if sad else 6
	p.head_nod=24 if sad else -5 if turn=="player_defend" else 0
	g.flakes.position=Vector3(0,9,20)
	g.camera_at(Vector3(.2,4.95,8.65),Vector3(0,.98,-.28),46,1.24)
