extends CanvasLayer
var g
var screen
var info
var prompt
var dot
var purse
var timer
var buzz_bar
var cash
var gain_time=0.0
var chain
var effect
var fx
var cinema
var cx
var cy
var aqua=Color("72f5da")
var red=Color("ed4c48")
var paper=Color("fff0ce")
var needle
const CardTable=preload("res://scripts/card_table.gd")
var line
var take_btn
var flash
var fade=0.0
var font=SystemFont.new()
var ink=Color("181831")
var gold=Color("ffcd3b")
var width=1280.0
var height=720.0
var small=false

func init(game):
	g=game
	effect=ColorRect.new()
	effect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	effect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	fx=ShaderMaterial.new()
	fx.shader=preload("res://scripts/world/tipsy.gdshader")
	effect.material=fx
	add_child(effect)
	font.font_names=["Arial Black","Verdana","Arial"]
	font.font_weight=900
	get_viewport().size_changed.connect(refresh)

func rect(x,y,w,h,col,radius=15):
	var p=Panel.new()
	var style=StyleBoxFlat.new()
	style.bg_color=col
	style.set_corner_radius_all(radius)
	p.add_theme_stylebox_override("panel",style)
	return place(p,x,y,w,h)

func place(item,x,y,w,h):
	screen.add_child(item)
	item.position=Vector2(x,y)
	item.size=Vector2(w,h)
	item.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return item

func label(s,x,y,w,h,n,col=Color.WHITE):
	var l=Label.new()
	l.text=s
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font",font)
	l.add_theme_font_size_override("font_size",n)
	l.add_theme_color_override("font_color",col)
	return place(l,x,y,w,h)

func button(s,id,x,y,w,h,primary=false):
	var b=Button.new()
	b.text=s
	b.focus_mode=Control.FOCUS_NONE
	b.add_theme_font_override("font",font)
	b.add_theme_font_size_override("font_size",int(minf(minf(26,h*.39),w*1.35/maxi(1,s.length()))))
	for state in ["normal","hover","pressed","disabled"]:
		var style=StyleBoxFlat.new()
		style.bg_color=gold if primary else ink
		if state=="hover": style.bg_color=style.bg_color.lightened(.19)
		if state=="pressed": style.bg_color=style.bg_color.darkened(.13)
		if state=="disabled": style.bg_color=Color("717580")
		style.set_border_width_all(3)
		style.border_color=Color("101c2a")
		style.set_corner_radius_all(16)
		style.shadow_size=4
		style.shadow_offset=Vector2(0,3)
		b.add_theme_stylebox_override(state,style)
		b.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",ink if primary else Color.WHITE)
	place(b,x,y,w,h)
	b.mouse_filter=Control.MOUSE_FILTER_STOP
	if id=="slow":
		b.button_down.connect(func():g.brake=true)
		b.button_up.connect(func():g.brake=false)
	elif id=="hold":
		b.button_down.connect(g.action)
		b.button_up.connect(g.release_charge)
	elif id in ["jump","toss"]:
		b.button_down.connect(command.bind(id))
	else: b.pressed.connect(command.bind(id))
	return b

func command(id):
	match id:
		"menu": g.start(0)
		"chapters":
			if g.lv!=0: g.start(0)
			g.change("chapters")
		"bar": g.start(8)
		"shop": g.change("shop")
		"work": g.bar.open_shift()
		"party": g.change("party")
		"banquet": g.bar.open_shift(true)
		"jump": g.action()
		"toss": g.street.toss()
		"take": g.durak.action()
		"skip": g.durak.finale.skip()
		"retry": g.start(g.lv)
		"next": g.start(g.next_route())
		"pause": g.pause_game()
		"motion":
			g.reduced=not g.reduced
			g.save()
			refresh()
		"mute":
			g.muted=not g.muted
			AudioServer.set_bus_mute(0,g.muted)
			g.save()
			refresh()
		"full":
			var on=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if on else DisplayServer.WINDOW_MODE_FULLSCREEN)
		_:
			if id.begins_with("buy"): g.bar.buy(int(id.right(1)))
			elif id.begins_with("dish"): g.bar.serve(int(id.right(1)))
			else: g.start(int(id))

func badge(txt,x,y,w,col=Color("ffcc36"),bg=Color("181831"),n=19):
	rect(x,y,w,42,bg,13)
	return label(txt,x,y,w,42,n,col)

