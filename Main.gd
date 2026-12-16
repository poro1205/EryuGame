extends Node2D

const MID = Vector2(640,360)
const ISO = Vector2(1,.65)
const LO = Vector2(340,280)
const HI = Vector2(1550,855)
const KEYS = [KEY_SPACE,KEY_Q,KEY_E,KEY_1,KEY_B,KEY_P,KEY_M]
const TIMES = [.48,2.6,4.2,5.]
const FRAMES = [
	[[0,1,2,1],[1,3,2,0],[3,4,5,0],[6,6,0,0],[6,7,7,7]],
	[[8,9,10,11],[11,10,9,8],[12,13,13,12],[14,14,9,8],[14,15,15,15]]
]
var sheets = {}
var units = []
var props = []
var fx = []
var hero
var fox
var cam = Vector2.ZERO
var clock = 0.
var freeze = 0.
var shake = 0.
var mana = 100.
var cd = [0.,0.,0.,0.]
var potions = 4
var panel = -1
var wave = 0
var next = 0.
var halo
var test = false
var ticks = 0

func _ready():
	test = "--check" in OS.get_cmdline_user_args()
	for key in ["front","back","side","mob","fox","items","forest"]:
		sheets[key] = load("res://art/"+key+".png")
	prepare_scenery()
	var g = Gradient.new()
	g.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.38),Color(1,1,1,0)])
	g.offsets = PackedFloat32Array([0,.36,1])
	halo = GradientTexture2D.new()
	halo.gradient=g
	halo.width=256
	halo.height=256
	halo.fill=GradientTexture2D.FILL_RADIAL
	halo.fill_from=Vector2(.5,.5)
	halo.fill_to=Vector2(1,.5)
	for a in [[8,336,549,350],[9,566,376,150],[10,661,700,114],[11,462,725,150],[8,1480,769,390],[9,1360,540,180],[10,1252,383,112],[11,1150,797,145],[11,771,315,120],[10,437,820,112],[9,844,901,140],[8,1190,275,300]]:
		props.append(dict_prop(a))
	hero=spawn(0,Vector2(937,565),360)
	fox=spawn(1,Vector2(815,602),155)
	repopulate()
	if test and get_tree().has_meta("restart_check"):
		verify(hero.hp==360 and units.size()==7 and potions==4,"restart")
		get_tree().quit(1 if failed else 0)
	camera()

func dict_prop(a):
	return {"k":a[0],"p":Vector2(a[1],a[2]),"h":a[3]}

func spawn(k,p,h):
	var u={"k":k,"p":p,"hp":h,"maxhp":h,"state":0,"age":0.,"dir":Vector2.DOWN,"cool":0.,"skill":0,"target":p,"struck":false,"flash":0.}
	units.append(u)
	return u

func repopulate():
	wave+=1
	for a in [[2,1140,571],[2,1020,743],[3,1060,401],[3,650,470],[2,1450,420]]:
		spawn(a[0],Vector2(a[1],a[2]),145 if a[0]==2 else 95)

func camera():
	cam=(hero.p-MID).clamp(Vector2.ZERO,MID*.5)+Vector2(randf_range(-shake,shake),randf_range(-shake,shake))

func _input(e):
	if e is InputEventKey and e.pressed and !e.echo:
		if e.keycode==KEY_R:
			get_tree().reload_current_scene()
		if e.keycode==KEY_ESCAPE:
			panel=-1
		if e.keycode in KEYS:
			use(KEYS.find(e.keycode),get_local_mouse_position()+cam)
	if e is InputEventMouseButton and e.pressed and e.button_index==1:
		var i=floori((e.position.x-395)/70)
		if e.position.y>640 and i>=0 and i<7:
			use(i,hero.p+hero.dir*170)
		else:
			use(0,e.position+cam)

func use(i,pos):
	if i>=4:
		panel=i if panel!=i else -1
		return
	if hero.hp<=0 or cd[i]>0:
		return
	if i==3:
		if potions>0 and hero.hp<hero.maxhp:
			potions-=1
			cd[i]=5.
			hero.hp=min(hero.maxhp,hero.hp+140)
			effect("heal",hero.p,.65)
		return
	var cost=[0,18,30][i]
	if hero.state>=2 or mana<cost:
		return
	mana-=cost
	cd[i]=TIMES[i]
	attack(hero,pos,i)

