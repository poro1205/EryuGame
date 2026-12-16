extends RefCounted

# All times are simulation seconds. Hit stop pauses both the body and the sheet.
const ISO = Vector2(1, .65)
const SEQUENCE = [.46, .72, .72]
const CONTACT = [.46 * .43, .72 * .43, .72 * .63]
const LEAD = [.08, .12]
const TAIL = [.32, .60, .96]
const REACH = [162., 310., 190.]
const IDENTITY = Transform2D.IDENTITY
const WHITE = Color.WHITE
const ATLAS = {
	"cut": [preload("res://art/combat/cut.png"),4,4],
	"arc": [preload("res://art/combat/arc.png"),6,4],
	"boom": [preload("res://art/combat/eruption.png"),8,4],
	"sigil": [preload("res://art/combat/sigil.png"),4,4],
	"ignite": [preload("res://art/combat/ignite.png"),4,4],
	"hit": [preload("res://art/combat/impact.png"),4,3]
}
const SWORDS = [
	preload("res://art/combat/east.png"),
	preload("res://art/combat/south.png"),
	preload("res://art/combat/north.png")
]
const FALLS = preload("res://art/combat/falls.png")
# Measured in source pixels. Shared scale and a fixed foot line prevent resizing
# between the crouched, extended and upright poses.
const COLUMNS = [
	[0,467,915,1326,1774],[0,433,905,1340,1774],[0,459,902,1321,1774]
]
const PIVOT = [
	[224,650,1102,1473,179,636,1066,1552],
	[233,654,1096,1558,220,643,1091,1558],
	[231,665,1100,1522,218,635,1097,1555]
]
const FLOOR_Y = [
	[413,413,413,410,854,854,856,856],
	[406,404,405,405,846,848,850,853],
	[404,403,407,404,850,849,850,848]
]
# Sword tip relative to each foot pivot, before the forward step.
const TIP = [
	[Vector2(37,-7),Vector2(-51,-17),Vector2(-44,-113),Vector2(79,-13),Vector2(85,-47),Vector2(73,0),Vector2(46,-9),Vector2(37,-7)],
	[Vector2(-48,3),Vector2(-54,-29),Vector2(4,-115),Vector2(-18,-98),Vector2(0,10),Vector2(55,10),Vector2(-43,-3),Vector2(-46,0)],
	[Vector2(44,-4),Vector2(58,-5),Vector2(-21,-114),Vector2(42,-114),Vector2(66,-27),Vector2(65,-5),Vector2(51,-10),Vector2(42,-4)]
]
const FALL_COLUMNS = [0,310,627,933,1254]
const FALL_FEET = [283,279,287,290,595,588,583,589,890,886,881,872,1182,1187,1177,1189]
const RECOIL = [0,1,2,3,2,1,0]
const DROP = [0,1,2,3,4,5,6,7]
var canvas: Node2D

func _init(node: Node2D):
	canvas = node

func blit(key: String, progress: float, box: Rect2, tint := WHITE):
	var sheet = ATLAS[key]
	var texture: Texture2D = sheet[0]
	var grid := Vector2i(sheet[1],sheet[2])
	var cell := Vector2i(texture.get_size()) / grid
	var index := clampi(floori(progress * grid.x * grid.y),0,grid.x*grid.y-1)
	@warning_ignore("integer_division")
	var xy := Vector2i(index % grid.x,index / grid.x)
	canvas.draw_texture_rect_region(texture,box,Rect2(xy*cell,cell),tint)

func basis(p: Vector2, dir: Vector2, reverse := false):
	var axis := (dir/ISO).normalized()
	var cross := Vector2(-axis.y,axis.x)
	canvas.draw_set_transform_matrix(Transform2D(axis*ISO,cross*ISO*(-1 if reverse else 1),p))