func wallet():
	badge("Б  "+str(g.bank)+"   •   БУЛЬБАКСЫ",18,18,265,gold,ink,16)

func panel(w=682,h=592):
	rect(0,0,width,height,Color("0d1023b8"),0)
	rect(cx-w*.5,cy-h*.5+8,w,h,Color("0d1327"),30)
	rect(cx-w*.5,cy-h*.5,w,h,paper,30)

func shadow_text(s,x,y,w,h,n,col=Color.WHITE):
	var l=label(s,x,y,w,h,n,col)
	l.add_theme_constant_override("outline_size",8)
	l.add_theme_color_override("font_outline_color",ink)
	return l

func refresh():
	if not g: return
	if screen:
		remove_child(screen)
		screen.queue_free()
	screen=Control.new()
	screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(screen)
	var size=get_viewport().get_visible_rect().size
	small=size.x<size.y
	var k=minf(size.x/720.0,size.y/720.0)
	screen.scale=Vector2.ONE*k
	width=size.x/k
	height=size.y/k
	cx=width*.5
	cy=height*.5
	var lv=g.lv
	var m=g.mode
	info=null
	take_btn=null
	effect.visible=false
	if m=="menu":
		var x=cx if small else width*.26
		var w=minf(645,width*(.86 if small else .47))
		if not small:
			var gradient=Gradient.new()
			gradient.colors=PackedColorArray([Color("12243ee6"),Color("10203700")])
			var tex=GradientTexture2D.new()
			tex.gradient=gradient
			var shade=TextureRect.new()
			shade.texture=tex
			place(shade,0,0,width*.59,height)
		var logo=TextureRect.new()
		logo.texture=load("res://data/logo.png")
		logo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		place(logo,x-w*.5,92 if small else cy-w*.336,w,w*logo.texture.get_height()/logo.texture.get_width())
		logo.pivot_offset=logo.size*.5
		logo.rotation=-.067
		var y=height-258 if small else cy+w*.102
		button("ВЫЛАЗКИ","chapters",x-186,y,372,69,true)
		button("БУЛЬБАР   •   У ДНА","bar",x-186,y+82,372,61)
		wallet()
		label("18+   •   Алкоголь вредит здоровью",18,height-47,370,34,17)
		button("Экран","full",width-274,18,124,54)
	elif m=="chapters":
		panel(682,686)
		label("ВЫЛАЗКИ",cx-315,cy-295,630,57,39,ink)
		label("Собирай бульбаксы и прокачивай свой бар",cx-316,cy-237,632,37,20,Color("7d3432"))
		var slots=g.ROUTES.size()+1
		for idx in slots:
			var x=cx-311+318*(idx%2)
			var y=cy-190+96*floori(idx/2.0)
			if idx==slots-1:
				button("БУЛЬБАР   •   Б "+str(g.bank),"bar",x,y,302,80,true)
				continue
			var id=g.ROUTES[idx]
			var record=g.saved.get_value("income",str(id),0)
			var star=" ★" if g.saved.has_section_key("session_stars",str(id)) else ""
			var b=button("",str(id),x,y,302,82)
			label(("СУПЕР-ИГРА" if id==6 else g.TIMES[id])+star,x+7,y+6,136,29,16,gold)
			label(("Б "+str(record)) if record else "НОВАЯ",x+161,y+6,126,29,15,aqua)
			label(g.NAMES[id],x,y+33,302,39,21)
		button("Назад","menu",cx-145,cy+288,290,46)
	elif g.paused or m in ["done","lost"]:
		results()
	elif m in ["bar","shop","party","shift_end"]: bar_menu()
	elif m=="drink":
		rect(0,height-172,width,172,Color("101831cf"),0)
		label(g.TIMES[lv]+"     "+g.NAMES[lv],0,height-170,width,64,34,gold)
		label(g.JOKES[lv],0,height-111,width,45,18 if small else 20)
		label("★   "+g.GOALS[lv],0,height-64,width,42,20,aqua)
	elif m in ["delivery","glazier","success"]:
		var text="ПРИНЯТО!" if m=="success" else "СЛЕДУЮЩИЙ РЕЙС" if m=="delivery" else "ВСТАВИЛИ НОВЫЕ!"
		shadow_text(text,0,height*.21,width,70,41,gold)
	elif m=="finale":
		var film=place(ColorRect.new(),0,0,width,height)
		cinema=ShaderMaterial.new()
		cinema.shader=preload("res://scripts/world/cinema.gdshader")
		film.material=cinema
		var bar_size=maxf(80,(height-width*1.02)*.5)
		rect(0,0,width,bar_size,Color("100e1d"),0)
		rect(0,height-bar_size,width,bar_size,Color("100e1d"),0)
		line=label("",0,height-bar_size+7,width,62,26,gold)
		button("Пропустить","skip",18,15,182,54)
		button("II","pause",width-210,18,62,54)
	elif m!="crash": make_hud()
	button("Звук –" if g.muted else "Звук +","mute",width-135,18,116,54)
	flash=shadow_text("",0,height*.255,width,65,35,gold)
	cash=shadow_text("",cx+50,cy,200,57,30,gold)
	fade=0
	gain_time=0
	if g.save_warning: badge("Не удалось сохранить игру. Проверь свободное место.",cx-320,height-53,640,Color.WHITE,red,17)
	update_hud()

