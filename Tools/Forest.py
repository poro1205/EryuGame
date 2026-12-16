"""Author a Y-up Unity mesh bank and a matching obstacle map. Units are metres.
Internal modelling coordinates use X east, Y north, Z elevation.
No external geometry libraries or game-engine dependencies.
"""
from math import *
import random,struct,pathlib
from collections import defaultdict
out=pathlib.Path(__file__).resolve().parents[1]/'Assets'/'Resources'
rng=random.Random(60421)
R=rng.uniform
choose=rng.choice
parts=defaultdict(lambda:[[],[]])
objects=[]
def add(a,b):return tuple(x+y for x,y in zip(a,b))
def sub(a,b):return tuple(x-y for x,y in zip(a,b))
def mul(a,v):return tuple(x*v for x in a)
def norm(a):return mul(a,1/max(1e-8,sqrt(sum(x*x for x in a))))
def cross(a,b):return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
def polar(a,r,h=0):return (cos(a)*r,sin(a)*r,h)
def block(x,y,r):objects.append((x,y,r))
def vert(m,p,uv):
 v=parts[m][0];v.append((*p,*uv));return len(v)-1
def tri(m,a,b,c):parts[m][1].extend([a,b,c])
def face(m,a,b,c,d):tri(m,a,b,c);tri(m,a,c,d)
def cap(m,ring):
 for j in range(1,len(ring)-1):tri(m,ring[0],ring[j],ring[j+1])
def stitch(m,a,b):
 for j in range(len(a)):face(m,a[j-1],a[j],b[j],b[j-1])
def path(m,points,n=9,rough=.04):
 old=None
 ref=(0,1,0)
 for i,(p,r) in enumerate(points):
  d=norm(sub(points[min(i+1,len(points)-1)][0],points[max(0,i-1)][0]))
  if abs(sum(x*y for x,y in zip(ref,d)))>.96:ref=(1,0,0)
  ax=norm(cross(ref,d));ref=norm(cross(d,ax))
  ring=[]
  for k in range(n):
   a=k*tau/n
   delta=mul(add(mul(ax,cos(a)),mul(ref,sin(a))),r*(1+rough*sin(4*a)))
   ring.append(vert(m,add(p,delta),(k/n,i*.24)))
  if old:stitch(m,old,ring)
  else:cap(m,ring[::-1])
  old=ring
 cap(m,old)
def pillar(m,p,z0,z1,r,r1=None,n=14):
 path(m,[(add(p,(0,0,z0)),r),(add(p,(0,0,z1)),r1 if r1!=None else r)],n,0)
def slab(m,p,w,h,d,angle=0,chip=.09,bevel=.038):
 # A chamfered eight-cornered block with an irregular broken stone arris.
 w*=.5;h*=.5
 a,b,c,e=[min(w,h)*R(.35,1.65)*chip for j in range(4)]
 outline=[(-w+a,-h),(w-b,-h),(w,-h+b),(w,h-c),(w-c,h),(-w+e,h),(-w,h-e),(-w,-h+a)]
 prev=None
 for z,r in [(0,1),(max(.001,d-bevel),1),(d,1-bevel/max(.01,min(w,h)))]:
  ring=[]
  for x,y in outline:
   q=add(p,(r*(x*cos(angle)-y*sin(angle)),r*(x*sin(angle)+y*cos(angle)),z))
   ring.append(vert(m,q,(q[0]*.55+q[2]*.2,q[1]*.55+q[2]*.48)))
  if prev:stitch(m,prev,ring)
  else:cap(m,ring[::-1])
  prev=ring
 cap(m,prev)
def rock(x,y,z,s):
 n=choose([7,8,9]); off=R(0,6)
 sizes=[R(.78,1.18) for j in range(n)]
 m=choose(['Slate','Rock','Rock'])
 for k,(a,b) in enumerate([(-.19,.92),(.21,1),(.57,.8),(.69,.48)]):
  ring=[]
  if k==3 and R(0,1)>.2:m2='Moss'
  else:m2=m
  # Independent cap for moss changes the material without changing the contour.
  for j in range(n):
   u,v,_=polar(off+tau*j/n,s*b*sizes[j])
   w=z+s*(a+R(-.047,.047))
   ring.append(vert(m,(x+u,y+v*.83,w),(x+u,y+v)))
  if k:stitch(m,old,ring)
  old=ring
 if m2!=m:cap(m2,[vert(m2,parts[m][0][i][:3],parts[m][0][i][3:]) for i in old])
 else:cap(m,old)
def leaf(idx,p,w,h,a,lean=.32):
 # A gently folded, double sided botanical spray. Five independent stations.
 m='Petals' if idx==6 else 'Grove'
 u=idx%3;v=2-idx//3
 for i in range(5):
  dx=i/4-.5
  y=dx*dx*w*.66
  edge=[]
  for j in [0,1]:
   pt=add(p,add(polar(a,dx*w),polar(a+pi/2,y+h*lean*j,h*j+(.06-abs(dx)*.12)*w)))
   edge.append(vert(m,pt,((u+.023+.954*i/4)/3,(v+.014+.972*j)/3)))
  if i:face(m,prev[0],edge[0],edge[1],prev[1])
  prev=edge
