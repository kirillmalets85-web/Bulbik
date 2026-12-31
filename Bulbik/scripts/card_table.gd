extends Control
## Экранная плоскость стола. Рисование и нажатия используют одни и те же рамки карт.
const CREAM=Color("fff6e4")
const DARK=Color("1a1931")
const GOLD=Color("ffd45f")
const MINT=Color("78ffcb")
var ui
var d
var rects={}
var visible_cards=[]
var hovered=-1
var selected=-1
var locations={}
var boxes={}

func setup(layer):
	ui=layer
	d=ui.g.durak
	d.board=self
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(ui.width,ui.height)
	layout(1)

func _process(dt):
	if not is_instance_valid(d) or ui.g.paused or ui.g.mode!="durak": return
	layout(dt)
	queue_redraw()

func fly(id,goal,from,dt):
	var rect=locations.get(id,Rect2(from,goal.size*.61))
	var k=1-exp(-dt*18)
	rect=Rect2(rect.position.lerp(goal.position,k),rect.size.lerp(goal.size,k))
	locations[id]=rect
	return rect

func layout(dt):
	var w=size.x
	var h=size.y
	var cx=w*.5
	var cy=h*.5
	var deck=Vector2(29,cy-43)
	var hand=d.player_hand
	var current={}
	visible_cards.clear()
	rects.clear()
	boxes.clear()
	var count=hand.size()
	var card_w=minf(102,w*.12)
	var per_row=maxi(8,floori((w-74)/48))
	var rows=maxi(1,ceili(float(count)/per_row))
	if rows>=2: card_w=minf(80,card_w)
	var gap=minf(72,138.0/maxi(1,rows-1))
	for i in count:
		var c=hand[i]
		var row=floori(float(i)/per_row)
		var n=mini(count-row*per_row,per_row)
		var off=i%per_row-(n-1)*.5
		var step=minf(card_w+7,(w-60-card_w)/maxi(1,n-1))
		var active=d.legal(c)
		var lift=13 if active else 0
		if c.id==hovered or i==selected: lift+=13
		var pos=Vector2(cx+off*step-card_w*.5,h-16-card_w*1.36-(rows-1-row)*gap-lift+minf(8,.43*off*off))
		var r=fly(c.id,Rect2(pos,Vector2(card_w,card_w*1.36)),deck,dt)
		rects[c.id]=r
		current[c.id]=true
		visible_cards.append([r,c,active])
	var pair_width=minf(120,(w-188)/6)
	var cw=pair_width*.694
	var y=cy-36 if h<850 else cy-56
	if rows>1 and h<850: y-=24
	for i in d.table.size():
		var x=cx+(i-d.table.size()*.5)*pair_width
		for j in 2:
			var c=d.table[i][j]
			if c==null: continue
			var goal=Rect2(x+j*cw*.39,y-j*cw*.32,cw,cw*1.37)
			boxes[c.id]=fly(c.id,goal,Vector2(cx,cy-125),dt)
			current[c.id]=true
	for key in locations.keys():
		if not current.has(key): locations.erase(key)
	if is_instance_valid(ui.take_btn):
		ui.take_btn.position=Vector2(w-188,minf(cy+105,h-202-(rows-1)*gap))
		if rows>1 and h<850: ui.take_btn.position=Vector2(w-190,cy-147)

func pick(point):
	for j in range(visible_cards.size()-1,-1,-1):
		var view=visible_cards[j]
		if view[0].has_point(point):
			return view[1].id
	return -1

func hover(point):
	hovered=pick(point/ui.screen.scale)
	selected=-1

func click(point):
	var id=pick(point/ui.screen.scale)
	if d.deal_time>.37: return
	for i in d.player_hand.size():
		if d.player_hand[i].id==id:
			d.play(i)
			selected=-1
			return

func navigate(direction):
	if not d.player_hand: return
	if direction==0:
		if selected>=0: d.play(selected)
		selected=-1
		return
	hovered=-1
	for i in d.player_hand.size():
		selected=posmod(selected+direction,d.player_hand.size())
		if d.legal(d.player_hand[selected]): return

