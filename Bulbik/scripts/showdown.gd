extends Node3D
const P=preload("res://scripts/world/props.gd")
const Revolver=preload("res://scripts/world/revolver.gd")
const PLAYER=Vector3(-1.72,.23,-1.02)
const DEALER=Vector3(1.72,0,-1.02)
const SHOULDER=Vector3(-.495,1.08,0)
const HAND=Vector3(-1.07,.424,-.159)
const SLAMS=[6.03,6.39,6.75]
const RATCHET=[.94,1.02,1.10,1.19,1.29,1.40,1.53,1.69,1.88,2.15,2.38]
var g
var room
var won
var gun
var mesh
var skin
var eyebrows=[]
var chips=[]
var stars
var halo
var end_time
var released=false
var release_pose
var finished=false
var t=0.0
var caption=""

func setup(game,table,victory):
	g=game
	room=table
	won=victory
	g.buzz=0
	g.body.set_process(false)
	room.desk.scale=Vector3(.85,.84,.92)
	room.desk.position.z=.12
	g.cam.environment.ambient_light_energy=.38
	g.cam.environment.ambient_light_color=Color("c99ec1")
	g.get_node("Sun").light_energy=.19
	var rim=OmniLight3D.new()
	rim.position=Vector3(0,2.8,-2.71)
	rim.light_color=Color("ff9c44")
	rim.light_energy=2.9
	rim.omni_range=5.4
	add_child(rim)
	var floor_light=OmniLight3D.new()
	floor_light.position=Vector3(-5.42,1.7,.65)
	floor_light.light_color=Color("ffcb83")
	floor_light.light_energy=.84
	floor_light.omni_range=3.45
	add_child(floor_light)
	g.shake=0
	end_time=9.16 if won else 5.52
	gun=Revolver.new()
	add_child(gun)
	for round_node in gun.rounds: round_node.visible=not won
	room.minion.set_process(false)
	room.minion.position=DEALER
	room.minion.rotation.y=1.82
	room.minion.get_node("Pivot").rotation=Vector3.ZERO
	mesh=room.minion.get_node("Pivot/Model")
	skin=ShaderMaterial.new()
	skin.shader=preload("res://scripts/world/dealer.gdshader")
	skin.set_shader_parameter("skin",mesh.material_override.albedo_texture)
	skin.set_shader_parameter("shoulder",SHOULDER)
	skin.set_shader_parameter("arm",Basis.IDENTITY)
	mesh.material_override=skin
	for s in [-1,1]:
		eyebrows.append(P.part(self,"ball",Vector3.ZERO,Vector3(.161,.046,.041),"48262a"))
	if won:
		for i in 7:
			var chip=P.part(room.desk,"cyl",Vector3.ZERO,Vector3(.155,.049,.155),"ffbd44" if i%2 else "b6203e")
			chips.append(chip)
		scatter()
	stars=P.node(self)
	halo=P.node(self)
	P.part(halo,"ring",Vector3.ZERO,Vector3(.79,.23,.79),"ffde52",true)
	for i in 6:
		var spark=P.node(halo,Vector3(.49*cos(i*PI/3),.09*sin(i*8),.49*sin(i*PI/3)))
		P.part(spark,"ball",Vector3.ZERO,Vector3(.028,.125,.028),"fff3ac",true)
		P.part(spark,"ball",Vector3.ZERO,Vector3(.083,.03,.083),"fff3ac",true)
	for i in 5:
		var n=P.node(stars,Vector3(.52*cos(TAU*i/5),.05*(i%2),.52*sin(TAU*i/5)))
		for j in 3:
			P.part(n,"box",Vector3.ZERO,Vector3(.037,.172,.037),"ffda37",true).rotation.z=PI/3*j
	g.sound("wood")

func skip():
	if finished or t<.4 or g.paused: return
	t=end_time
	finish()

func finish():
	if finished: return
	finished=true
	g.finish_level(won)

func cue(at,dt,sound,force=0.0):
	if t-dt<at and t>=at:
		g.sound(sound)
		g.shake=maxf(g.shake,force)

func update(dt):
	t+=dt
	for snap in RATCHET: cue(snap,dt,"click")
	cue(.46,dt,"zoom")
	cue(3,dt,"click" if won else "shot",.02 if won else .235)
	if won:
		cue(3.71,dt,"boing")
		cue(4.97,dt,"zoom")
		cue(5.44,dt,"thud",.14)
		for x in SLAMS: cue(x,dt,"wood",.096)
		for x in [7.37,7.59,7.8]: cue(x,dt,"step")
		cue(7.81,dt,"boing")
		cue(8.36,dt,"thud",.146)
	else:
		cue(3.71,dt,"thud",.118)
		cue(4.31,dt,"bell")
	if t>=end_time:
		t=end_time
		finish()