func results():
	var fail=g.mode=="lost"
	var lv=g.lv
	panel(648,594)
	label(g.NAMES[lv],cx-313,cy-280,626,47,27,Color("aa4138"))
	var title="ПЕРЕКУР" if g.paused else "ПРИПЛЫЛИ" if fail else ("ПОБЕДА!" if lv==9 else "ПРИНЯТО!")
	label(title,cx-315,cy-232,630,66,44,ink)
	if g.paused:
		if lv!=8: label("В кармане  Б %d   •   При выходе добыча сгорит"%g.earnings,cx-314,cy-145,628,54,19,ink)
		else: label("При выходе смена сгорит",cx-314,cy-145,628,54,20,ink)
		button("Продолжить","pause",cx-225,cy-64,450,61,true)
		button("Качка и двоение   "+("ВЫКЛ" if g.reduced else "ВКЛ"),"motion",cx-225,cy+12,450,57)
		if lv!=8: button("Заново","retry",cx-225,cy+83,450,57)
		button("В бар" if lv==8 else "Выбор вылазки","bar" if lv==8 else "chapters",cx-225,cy+165,450,64)
		return
	var causes={"red":"Светофор был против.","hole":"Местные рыбы просят добавки.","miss":"Тара оказалась одноразовой.","car":"Машина стояла. Бульбик не устоял.","person":"Миньон не уступил дорогу.","timeout":"Смена закончилась.","hurdle":"Барьер оказался выше самооценки.","few":"Нужно сбить %d миньонов. Сбито %d."%[g.Hill.GOAL,g.count],"wreath":"Завалили венками. Заказ выполнен.","durak":"Миньон вышел первым. Ты остался в дураках."}
	label(causes.get(g.reason,"") if fail else g.ENDING[lv],cx-313,cy-171,626,48,20,ink)
	badge("+ Б %d     •     В КАССЕ  %d"%[g.paid,g.bank],cx-239,cy-112,478,gold,ink,23)
	label("Добыча %d   +   премия %d   +   бар %d"%[g.earnings,g.bonus,g.paid-g.earnings-g.bonus],cx-312,cy-61,624,37,18,ink)
	label(("★   " if g.star else "☆   ")+g.GOALS[lv],cx-313,cy-23,626,38,20,Color("9b3725"))
	label("%.1f с    •    Серия ×%d    •    Рекорд Б %d"%[g.elapsed,g.best_chain,g.saved.get_value("income",str(lv),0)],cx-310,cy+14,620,33,17,ink)
	button("В БУЛЬБАР","bar",cx-246,cy+62,492,65,true)
	button("Ещё раз","retry",cx-246,cy+142,236,56)
	button("Вылазки" if fail else "Дальше","chapters" if fail else "next",cx+11,cy+142,235,56)
	button("В меню","menu",cx-145,cy+215,290,53)
