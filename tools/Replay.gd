# Command-line only: use with --script res://tools/Replay.gd -- <case>.
# Every shot drives the original Main scene. No changes to damage or hit timing.
extends SceneTree
var game
var shot: String
var frame := 0
var last := 0
var start := 0
var samples: Array[float] = []
var peak := 0
var casts := 0
var flags := {}

func _initialize():
	shot=OS.get_cmdline_user_args()[0]
	seed(510)
	game=load("res://Main.tscn").instantiate()
	root.add_child(game)
	current_scene=game
	call_deferred("arrange")

func arrange():
	if shot=="arc" or shot=="perf":
		return
	game.units.resize(2)
	var positions=[]
	match shot:
		"cut":
			positions=[[2,170,0],[2,0,-154],[2,-233,0],[2,0,176]]
		"boom":
			positions=[[2,270,-35],[3,295,77],[2,317,18]]
		"fall":
			positions=[[2,108,-38],[3,122,53]]
	for a in positions:
		game.spawn(a[0],game.hero.p+Vector2(a[1],a[2]),145 if a[0]==2 else 95)

func cast(index: int,aim: Vector2):
	game.use(index,game.hero.p+aim)
	if game.hero.state==2 and game.hero.age==0:
		casts+=1
		print(shot," cast ",index," at ",frame)

func _process(_dt):
	frame+=1
	if shot=="perf":
		return measure()
	match shot:
		"cut":
			if frame in [12,48,84,120]:
				cast(0,[Vector2.RIGHT,Vector2.UP,Vector2.LEFT,Vector2.DOWN][int(frame/36.)]*150)
		"arc":
			if frame==17:
				cast(1,Vector2(285,10))
		"boom":
			if frame==17:
				cast(2,Vector2(241,51))
		"fall":
			if frame in [17,58,99,140]:
				cast(0,Vector2(160,0))
	for u in game.units:
		if u.k>=2 and u.state in [3,4]:
			var id = str(u.k)+"-"+str(u.state)
			if !flags.has(id):
				print(shot," monster-state ",id," at ",frame)
				flags[id]=true
	var stop = {"cut":181,"arc":152,"boom":167,"fall":259}[shot]
	if frame==stop:
		print("total casts ",casts," flags ",flags)
		return true
	return false

func measure():
	# Real time, no capture and no fixed delta. Repeat the same three-enemy strike.
	var now := Time.get_ticks_usec()
	if frame==31:
		start=now
	if frame>31:
		samples.append((now-last)/1000.)
	last=now
	if frame>=31:
		peak=maxi(peak,game.fx.size())
		if game.cd[1]<=0. and game.hero.state<2:
			game.units.resize(2)
			game.spawn(2,game.hero.p+Vector2(217,-74),145)
			game.spawn(2,game.hero.p+Vector2(207,60),145)
			game.spawn(3,game.hero.p+Vector2(163,9),95)
			cast(1,Vector2(250,0))
		elif game.cd[2]<=0. and game.hero.state<2:
			cast(2,Vector2(181,-4))
		elif game.cd[0]<=0. and game.hero.state<2:
			cast(0,Vector2(145,0))
	if frame>31 and now-start>=18_000_000:
		samples.sort()
		var n := samples.size()
		print("frames=",n," fps=",n*1e6/(now-start)," median_ms=",samples[n>>1]," p95_ms=",samples[floori(n*.95)]," p99_ms=",samples[floori(n*.99)]," max_ms=",samples.back()," peak_fx=",peak," casts=",casts)
		return true
	return false