func ramp(a,b):
	return smoothstep(a,b,t)

func beat(at,duration):
	return sin(PI*clampf((t-at)/duration,0,1))

func pose(p):
	g.actor.position=PLAYER
	g.actor.rotation=Vector3(0,-1.72,0)
	room.minion.position=DEALER
	room.minion.rotation=Vector3(0,1.82,0)
	var lift=ramp(.17,.87)
	var aim=ramp(2.34,2.78)
	var kick=beat(3.035,.34) if not won else 0
	var peek=ramp(3.46,3.99)-ramp(4.54,4.85) if won else 0
	var wind=beat(4.57,.43) if won else 0
	p.arm_down_l=56
	p.arm_down_r=54
	p.arm_fwd_l=46
	p.arm_fwd_r=49
	p.head_nod=-7
	var hand
	if won:
		var right=lift-ramp(5.13,5.66)
		p.arm_fwd_r=25+102*right-21*aim-124*wind+21*peek
		p.arm_down_r=62-17*right-25*wind
		p.elbow_r=15+6*peek
		p.tilt_roll=-peek*4+wind*10
		p.head_nod=8-19*lift+aim*12+8*peek-6*beat(3.06,.49)
		p.head_yaw=-24*peek
		p.spine_twist=-22*wind+23*beat(4.94,.56)
		p.tilt_fwd=-peek*8+14*beat(4.98,.52)-4*(1-aim)
		g.actor.rotation.y+=peek*.47-.38*wind-.14*(1-aim)
		if t>=5.45: tantrum(p)
		g.body.apply_at_phase(p,(t-7.18)*TAU*2.57)
		var reach=Vector3(.22,.47,.435)
		reach=reach.lerp(Vector3(.78,.742+.05*aim,.47-.1*aim),lift)
		reach=reach.lerp(Vector3(1.015,.692,.205),peek)
		reach=reach.lerp(Vector3(-.48,1.14,.4),wind)
		reach=reach.lerp(Vector3(.64,.99,.44),beat(4.86,.49))
		g.body.reach_hand(true,PLAYER+reach,right,2.33+.34*peek)
		if t>5.48 and t<7.11:
			var pound=0.0
			for x in SLAMS: pound+=ramp(x-.17,x)-ramp(x,x+.17)
			var grip=ramp(5.51,5.82)-ramp(6.84,7.11)
			for s in [-1,1]:
				var goal=g.actor.position+Vector3(s*.399,1.26-.54*pound,.461)
				g.body.reach_hand(s<0,goal,grip,1.61)
		hand=g.body.get_right_hand_position()
	else:
		var up=lift-ramp(3.57,4.35)
		room.minion.rotation.y+=.25*(1-aim)
		var local=Vector3(.31,.177+.055*aim+kick*.19,-.98)
		var rotation=Quaternion((HAND-SHOULDER).normalized(),local.normalized())
		var arm=Basis(Quaternion.IDENTITY.slerp(rotation,up)).scaled(Vector3.ONE*(1+.21*up))
		skin.set_shader_parameter("arm",arm)
		hand=mesh.to_global(SHOULDER+arm*(HAND-SHOULDER))
		p.arm_down_l=52-76*aim
		p.arm_down_r=52-79*aim
		p.head_nod=-16*lift
		p.tilt_fwd=-9*aim
		if t>=3: collapse(p)
		g.body.apply_now(p)
	var victim=(DEALER+Vector3(0,1.26,0)) if won else PLAYER+Vector3(0,.89,0)
	var muzzle_line=(victim-hand-Vector3.UP*.19).normalized()
	var facing=1 if won else -1
	var direction=Vector3(facing,.87,.035).normalized().lerp(muzzle_line,aim)
	direction=Vector3(.62*facing,-.87,.15).lerp(direction,ramp(.22,.75))
	direction.y+=kick*.9
	var size=.74
	if won:
		var eyes=g.body.mouth_position()+Vector3.UP*.207
		var inspect=(eyes-hand-Vector3.UP*.148).normalized()
		# Поворот кисти через зрителя. Ствол описывает дугу перед лицом.
		direction=direction.lerp(inspect,peek)+Vector3.BACK*sin(PI*peek)+Vector3.UP*.31*wind
		size=lerpf(size,.57,peek)
	gun.global_transform=Transform3D(Basis.looking_at(direction.normalized(),Vector3.UP).scaled(Vector3.ONE*size),hand)
	gun.rotate_object_local(Vector3.FORWARD,(.55*beat(.42,.54)+.08*sin(6*t))*(1-aim))
	gun.spin(t)
	if not won: gun.cylinder.position.x*=-1
	gun.visible=t>.22 and (won or t<4.34)
	gun.flash.visible=not won and t>=3 and t<3.12
	if won and t>=4.99: throw_gun()
	for i in 2:
		var brow=eyebrows[i]
		brow.visible=won and t>5.76 and t<6.99
		if brow.visible:
			var side=2*i-1
			brow.global_position=g.body.mouth_position()+g.actor.global_basis.orthonormalized()*Vector3(.152*side,.304,-.071)
			brow.global_basis=g.actor.global_basis.orthonormalized()*Basis(Vector3.BACK,.4*side)*Basis.from_scale(Vector3(.168,.045,.04))
	stars.visible=won and t>5.44
	stars.position=room.minion.position+Vector3.UP*1.95
	stars.rotation.y=t*6
	if stars.visible:
		for spark in stars.get_children(): spark.rotation.y=-stars.rotation.y
	halo.visible=not won and t>4.06
	if halo.visible:
		halo.position=Vector3(-4.24,1.02+.12*sin((t-4.1)*3),-1.11)
		halo.basis=Basis(Vector3.RIGHT,-.62)*Basis(Vector3.UP,t*1.8)
		halo.scale=Vector3.ONE*(.81*ramp(4.06,4.34)+.13*beat(4.21,.31))
	caption=""
	if t<.88: caption="БУЛЬБИК ВЫШЕЛ!" if won else "ТЫ ОСТАЛСЯ В ДУРАКАХ"
	if won:
		if t>=3 and t<3.55: caption="ЩЁЛК."
		elif t>=3.8 and t<4.54: caption="А ПАТРОНЫ ГДЕ?!"
		elif t>=5.9 and t<6.99: caption="Я. ЖЕ. ВЫИГРАЛ!"
		elif t>8.38: caption="ТАБУРЕТКА БЬЁТ ВСЁ."
	elif t>4.1: caption="ОТБОЙ."
	direct()

