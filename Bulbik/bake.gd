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