func knight(u, p: Vector2, tint: Color):
	var axis: Vector2 = u.dir / ISO
	var side := absf(axis.x) >= absf(axis.y)
	var row := 0 if side else (1 if axis.y>0 else 2)
	var mirror := -1 if side and axis.x<0 else 1
	var t: float = u.age / SEQUENCE[u.skill]
	var at: float = CONTACT[u.skill] / SEQUENCE[u.skill]
	# Emphasise the high guard and the contact frame. The casting pose holds longer.
	var phase := 0
	if t < at:
		phase = 0 if t < at*.19 else (1 if t < at*.46 else (2 if t < at*(.84 if u.skill==2 else .67) else 3))
	else:
		var after := (t-at)/(1.-at)
		phase = 4 if after<.19 else (5 if after<.54 else (6 if after<.81 else 7))
	# The spell channels at the raised blade and points toward the ground target.
	if u.skill==2 and side and phase==4:
		phase=3
	var j := phase
	if side and phase in [3,4] and u.skill!=2:
		j = 7-phase  # horizontal extension before the low slash
	var step: float = [0.,-4.,-6.,4.,13.,10.,4.,0.][phase]
	var root: Vector2 = p + u.dir*step
	var xs = COLUMNS[row]
	var x: int = xs[j%4]
	var y := 0 if j<4 else 449
	var src := Rect2(x,y,xs[j%4+1]-x,449 if y==0 else 438)
	var s: float = [.294,.293,.328][row]
	canvas.draw_set_transform(root,0,Vector2(s*mirror,s))
	var anchor := Vector2(PIVOT[row][j],FLOOR_Y[row][j])
	canvas.draw_texture_rect_region(SWORDS[row],Rect2(src.position-anchor,src.size),src,tint)
	canvas.draw_set_transform_matrix(IDENTITY)
	var tip: Vector2 = root+TIP[row][j]*Vector2(mirror,1)
	if u.skill<2 and phase in [3,4]:
		# The blade socket follows the hand-drawn poses. A tapered fan connects
		# the high guard to the cutting edge before the larger wave reaches mobs.
		var high: Vector2 = p+TIP[row][2]*Vector2(mirror,1)
		var base := root-Vector2(0,47)
		var ribbon := PackedVector2Array()
		var colors := PackedColorArray()
		var trail := Color(1,.47,.1) if u.skill==1 else Color(.63,.91,1.)
		for n in 15:
			var f := n/14.
			var angle := lerp_angle((high-base).angle(),(tip-base).angle(),f)
			var radius := lerpf(high.distance_to(base),tip.distance_to(base),f)+sin(PI*f)*12.
			var edge := base+Vector2.from_angle(angle)*radius
			ribbon.append(edge)
			colors.append(Color(trail,f*.74))
		for n in range(14,-1,-1):
			ribbon.append(ribbon[n].lerp(base,.28))
			colors.append(Color(trail,0))
		canvas.draw_polygon(ribbon,colors)
	if u.skill==1 and t<.67:
		var heat := smoothstep(0.,.29,t)*(1.-smoothstep(.45,.67,t))
		var ember := tip.lerp(root-Vector2(0,46),.25)
		canvas.glow(ember,Vector2.ONE*(46+78*heat),Color(1,.31,.025,.52*heat))
		blit("ignite",t/.67,Rect2(ember-Vector2(25,70),Vector2(50,86)),Color(1,1,1,heat))
		for i in 16:
			var a := i*2.4+6*t
			var k := fmod(i*.492+t*2.8,1.)
			var q := ember+Vector2.from_angle(a)*k*64
			canvas.draw_line(q,q-Vector2.from_angle(a)*6,Color(1,.86,.32,heat*(1.-k)),2.)
	elif u.skill==2:
		var power := sin(t*PI)
		canvas.glow(tip,Vector2.ONE*93,Color(1,.47,.07,power*.64))
		for i in 9:
			var q := tip+Vector2.from_angle(17*t+i*TAU/9.)*(1.-power*.69)*47.
			canvas.glow(q,Vector2.ONE*12,Color(1,.78,.26,power))
		if phase==2:
			blit("ignite",t/at,Rect2(tip-Vector2(20,46),Vector2(40,60)))
	elif phase in [2,3,4]:
		canvas.glow(tip,Vector2.ONE*38,Color(.68,.93,1,.84))

