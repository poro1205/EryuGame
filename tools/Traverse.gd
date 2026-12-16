# Run from repo root with --path game --script ../tools/Traverse.gd --fixed-fps 24
extends SceneTree
const KEYS=[KEY_A,KEY_D,KEY_S,KEY_W]
const FACING=[[KEY_A],[KEY_A,KEY_S],[KEY_S],[KEY_S,KEY_D],[KEY_D],[KEY_D,KEY_W],[KEY_W],[KEY_W,KEY_A]]
var demo
var index=0
var active={}
var directions={}
var travel=0.
var previous=Vector2.ZERO
func _initialize():
	call_deferred("start")

func start():
	demo=load("res://Hollow.tscn").instantiate()
	root.add_child(demo)
	process_frame.connect(next_frame)

func set_button(k,down):
	if active.get(k,false)==down:return
	active[k]=down
	var e=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func next_frame():
	var hero=demo.sim.hero
	travel+=hero.pos.distance_to(previous)
	previous=hero.pos
	if hero.state in [1,2]:directions[posmod(roundi(hero.heading.angle()*4./PI),8)]=true
	if index==8*20:
		print("Path %.2f metres, %d directions sampled"%( [travel,directions.size()] ))
		quit(0 if directions.size()==8 else 2)
		return
	var sector=floori(index/20.)
	for key in KEYS:set_button(key,key in FACING[sector])
	set_button(KEY_SHIFT,index%20<8)
	index+=1
