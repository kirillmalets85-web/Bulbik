extends Node3D
const P=preload("res://scripts/world/props.gd")
const Finale=preload("res://scripts/showdown.gd")
const RANKS=["","","","","","","6","7","8","9","10","В","Д","К","Т"]
const SUITS=["ЧЕРВИ","БУБНЫ","ПИКИ","ТРЕФЫ"]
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
var limit=6
var taking=false
var finale
var board
var rounds=0
var stool
var desk
var deal_time=0.0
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
	P.sign3(props,Vector3(0,2.13,-5.47),"★   Буль-Буль   ★","fff59a",.0054)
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
	desk=P.node(self)
	P.part(desk,"cyl",Vector3(0,.42,0),Vector3(.5,.84,.5),"6b3a2b")
	P.part(desk,"cyl",Vector3(0,.06,0),Vector3(1.3,.12,1.3),"552c24")
	P.part(desk,"cyl",Vector3(0,.87,0),Vector3(4.1,.14,2.44),"17534b")
	P.part(desk,"ring",Vector3(0,.9,0),Vector3(4.46,1.44,2.68),"a3572e")
	P.part(desk,"ring",Vector3(0,.945,0),Vector3(3.38,.18,1.95),"4f9b75")
	for side in [-1,1]:
		for j in 3:
			var x=side*(2.95+j*.53)
			P.part(props,"box",Vector3(x,1.42,-5.13),Vector3(.56,.114,.65),"6f3534")
			P.snack(props,2,Vector3(x,1.69,-5.12))
		for j in 4:
			var pips=P.part(desk,"cyl",Vector3(side*(1.28+j*.076),.974,.49+j*.042),Vector3(.19,.062,.19),"eaa74d" if j%2 else "eb4134")
			pips.rotation.y=j*.72
		var key=OmniLight3D.new()
		key.position=Vector3(2.6*side,2.83,1.55)
		key.light_color=Color("ffd18c" if side>0 else "ff9669")
		key.light_energy=.83
		key.omni_range=5.3
		add_child(key)
	stool=P.node(self,Vector3(-3.52,0,-1.1))
	P.part(stool,"cyl",Vector3(0,.56,0),Vector3(.73,.134,.73),"7a3927")
	P.part(stool,"cyl",Vector3(0,.655,0),Vector3(.72,.092,.72),"d74641")
	for x in [-.21,.21]:
		for z in [-.21,.21]:
			P.part(stool,"cyl",Vector3(x,.26,z),Vector3(.082,.54,.082),"bf7d3c")
	P.batch(props)
	P.batch(desk)
	minion=P.fan(self,Vector3(1.46,0,-1.25),1.82)
	minion.bow=2.0
	minion.face_towards(Vector3(-1.4,1,1.54))
	minion.snap_facing()


func begin():
	deck.clear()
	for suit in 4:
		for rank in range(6,15):
			deck.append({"rank":rank,"suit":suit,"id":deck.size()})
	deck.shuffle()
	player_hand.clear()
	minion_hand.clear()
	table.clear()
	discard=0
	player_won=false
	rounds=0
	deal_time=.62
	for i in HAND_SIZE:
		player_hand.append(deck.pop_back())
		minion_hand.append(deck.pop_back())
	trump=deck[0].suit
	var low=16
	attacker=["player","minion"].pick_random()
	for hand in [player_hand,minion_hand]:
		for card in hand:
			if card.suit==trump and card.rank<low:
				low=card.rank
				attacker="player" if hand==player_hand else "minion"
	player_hand.sort_custom(card_less)
	new_trick()
	g.sound("card")

func card_less(a,b):
	if (a.suit==trump)!=(b.suit==trump): return b.suit==trump
	return a.rank<b.rank if a.suit==b.suit else a.suit<b.suit

func beats(card,other):
	return card.rank>other.rank if card.suit==other.suit else card.suit==trump

func matches(card):
	for pair in table:
		if card.rank==pair[0].rank or (pair[1]!=null and pair[1].rank==card.rank): return true
	return false

func legal(card):
	match turn:
		"player_attack": return true
		"player_add": return table.size()<limit and matches(card)
		"player_defend": return beats(card,table.back()[0])
	return false

func value(card):
	return card.rank+(15 if card.suit==trump else 0)

func best_move(hand):
	var best=-1
	var cost=100
	for i in hand.size():
		var c=hand[i]
		if turn.ends_with("defend") and not beats(c,table.back()[0]): continue
		if turn.ends_with("add") and not matches(c): continue
		var v=value(c)
		if turn.ends_with("attack"):
			for other in hand:
				if other.id!=c.id and other.rank==c.rank: v-=2
		if v<cost:
			best=i
			cost=v
	return best

