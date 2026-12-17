extends MultiMeshInstance3D
# OpenGL doesn't implement GPUParticles3D.emit_particle. Keep a compact live
# prefix of the same quads so the fallback can draw the whole cloud at once.
const LIMIT=288
const LIFE=.51
var live=0
var points=PackedVector3Array()
var speeds=PackedVector3Array()
var ages=PackedFloat32Array()
var colors=PackedColorArray()
var ramp: Gradient

func prepare(quad:QuadMesh,gradient:Gradient):
	ramp=gradient
	points.resize(LIMIT)
	speeds.resize(LIMIT)
	ages.resize(LIMIT)
	colors.resize(LIMIT)
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_colors=true
	multimesh.mesh=quad
	multimesh.instance_count=LIMIT
	clear()

func clear():
	live=0
	multimesh.visible_instance_count=0

func push(p:Vector3,v:Vector3,c:Color):
	if live==LIMIT:return
	points[live]=p
	speeds[live]=v
	ages[live]=0.
	colors[live]=c
	live+=1

func _process(dt):
	if live==0:return
	var j=0
	for i in live:
		var age=ages[i]+dt
		if age>=LIFE:continue
		ages[j]=age
		colors[j]=colors[i]
		speeds[j]=(speeds[i]+Vector3.DOWN*7.3*dt).move_toward(Vector3.ZERO,dt)
		points[j]=points[i]+speeds[j]*dt
		multimesh.set_instance_transform(j,Transform3D(Basis.IDENTITY,points[j]))
		multimesh.set_instance_color(j,colors[j]*ramp.sample(age/LIFE))
		j+=1
	live=j
	multimesh.visible_instance_count=live
