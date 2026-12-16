extends Node3D

const SURFACE=preload("res://world/Canopy.gdshader")
const LENS=preload("res://world/Lens.gdshader")
const TILT=-40.5416
const BRAZIERS=[Vector2(-3.28,-1.03),Vector2(2.08,2.45),Vector2(5.4,3.31),Vector2(2.42,7.08),Vector2(5.15,7.11),Vector2(-5.09,-3.26)]
const PAINT={"Grass":Vector3(.074,.24,.047),"Moss":Vector3(1.67,.84,1.31),
	"Bark":Vector3(.087,.025,.046),"Vine":Vector3(.029,.14,.016),
	"Trim":Vector3(.72,.29,.036),"Bronze":Vector3(.16,.043,.023),
	"Path":Vector3(1.28,1.21,1.24),"Petals":Vector3(1.,1.19,1.54)}
var blocks=[]
var cam: Camera3D
var torches=[]
var candles=[]
var radial: GradientTexture2D
var halo: GradientTexture2D
var focus=Vector3(0,.24,0)
var time=0.
var hero_light:OmniLight3D

static func height(v:Vector2):
	if v.y>3.16 and v.y<7.22 and absf(v.x-3.82)<1.46:
		return .101+.42*sin(PI*clampf((v.y-3.3)/3.78,0,1))
	if v.y>7.15 and absf(v.x-3.82)<2.4:
		return .13+.16*clampf(v.y-7.26,0,1.15)
	var lane=3*tanh(v.y*.31)+.31*v.y-.31
	return .097 if absf(v.x-lane)<1.31 and v.y<3.74 else .014

static func point(v:Vector2,rise=0.0):
	return Vector3(v.x,height(v)+rise,-v.y)

func init():
	var file=FileAccess.open("res://art/Hollow.bytes",FileAccess.READ)
	var count=file.get_32()
	var n=file.get_32()
	for i in n:
		var obs=Vector3(file.get_float(),file.get_float(),file.get_float())
		blocks.append(obs)
	for i in count:
		var label=file.get_buffer(16).get_string_from_ascii()
		var vc=file.get_32()
		var ic=file.get_32()
		var v=file.get_buffer(vc*20).to_float32_array()
		var t=file.get_buffer(ic*4).to_int32_array()
		var vertices=PackedVector3Array()
		var uv=PackedVector2Array()
		vertices.resize(vc)
		uv.resize(vc)
		for j in vc:
			var k=j*5
			vertices[j]=Vector3(v[k],v[k+2],-v[k+1])
			uv[j]=Vector2(v[k+3],1-v[k+4])
		# Godot uses clockwise front faces. Model data is right-handed and Z-up.
		for j in range(0,ic,3):
			var b=t[j+1]
			t[j+1]=t[j+2]
			t[j+2]=b
		var a=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=vertices
		a[Mesh.ARRAY_TEX_UV]=uv
		a[Mesh.ARRAY_INDEX]=t
		var st=SurfaceTool.new()
		st.create_from_arrays(a,Mesh.PRIMITIVE_TRIANGLES)
		st.generate_normals()
		var obj=MeshInstance3D.new()
		obj.name=label
		obj.mesh=st.commit()
		obj.material_override=surface(label)
		obj.cast_shadow=0 if label=="Water" else 2
		add_child(obj)
	file.close()
	bake_routes()
	radial=falloff(.45)
	halo=falloff(.18)
	set_lighting()
	build_lanterns()
	relics()
	scatter()
	look(focus,0)

func surface(key):
	var m=ShaderMaterial.new()
	m.shader=SURFACE
	var sheet={"Moss":"Meadow","Grove":"Grove","Petals":"Grove","Path":"Stone","Rock":"Stone","Slate":"Stone","Pillar":"Stone","Ground":"Meadow"}.get(key,"")
	if sheet!="":
		m.set_shader_parameter("atlas",load("res://art/"+sheet+".png"))
	m.set_shader_parameter("pigment",PAINT.get(key,Vector3.ONE))
	m.set_shader_parameter("style",{"Grove":1,"Water":2,"Petals":3,"Ground":4,"Trim":5}.get(key,0))
	m.set_shader_parameter("wind",{"Grove":.05,"Petals":.042,"Grass":.014,"Vine":.026}.get(key,0.))
	return m

