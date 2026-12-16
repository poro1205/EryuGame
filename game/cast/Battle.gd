extends RefCounted
const Figure=preload("res://cast/Figure.gd")
const COOL=[.48,2.6,4.2,5.]
const COST=[0,18,30]
const DAMAGE=[48,104,120]
const RANGE=[1.62,3.10,1.90]
const ATTACKS=["cut","arc","eruption"]
var world
var db
var actors=[]
var hero
var fox
var mana=100.
var wait=[0.,0.,0.,0.]
var potions=4
var time=0.
var freeze=0.
var shake=0.
var wave=0
var peace=0.
var fx=[]
var hits=[0,0,0]
var kills=[0,0]

func _init(field,sheets,full=true):
	world=field
	db=sheets
	hero=spawn(0,0.,0.)
	fox=spawn(1,-1.22,-.57)
	if full:populate()

func spawn(role,x,y):
	var a=Figure.new()
	world.add_child(a)
	a.build(world,db,role,Vector2(x,y))
	actors.append(a)
	return a

func populate():
	wave+=1
	spawn(2,2.07,-.11)
	spawn(2,.91,-2.67)
	spawn(3,1.27,2.12)
	spawn(3,-2.96,1.52)
	spawn(2,4.56,1.46)

func dispose():
	for a in actors:
		a.free()
	actors.clear()
	fx.clear()

func cast(id,aim):
	if id<0 or id>3 or hero.hp<=0 or wait[id]>0:return false
	if id==3:
		if potions<=0 or hero.hp==hero.capacity:return false
		potions-=1
		hero.hp=mini(hero.capacity,hero.hp+140)
		wait[id]=COOL[id]
		emit("heal",hero.pos,.65)
		return true
	if hero.state>=Figure.STRIKE or mana<COST[id]:return false
	wait[id]=COOL[id]
	mana-=COST[id]
	start(hero,aim,id)
	return true

func emit(kind,pos,life,dir=Vector2.RIGHT,value=0):
	fx.append({"kind":kind,"pos":pos,"dir":dir,"life":life,"age":0.,"value":value,"fresh":true})

func start(a,aim,skill):
	a.target=aim
	a.heading=a.pos.direction_to(aim)
	if a.heading==Vector2.ZERO:a.heading=Vector2.RIGHT
	a.skill=skill
	a.struck=false
	a.enter(Figure.STRIKE)
	if a==hero and skill==2:emit("sigil",aim,a.contact()+.45)

func hurt(a,value,source):
	if a.hp<=0:return
	a.hp=maxi(0,a.hp-value)
	var dir=source.direction_to(a.pos)
	if dir.is_zero_approx():dir=-a.heading
	emit("impact",a.pos,.79,dir,value)
	var before=a.pos
	a.pos=world.slide(before,dir*.19,a.role==3)
	a.pushed=a.pos-before
	a.flash=.14
	if a.hp==0:
		a.enter(Figure.DOWN)
		if a.role>=2:kills[a.role-2]+=1
	elif a!=hero or a.state!=Figure.STRIKE:
		a.enter(Figure.HURT)
		a.clock=0.
	if a.role>=2:
		freeze=.052
		shake=maxf(.04,shake)

func strike(a):
	if a==hero:
		var i=a.skill
		var center=a.target if i==2 else a.pos
		emit(ATTACKS[i],center,[.32,.60,.96][i],a.heading)
		shake=[.02,.06,.08][i]
		for b in actors:
			if b.role<2 or b.hp==0:continue
			var dist=center.distance_to(b.pos)
			if dist<=RANGE[i] and (i==2 or dist<.48 or center.direction_to(b.pos).dot(a.heading)>.04):
				hits[i]+=1
				hurt(b,DAMAGE[i],center)
	elif a.role==3:
		emit("dart",a.pos,.65,a.target-a.pos)
	else:
		a.pos=world.slide(a.pos,a.heading*.24)
		emit("bite" if a==fox else "slam",a.pos,.34,a.heading)
		for b in actors:
			if (b.role>=2)==(a.role>=2) or b.hp==0:continue
			if a.pos.distance_to(b.pos)<1.34 and a.heading.dot(a.pos.direction_to(b.pos))>-.25:
				hurt(b,28 if a==fox else 21,a.pos)