func rounded(r,col,radius=10):
	var k=[col,radius]
	if not styles.has(k):
		var style=StyleBoxFlat.new()
		style.bg_color=col
		style.set_corner_radius_all(radius)
		styles[k]=style
	draw_style_box(styles[k],r)

var styles={}

func text_at(message,x,y,w,n,col):
	draw_string(ui.font,Vector2(x,y),message,HORIZONTAL_ALIGNMENT_CENTER,w,n,col)

func suit(id,pos,r,col):
	var pts=PackedVector2Array()
	match id:
		0,2:
			var sign_y=1 if id==0 else -1
			for i in 38:
				var t=i*TAU/38
				pts.append(pos+Vector2(pow(sin(t),3),sign_y*(-13*cos(t)+5*cos(2*t)+2*cos(3*t)+cos(4*t))/16)*r)
		1:
			for p in [Vector2.UP,Vector2(.76,0),Vector2.DOWN,Vector2(-.76,0)]: pts.append(pos+p*r)
		3:
			for p in [Vector2(0,-.47),Vector2(.48,.13),Vector2(-.48,.13)]: draw_circle(pos+p*r,.51*r,col,true,-1,true)
	if pts.size(): draw_colored_polygon(pts,col)
	if id>=2:
		draw_colored_polygon(PackedVector2Array([pos-Vector2.UP*r*.05,pos+Vector2(-.35,1)*r,pos+Vector2(.35,1)*r]),col)

func face(r,c,glow=false,dim=false):
	var w=r.size.x
	var pos=r.position
	var color=Color("c12b3d") if c.suit<2 else DARK
	rounded(Rect2(pos+Vector2(1,5),r.size),Color("100e2299"),8)
	rounded(r.grow(2),MINT if glow else Color("623847"),9)
	rounded(r,CREAM,8)
	text_at(d.RANKS[c.rank],pos.x+1,pos.y+.307*w,.45*w,roundi((.23 if c.rank==10 else .299)*w),color)
	suit(c.suit,pos+Vector2(.206,.494)*w,.11*w,color)
	suit(c.suit,pos+Vector2(.55,.795)*w,.265*w,color)
	if c.suit==d.trump:
		draw_circle(pos+Vector2(.826,.17)*w,.105*w,Color("eeac39"))
		draw_circle(pos+Vector2(.826,.17)*w,.052*w,CREAM)
	if dim: rounded(r,Color("281b3650"),8)

func back(r):
	rounded(r,CREAM,6)
	rounded(r.grow(-3),Color("353262"),4)
	var s=r.size.x
	for j in range(-1,2):
		for k in range(-1,2):
			suit(1,r.get_center()+Vector2(j*s*.236,k*s*.332),s*.119,GOLD if j==0 and k==0 else Color("8683be"))

func _draw():
	if not is_instance_valid(d): return
	var w=size.x
	var h=size.y
	var cy=h*.5
	var cx=w*.5
	var enemies=d.minion_hand.size()
	var step=minf(22,231.0/maxi(enemies,1))
	for i in enemies:
		var off=i-(enemies-1)*.5
		back(Rect2(cx-19+off*step,cy-150+minf(8,.45*off*off),38,53))
	if d.deck:
		face(Rect2(27,cy-47,66,91),d.deck[0])
		for i in mini(3,d.deck.size()-1):
			back(Rect2(19-i*2,cy+18-i*3,56,76))
	rounded(Rect2(13,cy+91,90,32),DARK,9)
	text_at("Ещё "+str(d.deck.size()),13,cy+112,90,14,CREAM)
	if d.discard>0:
		for i in 3: back(Rect2(w-85+i*3,cy-37-i*3,59,81))
		rounded(Rect2(w-101,cy+53,89,32),DARK,9)
		text_at("Бито "+str(d.discard),w-101,cy+75,89,14,CREAM)
	if not d.table:
		rounded(Rect2(cx-102,cy-11,204,47),Color("10273bca"),16)
		text_at("КОН  "+str(d.rounds),cx-100,cy+20,200,21,GOLD)
	for pair in d.table:
		for c in pair:
			if c!=null and boxes.has(c.id): face(boxes[c.id],c)
	for card in visible_cards:
		face(card[0],card[1],card[2],not card[2] and d.turn.begins_with("player"))