func monster(u,p: Vector2,tint: Color):
	var dead: bool = u.state==4
	var bee: bool = u.k==3
	var t: float = u.age
	var index: int = DROP[mini(7,int(t*14))] if dead else RECOIL[mini(6,int(t*29.17))]
	var j := index+(8 if bee else 0)
	var x: int = FALL_COLUMNS[j%4]
	var y: int = [0,310,612,915][j>>2]
	var src := Rect2(x,y,FALL_COLUMNS[j%4+1]-x,[310,302,303,339][j>>2])
	var scale_px := .272 if bee else .371
	# Physics already applied knockback. Render it over 120 ms, with a ballistic
	# drop for fliers and a second, smaller bounce after ground contact.
	var root: Vector2 = p-u.push*(1.-pow(minf(1.,t/.12),3.))
	var lift := 35. if bee else 0.
	if dead:
		var air := minf(t/.43,1.)
		lift = lift*(1.-air*air) + sin(PI*air)*(20 if bee else 33)
		if t>.43:
			lift += 9*sin(PI*minf(1.,(t-.43)/.14))
	else:
		lift += sin(PI*minf(t/.24,1.))*15
	root.y-=lift
	var sign_x := 1 if u.knock.x>=0 else -1
	var tilt: float = u.knock.y*.22*sin(PI*minf(1.,t/.26))
	canvas.draw_set_transform(root,tilt,Vector2(scale_px*sign_x,scale_px))
	var anchor := Vector2(src.get_center().x,FALL_FEET[j])
	var fade := smoothstep(.68,1.04,t) if dead else 0.
	var ether := Color(1.8,1.25,2.1,0.)
	canvas.draw_texture_rect_region(FALLS,Rect2(src.position-anchor,src.size),src,tint.lerp(ether,fade))
	canvas.draw_set_transform_matrix(IDENTITY)
	if dead and t>.6:
		var dissolve := clampf((t-.6)/.5,0.,1.)
		canvas.glow(root-Vector2(0,23),Vector2(138,64),Color(.58,.31,1,.53*sin(dissolve*PI)))
		for i in 19:
			var f := clampf((dissolve-.017*i)*1.5,0.,1.)
			var q := root + Vector2(sin(i*3.9)*(26.+f*51),-7-f*(42+i*4))
			canvas.glow(q,Vector2.ONE*(9+i%8),Color(.83,.66,1,sin(PI*f)))
			canvas.draw_line(q-Vector2(0,3),q+Vector2(0,3),Color(.95,.91,1,sin(PI*f)),1.6)
	if not dead:
		canvas.bar(p-Vector2(32,117 if bee else 107),64,5,float(u.hp)/u.maxhp,Color("e53147"))

func sweep(p: Vector2, dir: Vector2, skill: int, age: float):
	var fiery := skill==1
	var reach: float = REACH[skill]
	var k: float = clampf((age+LEAD[skill])/(LEAD[skill]+TAIL[skill]),0,1)
	var strength := smoothstep(.0,.24,k)*(1.-smoothstep(.35,.8,k))
	var center := p-Vector2(0,39)
	var axis := (dir/ISO).normalized()
	if fiery:
		canvas.glow(center+axis*ISO*reach*.54,Vector2(550,358),Color(1,.29,.02,.4*strength))
	var reverse := axis.x<0 if absf(axis.x)>=absf(axis.y) else axis.y>0
	basis(center,dir,reverse)
	blit("arc" if fiery else "cut",k,Rect2(Vector2(-.34,-1.245)*reach,Vector2(1.66,2.49)*reach))
	if fiery and k>.42:
		for j in 12:
			var split := (k-.42-.012*j)*2.25
			if split<=0. or split>=1.:
				continue
			var location := Vector2.from_angle(-1.31+.238*j+.33*split)*(275+25*sin(6.8*j)+split*42)
			var height := 102.-53.*split
			blit("ignite",split,Rect2(location-Vector2(21,height*.81),Vector2(42,height)),Color(1,.85,.6,sin(PI*split)*.85))
	for i in (66 if fiery else 23):
		var f := (k-.12-.0038*i)*1.75
		if f<0 or f>1:
			continue
		var a := -1.42+2.84*i/(66 if fiery else 23)+f*(.26+sin(i*4.1)*.47)
		var q := Vector2.from_angle(a)*reach*(.53+.29*sin(i*78.)+.54*f)
		var velocity := Vector2.from_angle(a+.9)*(16.-11*f)
		var gold := Color(1,.71+.25*sin(i),.26,(1-f)*.94) if fiery else Color(.73,.96,1,1-f)
		canvas.draw_line(q,q+velocity,gold,1.+i%3)
	canvas.draw_set_transform_matrix(IDENTITY)

