extends CharacterBody3D
const FIELD=preload("res://world/Field.gd")
const INLAY=preload("res://cast/Inlay.gdshader")
var db
var body:Sprite3D
var shade:Sprite3D
var mat:ShaderMaterial
var sheet=""
var frame=-1
var role:int
var pos:Vector2
var clock=0.
var heading=Vector2.UP
var world

func build(field,atlas,k,v):
	world=field
	db=atlas
	role=k
	home=v
	capacity=[360,155,145,95][role]
	hp=capacity
	heading=Vector2.RIGHT if role==1 else (Vector2.LEFT if role>=2 else Vector2.UP)
	pos=v
	name=["Aster","Fox","Wisteria toad","Orchid bee"][role]
	body=Sprite3D.new()
	body.rotation_degrees.x=FIELD.TILT
	body.cast_shadow=2
	body.region_enabled=true
	mat=ShaderMaterial.new()
	mat.shader=INLAY
	body.material_override=mat
	add_child(body)
	shade=Sprite3D.new()
	shade.texture=field.radial
	shade.rotation_degrees.x=-90
	shade.modulate=Color(.018,.009,.076,.54 if role==3 else .88)
	shade.cast_shadow=0
	shade.pixel_size=.0111
	shade.scale=Vector3(.7 if role==1 else 1.,.55,1.)
	add_child(shade)
	render()

func pose(key,index,mirror,lift,delta=Vector2.ZERO):
	if sheet!=key:
		sheet=key
		body.texture=db.sheets[key]
		mat.set_shader_parameter("image",body.texture)
		frame=-1
	if frame!=index or body.flip_h!=mirror:
		frame=index
		body.flip_h=mirror
		var c=db.cells[key][index]
		body.region_rect=c[0]
		var offset=(Vector2(.5,.5)-c[1])*c[0].size
		body.offset=Vector2(-offset.x if mirror else offset.x,offset.y)
		body.pixel_size=c[2] if key!="Rally" else (1.58 if role==1 else 2.24 if role==2 else 1.66)/311.
	position=FIELD.point(pos)
	body.position=Vector3(delta.x,lift,-delta.y)
	shade.position=Vector3(delta.x,.024,-delta.y)

enum {IDLE, WALK, RUN, STRIKE, HURT, DOWN}
const DIRECTIONS=["East","Northeast","North","Northeast","East","Southeast","South","Southeast"]
const STEP_ROWS=[0,3,4,3,0,1,2,1]
const CONTACT=[.1978,.3096,.4536]
const DURATION=[.46,.72,.72]
var state=IDLE
var skill=0
var flash=0.
var pushed=Vector2.ZERO
var path=PackedVector2Array()
var goal=Vector2.ZERO
var route_timer=0.
var hp:int
var capacity:int
var home:Vector2
var lock=0.
var target:Vector2
var struck=false

func enter(new_state):
	if new_state!=state:
		state=new_state
		clock=0.

func duration():
	return DURATION[skill] if role==0 else [0.,.56,.84,.8][role]

func contact():
	return CONTACT[skill] if role==0 else duration()*.43

func move(direction,dt,walking=false):
	if direction.is_zero_approx():
		enter(IDLE)
		return
	heading=direction.normalized()
	var speed=[2.85,3.18,.87,1.18][role]
	if walking:speed*=.54
	var before=pos
	pos=world.slide(pos,heading*dt*speed,role==3)
	if before.is_equal_approx(pos):enter(IDLE)
	else:enter(WALK if walking or role>=2 else RUN)

func render():
	var octant=posmod(roundi(heading.angle()*4./PI),8)
	var key=[DIRECTIONS[octant],"Kitsune","Gilded","Bloom"][role]
	var mirror=octant in [3,4,5] if role==0 else (heading.x<0 if role==1 else heading.x>=0)
	var lift=.61+.076*sin(clock*10) if role==3 else 0.
	var delta=Vector2.ZERO
	var phase=fposmod(clock*(4. if role==3 else 1.3),1.)
	var row=0
	if state==WALK or state==RUN:
		row=1
		if role==0 and state==WALK:
			key="Stride"
			row=STEP_ROWS[octant]
		if role==1 and state==RUN:row=2
		phase=fposmod(clock*(5. if role==3 else 2.65 if state==RUN or role==2 else 1.91),1.)
		if role==2:lift=.33*sin(PI*phase)
		if role==1 and state==RUN:lift=.084*sin(PI*phase)
	elif state==STRIKE:
		row=2 if skill==0 else 3
		var t=clock/duration()
		phase=.5*clock/contact() if clock<contact() else .5+.5*(clock-contact())/(duration()-contact())
		delta=heading*sin(PI*t)*.115
		if role==1:
			key="Rally"
			row=0
			lift=.21*sin(PI*t)
		if role==2:lift=.19*sin(PI*t)
		if role==3:delta*=2.3
	elif state==DOWN or state==HURT:
		phase=clock/.57 if state==DOWN else clock/.24
		delta=-pushed*(1.-smoothstep(0.,.12,clock))
		if role==0:
			key="Fall"
			row=(2 if heading.y>0 else 0) if absf(heading.y)>.71 else 1
			if state==HURT:phase*=.49
		elif role==1:
			key="Rally"
			row=1
			if state==HURT:phase*=.49
		elif state==HURT:
			key="Rally"
			row=role
			if role==3:lift-=.21*sin(PI*phase)
		else:row=3
		if state==DOWN:lift=lift*(1.-smoothstep(.02,.44,clock))+.24*sin(PI*minf(clock/.49,1.))
	var index=row*4+clampi(int(phase*4),0,3)
	if role==0 and state==STRIKE and skill>0:
		# Contact must coincide with a fully extended blade, even through hit stop.
		if clock<contact():
			index=12+mini(2,int(3.*clock/contact()))
		elif clock<contact()+.135:index=15
		elif skill==1 and clock<.56:index=10
		else:index=11
	pose(key,index,mirror,lift,delta)
	mat.set_shader_parameter("blink",clampf(flash/.14,0.,1.))
	var fade=smoothstep(.72,1.09,clock) if state==DOWN and role!=0 else 0.
	mat.set_shader_parameter("dissolve",fade)
	shade.modulate.a=(.57 if role==3 else .87)*(1.-fade)