func bar_menu():
	var b=g.bar
	var rank_id=g.rank_id()
	var rank=b.TITLES[rank_id]
	var track=str(g.rep)+("/"+str([12,35,75,150][rank_id]) if rank_id<4 else "")
	if g.mode=="bar":
		wallet()
		badge(rank.to_upper()+"    •    СЛАВА  "+track,cx-235,83 if width<1100 else 18,470,aqua,ink,17)
		var price="Б "+str(b.fee()) if b.fee() else "БЕСПЛАТНО"
		rect(cx-341,height-189,682,174,Color("16142bf2"),24)
		label("Смена 40 с   •   Подавай закуски по заказам гостей",cx-323,height-185,646,40,19)
		label("Бонус вылазок +%d%%     •     %s"%[g.income_boost(),"+1 жизнь" if rank_id>=2 else "На 35 славы получишь +1 жизнь"],cx-320,height-149,640,35,17,aqua)
		button("СМЕНА   "+price if g.bank>=b.fee() else "Нужно Б 15","work",cx-329,height-100,283,64,true).disabled=g.bank<b.fee()
		button("Улучшения","shop",cx-37,height-100,195,64)
		button("Вылазки","chapters",cx+168,height-100,161,64)
		button("Меню","menu",width-267,18,116,54)
		button("БАНКЕТ   "+str(mini(3,g.parties))+"/3" if g.rep>=35 else "Банкет от 35 славы","party",18,144 if width<1100 else 81,237,51,g.rep>=35)
	elif g.mode=="party":
		panel(670,552)
		label("КОРПОРАТИВ",cx-310,cy-254,620,65,38,ink)
		badge("Кубки  %d/3     •     В кассе Б %d"%[mini(3,g.parties),g.bank],cx-250,cy-177,500)
		label("За 40 секунд выполни %d двойных заказов."%b.quota(),cx-322,cy-111,644,46,22,ink)
		label("Выбери гостя и подай оба блюда по порядку.",cx-322,cy-63,644,45,20,ink)
		label("Победа вернёт половину взноса и даст 30 славы.",cx-322,cy-7,644,40,19,ink)
		label("Первые три кубка дают по +5% к добыче.",cx-322,cy+35,644,40,20,Color("a13837"))
		var txt="ПРОВЕСТИ  •  Б "+str(b.bill()) if g.rep>=35 else "Нужно 35 славы"
		button(txt,"banquet",cx-250,cy+106,500,64,true).disabled=g.rep<35 or g.bank<b.bill()
		button("Назад","bar",cx-182,cy+191,364,58)
	elif g.mode=="shop":
		panel(674,604)
		label("ОБОРУДОВАНИЕ",cx-310,cy-284,620,60,37,ink)
		badge("БУЛЬБАКСЫ   •   "+str(g.bank),cx-165,cy-216,330)
		for i in 4:
			var y=cy-159+i*91
			rect(cx-315,y,630,82,ink,17)
			var lv=g.upgrades[i]
			label(b.ITEMS[i]+"   "+str(lv)+"/3",cx-301,y+4,418,38,23,gold)
			label(b.PERKS[i],cx-301,y+38,418,35,17)
			var cost=b.price(i)
			var buy=button("МАКС." if lv==3 else "Б "+str(cost),"buy"+str(i),cx+142,y+10,159,60,true)
			buy.disabled=lv==3 or g.bank<cost
		button("К стойке","bar",cx-289,cy+218,279,60,true)
		button("На вылазку","chapters",cx+10,cy+218,279,60)
	else:
		panel(662,505)
		label(("КУБОК ВЗЯТ!" if b.won else "БАНКЕТ СОРВАН") if b.banquet else "СМЕНА ЗАКРЫТА",cx-316,cy-231,632,63,40,ink)
		label("Подано %d     •     Ошибки %d     •     Серия ×%d"%[g.count,g.misses,b.best],cx-307,cy-150,614,48,22,ink)
		badge("+%d славы     •     Чаевые Б %d"%[b.gain,b.tipped],cx-232,cy-86,464)
		label(("Новый ранг!  " if b.prev_rank<rank_id else "")+rank+"   •   "+track,cx-317,cy-18,634,56,25,Color("b52d34"))
		label("В кассе  Б %d   •   Рекорд смены  %d"%[g.bank,g.saved.get_value("bar","banquet_record" if b.banquet else "record",0)],cx-316,cy+37,632,42,20,ink)
		button("В бар","bar",cx-229,cy+101,458,58,true)
		button("Вылазки","chapters",cx-229,cy+170,458,56)

