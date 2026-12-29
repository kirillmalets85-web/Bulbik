extends RefCounted
# Примитивы общего размера. Материал и геометрия разделяются между объектами.
static var meshes={}
static var materials={}

static func node(parent,at=Vector3.ZERO):
	var n=Node3D.new()
	parent.add_child(n)
	n.position=at
	return n

static func part(parent,shape,at,size,color,lit=false):
	if not meshes.has(shape):
		var m
		match shape:
			"box": m=BoxMesh.new()
			"ring":
				m=TorusMesh.new()
				m.outer_radius=.5
				m.inner_radius=.39
				m.rings=28
				m.ring_segments=7
			"ball":
				m=SphereMesh.new()
				m.radial_segments=14
				m.rings=8
			_:
				m=CylinderMesh.new()
				m.height=1
				m.radial_segments=18
				if shape=="cone": m.top_radius=0
		meshes[shape]=m
	var key=str(color)+str(lit)
	if not materials.has(key):
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(color)
		mat.roughness=.64
		if lit: mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		materials[key]=mat
	var n=MeshInstance3D.new()
	n.mesh=meshes[shape]
	n.material_override=materials[key]
	if lit: n.cast_shadow=0
	parent.add_child(n)
	n.position=at
	n.scale=size
	return n

static func sign3(parent,at,txt,color,size=.009):
	var title=Label3D.new()
	title.text=txt
	title.font_size=64
	title.outline_size=14
	title.outline_modulate=Color("201535")
	title.pixel_size=size
	title.modulate=Color(color)
	title.double_sided=false
	parent.add_child(title)
	title.position=at
	return title

static func fan(parent,at,height=1.4):
	var n=MinionWalker.new()
	n.height=height
	n.phase=randf()*6
	parent.add_child(n)
	n.position=at
	n.face_towards(at+Vector3.BACK)
	n.snap_facing()
	return n

static func cap(parent,at):
	var n=node(parent,at)
	part(n,"cyl",Vector3.ZERO,Vector3(.68,.14,.68),"f28a16").rotation.x=PI/2
	part(n,"ring",Vector3(0,0,.068),Vector3(.65,.65,.65),"ffe675",true).rotation.x=PI/2
	sign3(n,Vector3(0,0,.081),"Б","fff8b4",.006)
	return n

static func snack(parent,kind,at):
	var n=node(parent,at)
	if kind==0:
		part(n,"ball",Vector3.ZERO,Vector3(.54,.21,.22),"83bc2f").rotation.z=.34
		for j in 4: part(n,"ball",Vector3(j*.085-.15,j*.03,.075),Vector3.ONE*.045,"c3e441")
	elif kind==1:
		part(n,"cyl",Vector3.ZERO,Vector3(.48,.12,.48),"df7420")
		part(n,"ball",Vector3.UP*.07,Vector3(.39,.11,.4),"ffbd46")
		part(n,"ball",Vector3.UP*.137,Vector3(.22,.1,.18),"ffefd7")
	else:
		part(n,"cyl",Vector3.ZERO,Vector3(.22,.37,.22),"1ca78f")
		part(n,"cyl",Vector3.UP*.23,Vector3(.1,.16,.1),"1ca78f")
		part(n,"cyl",Vector3.UP*.31,Vector3(.12,.06,.12),"ec4a25")
		part(n,"cyl",Vector3.ZERO,Vector3(.23,.14,.23),"ffe9a9")
	return n

# Упаковать неподвижные декорации одинакового типа и цвета.
static func batch(group):
	var buckets={}
	for item in group.get_children():
		if item is MeshInstance3D:
			var key=[item.mesh,item.material_override]
			if not buckets.has(key): buckets[key]=[]
			buckets[key].append(item)
	for key in buckets:
		var items=buckets[key]
		if items.size()<3: continue
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=key[0]
		mm.instance_count=items.size()
		for i in items.size():
			mm.set_instance_transform(i,items[i].transform)
			items[i].free()
		var inst=MultiMeshInstance3D.new()
		inst.multimesh=mm
		inst.material_override=key[1]
		group.add_child(inst)