def bouquet(x,y,z,s,idx):
 for i in range(3):
  leaf(idx,(x,y,z-.075*s),s*R(.8,1.3),s*R(.7,1),i*1.04+R(-.18,.18),R(.12,.7))
def tree(x,y,s):
 block(x,y,s*.56)
 at=lambda a,b,h:(x+s*a,y+s*b,s*h)
 path('Bark',[(at(0,0,-.15),.62*s),(at(.05,.06,.45),.38*s),(at(-.15,.05,1.35),.31*s),(at(.03,0,2.2),.24*s),(at(.52,.15,3.14),.14*s),(at(.25,0,4.28),.03*s)],12,.14)
 for j in range(8):
  a=j*2.4
  path('Bark',[(add(at(0,0,.66),polar(a,.18*s)),.21*s),(add(at(0,0,.15),polar(a,.5*s)),.15*s),(add(at(0,0,-.03),polar(a,R(.86,1.48)*s)),.047*s)],7)
 for j in range(9):
  a=j*2.4
  h=R(2.3,3.15)+j*.106
  end=add(at(.14,0,h),polar(a,s*R(1.,2.14)))
  path('Bark',[(at(.03,0,h*.59),.22*s),(add(at(0,0,h*.81),polar(a,s*.76)),.135*s),(end,.064*s),(add(end,polar(a+.4,.41*s,.45*s)),.02*s)],8,.08)
  for k in range(4):
   size=R(1.5,2.48)*s
   pos=add(end,polar(k*1.6,.26*s,R(-.37,.05)*s))
   leaf(choose([0,1,1,2]),pos,size,size*.78,R(-1.12,1.12),R(.24,.77))
  for k in range(5):
   length=R(.63,1.68)*s
   pos=add(end,polar(k*2.4,.57*s,.56*s-length))
   leaf(choose([3,4,5]),pos,R(.35,.83)*s,length,R(-.76,.76),.07)
  if j%2:
   path('Vine',[(end,.026*s),(add(end,(.07*s,0,-.47*s)),.022*s),(add(end,(-.11*s,0,-1.53*s)),.009*s)],5)
 for i in range(8):
  dx,dy,_=polar(i*2.4,s*R(.53,1.03))
  bouquet(x+dx,y+dy,0,s*R(.48,1.02),choose([6,7,7,8]))
def post(x,y,z,h):
 p=(x,y,z)
 block(x,y,.4)
 slab('Slate',p,.94,.94,.21)
 pillar('Rock',p,.18,.37,.47,.39,8)
 pillar('Slate',p,.33,.52,.395,.36)
 pillar('Pillar',p,.42,h-.2,.316,.265,12)
 for i in range(10):
  dx,dy,_=polar(tau*i/10,.285)
  pillar('Pillar',(x+dx,y+dy,z),.45,h-.23,.035,.024,6)
 for i in [.54,h-.41,h-.24]:
  pillar('Trim',p,i,i+.066,.366,.358,12)
 pillar('Slate',p,h-.22,h-.05,.35,.47,8)
 slab('Moss',add(p,(0,0,h-.07)),.89,.91,.165)
 for j in range(3):
  length=h*R(.38,.92)
  path('Vine',[(add(p,polar(4+j*.42+k*.26,.372,h+.06-k*length/9)),.027) for k in range(10)],5)
 bouquet(x,y,z+h,.7,8)
def torch(x,y,z):
 obj=(x,y,z)
 block(x,y,.235)
 pillar('Slate',obj,0,.19,.26,.23,8)
 pillar('Bronze',obj,.16,1.06,.096,.055,9)
 for i in [.28,.72,.92]:
  pillar('Trim',obj,i,i+.054,.115)
 pillar('Bronze',obj,.95,1.18,.108,.251,10)
 pillar('Trim',obj,1.16,1.22,.268,.263,10)
 for i in range(6):
  path('Bronze',[(add(obj,polar(i*pi/3,.212,1.16)),.029),(add(obj,polar(i*pi/3,.297,1.4)),.013)],5)
def road(d):return 3*tanh(d*.31)+.31*d-.31
# Grassland banks and a real channel below them.
slab('Ground',(0,-6.1,-.63),38,20,.63,0,.004,.004)
slab('Ground',(0,11.35,-.62),38,9.7,.62,0,.004,.004)
slab('Water',(0,5.2,-.38),36,4.14,.085,0,.003,.004)
for i in range(70):
 x=-15+.44*i
 for edge in (3.9,6.5):
  if abs(x-3.81)>1.55:rock(x,edge+R(-.18,.18),-.33,R(.39,.93))
for row in range(34):
 y=-10.7+.42*row;x=road(y);slope=(road(y+.1)-x)*10;ang=-atan(slope)
 if y>3.20:break
 for i in range(4):
  offset=(i-1.5)*.54
  slab(choose(['Path','Path','Slate']),(x+offset*cos(ang),y+offset*sin(ang),-.095),R(.49,.55),.41*sqrt(1+slope*slope),R(.145,.19),ang+R(-.046,.046),R(.17,.46),.027)
