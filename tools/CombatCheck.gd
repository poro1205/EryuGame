# Isolate contact timing, range boundaries and knockback from AI and input.
extends SceneTree
var scene
var passed := 0
var problems := 0

func _initialize():
	scene=load("res://Main.tscn").instantiate()
	root.add_child(scene)
	call_deferred("run")

func check(ok: bool, what: String):
	if not ok:
		push_error(what)
		problems+=1
	else:
		passed+=1

func run():
	for i in 3:
		for axis in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN,Vector2(1,-1).normalized()]:
			check_cast(i,axis)
	print("Combat checks ",passed," passed, ",problems," failed")
	quit(1 if problems>0 else 0)

func check_cast(skill: int,d: Vector2):
	var start := Vector2(935,569)
	var hero=scene.hero
	hero.p=start
	scene.change(hero,0)
	scene.fx.clear()
	scene.units.resize(2)
	scene.cd.fill(0.)
	scene.mana=100.
	var axis: Vector2 = d*Vector2(1,.65)
	var origin := start+axis*260 if skill==2 else start
	var reach: float = [162.,310.,190.][skill]
	var victim=scene.spawn(2,origin+axis*(reach-.5),145)
	var outside=scene.spawn(2,origin+axis*(reach+.5),145)
	var behind=scene.spawn(2,origin-axis*98,145)
	var aim := start+axis*260
	var hit: float = [.1978,.3096,.4536][skill]
	var n: int = [48,104,120][skill]
	var msg := " skill %d direction %s"%[skill,d]
	scene.use(skill,aim)
	check(scene.mana==[100,82,70][skill] and scene.cd[skill]==[.48,2.6,4.2][skill],"resource"+msg)
	scene.update_unit(hero,hit-.0001)
	check(victim.hp==145 and not hero.struck,"early hit"+msg)
	scene.update_unit(hero,.0002)
	check(victim.hp==145-n and hero.struck and victim.state==3,"contact"+msg)
	check(outside.hp==145 and behind.hp==(145-n if skill==2 else 145),"boundary"+msg)
	check(victim.knock.dot(axis.normalized())>.999 and scene.freeze==.052,"knock"+msg)
	scene.update_unit(hero,.3)
	check(victim.hp==145-n,"double hit"+msg)
	scene.update_unit(victim,.239)
	check(victim.state==3,"stagger"+msg)
	scene.update_unit(victim,.002)
	check(victim.state==0,"recovery"+msg)
