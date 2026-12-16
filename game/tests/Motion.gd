extends SceneTree
func _initialize():
	call_deferred("exercise")
func exercise():
	var demo=load("res://Hollow.tscn").instantiate()
	root.add_child(demo)
	demo.set_process(false)
	var a=demo.actors[0]
	var total=0
	for i in 8:
		a.heading=Vector2.RIGHT.rotated(i*PI/4.)
		for s in [0,1,2,3,4,5]:
			a.state=mini(s,3)
			a.skill=maxi(0,s-3)
			var frames={}
			for f in 60:
				a.clock=f/60.*(a.duration() if s>=3 else .8)
				a.render()
				frames[a.frame]=true
				assert(a.frame<a.db.cells[a.sheet].size())
				assert(a.body.flip_h==(i in [3,4,5]))
				total+=1
			assert(frames.size()==[4,4,4,4,6,5][s])
	var b=demo.actors[1]
	var goal=Vector2(3.82,7.52)
	for i in 400:
		b.route_timer-=1./60.
		if b.pos.distance_to(goal)<.22:break
		b.move(demo.field.guide(b,goal),1./60.)
		assert(demo.field.free_at(b.pos))
	print("motion samples=",total," bridge endpoint=",b.pos)
	assert(b.pos.distance_to(goal)<.26)
	assert(demo.field.slide(Vector2(.5,3.5),Vector2(0,5)).y<3.56)
	print("M02 PASS")
	quit()
