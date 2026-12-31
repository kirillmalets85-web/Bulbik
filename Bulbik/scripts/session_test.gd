extends RefCounted
# Запуск из каталога проекта с аргументами --headless -- test.
# Обходим меню и хранилище игрока. Ошибка теста даёт ненулевой код возврата.
var g
var errors=0

func check(pass_condition,what):
	if not pass_condition:
		errors+=1
		push_error("FAIL "+what+" mode="+g.mode+" level="+str(g.lv)+" pos="+str(g.pos)+" reason="+g.reason)

func begin(lv):
	g.start(lv)
	g.simulate(2.42)
	if lv in [3,4,5]: g.simulate(3.3,Vector2.DOWN)
	check(g.buzz>0,"buzz")
	if lv in [3,4,5]: check(g.guests.size()==8,"fans")

func done():
	g.simulate(3.2)
	check(g.mode=="done","complete")
	check(g.buzz>.3,"progression")
	var money=g.bank
	check(g.paid>0,"pay")
	g.finish_level()
	check(money==g.bank,"payout once")
	print("RUN ",g.lv,"  ",g.mode,"  hits ",g.count,"  seconds ",snappedf(g.elapsed,.1),"  payout ",g.paid,"  lives ",g.lives)

func streets():
	begin(1)
	check(g.street.crowd.size()>=24 and g.parked.size()==9 and g.finish>=280,"street extension")
	g.time=3.51-g.street_offset
	g.streets()
	check(g.lanterns[0][1].visible and not g.lanterns[0][0].visible and not g.lanterns[0][2].visible,"yellow")
	g.pos=Vector2(0,g.STOPS[0]-3.3)
	g.simulate(.02)
	check(g.reason=="red","no crossing on yellow")
	g.simulate(2.15)
	check(g.mode=="walk" and g.lives==2,"checkpoint")
	g.simulate(1.8)
	g.pos=Vector2(g.parked[0].position.x,250)
	g.simulate(.02)
	check(g.reason=="car","parked car")
	g.simulate(4)
	g.pos=Vector2(0,15)
	g.simulate(2.4)
	check(g.mode=="lost" and g.reason=="hurdle","last life")
	begin(1)
	g.pos=Vector2(0,2.2)
	g.simulate(.09)
	check(g.street.ammo==1,"bottle pickup")
	g.street.toss()
	g.simulate(.9)
	check(g.street.score>0 and g.street.ammo==0,"bottle hit")
	var crossings=0
	for i in 22100:
		if g.mode in ["done","lost","success"]: break
		var dir=Vector2.DOWN
		if g.mode=="walk":
			for j in g.STOPS.size():
				var r=g.STOPS[j]-g.pos.y
				var t=g.signal_time(j)
				if r>3.45 and r<4.66 and (t<4.03 or t>6.88): dir.y=0
			for ob in g.street.hurdles:
				var dist=-ob.position.z-g.pos.y
				if dist>1.9 and dist<2.58 and g.street.jump==0: g.action()
			for row in g.street.crowd:
				var dist=row[2]-g.pos.y
				if dist<1.84 and dist>1.4 and g.street.jump==0 and g.stunned.get(row[0],0)<=g.time: g.action()
			if g.street.ammo>0 and g.street.aiming: g.street.toss()
			dir.x=clampf(-g.pos.x*2,-1,1)
		var prev=g.cross
		g.tick(1.0/60,dir.limit_length())
		if prev<0 and g.cross>=0: crossings+=1
	check(crossings>=12,"all crossings")
	done()

func lake():
	begin(2)
	var h=g.lake.holes[0]
	g.pos=Vector2(h.x,h.y)
	g.simulate(.42)
	check(g.reason=="hole" and g.lake.waves.size()==4,"splash")
	g.simulate(2)
	for j in 3:
		for i in 12:
			var t=g.tokens[i].position
			var point=Vector2(t.x,-t.z)
			for k in 260:
				if g.mode!="walk" or g.pos.distance_to(point)<.22: break
				g.brake=true
				g.tick(1.0/60,(point-g.pos).normalized())
		for k in 300:
			if g.mode!="walk": break
			g.tick(1.0/60,(Vector2(0,59)-g.pos).normalized())
		g.simulate(1.48)
	check(g.caps>=30,"ice pickups")
	done()

