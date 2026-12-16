extends Node
# Optional release-player smoke test. No modification of the normal launch path.
var game
var errors=0
var checks=0
var frames=[]
var warmup=0
var last_usec=0
var start_usec=0
var shots=0
var bench=false

func begin(host,measure):
	game=host
	bench=measure
	print("PROBE ",OS.get_name()," ",Engine.get_version_info().string," ",RenderingServer.get_current_rendering_method()," ",DisplayServer.window_get_size()," ",RenderingServer.get_video_adapter_name())
	if !measure:call_deferred("exercise")

func check(ok,label):
	checks+=1
	if !ok:
		errors+=1
		push_error(label)

func press(k,down):
	var e=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(k):
	press(k,true)
	press(k,false)

func click(pos):
	var e=InputEventMouseButton.new()
	e.position=game.get_viewport().get_final_transform()*pos
	e.global_position=e.position
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	e=e.duplicate()
	e.pressed=false
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func snapshot(title):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var im=game.get_viewport().get_texture().get_image()
	var path="user://"+title+".png"
	check(im.get_width()>0 and im.save_png(path)==OK,"save "+title)
	print("saved ",ProjectSettings.globalize_path(path)," ",im.get_size())

func exercise():
	await get_tree().process_frame
	check(game.sim.hero.hp==360 and game.sim.actors.size()==7,"initial")
	check(game.field.cam.current,"active camera")
	check(game.field.blocks.size()==46,"obstacle map")
	await snapshot("Field")
	for entry in [[KEY_B,4],[KEY_P,5],[KEY_M,6]]:
		tap(entry[0])
		await get_tree().process_frame
		check(game.panel==entry[1],"open "+str(entry[1]))
		if entry[1]==6:await snapshot("Route")
		tap(entry[0])
		check(game.panel==-1,"close "+str(entry[1]))
	click(Vector2(888,834))
	check(game.panel==4,"bar button")
	tap(KEY_ESCAPE)
	check(game.panel==-1,"escape")
	for k in [KEY_W,KEY_D,KEY_UP,KEY_LEFT]:
		var old=game.sim.hero.pos
		press(k,true)
		await get_tree().process_frame
		await get_tree().process_frame
		press(k,false)
		check(old.distance_to(game.sim.hero.pos)>.001,"move "+OS.get_keycode_string(k))
	tap(KEY_R)
	press(KEY_SHIFT,true)
	press(KEY_A,true)
	await get_tree().process_frame
	await get_tree().process_frame
	check(game.sim.hero.sheet=="Stride","walk sheet")
	press(KEY_A,false)
	press(KEY_SHIFT,false)
	game.sim.hero.hp=107
	tap(KEY_1)
	check(game.sim.hero.hp==247 and game.sim.potions==3,"use item")
	for id in 3:
		tap(KEY_R)
		if id==0:click(Vector2(1090,477))
		else:tap(KEY_Q if id==1 else KEY_E)
		check(game.sim.hero.state==3 and game.sim.hero.skill==id,"attack "+str(id))
		check(game.sim.wait[id]>0,"cooldown")
		for j in 4:await get_tree().process_frame
	tap(KEY_R)
	check(game.sim.hero.hp==360 and game.sim.potions==4 and game.sim.mana==100,"reset")
	print("PLAYER ",checks," checks, ",errors," failures")
	get_tree().quit(0 if errors==0 else 2)

func _process(_dt):
	if !bench:return
	var t=Time.get_ticks_usec()
	if game.sim.time>5. or game.sim.hero.hp==0:game.reset()
	var aim=Vector2(2.07,-.11)
	if game.sim.cast(1,aim) or game.sim.cast(2,aim) or game.sim.cast(0,aim):shots+=1
	if warmup<12:
		warmup+=1
		last_usec=t
		start_usec=t
		return
	frames.append((t-last_usec)*.001)
	last_usec=t
	var seconds=(t-start_usec)*.000001
	if seconds<15. or frames.size()<48:return
	frames.sort()
	var n=frames.size()
	print("PERFORMANCE %d frames, %.2f seconds, %.2f FPS, %.2f ms median, %.2f ms p95, %d casts incl warmup"%[n,seconds,n/seconds,frames[n>>1],frames[floori(n*.95)],shots])
	get_tree().quit()
