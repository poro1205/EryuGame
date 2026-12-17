extends Node3D
const Field=preload("res://world/Field.gd")
const Figure=preload("res://cast/Figure.gd")
const Cels=preload("res://cast/Cels.gd")
const Battle=preload("res://cast/Battle.gd")
const Flame=preload("res://skills/Flame.gd")
var flame=Flame.new()
const KEYS=[KEY_SPACE,KEY_Q,KEY_E,KEY_1,KEY_B,KEY_P,KEY_M]
var field=Field.new()
var db
var sim
var actors=[]
var elapsed=0.
var panel=-1
var tour=false
var custom=false
var take
var held=false

func _ready():
	tour="tour" in OS.get_cmdline_user_args()
	add_child(field)
	field.init()
	add_child(flame)
	flame.prepare(field)
	db=Cels.new()
	reset(!tour)
	if "combat" in OS.get_cmdline_user_args():
		custom=true
		take=preload("res://tests/Takes.gd").new()
		if "30" in OS.get_cmdline_user_args():take.fps=30
	if tour:
		sim.spawn(2,1.45,-.11)
		sim.spawn(3,1.27,2.12)
	elif "clean" not in OS.get_cmdline_user_args():
		var canvas=CanvasLayer.new()
		canvas.layer=3
		add_child(canvas)
		var hud=preload("res://ui/Hud.gd").new()
		canvas.add_child(hud)
		hud.setup(self)

	var args=OS.get_cmdline_user_args()
	if "controls" in args or "performance" in args:
		var probe=preload("res://tests/PlayerProbe.gd").new()
		add_child(probe)
		probe.begin(self,"performance" in args)

func reset(full=true):
	if sim:
		sim.dispose()
		flame.clear_particles()
	panel=-1
	held=false
	sim=Battle.new(field,db,full)
	actors=sim.actors
	field.look(Vector3(0,.24,0),0.)

func aim(screen:Vector2):
	var p=field.cam.project_ray_origin(screen)
	var d=field.cam.project_ray_normal(screen)
	var hit=p-d*p.y/d.y
	for i in 2:hit=p+d*(Field.height(Vector2(hit.x,-hit.z))-p.y)/d.y
	return Vector2(hit.x,-hit.z)

func action(i,where):
	if i<4:sim.cast(i,where)
	else:panel=i if panel!=i else -1

func _input(e):
	if tour or custom or !sim:return
	if e is InputEventKey and e.pressed and !e.echo:
		if e.keycode==KEY_R:reset()
		if e.keycode==KEY_ESCAPE:panel=-1
		if e.keycode in KEYS:action(KEYS.find(e.keycode),aim(get_viewport().get_mouse_position()))
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		held=e.pressed
		if held:
			var x=e.position.x
			if x>=491 and x<1107 and e.position.y>=798:
				held=false
				action(floori((x-491.)/88.),sim.hero.pos+sim.hero.heading*1.7)
			else:action(0,aim(e.position))

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:held=false

func _process(dt):
	elapsed+=dt
	if tour:
		for a in actors:a.clock+=dt
		var t=smoothstep(1.25,6.6,elapsed)
		field.look(Vector3(3.72*t,.24+.18*t,-5.9*t),0.)
	elif take:take.advance(self)
	elif !custom:
		if held:sim.cast(0,aim(get_viewport().get_mouse_position()))
		var east=int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		var north=int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))-int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
		sim.step(minf(dt,.08),Vector2(east,north/.65),Input.is_key_pressed(KEY_SHIFT))
	draw_world(dt)

func draw_world(dt):
	if !tour:field.look(Field.point(sim.hero.pos,.16),dt,sim.shake)
	for a in actors:a.render()
	flame.show_battle(sim)