func windows():
	begin(3)
	for j in 3:
		for i in 8:
			var pane=g.obj["pane"+str(i)]
			for k in 6:
				if not pane.visible: break
				g.point(g.cam.unproject_position(pane.position))
				g.action()
				g.simulate(1.31)
		g.simulate(1.54)
	check(g.count==24,"panes")
	done()

func door(hold,expected):
	begin(4)
	for j in expected:
		g.action()
		g.simulate(hold)
		g.release_charge()
		for i in 230:
			if g.mode!="ram": break
			g.tick(1.0/90,Vector2(clampf(-g.pos.x*.88-g.vel.x*.085,-1,1),0))
		if j+1<expected:
			check(g.door_hp>0,"door intact")
			g.simulate(1.22)
	check(g.count==expected and g.door_hp==0,"door hits")
	done()

func bottles():
	begin(5)
	for i in 15:
		g.aim.x=g.runner(g.age+g.launch_time)
		g.action()
		g.simulate(1.11)
	check(g.count==15,"bottles")
	done()

func hill():
	begin(7)
	for i in 16500:
		if g.mode!="hill": break
		for ob in g.hill.objects:
			var dist=-ob.position.z-g.pos.y
			if dist>0 and dist<g.hill.speed*.46 and not ob.cleared and g.hill.jump==0: g.action()
		var closest=100
		var x=0.0
		for row in g.hill.targets:
			var d=-row[0].position.z-g.pos.y
			if d>1 and d<closest:
				closest=d
				x=row[0].position.x
		g.tick(1.0/60,Vector2(clampf(x-g.pos.x,-1,1),0))
	check(g.count>=g.Hill.GOAL,"hill")
	check(g.hill.drinks==5 and g.stage==5 and g.hill.cleared>=25 and g.finish>=2700,"five stages")
	done()

func boss():
	begin(6)
	for i in 4400:
		if g.mode!="boss": break
		var want=3.57*sin(g.boss.orbit+.3*(.77+.21*g.stage))
		if g.boss.invulnerable>0: want=g.boss.lane
		g.tick(1.0/60,Vector2(clampf((want-g.pos.x)*4,-1,1),0))
		g.action()
	check(g.count>=18,"boss")
	done()

func durak():
	var wins=0
	var losses=0
	var adds=0
	for trial in 8:
		g.start(9)
		g.simulate(3.12)
		var d=g.durak
		check(g.mode=="durak" and d.deck.size()==24,"durak deal")
		if trial==0:
			g.elapsed=g.LIMIT[9]
			g.simulate(.1)
			check(g.mode=="finale" and not d.player_won,"timeout finale")
		for step in 1600:
			if g.mode!="durak": break
			if d.turn.begins_with("player"):
				var idx=d.best_move(d.player_hand)
				if idx>=0 and not (trial==1 and d.turn=="player_defend"):
					var card=d.player_hand[idx]
					d.board.layout(1)
					var rect=d.board.rects[card.id]
					d.board.click((rect.position+Vector2(14,14))*g.ui.screen.scale)
					check(not d.player_hand.has(card),"play by click")
				else: d.action()
			g.simulate(.2)
			var total=d.player_hand.size()+d.minion_hand.size()+d.deck.size()+d.discard
			for pair in d.table:
				total+=1+int(pair[1]!=null)
			check(total==36 and d.table.size()<=6,"card conservation")
			if d.table.size()>1: adds+=1
		check(g.mode=="finale","cutscene")
		if g.mode!="finale": break
		var balance=g.bank
		g.simulate(1.5)
		check(g.bank==balance and absf(d.finale.gun.cylinder.position.x)>.2,"cylinder before payout")
		for cartridge in d.finale.gun.rounds:
			check(cartridge.visible!=d.player_won,"cylinder load")
		g.pause_game()
		d.finale.skip()
		check(g.mode=="finale" and g.paused,"pause blocks skipping")
		g.pause_game()
		g.simulate(2.86-d.finale.t)
		var gun=d.finale.gun
		var line=(gun.muzzle.global_position-gun.global_position).normalized()
		check(line.x*(1 if d.player_won else -1)>.78,"aim toward opponent")
		if d.player_won:
			check(gun.global_position.distance_to(g.body.get_right_hand_position())<.01,"grip follows wrist")
		if d.player_won: wins+=1
		else: losses+=1
		if (wins if d.player_won else losses)>1: d.finale.skip()
		else:
			g.simulate(3.055-d.finale.t)
			check(d.finale.gun.flash.visible!=d.player_won,"blank vs loaded")
			g.simulate(4.25-d.finale.t)
			if d.player_won:
				check(gun.muzzle.global_position.x<gun.global_position.x,"inspecting barrel")
				g.simulate(4.99-d.finale.t)
				g.simulate(5.45-d.finale.t)
				check(d.finale.released and gun.position.x>1,"throw across table")
			else:
				check(d.finale.halo.visible and g.actor.position.x < -2.8,"fall after shot")
			g.simulate(d.finale.end_time-d.finale.t+.2)
		check(g.mode==("done" if d.player_won else "lost"),"correct ending")
		d.finale.skip()
		check(g.bank==balance+g.paid,"single payout")
		if d.player_won: check(g.paid>0 and g.star==(g.misses<=2),"durak payout")
	check(wins>0 and losses>0 and adds>0,"durak coverage")
	print("DURAK wins ",wins," losses ",losses," multi-card frames ",adds)

