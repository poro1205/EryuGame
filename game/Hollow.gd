extends Node3D
const Field=preload("res://world/Field.gd")
const Figure=preload("res://cast/Figure.gd")
const Cels=preload("res://cast/Cels.gd")
var field=Field.new()
var db
var actors=[]
var elapsed=0.
func _ready():
	add_child(field)
	field.init()
	db=Cels.new()
	for i in 4:
		var a=Figure.new()
		add_child(a)
		a.build(field,db,i,[Vector2.ZERO,Vector2(-1.22,-.57),Vector2(1.45,-.11),Vector2(1.27,2.12)][i])
		actors.append(a)

func _process(dt):
	elapsed+=dt
	for a in actors:
		a.clock+=dt
		a.render()
	if "tour" in OS.get_cmdline_user_args():
		var t=smoothstep(1.25,6.6,elapsed)
		field.look(Vector3(3.72*t,.24+.18*t,-5.9*t),0.)