func set_turn(state,delay=0.0):
	turn=state
	wait=delay
	g.message={
		"player_attack":"Твой ход  •  Выбери карту",
		"player_defend":"Отбей карту или забери стол",
		"player_add":"Миньон берёт! Подкинь ещё или отдай" if taking else "Подкинь тот же номинал или нажми «Бито»",
		"minion_attack":"Ход миньона",
		"minion_defend":"Миньон отбивается…",
		"minion_add":"Миньон подкидывает…",
		"collect":("Забираешь стол" if attacker=="minion" else "Миньон берёт!") if taking else "Бито!",
	}.get(turn,"")

func new_trick():
	taking=false
	rounds+=1
	limit=mini(HAND_SIZE,minion_hand.size() if attacker=="player" else player_hand.size())
	set_turn(attacker+"_attack",.69 if attacker=="minion" else 0.0)

func add_or_end():
	var hand=player_hand if attacker=="player" else minion_hand
	if table.size()>=limit or not hand.any(matches):
		set_turn("collect",.63)
	else:
		set_turn(attacker+"_add",.61 if attacker=="minion" else 0.0)

func play(index):
	if g.mode!="durak" or g.paused or index<0 or index>=player_hand.size(): return false
	if not legal(player_hand[index]):
		if turn.begins_with("player"):
			g.sound("thud")
			g.ui.pop("НЕ БЬЁТ!" if turn=="player_defend" else "НЕТ НА СТОЛЕ!")
		return false
	var card=player_hand.pop_at(index)
	g.sound("card")
	if turn=="player_defend":
		table.back()[1]=card
		add_or_end()
	else:
		table.append([card,null])
		if taking: add_or_end()
		else: set_turn("minion_defend",.65)
	return true

func take():
	if g.paused or g.mode!="durak" or turn!="player_defend": return false
	g.misses+=1
	g.drop_combo()
	taking=true
	g.sound("thud")
	add_or_end()
	return true

func action():
	if g.mode!="durak" or g.paused: return
	if turn=="player_add": set_turn("collect",.36)
	elif turn=="player_defend": take()

func computer():
	var idx=best_move(minion_hand)
	hop=1.0
	if turn=="minion_defend":
		# Пока есть запас, не тратим старший козырь на одну дешёвую карту.
		if idx<0 or (deck.size()>6 and table.size()==1 and value(minion_hand[idx])>=27 and table[0][0].rank<10 and minion_hand.size()<=6):
			taking=true
			g.sound("boing")
		else:
			table.back()[1]=minion_hand.pop_at(idx)
			g.sound("card")
		add_or_end()
	elif idx<0 or (turn=="minion_add" and deck.size()>2 and minion_hand[idx].suit==trump):
		set_turn("collect",.48)
	else:
		table.append([minion_hand.pop_at(idx),null])
		g.sound("card")
		if taking: add_or_end()
		else: set_turn("player_defend")

func collect_table():
	var first=player_hand if attacker=="player" else minion_hand
	var second=minion_hand if attacker=="player" else player_hand
	var n=table.size()
	for pair in table:
		for c in pair:
			if c==null: continue
			if taking: second.append(c)
			else: discard+=1
	table.clear()
	for hand in [first,second]:
		while hand.size()<HAND_SIZE and deck: hand.append(deck.pop_back())
	player_hand.sort_custom(card_less)
	if not taking: attacker="player" if attacker=="minion" else "minion"
	if attacker=="player":
		g.count+=1
		g.reward(3+n+int(taking))
	g.sound("card")
	if player_hand.is_empty() and minion_hand.is_empty():
		begin()
		g.ui.pop("НИЧЬЯ! ПЕРЕСДАЧА")
	elif player_hand.is_empty() or minion_hand.is_empty(): end_game(player_hand.is_empty())
	else: new_trick()

func end_game(won):
	if turn=="over": return
	turn="over"
	player_won=won
	if not won and not g.reason: g.reason="durak"
	finale=Finale.new()
	add_child(finale)
	finale.setup(g,self,won)
	g.change("finale")

func update(dt):
	if g.mode=="finale":
		finale.update(dt)
		return
	if g.mode!="durak": return
	deal_time=maxf(0,deal_time-dt)
	wait-=dt
	if wait<=0:
		if turn.begins_with("minion"): computer()
		elif turn=="collect": collect_table()
	if g.mode!="durak": return
	hop=maxf(0,hop-dt*2.8)
	minion.position.y=.14*sin(hop*PI)
	lamp_glow.scale=Vector3.ONE*(.4+.02*sin(g.time*3.4))

func pose(p):
	if finale:
		finale.pose(p)
		return
	g.actor.position=Vector3(-1.44,.31,-1.19)
	g.actor.rotation=Vector3(0,-2.36,0)
	p.arm_down_l=41
	p.arm_down_r=42
	p.arm_fwd_l=59
	p.arm_fwd_r=75
	p.tilt_roll=sin(g.time*3.4)*3
	p.head_nod=-8 if turn=="player_defend" else 0
	g.camera_at(Vector3(0,3.04,5.55),Vector3(0,.91,-.78),37,1.36)