func bar():
	g.start(8)
	g.change("shop")
	for i in 4:
		var before=g.bank
		g.bar.buy(i)
		check(g.bank==before-g.bar.COSTS[i] and g.upgrades[i]==1,"purchase")
	g.change("bar")
	g.bar.open_shift()
	g.bar.serve((g.bar.lanes[1].order+1)%3)
	g.simulate(.5)
	check(g.misses==1,"bad order")
	for j in 60:
		if g.mode!="shift": break
		g.bar.lane=j%3
		g.bar.serve(g.bar.lanes[j%3].order)
		g.simulate(.8)
	check(g.mode=="shift_end" and g.rep>35,"shift")
	print("BAR  served ",g.count,"  rep ",g.rep,"  bank ",g.bank)
	g.start(8)
	g.change("party")
	var stake=g.bar.bill()
	var start_bank=g.bank
	g.bar.open_shift(true)
	check(g.bank==start_bank-stake,"banquet fee")
	for j in 42:
		if g.mode!="shift": break
		var row=g.bar.lanes[j%3]
		g.bar.lane=j%3
		g.bar.serve(row.order)
		g.simulate(.6)
		if g.mode=="shift":
			g.bar.serve(row.order)
			g.simulate(.6)
	check(g.parties==1 and g.bar.won and g.mode=="shift_end","banquet")
	print("PARTY  served ",g.count,"  cups ",g.parties,"  boost ",g.income_boost())
	g.start(8)
	var balance=g.bank
	g.bar.open_shift()
	check(g.bank==balance-15,"fee")
	g.pause_game()
	check(g.paused,"pause")
	g.pause_game()
	begin(1)
	check(g.lives==4,"rank bonus")
	g.reward(12)
	g.elapsed=g.LIMIT[1]
	g.simulate(.1)
	check(g.mode=="lost" and g.paid>12,"timeout income")
	var path="res://.godot/bulbik-test.cfg"
	check(g.store_config(path) and g.store_config(path),"save and overwrite")
	var copy=ConfigFile.new()
	check(copy.load(path)==OK and copy.get_value("bar","bank")==g.bank and copy.get_value("bar","rep")==g.rep and copy.get_value("bar","item2")==1 and copy.get_value("bar","parties")==1,"load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func run(game):
	g=game
	seed(2358)
	streets()
	lake()
	windows()
	door(.01,6)
	door(1.02,5)
	bottles()
	hill()
	boss()
	durak()
	bar()
	print("PASS" if not errors else "ERRORS "+str(errors))
	g.get_tree().quit(int(errors>0))