func make_hud():
	var m=g.mode
	var sy=85 if width<1010 else 17
	rect(17,17,211,58,ink)
	purse=label("",17,17,211,36,18,gold)
	buzz_bar=rect(29,56,1,8,red,4)
	buzz_bar.visible=m!="shift"
	rect(cx-235,sy,470,58,ink)
	info=label("",cx-234,sy,468,58,18 if m in ["hill","durak"] else 21)
	timer=badge("",cx-63 if width<890 else 17,25 if width<890 else 83,126,aqua,ink,17)
	prompt=shadow_text("",cx-287,sy+63,574,46,23,gold)
	var help={"walk":"WASD / стрелки    •    Пробел — тормоз","football":"Бей по окнам   •   Золотая цель дороже","charge":"Зажми пробел или ЛКМ. Отпусти для удара","ram":"A / D   •   Целься в золотой замок","catch":"Клик с упреждением   •   Зелёный прицел — лови","hill":"A / D — рули   •   S — тормоз   •   Пробел — прыжок","boss":"A / D — уклоняйся   •   Наведи гроб для автоогня","durak":"Клик по карте — ход   •   Пробел — взять","shift":"Клик по гостю или A / D   •   Выбери его заказ"}.get(m,"")
	var touch=DisplayServer.is_touchscreen_available()
	if touch:
		help="Рули пальцем слева" if m in ["walk","ram","hill","boss"] else "Коснись гостя и выбери заказ" if m=="shift" else "Нажми на карту   •   Кнопка — взять" if m=="durak" else "Целься касанием"
		if m=="hill" or m=="walk" and g.lv==1:
			button("ПРЫЖОК","jump",width-195,height-169,174,84,true)
			button("БРОСОК" if m=="walk" else "ТОРМОЗ","toss" if m=="walk" else "slow",width-195,height-263,174,78)
		elif m in ["walk","charge"]:
			button("Разгон" if m=="charge" else "Тормоз","hold" if m=="charge" else "slow",width-202,height-171,175,81,true)
	chain=shadow_text("",width-209,81,192,43,19,aqua)
	if m=="shift":
		if g.bar.banquet: help="Выбери гостя и подай оба блюда по порядку"
		for i in 3:
			button(str(i+1)+"   "+g.bar.NAMES[i],"dish"+str(i),cx-318+215*i,height-91,206,69,true)
	if m=="durak":
		help=""
		rect(cx-296,sy+62,592,44,ink,15)
		prompt.move_to_front()
		var board=CardTable.new()
		screen.add_child(board)
		board.setup(self)
		take_btn=button("ВЗЯТЬ","take",width-188,cy+105,171,58,true)
		take_btn.visible=false
	if m=="walk" and g.lv==1:
		help="Слева — движение   •   Иди к бутылке, чтобы поднять" if touch else "WASD — идти   •   Пробел — прыжок   •   E / ЛКМ — бросок"
	if help: badge(help,cx-307,height-(148 if m=="shift" else 63),614,Color.WHITE,ink,18)
	if m=="charge":
		var my=height-215 if touch else height-120
		rect(cx-215,my-4,430,35,ink,10)
		rect(cx-211,my,422,27,red,8)
		rect(cx+99,my,112,27,Color("50de92"),8)
		needle=rect(cx,my-8,10,43,Color.WHITE)
	if m in ["catch","football"]:
		dot=shadow_text("◎",0,0,62,62,46)
	button("II","pause",width-210,18,62,54)

func pop(s):
	flash.text=s
	fade=.78

func coin(amount):
	cash.text="+ Б "+str(amount)
	gain_time=.74

