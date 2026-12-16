extends Control
const FIELD=preload("res://world/Field.gd")
const FONT=preload("res://ui/WisteriaSC.otf")
const ICONS=preload("res://art/Icons.png")
const GROVE=preload("res://art/Grove.png")
const MEADOW=preload("res://art/Meadow.png")
const GOLD=Color("e3be78")
const PALE=Color("ffebbb")
const WHITE=Color("fffbef")
const EDGE=Color("775538")
const BASE=Color("0c0c20e6")
const DARK=Color("080712")
const KEYS=["左键","Q","E","1","B","P","M"]
const TITLE=["普通攻击","烈焰弧斩","爆炎术","恢复药水","背包","宠物","地图"]
const MAP_NAME="紫藤花森林 · 神秘遗迹"
var game
var s
var hovered=-1
var route=[]
var ornaments=[]
var clock=0.

func setup(host):
	game=host
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for i in 37:
		var y=i*.25-5.75
		route.append(Vector2(3*tanh(y*.31)+.31*y-.31,y))
	route.append_array([Vector2(3.82,3.55),Vector2(3.82,8.57)])
	for a in game.field.blocks:
		if absf(a.x)<7.65 and a.y> -5.5 and a.y<8.11:ornaments.append(a)

func _process(dt):
	clock+=dt
	var p=get_local_mouse_position()
	hovered=floori((p.x-491.)/88.) if p.x>=491 and p.x<1107 and p.y>=798 and !game.custom else -1
	queue_redraw()

func text(v,x,y,w,sz=16,ink=WHITE,align=HORIZONTAL_ALIGNMENT_CENTER):
	var p=Vector2(x,y+sz)
	draw_string_outline(FONT,p,v,align,w,sz,4,DARK)
	draw_string(FONT,p,v,align,w,sz,ink)

func line(a,b,c=GOLD,n=1.):
	draw_line(a,b,c,n,true)

func gem(p,r,tint):
	draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r]),tint)

func oct(r,b=8.):
	var p=r.position
	var x=Vector2.RIGHT*r.size.x
	var y=Vector2.DOWN*r.size.y
	var a=Vector2.RIGHT*b
	var c=Vector2.DOWN*b
	return PackedVector2Array([p+a,p+x-a,p+x+c,p+x+y-c,p+x+y-a,p+y+a,p+y-c,p+c,p+a])

func plate(r):
	var border=oct(r)
	draw_colored_polygon(border,BASE)
	draw_polyline(border,DARK,5.,true)
	draw_polyline(border,GOLD,1.65,true)
	draw_polyline(oct(r.grow(-4),6.),EDGE,1.,true)
	for p in [r.position,r.end]:
		var v=1 if p==r.position else -1
		gem(p+Vector2.ONE*5*v,4.6,GOLD)
		gem(p+Vector2.ONE*5*v,2.4,Color("742539"))

func icon(id,r):
	var cell=ICONS.get_size()/Vector2(4.,2.)
	var pos=Vector2(id%4,floori(id/4.))*cell
	draw_texture_rect_region(ICONS,r,Rect2(pos+Vector2.ONE*4.,cell-Vector2.ONE*8.))

func meter(x,y,w,h,t,shade,shine):
	var r=Rect2(x,y,w,h)
	draw_rect(r.grow(2),DARK)
	draw_rect(r,Color("282337"))
	draw_rect(r.grow(1),EDGE,false,1.)
	var len=(w-2)*clampf(t,0.,1.)
	draw_rect(Rect2(x+1,y+1,len,h-2),shade)
	draw_rect(Rect2(x+1,y+1,len,(h-2)*.45),shine)
	draw_rect(Rect2(x+1,y+1,len,1),Color(1,1,.86,.41))
	draw_rect(Rect2(x+1,y+h-3,len,2),Color(0,0,0,.24))
	for j in 3:line(Vector2(x+w*(j+1)*.25,y),Vector2(x+w*(j+1)*.25,y+h),Color(0,0,0,.21))