func throw_gun():
	if not released:
		released=true
		release_pose=gun.transform
	var f=clampf((t-4.99)/.45,0,1)
	var fall=clampf((t-5.44)/.68,0,1)
	gun.position=release_pose.origin.lerp(DEALER+Vector3(0,1.35,.43),f)+Vector3.UP*(2.22*f*(1-f))
	gun.position+=Vector3(-fall*.51,-1.22*fall*fall,fall*.49)
	gun.basis=Basis(Vector3.BACK,-TAU*1.53*f-fall*PI)*release_pose.basis
	gun.visible=fall<.97

func scatter():
	for i in chips.size():
		var travel=0.0
		var height=0.0
		for hit in SLAMS:
			var f=clampf((t-hit)/(.21+.019*i),0,1)
			travel+=f
			height+=4*f*(1-f)
		var chip=chips[i]
		var direction=Vector3(cos(i*2.4),0,sin(i*2.4))
		chip.position=Vector3(-.31, .98+.14*height, -.14)+direction*(.13+.01*i)*travel
		chip.position.y+=i*.047*(1-minf(1,travel))+height*.019*i
		chip.rotation.x=PI*travel*(i%2+1)

func tantrum(p):
	scatter()
	var jolt=beat(5.45,.58)
	room.minion.position+=Vector3(.46*jolt,.43*jolt,-.34*jolt)
	room.minion.rotation.z=-.49*jolt+.105*sin((t-5.45)*7)
	var anger=ramp(5.53,5.86)-ramp(6.88,7.15)
	var strike=0.0
	for at in SLAMS:
		strike+=ramp(at-.16,at)-ramp(at,at+.19)
	g.actor.position+=Vector3(1.16,-.092,.104)*anger
	g.actor.rotation.y=lerpf(-1.72,-PI,anger)
	p.arm_fwd_r=41+(114-86*strike)*anger
	p.arm_fwd_l=p.arm_fwd_r
	p.arm_down_l=58-13*anger
	p.arm_down_r=p.arm_down_l
	p.tilt_fwd=6*strike-9*anger
	p.head_nod=7*strike
	p.squash=1-.046*strike
	room.desk.position.y=-.032*strike
	if t<7: return
	var walk=ramp(7.18,8.34)
	var trip=ramp(7.79,8.36)
	g.actor.rotation.y=lerp_angle(-1.72,PI*.5,ramp(7,7.32))
	g.actor.position.x-=2.06*walk+trip*.96+ramp(8.6,9.16)*.39
	g.actor.position.y-=.16*ramp(7.18,7.48)
	g.actor.position.y+=.51*beat(7.77,.59)+trip*.3+.137*beat(8.36,.25)
	p.cycle_speed=2.57
	p.cycle_leg=ramp(7.12,7.37)*39*(1-trip)
	p.cycle_knee=p.cycle_leg*1.3
	p.cycle_arm=p.cycle_leg
	p.tilt_fwd=86*trip+6*beat(8.34,.35)
	p.arm_down_l=57-trip*62
	p.arm_down_r=p.arm_down_l
	p.arm_fwd_r=34+trip*74
	p.arm_fwd_l=p.arm_fwd_r
	var tip=ramp(7.79,8.1)
	room.stool.rotation.z=tip*1.45
	room.stool.position=Vector3(-3.52+tip*.55,.36*tip,-1.1+.52*tip)

