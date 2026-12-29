extends CanvasLayer
var g
var screen
var info
var prompt
var dot
var meter
var needle
var flash
var fade=0.0
var font=SystemFont.new()
var ink=Color("142235")
var gold=Color("ffcd3b")
var width=1280.0
var height=720.0
var small=false

func init(game):
	g=game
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
	b.add_theme_font_size_override("font_size",int(minf(27,h*.39)))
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
	else: b.pressed.connect(command.bind(id))
	return b

func command(id):
	match id:
		"play": g.start(1 if g.saved.has_section_key("best","6") else g.unlocked)
		"menu": g.start(0)
		"chapters": g.change("chapters")
		"retry": g.start(g.lv)
		"next": g.start((g.lv+1)%7)
		"pause": g.pause_game()
		"mute":
			g.muted=not g.muted
			AudioServer.set_bus_mute(0,g.muted)
			g.save()
			refresh()
		"full":
			var on=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if on else DisplayServer.WINDOW_MODE_FULLSCREEN)
		"action": g.action()
		_: g.start(int(id))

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
	var cx=width*.5
	var cy=height*.5
	var lv=g.lv
	var m=g.mode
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
		place(logo,x-w*.5,75 if small else cy-w*.395,w,w*.44)
		logo.pivot_offset=logo.size*.5
		logo.rotation=-.067
		var y=height-225 if small else cy+w*.105
		button("ПРОДОЛЖИТЬ" if g.unlocked>1 and not g.saved.has_section_key("best","6") else "ИГРАТЬ","play",x-174,y,348,75,true)
		button("ВЫБОР УРОВНЯ","chapters",x-174,y+91,348,60)
		label("18+   •   Алкоголь вредит здоровью",18,height-47,370,34,17)
		button("Экран","full",width-274,18,124,54)
	elif m=="chapters" or g.paused or m in ["lost","done"]:
		rect(0,0,width,height,Color("071324a0"),0)
		rect(cx-321,cy-304,642,608,Color("fff0ca"),30)
		if m=="chapters":
			label("РАСПИСАНИЕ ДНЯ",cx-310,cy-285,620,55,36,ink)
			for i in range(1,7):
				var star="  ★" if g.saved.has_section_key("stars",str(i)) else ""
				var txt=g.TIMES[i]+"   "+g.NAMES[i]+star
				var b=button(txt,str(i),cx-283,cy-215+(i-1)*68,566,56,i<=g.unlocked)
				b.disabled=i>g.unlocked
			button("Назад","menu",cx-175,cy+209,350,55)
		else:
			var fail=m=="lost"
			var title="ПЕРЕКУР" if g.paused else "ИГРА ОКОНЧЕНА" if fail else "ДО ВЕСНЫ!" if lv==6 else "ПРИНЯТО!"
			label(g.TIMES[lv],cx-308,cy-276,616,52,33,Color("b33322"))
			label(title,cx-310,cy-222,620,70,46,ink)
			var msg=g.NAMES[lv] if g.paused else g.ENDING[lv]
			if fail: msg={"person":"Столкнулся с прохожим. Бутылка вдребезги.","car":"Машина стояла. Бульбик не устоял.","red":"На красный всегда едет машина!","hole":"Буль-буль","miss":"Пять бутылок вдребезги. Бросай с упреждением."}.get(g.reason,"")
			var txt=label("",cx-271,cy-149,542,86,22,ink)
			txt.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			txt.text=msg
			if m=="done":
				var mark="★" if g.saved.has_section_key("stars",str(lv)) else "☆"
				label("%s  %s\n%.1f с    •    Рекорд %.1f с"%[mark,g.GOALS[lv],g.elapsed,g.saved.get_value("best",str(lv),0)],cx-304,cy-61,608,72,21,Color("a1401a"))
			button("ПРОДОЛЖИТЬ" if g.paused else "ЕЩЁ РАЗ" if fail else "В МЕНЮ" if lv==6 else "ДАЛЬШЕ","pause" if g.paused else "retry" if fail else "next",cx-218,cy+35,436,68,true)
			button("С начала уровня" if not fail else "Выбор уровня","retry" if not fail else "chapters",cx-218,cy+122,436,61)
			button("В меню" if lv!=6 or g.paused else "Новый день","menu" if lv!=6 or g.paused else "1",cx-218,cy+201,436,60)
	elif m=="drink":
		rect(0,height-190,width,190,Color("101831bc"),0)
		label(g.TIMES[lv]+"     "+g.NAMES[lv],0,height-180,width,68,37,gold)
		label(g.JOKES[lv],0,height-112,width,45,21)
		label("★   "+g.GOALS[lv],0,height-63,width,42,20,gold)
	elif m not in ["crash","success","buried"]:
		rect(17,17,192,57,ink)
		label(g.TIMES[lv]+("   ×"+str(lv) if lv<6 else ""),17,17,192,57,24,gold)
		var sy=91 if width<1050 else 17
		rect(cx-232,sy,464,57,ink)
		info=label("",cx-232,sy,464,57,23)
		prompt=label("",cx-255,sy+67,510,48,25,gold)
		prompt.add_theme_constant_override("outline_size",10)
		prompt.add_theme_color_override("font_outline_color",ink)
		var help={"walk":"WASD / стрелки    •    Пробел — медленнее","football":"Клик по окну или стрелки + пробел","charge":"Пробел в зелёной зоне    •    A / D — рулить","ram":"A / D — держи курс","catch":"Целься на полсекунды вперёд и кликай","funeral":"Пробел в зелёной зоне"}.get(m,"")
		if DisplayServer.is_touchscreen_available():
			help="Левый палец — движение" if m in ["walk","ram"] else "Коснись цели"
			if m in ["walk","charge","funeral"]: button("Тормоз" if m=="walk" else "Давай!","slow" if m=="walk" else "action",width-202,height-171,175,81,true)
		if help:
			rect(cx-270,height-74,540,50,ink)
			label(help,cx-270,height-74,540,50,19)
		if m in ["charge","funeral"]:
			var my=height-236 if DisplayServer.is_touchscreen_available() else height-129
			rect(cx-211,my,422,27,Color("bb3222"))
			rect(cx+(50 if lv==4 else -80),my,160,27,Color("80dd67"))
			needle=rect(cx,my-8,10,43,Color.WHITE)
		if m in ["catch","football"]:
			dot=label("◎",0,0,62,62,46)
			dot.add_theme_constant_override("outline_size",6)
			dot.add_theme_color_override("font_outline_color",ink)
		button("II","pause",width-210,18,62,54)
	button("Звук –" if g.muted else "Звук +","mute",width-135,18,116,54)
	flash=label("",0,height*.27,width,82,49,gold)
	flash.add_theme_constant_override("outline_size",14)
	flash.add_theme_color_override("font_outline_color",ink)
	fade=0

