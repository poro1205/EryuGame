extends Node3D
# All flipbooks use battle time, including the pre-contact frames. The same
# sprites and light are reused for every cast, including simultaneous impacts.
const Field=preload("res://world/Field.gd")
const Figure=preload("res://cast/Figure.gd")
const GRIDS={"arc":Vector2i(6,4),"cut":Vector2i(4,4),"ignite":Vector2i(4,4),"impact":Vector2i(4,3),"sigil":Vector2i(4,4),"eruption":Vector2i(8,4)}
const UPRIGHT=-.707584
const FLAT=-PI*.5
var sheets={}
var sprites=[]
var cursor=0
var light: OmniLight3D
var sparks: GPUParticles3D
var gl_embers
var rng=RandomNumberGenerator.new()
func prepare(field):
	for key in GRIDS:sheets[key]=load("res://art/"+key+".png")
	for i in 24:reserve()
	light=field.hero_light
	var grad=GradientTexture1D.new()
	grad.gradient=Gradient.new()
	grad.gradient.colors=PackedColorArray([Color(1.8,1.55,1.),Color(1.7,.71,.43,.9),Color(1.4,.24,.06,0.)])
	grad.gradient.offsets=PackedFloat32Array([0.,.5,1.])
	var quad=QuadMesh.new()
	quad.size=Vector2(.049,.092)
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture=field.radial
	m.vertex_color_use_as_albedo=true
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	quad.material=m
	if RenderingServer.get_current_rendering_method()=="gl_compatibility":
		gl_embers=preload("res://skills/GlEmbers.gd").new()
		gl_embers.prepare(quad,grad.gradient)
		add_child(gl_embers)
		return
	sparks=GPUParticles3D.new()
	sparks.amount=288
	sparks.lifetime=.51
	sparks.emitting=false
	sparks.visibility_aabb=AABB(Vector3(-12,-1,-11),Vector3(24,9,21))
	var mat=ParticleProcessMaterial.new()
	mat.gravity=Vector3(0,-7.3,0)
	mat.damping_min=.35
	mat.damping_max=1.7
	mat.color_ramp=grad
	sparks.process_material=mat
	sparks.draw_pass_1=quad
	sparks.cast_shadow=0
	add_child(sparks)

func clear_particles():
	if gl_embers:gl_embers.clear()
	else:
		sparks.restart()
		sparks.emitting=false

func reserve():
	var s=Sprite3D.new()
	s.cast_shadow=0
	s.visible=false
	s.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
	sprites.append(s)
	add_child(s)

func cel(key,k,p,tilt,span,tint=Color.WHITE,angle=0.,pivot=Vector2(.5,.5),flip=false):
	if cursor==sprites.size():reserve()
	var s=sprites[cursor]
	cursor+=1
	var grid=GRIDS[key]
	s.visible=true
	if s.texture!=sheets[key]:
		s.frame=0
		s.texture=sheets[key]
		s.hframes=grid.x
		s.vframes=grid.y
	s.frame=clampi(int(k*grid.x*grid.y),0,grid.x*grid.y-1)
	s.basis=Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,tilt)
	s.position=p
	s.flip_v=flip
	s.render_priority=cursor+4
	s.modulate=tint
	var size=s.texture.get_size()/Vector2(grid)
	s.pixel_size=span/size.x
	s.offset=size*(Vector2(.5,.5)-pivot)

func glint(p,v):
	if v>light.light_energy:
		light.position=p+Vector3.UP*1.28
		light.light_energy=v

func particle(p,v,c):
	if gl_embers:
		gl_embers.push(p,v,c)
		return
	sparks.emit_particle(Transform3D(Basis.IDENTITY,p),v,c,Color.WHITE,GPUParticles3D.EMIT_FLAG_POSITION|GPUParticles3D.EMIT_FLAG_VELOCITY|GPUParticles3D.EMIT_FLAG_COLOR)

func burst(p,count,speed,c=Color(1.,.8,.24)):
	for i in count:
		var angle=rng.randf_range(0.,TAU)
		var v=Vector3(cos(angle),rng.randf_range(.14,1.45),sin(angle))
		particle(p,v*speed*rng.randf_range(.34,1.),c)

