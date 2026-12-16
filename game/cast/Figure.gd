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
var heading=Vector2.DOWN
var world

func build(field,atlas,k,v):
	world=field
	db=atlas
	role=k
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
		body.offset=offset
		body.pixel_size=c[2]
	position=FIELD.point(pos)
	body.position=Vector3(delta.x,lift,-delta.y)
	shade.position=Vector3(delta.x,.024,-delta.y)

func render():
	var key=["South","Kitsune","Gilded","Bloom"][role]
	var t=clock*(4. if role==3 else 1.3)
	pose(key,int(t*4)%4,false,.61+.076*sin(clock*10) if role==3 else 0.)