func attack(u,pos,i):
	u.dir=u.p.direction_to(pos)
	if u.dir==Vector2.ZERO:
		u.dir=Vector2.RIGHT
	u.target=pos
	u.skill=i
	u.struck=false
	change(u,2)
	if u==hero and i==2:
		effect("charge",pos,.46)

func change(u,s):
	if u.state!=s:
		u.state=s
		u.age=0.

func distance(a,b):
	return ((a-b)/ISO).length()

func move_unit(u,v):
	var p=(u.p+v).clamp(LO,HI)
	if u.k!=3:
		for a in props:
			var r=44 if a.k==8 else 29
			if distance(a.p,p)<r:
				p=a.p+((p-a.p)/ISO).normalized()*r*ISO
	u.p=p.clamp(LO,HI)

func effect(kind,p,duration,dir=Vector2.RIGHT,value=0):
	fx.append({"kind":kind,"p":p,"life":duration,"time":duration,"dir":dir,"value":value})

func damage(u,n,origin):
	if u.hp<=0:
		return
	u.hp=max(0,u.hp-n)
	u.flash=.14
	effect("number",u.p-Vector2(0,103),.79,Vector2.RIGHT,n)
	effect("hit",u.p-Vector2(0,44),.28)
	move_unit(u,origin.direction_to(u.p)*19)
	if u.hp==0:
		change(u,4)
	elif u!=hero or u.state!=2:
		change(u,3)
		u.age=0.
	if u.k>=2:
		freeze=.052
		shake=4.

func impact(u):
	var p=u.p
	if u==hero:
		var i=u.skill
		if i==2:
			p=u.target
		effect(["cut","arc","boom"][i],p,[.26,.53,.68][i],u.dir)
		shake=[2.,6.,8.][i]
		for b in units:
			if b.k<2 or b.hp<=0:
				continue
			var facing=((b.p-p)/ISO).normalized().dot((u.dir/ISO).normalized())
			var dist=distance(b.p,p)
			if dist<=[162,310,190][i] and (i==2 or facing>.04 or dist<48):
				damage(b,[48,104,120][i],p)
	elif u.k==3:
		effect("dart",p,.65,u.target-p)
	else:
		effect("bite" if u.k==1 else "slam",p,.34,u.dir)
		for b in units:
			if (b.k>=2)==(u.k>=2) or b.hp<=0:
				continue
			if distance(p,b.p)<134 and u.dir.dot(p.direction_to(b.p))>-.25:
				damage(b,28 if u.k==1 else 21,p)

func update_unit(u,dt):
	u.age+=dt
	u.cool-=dt
	u.flash-=dt
	if u.state==4:
		return
	if u.state==3:
		if u.age>.24:
			change(u,0)
		return
	if u.state==2:
		var duration=[.46,.56,.84,.8][u.k]
		if u==hero and u.skill>0:
			duration=.72
		if !u.struck and u.age>=duration*(.63 if u.skill==2 else .43):
			u.struck=true
			if u.k==1 or u.k==2:
				move_unit(u,u.dir*24)
			impact(u)
		if u.age>=duration:
			change(u,0)
		return
	var v=Vector2.ZERO
	if u==hero:
		v=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
		v+=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
		if Input.is_mouse_button_pressed(1) and get_local_mouse_position().y<640:
			use(0,get_local_mouse_position()+cam)
			if u.state==2:
				return
	else:
		var target=hero
		var best=distance(u.p,hero.p)
		if u==fox:
			best=370.
			for b in units:
				if b.hp>0 and b.k>=2 and distance(hero.p,b.p)<430 and distance(u.p,b.p)<best:
					target=b
					best=distance(u.p,b.p)
		elif fox.hp>0 and distance(u.p,fox.p)<best*.78:
			target=fox
			best=distance(u.p,fox.p)
		if u==fox and target==hero:
			var home=hero.p+Vector2(-89,36)
			if distance(home,u.p)>26:
				v=home-u.p
		elif target.hp>0 and best<630:
			if best<[0,107,105,332][u.k]:
				if u.cool<=0:
					attack(u,target.p,0)
					u.cool=[0,1.1,2.15,2.9][u.k]
					return
			else:
				v=target.p-u.p
		for b in units:
			if b!=u and b.hp>0 and distance(u.p,b.p)<79:
				move_unit(u,b.p.direction_to(u.p)*dt*85)
	change(u,0 if v==Vector2.ZERO else 1)
	if u.state==1:
		u.dir=v.normalized()
		move_unit(u,(v/ISO).normalized()*ISO*dt*[285,318,87,118][u.k])