func slash(origin,dir,t,hot):
	var span=3.1 if hot else 1.62
	cel("arc" if hot else "cut",t,Field.point(origin,.56),FLAT,span*1.66,
		Color(1.57,1.19,1.07),dir.angle(),Vector2(.34/1.66,.5),dir.x<0)
	if hot:
		glint(Field.point(origin+dir*1.45),10.3*sin(PI*clampf(t,0.,1.)))
		if t<.76:
			var end=origin+dir.rotated(lerpf(-1.26,1.26,t/.76))*span*lerpf(.64,.99,t)
			burst(Field.point(end,.58),2,1.55)

func show_battle(b):
	cursor=0
	light.light_energy=0.
	var hero=b.hero
	if hero.state==Figure.STRIKE and !hero.struck and hero.skill<2:
		var k=hero.clock/hero.contact()
		var hot=hero.skill==1
		var lead=.12 if hot else .08
		if hot:
			var d=hero.heading
			var p=Field.point(hero.pos+d*lerpf(-.38,.67,smoothstep(.6,1.,k)),1.32-.48*smoothstep(.63,1.,k))
			cel("ignite",k,p,UPRIGHT,.52,Color(1.9,1.27,.92,k),0.,Vector2(.5,.18))
			glint(p,2.8*k)
			if k>.43:burst(p,1,1.46)
		if hero.clock>=hero.contact()-lead:
			slash(hero.pos,hero.heading,(hero.clock-hero.contact()+lead)/(.72 if hot else .4),hot)
	for f in b.fx:
		var p=Field.point(f.pos,.155)
		var k=f.age/f.life
		match f.kind:
			"cut","arc":
				var hot=f.kind=="arc"
				slash(f.pos,f.dir,(f.age+(.12 if hot else .08))/(.72 if hot else .4),hot)
				if f.fresh:burst(Field.point(f.pos+f.dir*1.18,.61),52 if hot else 14,3.58 if hot else 2.25)
			"sigil":
				cel("sigil",f.age/.4536,p,FLAT,3.94,Color(1.72,1.34,1.,1.-smoothstep(.4536,.9036,f.age)),f.age*2.1)
				if f.age<.4536:
					glint(p,k*5.)
					for j in 2:
						var d=Vector3.RIGHT.rotated(Vector3.UP,rng.randf_range(0.,TAU))
						particle(p+d*1.77,Vector3.UP*2.-d*4.95,Color(1.,.64,.18))
			"eruption":
				# Offset only along the orthographic view axis to preserve the ground flare below the pivot.
				cel("eruption",k,p+Vector3(0,.65,.759934)*1.06,UPRIGHT,4.28,Color(1.51,1.18,1.04),0.,Vector2(.5,.17))
				if k<.37:cel("impact",k/.37,p,FLAT,5.57,Color(1.72,1.24,1.))
				if f.fresh:burst(p,100,5.65)
				glint(p,16.*(1.-smoothstep(0.,.73,k)))
			"impact":
				if f.age<.28:cel("impact",f.age/.28,p+Vector3.UP*.55,UPRIGHT,1.36,Color(1.97,1.46,1.3))
				if f.fresh:burst(p+Vector3.UP*.57,15,2.83)
			"bite","slam":
				cel("cut",k,p+Vector3.UP*.23,FLAT,1.69,Color(.75,1.29,1.95) if f.kind=="bite" else Color(1.23,.53,1.),f.dir.angle(),Vector2(.21,.5))
			"dart":
				cel("ignite",k,Field.point(f.pos+f.dir*k,.57+.53*sin(PI*k)),UPRIGHT,.41,Color(1.68,.41,1.89))
			"heal","vanish":
				if f.fresh:burst(p,32,2.07,Color(.2,1.8,.71) if f.kind=="heal" else Color(.6,.45,2.))
		f.fresh=false
	for i in range(cursor,sprites.size()):sprites[i].visible=false
