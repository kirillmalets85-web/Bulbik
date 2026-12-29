extends SceneTree

func transform_from_array(a, i=0):
	return Transform3D(Vector3(a[i],a[i+1],a[i+2]),Vector3(a[i+4],a[i+5],a[i+6]),Vector3(a[i+8],a[i+9],a[i+10]),Vector3(a[i+12],a[i+13],a[i+14]))

func _initialize():
	if DisplayServer.get_name()=="headless":
		push_error("Scene baking needs a graphics driver.")
		quit(1)
		return
	var meshes=[]
	for a in JSON.parse_string(FileAccess.get_file_as_string("res://data/geo.json")):
		var buf=[]
		buf.resize(Mesh.ARRAY_MAX)
		var pts=PackedVector3Array()
		var normals=PackedVector3Array()
		var uv=PackedVector2Array()
		for j in range(0,a[0].size(),3):
			pts.append(Vector3(a[0][j],a[0][j+1],a[0][j+2]))
			normals.append(Vector3(a[1][j],a[1][j+1],a[1][j+2]))
		for j in range(0,a[2].size(),2):
			uv.append(Vector2(a[2][j],1-a[2][j+1]))
		var idx=PackedInt32Array(a[3])
		idx.reverse()
		buf[Mesh.ARRAY_VERTEX]=pts
		buf[Mesh.ARRAY_NORMAL]=normals
		buf[Mesh.ARRAY_TEX_UV]=uv
		buf[Mesh.ARRAY_INDEX]=idx
		var mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,buf)
		meshes.append(mesh)
	for level in 7:
		var data=JSON.parse_string(FileAccess.get_file_as_string("res://data/level%d.json"%level))
		strip_old_props(data.root.sets,level)
		var nodes={}
		for key in data:
			var block=data[key]
			var n=Node3D.new()
			n.name=key
			nodes[key]=n
			if key!="root":
				nodes[block.parent].add_child(n)
				n.owner=nodes.root
			n.transform=transform_from_array(block.tr)
			n.visible=block.visible
			for spec in block.sets:
				var attrs=spec.split("/")
				var items=block.sets[spec]
				var mm=MultiMesh.new()
				mm.transform_format=MultiMesh.TRANSFORM_3D
				mm.use_colors=true
				mm.mesh=meshes[int(attrs[0])]
				mm.instance_count=items.size()
				var m=StandardMaterial3D.new()
				m.vertex_color_use_as_albedo=true
				m.vertex_color_is_srgb=true
				if int(attrs[1])>=0:
					m.albedo_texture=load("res://data/t%s.png"%attrs[1])
					m.uv1_scale=Vector3(float(attrs[4]),float(attrs[5]),1)
				if int(attrs[2]): m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
				if float(attrs[3]):
					m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
					m.albedo_color.a=float(attrs[3])
				for j in items.size():
					mm.set_instance_transform(j,transform_from_array(items[j],1))
					mm.set_instance_color(j,Color(items[j][0]))
				var inst=MultiMeshInstance3D.new()
				inst.multimesh=mm
				inst.material_override=m
				n.add_child(inst,true)
				inst.owner=nodes.root
		var packed=PackedScene.new()
		packed.pack(nodes.root)
		print("CHECK ",level," ",ResourceSaver.save(packed,"res://data/day%d.scn"%level,ResourceSaver.FLAG_COMPRESS))
		nodes.root.free()
	var actor=load("res://bulbik_visual.tscn").instantiate()
	for o in actor.find_children("*","MeshInstance3D",true,false):
		print("CHECK ",o.get_aabb(),o.get_active_material(0),o.get_active_material(0).albedo_texture)
	actor.free()
	quit()


# Старые модели слиты с улицей. Убираем только их примитивы до упаковки.
func strip_old_props(sets,level):
	var cars=[1,5,0,2,2,2,0][level]
	var crowd=sets.get("19/-1/0/0/1/1",[])
	for spec in sets.keys():
		var kind=int(spec.get_slice("/",0))
		var items=sets[spec]
		if cars and kind in [3,4,5]:
			var per_car=10 if kind==3 and spec.get_slice("/",2)=="0" else 4
			assert(is_equal_approx(items[0][14],.73 if per_car==10 else .87 if kind==3 else .39))
			items=items.slice(cars*per_car)
		if spec.begins_with("0/4/"): items=[]
		if level==2:
			if kind in [14,21,22,23,24,25,26,27,28,29,30,31,32,33]: items=[]
			if kind==10: items=items.filter(func(a):return a[0]!="c0f4ff")
			if kind==3: items=items.filter(func(a):return not (abs(a[13])<8 and a[14]<.2 and a[15]>-56 and a[15]<-3))
		if crowd and kind in [6,12,19]:
			items=items.filter(func(a):
				for c in crowd:
					if abs(c[13]-a[13])<.65 and abs(c[15]-a[15])<.7 and a[14]<2.3: return false
				return true)
		if level==1 and kind==3:
			items=items.filter(func(a):return not (abs(abs(a[13])-2.97)<.01 and a[0]=="24364a" and a[14]>2))
		if items.is_empty(): sets.erase(spec)
		else: sets[spec]=items