func _process(dt):
	if test:
		dt=.01667
		check_run()
	clock+=dt
	shake=max(0.,shake-dt*35)
	freeze-=dt
	if freeze<=0:
		mana=min(100.,mana+dt*6)
		for i in 4:
			cd[i]=max(0.,cd[i]-dt)
		for u in units.duplicate():
			update_unit(u,dt)
			if u.k>=2 and u.hp<=0 and u.age>1.1:
				units.erase(u)
		if units.size()==2:
			next+=dt
			if next>2:
				next=0
				repopulate()
		if fox.hp<=0 and fox.age>8 and hero.hp>0:
			fox.hp=fox.maxhp
			fox.p=hero.p
			change(fox,0)
		for f in fx.duplicate():
			f.life-=dt
			if f.life<=0:
				fx.erase(f)
				if f.kind=="dart":
					var end=f.p+f.dir
					effect("hit",end,.27)
					for b in [hero,fox]:
						if distance(b.p,end)<72:
							damage(b,15,f.p)
	camera()
	queue_redraw()

func tile(key,i,center,size,tint=Color.WHITE,flip=false,angle=0.):
	var x=i%4
	var y=floori(i/4.)
	var xs=[0,87,175,262,350]
	var ys=[0,87,175,262,350]
	match key:
		"items":
			ys=[0,84,166,251,350]
			xs=[2,89,175,261,349]
		"back":
			xs=[5,94,176,257,345]
			ys=[0,90,172,260,350]
		"front":
			ys=[0,86,170,261,350]
		"fox":
			ys=[0,91,170,264,350]
		"mob":
			ys=[0,88,170,258,350]
	var rect=Rect2(xs[x],ys[y],xs[x+1]-xs[x],ys[y+1]-ys[y])
	rect.position*=1254./350.
	rect.size*=1254./350.
	draw_set_transform(center,angle,Vector2(-1 if flip else 1,1))
	draw_texture_rect_region(sheets[key],Rect2(-size*.5,size),rect,tint)
	draw_set_transform(Vector2.ZERO)

func glow(p,r,c):
	draw_texture_rect(halo,Rect2(p-r*.5,r),false,c)