func status():
	plate(Rect2(35,31,363,97))
	icon(7,Rect2(18,18,119,119))
	text("亚斯特",145,37,100,20,PALE,HORIZONTAL_ALIGNMENT_LEFT)
	text("Lv. 12",297,38,83,17,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	meter(144,68,237,21,s.hero.hp/360.,Color("9a1937"),Color("e9454b"))
	meter(144,98,237,16,s.mana/100.,Color("2458ac"),Color("459fee"))
	text("HP   %d / 360"%s.hero.hp,144,69,237,15)
	text("MP   %d / 100"%int(s.mana),144,97,237,14)

func pin(r,p):
	return r.position+r.size*Vector2(.5+p.x/17.8,(9.63-p.y)/16.32)

func map_at(r,large=false):
	plate(r)
	var a=Rect2(r.position+Vector2(10,10),r.size-Vector2(20,45))
	draw_rect(a,Color("132931f5"))
	var width=a.size.x
	draw_texture_rect(MEADOW,a,false,Color(.53,.72,.96,.47))
	var river=pin(a,Vector2(-8.9,6.85))
	var bank1=PackedVector2Array()
	var bank2=PackedVector2Array()
	for i in 47:
		var v=river+Vector2(i*width/46.,0.)
		bank1.append(v+Vector2.DOWN*width*(.011*sin(.87*i)+.006*cos(2.8*i)))
		bank2.append(v+Vector2.DOWN*(a.size.y*.205+width*(.012*cos(i*.59)+.006*cos(i*3.))))
	var bed=bank2.duplicate()
	bed.reverse()
	draw_colored_polygon(bank1+bed,Color("1e4968"))
	draw_polyline(bank1,Color("57939a"),1.2,true)
	draw_polyline(bank2,Color("57939a"),1.2,true)
	for i in 16:
		var v=river+Vector2(width*(.038+.059*i),a.size.y*(.095+.059*cos(7.*i)))
		line(v,v+Vector2.RIGHT*width*.021,Color("78becc85"))
	var crop=GROVE.get_size()/3.
	for b in ornaments:
		var spot=pin(a,Vector2(b.x,b.y))
		var extent=width*(.093 if b.z>.33 else .067)
		var id=posmod(int(b.x*10),3)
		var source=Rect2(Vector2(crop.x*id,0),crop)
		draw_texture_rect_region(GROVE,Rect2(spot-Vector2.ONE*extent*.5,Vector2.ONE*extent),source,Color(.7,.9,.95,.78))
	var path=PackedVector2Array()
	for node in route:path.append(pin(a,node))
	draw_polyline(path,Color("514947"),width*.081,true)
	draw_polyline(path,Color("b4a68a"),width*.058,true)
	draw_polyline(path,Color("e4d6ab"),1.,true)
	for b in s.actors:
		if b.hp<=0:continue
		var v=pin(a,b.pos)
		var size_px=6.5 if large else 4.4
		if b==s.hero:
			var angle=Vector2(b.heading.x,-b.heading.y*.65).angle()
			var d=Vector2.RIGHT.rotated(angle)
			draw_circle(v,9 if large else 7,Color("18334c"))
			draw_colored_polygon(PackedVector2Array([v+d*11,v+d.rotated(2.4)*8,v-d*3,v+d.rotated(-2.4)*8]),Color("83fffb"))
		else:
			gem(v,size_px+1.7,DARK)
			gem(v,size_px,GOLD if b==s.fox else Color("ff666b"))
	if large:
		text("遗迹",pin(a,Vector2(2.22,8.63)).x-94,a.position.y+12,100,18,PALE)
		text("石桥",pin(a,Vector2(5.,5.)).x,river.y+27,90,17,PALE)
		var corner=Vector2(a.position.x+12,a.end.y-43)
		draw_rect(Rect2(corner,Vector2(237,34)),BASE)
		for i in 3:
			var v=corner+Vector2(16+76*i,17)
			gem(v,5,[Color("83fffb"),GOLD,Color("ff666b")][i])
			text(["玩家","灵狐","敌人"][i],v.x+10,v.y-11,44,16)
	text(MAP_NAME,r.position.x,r.end.y-31,r.size.x,17,PALE)

func hotbar():
	plate(Rect2(480,793,640,98))
	for right in [-1,1]:
		var tip=Vector2(800+right*320,842)
		for j in 3:
			line(tip+Vector2(0,9*j),tip+Vector2(right*(56-13*j),-12+9*j),GOLD,2.-.4*j)
		gem(tip,8,GOLD)
		gem(tip,5,Color("593577"))
	for i in 7:
		var x=497+88*i
		var selected=game.panel==i or hovered==i
		var r=Rect2(x,803 if !selected else 799,77,77)
		if selected:draw_rect(r.grow(3),PALE,false,2.)
		icon(i,r)
		if i<4 and s.wait[i]>0:
			var h=s.wait[i]/s.COOL[i]*77.
			draw_rect(Rect2(x,r.end.y-h,77,h),Color(.045,.027,.095,.74))
			line(Vector2(x,r.end.y-h),Vector2(x+77,r.end.y-h),GOLD)
			text("%.1f"%s.wait[i],x,r.position.y+18,77,23)
			if s.COOL[i]-s.wait[i]<.15:draw_rect(r,Color(1,.69,.25,.43))
		if i==3:text(str(s.potions),x+48,r.position.y+46,24,17)
		if i in [1,2] and s.mana<s.COST[i]:draw_rect(r,Color(.12,.21,.49,.67))
		var label=Rect2(x+22,860,35,24)
		draw_rect(label,DARK)
		draw_rect(label,GOLD,false,1.)
		text(KEYS[i],x+22,861,35,15,PALE)
	if hovered>=0 and game.panel<0:
		var i=hovered
		var x=535+88*i
		plate(Rect2(x-121,699,242,80))
		text(TITLE[i],x-117,710,234,19,GOLD)
		var hint="按 %s 打开"%KEYS[i]
		if i<3:hint="伤害 %d    MP %d    %.2f 秒"%[s.DAMAGE[i],s.COST[i],s.COOL[i]]
		if i==3:hint="恢复 140 HP"
		text(hint,x-115,742,230,15)

func panel():
	if game.panel==6:
		map_at(Rect2(504,173,592,488),true)
	elif game.panel in [4,5]:
		var bag=game.panel==4
		plate(Rect2(607,600,386,172))
		text("背包" if bag else "同行宠物",610,611,380,21,GOLD)
		line(Vector2(634,647),Vector2(966,647),EDGE)
		icon(3 if bag else 5,Rect2(630,662,87,87))
		if bag:
			text("恢复药水    ×  %d"%s.potions,725,663,244,20,PALE)
			text("恢复 140 HP    按 1 使用",721,706,254,16)
		else:
			var mode="援助攻击" if s.fox.state==3 else "自动跟随"
			if s.fox.hp<=0:mode="%.1f 秒后复苏"%maxf(0.,8.-s.fox.clock)
			text("灵狐  ·  "+mode,719,663,260,19,PALE)
			meter(740,711,209,19,s.fox.hp/155.,Color("147675"),Color("24b184"))
			text("HP   %d / 155"%s.fox.hp,740,710,209,15)

func combat():
	for b in s.actors:
		if b.role<2 or b.hp==0:continue
		var v=game.field.cam.unproject_position(FIELD.point(b.pos,2.17 if b.role==3 else 1.85))
		meter(v.x-38,v.y,76,7,float(b.hp)/b.capacity,Color("911333"),Color("f85947"))
		gem(v-Vector2(40,-3),4,GOLD)
	for f in s.fx:
		if f.kind!="impact":continue
		var k=f.age/f.life
		var pos=game.field.cam.unproject_position(FIELD.point(f.pos,1.74+k*1.13))
		var tint=Color("ff8484") if f.value in [15,21] else PALE if f.value>=100 else WHITE
		tint.a=1.-smoothstep(.66,1.,k)
		var sz=(34 if f.value>=100 else 25)+roundi(7*sin(PI*minf(k*3.5,1.)))
		var p=pos+Vector2(f.dir.x*k*38,-22)
		var label=str(f.value)
		draw_string_outline(FONT,p-Vector2(58,0),label,HORIZONTAL_ALIGNMENT_CENTER,116,sz,5,Color(.09,.036,.061,tint.a))
		draw_string(FONT,p-Vector2(58,0),label,HORIZONTAL_ALIGNMENT_CENTER,116,sz,tint)
	if s.hero.hp<=0:
		plate(Rect2(572,385,456,124))
		text("已倒下",574,399,452,30,PALE)
		text("按 R 重新挑战",574,457,452,20)

func _draw():
	if !game or !game.sim:return
	s=game.sim
	combat()
	status()
	map_at(Rect2(1339,25,235,186))
	hotbar()
	panel()