func set_lighting():
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("343858")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c4caff")
	env.ambient_light_energy=.78
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_depth_begin=24.85
	env.fog_depth_end=36.9
	env.fog_density=.64
	env.fog_depth_curve=1.48
	env.fog_light_color=Color("797cce")
	var e=WorldEnvironment.new()
	e.environment=env
	add_child(e)
	var sun=DirectionalLight3D.new()
	add_child(sun)
	sun.name="Dappled moonlight"
	sun.position=Vector3(5.4,10,-4.6)
	sun.look_at(Vector3.ZERO)
	sun.light_color=Color("fff0db")
	sun.light_energy=1.07
	sun.shadow_enabled=true
	sun.shadow_bias=.052
	sun.shadow_normal_bias=1.2
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=39
	cam=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=8.38125
	cam.rotation_degrees.x=TILT
	cam.far=44
	add_child(cam)
	cam.current=true
	var layer=CanvasLayer.new()
	layer.layer=1
	add_child(layer)
	var tint=ColorRect.new()
	tint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.add_child(tint)
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var post=ShaderMaterial.new()
	post.shader=LENS
	tint.material=post

func look(target:Vector3,dt:float,shake=0.0):
	focus=target if dt<=0 else focus.lerp(target,1.-exp(-8.*dt))
	cam.position=focus+cam.basis.z*24+Vector3(randf_range(-shake,shake),0,randf_range(-shake,shake))

func light_at(p,c,intensity,radius):
	var l=OmniLight3D.new()
	l.position=p
	l.light_color=c
	l.light_energy=intensity
	l.omni_range=radius
	l.omni_attenuation=1.17
	l.light_specular=0.
	add_child(l)
	return l

static func falloff(mid):
	var texture=GradientTexture2D.new()
	var g=Gradient.new()
	g.colors=PackedColorArray([Color.WHITE,Color(1,1,1,mid),Color(1,1,1,0)])
	g.offsets=PackedFloat32Array([0.,.43,1.])
	texture.gradient=g
	texture.width=128
	texture.height=128
	texture.fill=GradientTexture2D.FILL_RADIAL
	texture.fill_from=Vector2(.5,.5)
	texture.fill_to=Vector2(1,.5)
	return texture

func shine(pos:Vector3,r:float,tint:Color):
	var s=Sprite3D.new()
	s.texture=halo
	s.position=pos
	s.rotation_degrees.x=TILT
	s.pixel_size=r/128.
	s.modulate=tint
	s.cast_shadow=0
	add_child(s)
	return s

func build_lanterns():
	var texture=preload("res://art/ignite.png")
	for v in BRAZIERS:
		var p=Vector3(v.x,1.45+(.06 if v.y>6 else 0.),-v.y)
		var s=Sprite3D.new()
		s.texture=texture
		s.hframes=4
		s.vframes=4
		s.pixel_size=.00615
		s.rotation_degrees.x=TILT
		s.modulate=Color(2.,1.15,.87)
		s.position=p+Vector3.UP*.11
		s.cast_shadow=0
		s.render_priority=2
		add_child(s)
		candles.append(s)
		shine(p+Vector3.BACK*.035,2.24,Color(2.,.5,.064,.77))
		torches.append(light_at(p,Color("ff782c"),3.2,3.25))
	light_at(Vector3(3.82,1.64,-8.28),Color("9484ff"),5.,4.6)
	hero_light=light_at(Vector3.ZERO,Color("ff8222"),0.,5.)

func scatter():
	var rain=GPUParticles3D.new()
	rain.position=Vector3(0,5,0)
	rain.amount=165
	rain.lifetime=7.
	rain.preprocess=6.9
	rain.visibility_aabb=AABB(Vector3(-12,-10,-14),Vector3(24,14,26))
	var petals=ParticleProcessMaterial.new()
	petals.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	petals.emission_box_extents=Vector3(10,1.5,10)
	petals.gravity=Vector3(.095,-.19,.025)
	petals.direction=Vector3(-.07,-1.,.3)
	petals.spread=39.
	petals.initial_velocity_min=.32
	petals.initial_velocity_max=.78
	petals.angular_velocity_min=-130.
	petals.angular_velocity_max=175.
	petals.scale_min=.4
	petals.scale_max=1.4
	rain.process_material=petals
	var q=QuadMesh.new()
	q.size=Vector2(.09,.047)
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color(1.,.67,1.,.84)
	mat.albedo_texture=radial
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale=true
	q.material=mat
	rain.draw_pass_1=q
	rain.cast_shadow=0
	add_child(rain)

