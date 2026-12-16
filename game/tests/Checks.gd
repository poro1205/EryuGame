extends SceneTree
var count=0
var errors=0
func _initialize():
	call_deferred("exercise")
func check(ok,label):
	count+=1
	if !ok:
		push_error(label)
		errors+=1

func exercise():
	var d=load("res://Hollow.tscn").instantiate()
	root.add_child(d)
	d.set_process(false)
	for i in 8:
		var dir=Vector2.RIGHT.rotated(i*PI/4.)
		for k in 3:
			d.reset(false)
			var s=d.sim
			var center=dir*.4 if k==2 else Vector2.ZERO
			var front=s.spawn(2,0.,0.)
			var back=s.spawn(2,0.,0.)
			var far=s.spawn(2,0.,0.)
			front.pos=center+dir*([1.62,3.10,1.9][k]-.01)
			back.pos=center-dir
			far.pos=center+dir*([1.62,3.10,1.9][k]+.01)
			check(s.cast(k,dir*.4),"cast")
			check(s.wait[k]==[.48,2.6,4.2][k] and s.mana==[100.,82.,70.][k],"cost")
			check(!s.cast(k,dir),"lock")
			s.update_actor(s.hero,[.1978,.3096,.4536][k]-.0002)
			s.hero.render()
			check(s.hero.frame==[9,14,14][k] and front.hp==145,"early")
			s.update_actor(s.hero,.0004)
			s.hero.render()
			check(s.hero.frame==[10,15,15][k] and front.hp==145-[48,104,120][k],"contact")
			check(s.freeze==.052 and front.state==4,"stagger")
			check(back.hp==(25 if k==2 else 145) and far.hp==145,"direction")
			s.update_actor(s.hero,.42)
			check(front.hp==145-[48,104,120][k],"duplicate")
			s.update_actor(front,.241)
			check(front.state==0,"recover")
	d.reset(false)
	var b=d.sim
	var frog=b.spawn(2,1.,0.)
	var bee=b.spawn(3,1.,1.)
	b.cast(1,Vector2.RIGHT)
	b.update_actor(b.hero,.31)
	check(frog.hp==41 and bee.state==5 and b.hits[1]==2,"group damage")
	check(frog.pushed.x>.18,"push")
	b.hero.hp=80
	check(b.cast(3,Vector2.ZERO) and b.hero.hp==220 and b.potions==3,"potion")
	b.hurt(b.fox,155,Vector2.ZERO)
	check(b.fox.state==5,"fox KO")
	b.fox.clock=8.2
	b.step(.06)
	check(b.fox.hp==155,"fox revive")
	d.reset(false)
	var foe=d.sim.spawn(2,-1.5,-.7)
	for i in 45:d.sim.step(1./60.)
	check(foe.hp==117,"fox bite")
	d.reset(false)
	d.sim.spawn(3,2.9,0)
	for i in 70:d.sim.step(1./60.)
	check(d.sim.hero.hp==345,"bee bolt")
	d.reset(false)
	d.sim.fox.pos=Vector2(-4,0)
	d.sim.spawn(2,.79,0.)
	for i in 30:d.sim.step(1./60.)
	check(d.sim.hero.hp==339,"frog")
	d.reset()
	check(d.sim.hero.hp==360 and d.actors.size()==7 and d.sim.potions==4,"restart")
	for v in [Vector2(0,0),Vector2(4.,.8),Vector2(-2.7,-1.3)]:
		check(d.aim(d.field.cam.unproject_position(d.field.point(v))).distance_to(v)<.12,"pointer")
	for a in d.actors:check(d.field.free_at(a.pos,a.role==3),"spawn")
	print(count," checks, ",errors," failures")
	quit(1 if errors else 0)