func update_hud():
	if not g or not screen or g.paused: return
	effect.visible=not g.reduced and g.buzz>.01 and g.lv in g.ROUTES and g.lv!=9 and g.mode not in ["done","lost"]
	if effect.visible:
		fx.set_shader_parameter("clock",g.time)
		fx.set_shader_parameter("amount",g.buzz)
	if fade>0:
		fade-=get_physics_process_delta_time()
		flash.modulate.a=clampf(fade*4,0,1)
	if gain_time>0:
		gain_time-=get_physics_process_delta_time()
		cash.position.y=cy-48+gain_time*102
		cash.modulate.a=clampf(gain_time*4,0,1)
	if g.mode=="finale":
		var scene=g.durak.finale
		line.text=scene.caption
		cinema.set_shader_parameter("fade",smoothstep(scene.end_time-.28,scene.end_time,scene.t))
	if not is_instance_valid(info): return
	var m=g.mode
	var remaining=maxi(0,ceili(40-g.age if m=="shift" else g.LIMIT[g.lv]-g.elapsed))
	timer.text="%d:%02d"%[int(remaining/60.0),remaining%60]
	timer.add_theme_color_override("font_color",aqua if remaining>10 else red)
	purse.text="СЕРИЯ  ×%d"%g.combo if m=="shift" else "Б %d   •   Хмель %d%%"%[g.earnings,roundi(g.buzz*100)]
	buzz_bar.size.x=maxf(.1,185*g.buzz)
	chain.visible=m!="shift" and g.combo>1 and width>=1010
	if chain.visible: chain.text="СЕРИЯ   ×%d"%g.combo
	var text=""
	prompt.text=g.message
	match m:
		"walk":
			if g.lv<=2:
				text="Рейс %d/3   •   %d м   •   Жизни %d"%[g.stage,maxi(0,ceili(g.finish-g.pos.y-2)),g.lives]
				if not g.message:
					var goal=45 if g.lv==1 else 12
					prompt.text="Крышки %d/%d"%[g.caps,goal] if g.caps<goal else "★  Цель выполнена"
					if g.lv==1: prompt.text+="   •   Бутылки %d/4   •   Сбито %d"%[g.street.ammo,g.street.score]
			else: text=["","","","К мячу","К линии разгона","К приёмке"][g.lv]
		"football":
			text="Стёкла %d/24   •   Партия %d/3"%[g.count,g.stage]
			if g.stage>1: prompt.text="Обойди вратаря!"
		"charge","ram","rebound":
			text="Дверь  %d%%   •   Удары %d"%[g.door_hp,g.count]
			if m=="charge":
				needle.position.x=cx-215+420*g.meter()
				prompt.text="Сила  %d%%"%roundi(100*g.meter())
		"catch":
			text="Поймано %d/15   •   Разбито %d/%d"%[g.count,g.misses,8+int(g.rank_id()>=2)]
			prompt.text="ЗОЛОТАЯ  ×2" if g.count%5==4 else "Полёт  %.2f с"%g.launch_time
		"hill":
			var target="Сбито %d/%d"%[g.count,g.Hill.GOAL] if g.count<g.Hill.GOAL else "★ %d/%d"%[g.count,g.Hill.PERFECT]
			if g.count>=g.Hill.PERFECT: target="★ Сбито %d"%g.count
			text="Этап %d/5   •   %d м   •   %s"%[g.stage,maxi(0,ceili(g.finish-g.pos.y)),target]
			if not g.message: prompt.text="Бутылки %d/5   •   %d км/ч"%[g.hill.drinks,roundi(g.hill.speed*3.6)]
		"boss": text="Тамада  %d/18   •   Жизни %d"%[18-g.count,g.lives]
		"durak":
			var d=g.durak
			text="Ты %d   •   Миньон %d   •   Козырь %s"%[d.player_hand.size(),d.minion_hand.size(),d.SUITS[d.trump]]
			purse.text="Б %d   •   Взято %d"%[g.earnings,g.misses]
			buzz_bar.visible=false
			take_btn.visible=d.turn in ["player_defend","player_add"]
			take_btn.text="ВЗЯТЬ" if d.turn=="player_defend" else "ОТДАТЬ" if d.taking else "БИТО"
		"shift":
			text="Банкет %d/%d    •    Ошибки %d"%[g.count,g.bar.target,g.misses] if g.bar.banquet else "Подано %d    •    Ошибки %d"%[g.count,g.misses]
			var row=g.bar.lanes[g.bar.lane]
			prompt.text="Стол %d   •   "%(g.bar.lane+1)+(g.bar.NAMES[row.order] if row.order>=0 else "Жди гостя")
	info.text=text
	if m in ["football","catch"]:
		var a=g.cursor()
		var pt=g.cam.unproject_position(Vector3(a.x,a.y,.33-g.finish if g.lv==3 else .45-g.pos.y))
		dot.position=pt/screen.scale-dot.size*.5
		dot.modulate=Color.GREEN_YELLOW if g.lv==5 and abs(g.runner(g.age+g.launch_time)-a.x)<1.05+.04*g.upgrades[3] else Color.WHITE
		dot.visible=g.flight<0