func _process(dt):
	time+=dt
	for i in candles.size():
		candles[i].frame=(int(time*26)+3*i)%16
		torches[i].light_energy=3.2+.61*sin(time*18+i*5)+.43*sin(time*29-i)

func relics():
	# Basalt stelae inset with amethyst shards near the shrine.
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [Vector2(-4.36,.85),Vector2(4.79,-.78),Vector2(1.37,-4.55),Vector2(2.15,7.87),Vector2(5.44,7.88)]:
		var center=point(v,.27)
		for i in 3:
			var root=center+Vector3((i-1)*.15,0,.077*i)
			var h=.84 if i==1 else .49
			var rim=[]
			for j in 5:
				rim.append(root+Vector3(cos(TAU*j/5.)*.088+(i-1)*.125,h*.66,sin(TAU*j/5.)*.089))
			for j in 5:
				for x in [root,rim[j-1],rim[j],rim[j],rim[j-1],root+Vector3((i-1)*.23,h,0)]:
					st.set_color(Color("81f7ff") if x.y>root.y+h*.7 else Color("594bcc") if j%2 else Color("458aed"))
					st.add_vertex(x)
		shine(center+Vector3(0,.66,.07),1.56,Color(.4,.77,1.79,.54))
	var crystals=MeshInstance3D.new()
	st.generate_normals()
	crystals.mesh=st.commit()
	var m=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.emission_enabled=true
	m.emission=Color(.12,.29,.62)
	crystals.material_override=m
	add_child(crystals)

# Ground-plane collision radii include clearance for the character's feet.
func free_at(p:Vector2,air=false):
	if absf(p.x)>7.88 or p.y< -5.7 or p.y>8.7: return false
	if air: return true
	if p.y>3.55 and p.y<6.85 and absf(p.x-3.82)>1.01: return false
	for b in blocks:
		if p.distance_squared_to(Vector2(b.x,b.y))<b.z*b.z:return false
	return true

func slide(p:Vector2,by:Vector2,air=false):
	var n=maxi(1,ceili(by.length()/.09))
	var d=by/n
	for j in n:
		if free_at(p+d,air): p+=d
		else:
			if free_at(p+Vector2(d.x,0),air): p.x+=d.x
			if free_at(p+Vector2(0,d.y),air): p.y+=d.y
	return p

var graph=AStarGrid2D.new()
func bake_routes():
	graph.region=Rect2i(-31,-22,63,57)
	graph.cell_size=Vector2(.25,.25)
	graph.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	graph.update()
	for x in range(-31,32):
		for y in range(-22,35):
			if !free_at(Vector2(x,y)*.25): graph.set_point_solid(Vector2i(x,y))

func waypoint(v):
	var id=Vector2i((v*4.).round())
	for delta in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.UP,Vector2i(-1,1),Vector2i(1,1),Vector2i(-1,-1),Vector2i(1,-1)]:
		if graph.is_in_boundsv(id+delta) and !graph.is_point_solid(id+delta):
			return id+delta
	return null

func guide(a,goal:Vector2):
	if a.role==3:return a.pos.direction_to(goal)
	var distance=a.pos.distance_to(goal)
	if distance<.25:return a.pos.direction_to(goal)
	if a.route_timer<=0 or a.goal.distance_squared_to(goal)>.25:
		a.goal=goal
		a.route_timer=.26
		a.path.clear()
		var from=waypoint(a.pos)
		var to=waypoint(goal)
		if from!=null and to!=null:a.path=graph.get_point_path(from,to)
		if a.path.size()>0:a.path.remove_at(0)
	while !a.path.is_empty() and a.pos.distance_to(a.path[0])<.16:
		a.path.remove_at(0)
	var target=goal if a.path.size()<2 else a.path[0]
	var d=a.pos.direction_to(target)
	if free_at(a.pos+d*.11):return d
	for angle in [.52,-.52,1.,-1.,1.49,-1.49]:
		var side=d.rotated(angle)
		if free_at(a.pos+side*.12):return side
	return d