for j in range(3):
 for k in range(5):
  slab(choose(['Slate','Path']),(2.29+k*.586+.12*j,2.65+j*.33,-.063),.58,.34,.159+j*.01,0,.2,.02)
# Humpback bridge with voussoirs, carved parapets, and masonry joints.
for i in range(15):
 y=3.3+i*.27;z=.05+.42*sin(pi*i/14)
 for j in [-1,0,1]:
  slab('Path',(3.82+j*.87,y,z-.194),.87,.283,.205,0,.08,.019)
 for sign in [-1,1]:
  x=3.82+1.32*sign
  slab('Slate',(x,y,z-.42),.32,.278,.56,0,.12,.024)
  slab('Pillar',(x,y,z+.12),.37,.274,.14,0,.14,.021)
  if i%7==0:
   pillar('Rock',(x,y,z),-.28,.54,.215,.167,8)
   pillar('Trim',(x,y,z),.51,.58,.202,.175,8)
for sign in [-1,1]:
 x=3.82+1.29*sign
 for j in range(18):
  a=j*pi/17
  slab('Rock',(x,5.19+1.92*cos(a),-.61+.68*sin(a)),.33,.37,.46,0,.1,.027)
for y in [7.35,7.9,8.45]:
 slab('Slate',(3.82,y,-.02),4.8,.61,.12+(y-7.35)*.16)
for x in [2.05,5.59]:
 post(x,8.61,.15,2.71)
for k in range(17):
 a=pi*(k+.5)/17
 for r in [1.55,1.99]:
  y=8.61
  ring=[]
  for d in [-.24,.24]:
   for b in [-.09,.09]:
    ring.append(vert('Slate',(3.82+r*cos(a+b),y+d,2.9+r*sin(a+b)),(r,b*4+d)))
  if r>1.6:
   for l,j in [(0,1),(1,3),(3,2),(2,0)]:face('Slate',old[l],old[j],ring[j],ring[l])
  old=ring
 if k%2:leaf(4,(3.82+1.82*cos(a),8.33,1.74+1.82*sin(a)),.65,1.32,0,.03)
for p in [(-4.73,1.45,0,2.05),(5.31,.29,0,1.37),(-2.56,3.35,0,1.12),(-6.4,-3.6,0,1.15),(6.1,2.77,0,2.18),(-1.,7.54,0,2.86)]:
 post(*p)
for p in [(-3.28,-1.03,0),(2.08,2.45,0),(5.4,3.31,0),(2.42,7.08,.06),(5.15,7.11,.06),(-5.09,-3.26,0)]:
 torch(*p)
for x,y,s in [(-6.5,.7,1.21),(-3.85,3.53,1.08),(7.24,1.88,1.33),(7.96,-2.71,.93),(-7.65,-4.46,.94),(6.79,-6.21,1.06),(-.32,8.13,1.35),(-6.9,8.4,1.62),(8.5,7.6,1.44)]:
 tree(x,y,s)
for i in range(15):tree(-18+i*2.62,R(10.3,14.2),R(.85,1.75))
for x,y in [(-4.22,1.02),(4.94,-.51),(-5.6,-2.87),(1.05,-4.57),(-1.45,3.3),(6.47,-2.1),(1.3,3.31),(-8,2.5)]:
 block(x,y,.62)
 for i in range(6):
  p=add((x,y,-.04),polar(i*2.4,i*.15));rock(*p,R(.26,.54) if i else .81)
  bouquet(*p,R(.38,.87),choose([6,7,8]))
for i in range(420):
 x=R(-12,12);y=R(-9,9)
 if 3.66<y<6.78 or abs(x-road(y))<1.79 or (y>6 and abs(x-3.82)<2.4):continue
 edge=abs(x)>4.85 or y>2.81 or y< -3.62
 if not edge and R(0,1)>.36:continue
 bouquet(x,y,0,R(.4,1.18) if edge else R(.16,.43),choose([6,7,7,8,8]))
for i in range(390):
 y=R(-7.5,3.21);x=road(y)+choose([-1,1])*R(1.24,2.01)
 if abs(x-3.82)<1.5 and y>2.6:continue
 rock(x,y,-.02,R(.034,.14))
for i in range(3200):
 x=R(-10,10);y=R(-7,3.84)
 if abs(x-road(y))<1.61:continue
 m=choose(['Grass','Moss','Grass'])
 for j in range(3):
  a=R(0,tau);p=(x+R(-.08,.08),y,0)
  tri(m,vert(m,p,(0,0)),vert(m,add(p,polar(a,.026)),(1,0)),vert(m,add(p,polar(a+.5,.067,R(.07,.22))),(.5,1)))
with (out/'Hollow.bytes').open('wb') as f:
 f.write(struct.pack('<ii',len(parts),len(objects)))
 for ob in objects:f.write(struct.pack('<3f',*ob))
 for m,(v,t) in parts.items():
  print(m,len(v),len(t)//3)
  f.write(struct.pack('<16sii',m.encode(),len(v),len(t)))
  for row in v:f.write(struct.pack('<5f',*row))
  f.write(struct.pack('<%di'%len(t),*t))