func pop(text):
	flash.text=text
	fade=.78

func update_hud():
	if fade>0:
		fade-=get_process_delta_time()
		flash.modulate.a=clampf(fade*4,0,1)
	if not is_instance_valid(info) or not info.is_inside_tree(): return
	var text=""
	match g.mode:
		"walk":
			text=["","Донеси бутылку","Обогни лунки","К мячу","К линии разгона","К приёмке"][g.lv]+"  %d м"%maxi(0,ceil(g.finish-g.pos.y-[0,2,2,10,15,9][g.lv]))
			if g.lv<=2: text+="    ★ %d/3"%g.caps
		"football": text="Выбей окна   %d / 8"%g.count
		"charge","ram","rebound": text="Проломи дверь   %d / 3"%g.count
		"catch": text="Поймано %d/6    Разбито %d/5"%[g.count,g.misses]
		"funeral": text=("Опусти гроб" if g.count<3 else "Засыпь могилу")+"  %d/6"%g.count
	info.text=text
	prompt.text=g.message
	if g.mode in ["charge","funeral"]: needle.position.x=width*.5-215+420*g.meter()
	if g.mode in ["football","catch"]:
		var a=g.cursor()
		var pt=g.cam.unproject_position(Vector3(a.x,a.y,.33-g.finish if g.lv==3 else .45-g.pos.y))
		dot.position=pt/screen.scale-dot.size*.5
		dot.modulate=Color.GREEN_YELLOW if g.lv==5 and abs(g.runner(g.age+.52)-a.x)<1.02 else Color.WHITE
		dot.visible=g.flight<0