func decide(a,dt):
	var target=hero
	var dist=a.pos.distance_to(hero.pos)
	var dir=Vector2.ZERO
	var slow=false
	if a==fox:
		dist=3.7
		for b in actors:
			if b.role<2 or b.hp<=0 or hero.pos.distance_to(b.pos)>4.3:continue
			var d=a.pos.distance_to(b.pos)
			if d<dist:
				target=b
				dist=d
	elif fox.hp>0 and a.pos.distance_to(fox.pos)<dist*.78:
		target=fox
		dist=a.pos.distance_to(fox.pos)
	if a==fox and target==hero:
		var home=hero.pos+Vector2(-.89,-.55)
		if !world.free_at(home):home=hero.pos
		if a.pos.distance_to(home)>.26:dir=world.guide(a,home)
		slow=a.pos.distance_to(home)<.69
	elif target.hp>0 and dist<6.3:
		if dist<[0.,1.07,1.05,3.32][a.role]:
			if a.lock<=0:
				start(a,target.pos,0)
				a.lock=[0.,1.1,2.15,2.9][a.role]
				return
			if a.role==3 and dist<1.8:dir=target.pos.direction_to(a.pos)
		else:dir=world.guide(a,target.pos)
	elif a.role==2:
		var patrol=a.home+Vector2(cos(time*.54),.63*sin(time*.54))
		if a.pos.distance_to(patrol)>.2:dir=world.guide(a,patrol)
	for b in actors:
		if b!=a and b.hp>0 and b.pos.distance_to(a.pos)<.79:
			a.pos=world.slide(a.pos,b.pos.direction_to(a.pos)*.85*dt,a.role==3)
	a.move(dir,dt,slow)

func update_actor(a,dt,input=Vector2.ZERO,walking=false):
	a.clock+=dt
	a.lock-=dt
	a.flash-=dt
	a.route_timer-=dt
	if a.state==Figure.DOWN:
		if a.role>=2 and a.clock>=.72 and a.clock-dt<.72:emit("vanish",a.pos,.42)
		return
	if a.state==Figure.HURT:
		if a.clock>.24:a.enter(Figure.IDLE)
		return
	if a.state==Figure.STRIKE:
		if !a.struck and a.clock>=a.contact():
			a.struck=true
			strike(a)
		if a.clock>=a.duration():a.enter(Figure.IDLE)
		return
	if a==hero:a.move(input,dt,walking)
	else:decide(a,dt)

func step(dt,input=Vector2.ZERO,walking=false):
	shake=maxf(0.,shake-.35*dt)
	freeze-=dt
	if freeze>0:return
	time+=dt
	mana=minf(100.,mana+6.*dt)
	for i in 4:wait[i]=maxf(0.,wait[i]-dt)
	var prior=fx.size()
	for a in actors:update_actor(a,dt,input,walking)
	for i in range(actors.size()-1,1,-1):
		var a=actors[i]
		if a.hp==0 and a.clock>1.1:
			actors.remove_at(i)
			a.queue_free()
	for i in range(prior-1,-1,-1):
		var e=fx[i]
		e.age+=dt
		if e.age<e.life:continue
		fx.remove_at(i)
		if e.kind=="dart":
			var end=e.pos+e.dir
			for b in [hero,fox]:
				if b.pos.distance_to(end)<.72:hurt(b,15,e.pos)
	if actors.size()==2:
		peace+=dt
		if peace>2:
			peace=0.
			populate()
	if fox.hp<=0 and fox.clock>8 and hero.hp>0:
		fox.hp=fox.capacity
		fox.pos=hero.pos
		fox.enter(Figure.IDLE)
