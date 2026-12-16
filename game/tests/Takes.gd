extends RefCounted
var frame=0
var failed=false
var fps=60



func check(game,skill):
	var s=game.sim
	var target=[1,3,2][skill]
	var ok=s.hits[skill]==target
	var msg="Shot %d: %d direct hits, defeats %s, expected hits %d"%( [skill,s.hits[skill],str(s.kills),target] )
	print(msg)
	if !ok:failed=true

func advance(game):
	var steps=roundi(fps*2.4)
	var shot=floori(float(frame)/steps)
	var local=frame%steps
	if local==0:
		if shot>0:check(game,shot-1)
		if shot>=3:
			print("CAPTURE ", "FAIL" if failed else "PASS",", ",frame," frames")
			game.get_tree().quit(2 if failed else 0)
			return
		game.reset(false)
		var b=game.sim
		b.spawn(2,1.47 if shot==0 else 2.07,-.11)
		b.spawn(3,2.56 if shot==2 else 1.27,1.34 if shot==2 else 2.12)
		if shot==1:b.spawn(2,.91,-2.67)
		game.flame.sparks.restart()
		game.flame.sparks.emitting=false
	if local==roundi(fps*19./60.):
		if !game.sim.cast(shot,Vector2(2.3,-.03)):failed=true
	game.sim.step(1./fps)
	frame+=1
