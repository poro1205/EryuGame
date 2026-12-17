extends SceneTree
var failed=0

func _initialize():
	call_deferred("exercise")

func check(ok,label):
	if !ok:
		failed+=1
		push_error(label)

func exercise():
	var d=load("res://Hollow.tscn").instantiate()
	root.add_child(d)
	d.set_process(false)
	d.reset(false)
	var flame=d.flame
	var pool=flame.gl_embers
	if !pool:
		push_error("Run with --rendering-method gl_compatibility")
		quit(2)
		return
	d.sim.emit("eruption",Vector2.ZERO,.96)
	flame.show_battle(d.sim)
	check(pool.live==100,"missing eruption")
	flame.show_battle(d.sim)
	check(pool.live==100,"repeated eruption on the second frame")
	pool._process(.24)
	check(pool.multimesh.visible_instance_count==100,"visibility")
	flame.burst(Vector3.ONE,15,2.)
	pool._process(.28)
	check(pool.live==15 and pool.ages[0]>.27,"expiry and compaction")
	flame.burst(Vector3.ONE,300,2.)
	check(pool.live==288,"capacity")
	pool._process(.52)
	check(pool.live==0 and pool.multimesh.visible_instance_count==0,"end")
	flame.burst(Vector3.ONE,3,2.)
	d.reset(false)
	check(pool.live==0,"restart")
	print("GL embers 7 checks, ",failed," failures")
	quit(1 if failed else 0)