func seal(p: Vector2,age: float):
	var k: float = age/CONTACT[2]
	var alpha := 1.-smoothstep(.08,.43,age-CONTACT[2])
	var pulse := .34+.1*sin(age*32)
	canvas.glow(p,Vector2(465,302),Color(1,.21,.02,alpha*minf(1,k)*pulse))
	basis(p,Vector2.from_angle(age*1.84)*ISO)
	blit("sigil",k,Rect2(-198,-198,396,396),Color(1,1,1,alpha))
	canvas.draw_set_transform_matrix(IDENTITY)
	if k<1.:
		for i in 44:
			var d := Vector2.from_angle(i*2.4+3.*k)
			var point := p+d*ISO*(1.-k)*(200+i%7*10)-Vector2(0,sin(k*PI)*(i%8)*8)
			canvas.draw_line(point,point+d*14,Color(1,.84,.37,k),2)
		canvas.glow(p,Vector2.ONE*150,Color(1,.88,.3,k*k))
	else:
		var f := minf((age-CONTACT[2])/.39,1.)
		basis(p,Vector2.RIGHT)
		var radius := lerpf(34.,257.,1.-(1.-f)*(1.-f))
		canvas.draw_arc(Vector2.ZERO,radius,0,TAU,72,Color(1,.9,.41,1-f),8-7*f,true)
		canvas.draw_arc(Vector2.ZERO,radius*.87,0,TAU,72,Color(1,.35,.05,1-f),14-12*f,true)
		canvas.draw_set_transform_matrix(IDENTITY)

func explosion(p: Vector2,k: float):
	var heat := (1.-smoothstep(.13,.63,k))
	canvas.glow(p-Vector2(0,65),Vector2(700,540),Color(1,.41,.05,.52*heat))
	blit("boom",k,Rect2(p-Vector2(232,408.36),Vector2(464,492)))
	for i in 92:
		var t := (k-.023*(i%12))*(1.15+(i%11)*.065)
		if t<0 or t>1:
			continue
		var speed := Vector2(sin(i*2.4)*(80.+i%18*15),-170.-i%23*19)
		var ring := Vector2.from_angle(i*2.4)*ISO*(23.+k*177.)
		var q := p+ring+speed*t+Vector2(0,310*t*t-23.)
		var v := speed+Vector2(0,620*t)
		var heat_color := Color(1,.46+.45*(1.-t),.16,1.-t)
		canvas.draw_line(q,q-v*.038,heat_color,1.5+i%3,true)
		if i%3==0:
			canvas.glow(q,Vector2.ONE*22,Color(1,.27,.01,1.-t))


func contact(p: Vector2,d: Vector2,k: float):
	canvas.draw_set_transform(p,d.angle())
	blit("hit",k,Rect2(-56,-56,112,112),Color(1,1,1,1.-k*.72))
	for i in 13:
		var a := i*2.4
		var v := Vector2.from_angle(a)*(45.+i*4.)+Vector2.RIGHT*47.
		var q := v*(k+.12)
		canvas.draw_line(q,q-v*.15,Color(1,.82,.42,1.-k),1+i%3)
	canvas.draw_set_transform_matrix(IDENTITY)

func assist(p: Vector2,dir: Vector2,k: float,fox: bool):
	canvas.draw_set_transform(p,dir.angle())
	var tint := Color(.28,1,1.3) if fox else Color(1.3,.44,.82)
	blit("cut",k,Rect2(-69,-72,108,144),tint)
	canvas.draw_set_transform_matrix(IDENTITY)