func collapse(p):
	var f=ramp(3.04,3.71)
	var bounce=beat(3.71,.32)
	g.actor.position+=Vector3(-1.26*f,.15*f+.68*beat(3.04,.67)+.154*bounce,.63*f)
	g.actor.rotation.y=-2.15-.33*f
	p.fall_down=f-.09*bounce
	p.arm_down_l=-22+52*f
	p.arm_down_r=-26+55*f
	p.arm_fwd_l=21+68*beat(3.06,.6)
	p.arm_fwd_r=p.arm_fwd_l
	p.leg_fwd_l=44*beat(3.1,.86)
	p.knee_r=57*beat(3.17,.8)
	p.head_nod=-22+32*f
	room.stool.rotation.z=-1.23*ramp(3.49,3.85)
	room.stool.position=Vector3(-3.52-1.57*f,.32*f,-1.1-.65*f)

func direct():
	var side=-1 if won else 1
	var focus=Vector3(side*1.41,1.12+.11*ramp(.21,.87),-.91)
	var eye=focus+Vector3(-side*.34,.21,2.98-.34*ramp(0,.88))
	if won: eye.x=focus.x-.14
	var fov=41.0
	if t>=.88 and t<2.38:
		focus=gun.cylinder.global_position
		eye=focus+gun.global_basis.orthonormalized()*Vector3(-side*.84,.23,-.65)
		fov=lerpf(35,27,ramp(.88,2.38))
	elif t>=2.38 and t<2.97:
		# Через плечо стрелка, затем общий план на щелчке курка.
		focus=Vector3(0,1.24,-.73)
		eye=Vector3(side*(2.46-.19*ramp(2.38,2.97)),1.62,.32)
		fov=41
	elif t>=2.97 and t<3.46:
		focus=Vector3(0,1.15,-.85)
		eye=Vector3(side*.55,1.84,3.59-.16*ramp(2.38,3))
		fov=39.0
	elif t>=3.46 and not won:
		focus=Vector3(-3.51,.53,-.57)
		eye=Vector3(-4.17,3.88+.48*ramp(3.78,5.52),1.08)
		fov=42
	elif t>=3.46 and t<4.77:
		focus=g.body.mouth_position().lerp(gun.position,.42)
		eye=focus+Vector3(.87,.47,2.56-.20*ramp(3.6,4.45))
		fov=35
	elif t>=5.78 and t<7.1:
		focus=Vector3(-.72,1.24,-.82)
		eye=Vector3(.16,1.71,2.13)
		fov=33
	elif t>=4.77 and t<5.78:
		focus=Vector3(0,1.27,-.81)
		eye=Vector3(0,2.57,3.7)
		var impact=ramp(5.21,5.48)
		focus+=Vector3(1.58,.19,.04)*impact+Vector3(.24,.25,0)*beat(5.45,.55)
		eye+=Vector3(.61,-.32,-1.15)*impact
		fov=39-7*impact
	elif t>=7.1:
		var x=g.actor.position.x-.4
		focus=Vector3(x,1-.38*ramp(7.9,8.42),-1.05)
		eye=Vector3(x-.29,1.88,2.84)
		fov=44
	var ratio=1.29
	if t>=2.97 and t<3.46: ratio=1.64
	if won and t>=4.77 and t<5.78: ratio=lerpf(1.64,1.29,ramp(5.21,5.48))
	g.camera_at(eye,focus,fov,ratio)
	if not g.reduced:
		if t<.88: g.cam.rotate_z(side*lerpf(.106,0,ramp(0,.86)))
		elif t<2.38: g.cam.rotate_z(lerpf(-.16,.08,ramp(.88,2.38)))
		elif t>7.9: g.cam.rotate_z(-.085*beat(7.91,.93))