func label(s,p,size,c=Color.WHITE):
	var font=ThemeDB.fallback_font
	draw_string_outline(font,p,str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color("141024"))
	draw_string(font,p,str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func bar(p,w,h,t,c):
	draw_rect(Rect2(p-Vector2(2,2),Vector2(w+4,h+4)),Color("161120"))
	draw_rect(Rect2(p,Vector2(w,h)),Color("392537"))
	draw_rect(Rect2(p,Vector2(w*clampf(t,0,1),h)),c)
	draw_rect(Rect2(p,Vector2(w*clampf(t,0,1),h*.32)),Color(1,1,1,.22))

func actor(u,p):
	var k=u.k
	var s=u.state
	var key=["front","fox","mob","mob"][k]
	var flip=u.dir.x<0
	var h=[119.,84.,123.,96.][k]
	var root=p
	if k==0:
		if abs(u.dir.y)>.78 and s<3:
			key="back" if u.dir.y<0 else "front"
			flip=false
		else:
			key="side"
		if s==2 and u.skill>0:
			key="front"
	var speed=[5.,11.,4./[.46,.56,.84,.8][k],9.,6.][s]
	if k==0 and s==2 and u.skill>0:
		speed=4./.72
	var j=int(u.age*speed)
	j=j%4 if s<2 else mini(j,3)
	var idx=s*4+j
	if k>=2:
		flip=!flip
		idx=FRAMES[k-2][s][j]
		if k==3 and s!=4:
			root.y-=31+sin(clock*8+p.x*.01)*5
		if k==2 and s==1:
			root.y-=abs(sin(u.age*8))*14
	elif s>=3:
		idx=12+(mini(j,1) if s==3 else j)
	elif k==0 and s==2 and u.skill>0:
		idx=12+j
	var color=Color(1,1,1,clampf((1.12-u.age)*2.3,0,1) if s==4 and u!=hero else 1.)
	if u.flash>0:
		color.r=2.5
		color.g=1.7
	tile(key,idx,root-Vector2(0,h*[.44,.41,.36,.35][k]),Vector2.ONE*h,color,flip)
	if k>=2 and s!=4:
		bar(root-Vector2(32,h*.82),64,5,float(u.hp)/u.maxhp,Color("e53147"))
	if s==2 and !u.struck and k>=2:
		glow(root-Vector2(0,46),Vector2.ONE*79,Color(1,.16,.04,.65))

func scenery(a,p):
	var h=a.h
	var top=p-Vector2(0,h*.79)
	if a.k==10:
		var t=sin(clock*13+p.x)
		glow(p,Vector2(295,175),Color(1,.33,.06,.29+t*.04))
		glow(top,Vector2.ONE*(204+t*15),Color(1,.38,.04,.46))
	tile("items",a.k,p-Vector2(0,h*.47),Vector2.ONE*h,Color(.81,.84,1),p.x>920)
	if a.k==10:
		glow(top,Vector2.ONE*(58+sin(clock*16)*8),Color(1,.85,.19,.84))
		for j in 6:
			var f=fmod(clock+j*.17,1.)
			draw_circle(top+Vector2(sin(j+clock*4)*11,-53*f),2*(1-f),Color.GOLD)
	if a.k==11:
		glow(top,Vector2.ONE*97,Color(.15,.8,1,.28+.12*sin(clock*3)))

func _draw():
	draw_texture_rect(sheets.forest,Rect2(-cam,MID*3),false,Color(.9,.94,1))
	var ordered=props+units
	ordered.sort_custom(func(a,b):return a.p.y<b.p.y)
	for a in ordered:
		var w=103 if a.k!=1 else 70
		glow(a.p-cam,Vector2(w*1.4,w*.46),Color(.025,.012,.1,.86))
	for f in fx:
		if f.kind=="charge" or f.kind=="boom":
			tile("items",15,f.p-cam,Vector2(380,247),Color(1,1,1,f.life/f.time if f.kind=="boom" else .9))
	for a in ordered:
		if a.k>=8:
			scenery(a,a.p-cam)
		else:
			actor(a,a.p-cam)
	for f in fx:
		if f.kind!="number":
			paint_fx(f)
	for f in fx:
		if f.kind=="number":
			label(f.value,f.p-cam-Vector2(12,70*(1-f.life/f.time)),23,Color("ffe097"))
	for j in 108:
		var p=Vector2(fposmod(j*151+clock*18+sin(clock+j)*23-cam.x*1.1,1320)-20,fposmod(j*217+clock*(17+j%21)-cam.y*1.1,760)-20)
		if j%3:
			draw_set_transform(p,j+clock,Vector2(1,.45))
			draw_circle(Vector2.ZERO,2+j%4,Color(.92,.64,1,.59))
			draw_set_transform(Vector2.ZERO)
		else:
			glow(p,Vector2.ONE*13,Color(.47,1,.94,.7+.3*sin(clock*2+j)))
	hud()

func paint_fx(f):
	var t=1.-f.life/f.time
	var a=1.-t*t
	var p=f.p-cam
	var c=Color(1,.33,.045,.63*a)
	var r=77.
	match f.kind:
		"arc","cut":
			var big=f.kind=="arc"
			r=(310 if big else 162)*(.74+.26*sin(minf(t*4,1.57)))
			var dir=(f.dir/ISO).normalized()
			glow(p+dir*ISO*r*.56,Vector2(2,1.4)*r,c)
			var pos=p+dir*ISO*r*.33-Vector2(0,42)
			var tint=Color(1.4,1.25,.92,a) if big else Color(.9,.87,1.7,a)
			tile("items",12,pos,Vector2(1.39,1.5)*r,tint,false,dir.angle()+(t-.37)*.82)
			for j in 86:
				var ang=dir.angle()+j*.036-1.54
				var q=p+Vector2.from_angle(ang)*ISO*r*(.74+.24*sin(j*36.)+t*.23)-Vector2(0,32+t*44)
				draw_line(q,q+Vector2.from_angle(ang+1.18)*13,Color(1,.73,.24,a),2)
			return
		"charge":
			glow(p,Vector2(385,235),Color(1,.4,.08,t*.52))
			r=165*(1-t)
		"boom":
			r=190*(.6+t*.6)
			glow(p,Vector2(540,362),c)
			tile("items",13,p-Vector2(0,74),Vector2.ONE*r*2,Color(1,1,1,a))
			tile("items",14,p-Vector2(0,140+t*65),Vector2(315,400),Color(1,1,1,a))
		"dart":
			p+=f.dir*t-Vector2(0,60+sin(t*PI)*55)
			glow(p,Vector2.ONE*69,Color.MAGENTA)
			draw_circle(p,6,Color.WHITE)
			return
		"bite","slam":
			p+=f.dir*61-Vector2(0,30)
			c=Color(.17,.94,1,a) if f.kind=="bite" else Color(.9,.2,.63,a)
			glow(p,Vector2.ONE*143,c)
			tile("items",12,p,Vector2.ONE*120,c,false,f.dir.angle())
		"heal":
			glow(p,Vector2.ONE*200,Color(.18,1,.5,a))
		"hit":
			glow(p,Vector2.ONE*115,Color(1,.8,.34,a))
	for j in 34:
		var d=Vector2.from_angle(j*2.4)
		var q=p+d*ISO*r*(1. if f.kind=="charge" else t)*(.72+.33*sin(j*7.))-Vector2(0,t*60)
		draw_line(q,q+d*12,Color(1,.81,.38,a),3*a+.1)

func frame(p,size):
	draw_rect(Rect2(p,size),Color(.045,.037,.1,.89))
	draw_rect(Rect2(p,size),Color("c39a66"),false,2)
	draw_rect(Rect2(p+Vector2.ONE*4,size-Vector2.ONE*8),Color("695065"),false,1)

func minimap(p,size):
	frame(p-Vector2.ONE*5,size+Vector2.ONE*10)
	draw_texture_rect(sheets.forest,Rect2(p,size),false,Color(.66,.68,.87))
	for u in units:
		if u.hp>0:
			var q=p+u.p/(MID*3)*size
			draw_circle(q,5,Color("20112b"))
			draw_circle(q,3.6,[Color.CYAN,Color.GOLD,Color("ff4159"),Color("ff4159")][u.k])

func hud():
	var gold=Color("ffdf9c")
	frame(Vector2(23,25),Vector2(291,78))
	tile("items",7,Vector2(63,64),Vector2.ONE*86)
	label("Lv.  12    /    Aster",Vector2(115,47),16,gold)
	for i in 2:
		var p=Vector2(115,55+20*i)
		var val=hero.hp if i==0 else int(mana)
		var cap=hero.maxhp if i==0 else 100
		bar(p,184,15,float(val)/cap,Color("cf314d") if i==0 else Color("2878cf"))
		label(str(val)+" / "+str(cap),p+Vector2(62,12),12)
	minimap(Vector2(1074,25),Vector2(180,101))
	label("Wisteria Shrine   /   "+str(wave),Vector2(1086,150),15,gold)
	frame(Vector2(390,637),Vector2(500,78))
	for i in 7:
		var p=Vector2(430+70*i,675)
		tile("items",i,p,Vector2.ONE*64)
		if i<4 and cd[i]>0:
			var h=60*cd[i]/TIMES[i]
			draw_rect(Rect2(p-Vector2(30,h-30),Vector2(60,h)),Color(0,0,.1,.69))
			label("%.1f"%cd[i],p+Vector2(-14,5),17)
		if (i<4 and cd[i]>TIMES[i]-.22) or panel==i or p.distance_to(get_local_mouse_position())<32:
			draw_rect(Rect2(p-Vector2.ONE*31,Vector2.ONE*62),gold,false,3)
			glow(p,Vector2.ONE*93,Color(1,.65,.15,.29))
		label(["LMB","Q","E","1","B","P","M"][i],p+Vector2(-26,28),14,gold)
	if panel==6:
		minimap(Vector2(320,180),MID)
	elif panel>=4:
		frame(Vector2(491,544),Vector2(298,81))
		tile("items",3 if panel==4 else 5,Vector2(535,584),Vector2.ONE*58)
		label("Elixir   ×   "+str(potions) if panel==4 else "Kitsune    "+str(fox.hp)+" / 155",Vector2(580,582),17,gold)
		label("[1]   Restore 140 HP" if panel==4 else "Auto assist",Vector2(580,604),14)
	if hero.hp<=0:
		frame(Vector2(478,312),Vector2(324,85))
		label("Fallen   /   R to restart",Vector2(509,365),23,gold)

# Only the isolated scenery row needs a stronger alpha cutoff.
func prepare_scenery():
	var atlas: Image=sheets.items.get_image()
	atlas.convert(Image.FORMAT_RGBA8)
	for y in range(594,900):
		for x in atlas.get_width():
			var px=atlas.get_pixel(x,y)
			px.a=smoothstep(.32,.91,px.a)
			atlas.set_pixel(x,y,px)
	sheets.items=ImageTexture.create_from_image(atlas)

var failed=false
func verify(condition,what):
	if not condition:
		failed=true
		push_error(what)
	else:
		print("PASS ",what)

func check_run():
	ticks+=1
	if ticks==5:
		use(1,Vector2(1220,575))
	if ticks==36:
		verify(units[2].hp==41 and units[3].hp==41 and units[4].hp==0,"Q hits three")
		verify(cd[1]>0 and mana<90,"cooldown and mana")
	if ticks==65:
		use(2,units[2].p)
	if ticks==103:
		verify(units[2].hp==0,"E kills frog")
		verify(hero.hp<360,"enemy projectile")
		use(3,hero.p)
		verify(hero.hp==360 and potions==3,"potion")
	if ticks==130:
		spawn(2,hero.p+Vector2(-95,0),145)
		use(0,hero.p+Vector2.LEFT*100)
	if ticks==155:
		verify(units.back().hp<=97,"sword damage")
		verify(fox.p.x<800,"fox approaches")
	if ticks in [4,36,103,155,236]:
		print("frame ",ticks," hp ",hero.hp," mp ",mana," enemies ",units.size()-2," fox ",fox.hp)
		if DisplayServer.get_name()!="headless":
			get_viewport().get_texture().get_image().save_png("/tmp/shot%d.png"%ticks)
	if ticks==169:
		print("before movement ",hero.state," hp ",hero.hp," fox ",fox.state)
		for u in units.duplicate():
			if u.k>=2:
				units.erase(u)
		fx.clear()
		spawn(2,Vector2(350,820),145)
	if ticks in [170,185,200,215,230]:
		var d=["ui_up","ui_left","ui_down","ui_right"]
		var n=(ticks-170)/15
		if n>0:
			print("direction ",hero.dir," state ",hero.state)
			verify(hero.state==1 and hero.dir.dot([Vector2.UP,Vector2.LEFT,Vector2.DOWN,Vector2.RIGHT][n-1])>.95,d[n-1])
			Input.action_release(d[n-1])
		if n<4:
			Input.action_press(d[n])
	if ticks==231:
		spawn(2,fox.p+Vector2.LEFT*70,145)
		fox.cool=0.
		damage(hero,999,hero.p-Vector2.RIGHT)
	if ticks==270:
		verify(units.back().hp<145,"fox assist")
		verify(hero.state==4 and hero.age>.5,"death")
		if failed:
			get_tree().quit(1)
		else:
			get_tree().set_meta("restart_check",true)
			get_tree().reload_current_scene()
