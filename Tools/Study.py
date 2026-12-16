"""Independent offline 3D asset review, not a Unity capture.
Usage: python Tools/Study.py trace.txt output.mp4 [optional frame index]
Requires moderngl, glcontext, Pillow, ffmpeg (Linux EGL). The frame input is the
C# Trace.cs log. No Unity assets are edited. X east, Y north, Z elevation.
"""
import csv,sys,math,subprocess,struct
from pathlib import Path
from PIL import Image
import moderngl as gl
root=Path(__file__).resolve().parents[1]
W,H=1280,720
ctx=gl.create_standalone_context(backend='egl')
assets=root/'Assets'
cels={}
for row in csv.reader(open(assets/'Resources/Cells.csv')):
 cels[row[0],int(row[1])]=list(map(float,row[2:]))
frames=[]
for line in open(sys.argv[1]):
 key,*arg=line.split()
 if key=='F':frames.append([int(arg[0]),int(arg[1]),float(arg[2]),[],[]])
 elif key=='A':frames[-1][3].append((arg[0],int(arg[1]),*map(float,arg[2:])))
 elif key=='S':frames[-1][4].append((arg[0],*map(float,arg[1:])))
assert len(frames)==432
prog=ctx.program(vertex_shader="""#version 330
in vec3 point;in vec2 st;
out vec2 uv;out vec3 pos;
uniform float tick;
uniform int kind,lightPass;
uniform vec3 base,across,up;
uniform vec4 crop;
vec3 project(vec3 p){return vec3((p.x+.54*p.z)/13.,(p.y+.46*p.z)/13.,(.54*p.x+.46*p.y-p.z)/30.);}
void main(){
 pos=point;uv=st;
 if(kind>=3){pos=base+across*point.x+up*point.y;uv=crop.xy+crop.zw*st;}
 if(kind==1)pos.x+=.056*sin(tick*1.9+point.x*1.3+point.y*.6)*(.35+.65*fract(st.y*3.));
 vec2 screen=vec2(pos.x,.65*pos.y+.759934*(pos.z-.24))/vec2(7.45,4.190625);
 gl_Position=vec4(lightPass==1?project(pos):vec3(screen,(pos.y*.759934-pos.z*.65)/28.),1);
}
""",fragment_shader="""#version 330
uniform sampler2D tex;
uniform sampler2DShadow depthMap;
uniform vec4 tint,flame;
uniform int kind,textured,lightPass;
uniform float tick;
in vec3 pos;in vec2 uv;out vec4 outputColor;
vec3 project(vec3 p){return vec3((p.x+.54*p.z)/13.,(p.y+.46*p.z)/13.,(.54*p.x+.46*p.y-p.z)/30.)*.5+.5;}
float pointLight(vec3 v,float range){return pow(max(0.,1.-length(v)/range),2.);}
void main(){
 vec2 tc=kind==3?(floor(uv*388.)+.5)/388.:uv;
 vec4 c=textured==1?texture(tex,tc)*tint:tint;
 if(kind==4){outputColor=c;return;}
 if(kind==5){float alpha=clamp(1.-dot(uv-.5,uv-.5)*4.,0.,1.);outputColor=vec4(c.rgb,c.a*alpha*alpha);return;}
 if(c.a<.38)discard;
 if(lightPass==1){outputColor=vec4(1);return;}
 vec3 suv=project(pos);suv.z-=.0013;
 float sun=texture(depthMap,suv);
 vec3 n=normalize(cross(dFdx(pos),dFdy(pos)));
 float ndl=abs(dot(n,normalize(vec3(-.54,-.46,1.))));
 vec3 lit=vec3(.53,.59,.77)+vec3(.60,.47,.32)*(.13+.87*ndl)*sun;
 if(kind==1)lit=vec3(.66,.77,1.)+.43*sun;
 if(kind==3)lit=vec3(1.09,1.06,1.13)+vec3(.035)*sun;
 if(kind==2){
    float r=sin(16.*pos.y+sin(3.*pos.x+tick)*2.+tick)+sin(pos.y*24.-sin(pos.x*5.-tick)*3.);
    c.rgb=vec3(.054,.33,.48)+vec3(.33,.52,.55)*smoothstep(1.45,2.,r);
 }
 float lamps=pointLight(pos-vec3(-3.28,-1.03,1.25),3.1)+pointLight(pos-vec3(2.08,2.45,1.25),3.)+pointLight(pos-vec3(5.4,3.31,1.25),2.8);
 float glow=flame.w*pointLight(pos-flame.xyz,4.8);
 vec3 rgb=c.rgb*lit+vec3(1,.45,.09)*(lamps*(.76+.08*sin(tick*18.))+glow)*(.28+c.r);
 if(kind==3)rgb=mix(c.rgb*lit,rgb,.39);float fog=smoothstep(2.5,11.,pos.y-.88*pos.z);
 outputColor=vec4(mix(rgb,vec3(.33,.34,.61),fog*.6),1.);
}
""")
textures={}
def texture(key):
 if not key:return
 if key not in textures:
  im=Image.open(assets/'Art'/(key+'.png')).convert('RGBA')
  # OpenGL expects the first pixel row at the bottom.
  textures[key]=ctx.texture(im.size,4,im.tobytes('raw','RGBA',0,-1))
  if key not in ('Meadow','Stone'):textures[key].repeat_x=textures[key].repeat_y=False
  if key not in ('Grove','Meadow','Stone','arc','cut','ignite','impact','sigil','eruption'):
   textures[key].filter=(gl.NEAREST,gl.NEAREST)
  else:textures[key].build_mipmaps()
 textures[key].use(0)
def mesh(v,i):
 return ctx.vertex_array(prog,[(ctx.buffer(v),'3f 2f','point','st')],ctx.buffer(i))
quad=mesh(struct.pack('20f',0,0,0,0,0,1,0,0,1,0,1,1,0,1,1,0,1,0,0,1),struct.pack('6I',0,1,2,0,2,3))
ground=[]
with (assets/'Resources/Hollow.bytes').open('rb') as stream:
 n,coll=struct.unpack('<ii',stream.read(8));stream.read(coll*12)
 for j in range(n):
  m,v,t=struct.unpack('<16sii',stream.read(24));m=m.rstrip(b'\0').decode()
  key={'Grove':'Grove','Petals':'Grove','Ground':'Meadow','Pillar':'Stone','Slate':'Stone','Rock':'Stone','Path':'Stone'}.get(m)
  tint={'Grass':(.28,.5,.21),'Moss':(.23,.41,.2),'Bark':(.29,.17,.21),'Vine':(.17,.37,.12),'Trim':(.8,.5,.12),'Bronze':(.34,.19,.12),'Path':(1.18,1.14,1.13),'Petals':(1.04,1.28,1.6)}.get(m,(1,1,1))
  ground.append((mesh(stream.read(v*20),stream.read(t*4)),key,(*tint,1),1 if key=='Grove' else (2 if m=='Water' else 0)))
smap=ctx.depth_texture((1536,1536));smap.repeat_x=smap.repeat_y=False
shadow=ctx.framebuffer(depth_attachment=smap)
world=ctx.texture((W,H),4,dtype='f2')
main=ctx.framebuffer([world],ctx.depth_renderbuffer((W,H)))
final=ctx.simple_framebuffer((W,H),components=3)
prog['tex']=0;prog['depthMap']=1
post=ctx.program(vertex_shader="""#version 330
out vec2 uv;void main(){uv=vec2((gl_VertexID<<1)&2,gl_VertexID&2);gl_Position=vec4(uv*2.-1.,0.,1.);}
""",fragment_shader="""#version 330
uniform sampler2D view;
in vec2 uv;out vec4 frag;
void main(){
 vec3 c=textureLod(view,uv,0.).rgb;
 float f=smoothstep(.29,.55,abs(uv.y-.52));
 vec3 halo=textureLod(view,uv,3.6).rgb;
 c=mix(c,textureLod(view,uv,2.).rgb,.8*f)+.52*max(halo-.68,vec3(0));
 c+=.43*max(textureLod(view,uv,5.).rgb-.61,vec3(0));
 c=min(c,vec3(.83))+.17*(1.-exp(-max(vec3(0),c-.83)*4.9));c=clamp((c-.28)*1.08+.29,0.,1.)*(1.-.62*dot(uv-.5,uv-.5));
 frag=vec4(c,1);
}""")
fullscreen=ctx.vertex_array(post,[])
def draw(vao,key,tint,mode):
 prog['kind']=mode;prog['textured']=int(bool(key));prog['tint']=tint
 texture(key);vao.render()
def place(x,y,z,w,h,key,rect=(0,0,1,1),tint=(1,1,1,1),pivot=(.5,.5),mode=4,angle=None):
 if angle is None:ac=(w,0,0);up=(0,h*.65,h*.759934)
 else:ac=(w*math.cos(angle),w*math.sin(angle),0);up=(-h*math.sin(angle),h*math.cos(angle),0)
 prog['base']=tuple(p-u*pivot[0]-v*pivot[1] for p,u,v in zip((x,y,z),ac,up))
 prog['across']=ac;prog['up']=up;prog['crop']=rect
 draw(quad,key,tint,mode)
def cell(k,nx,ny):
 j=max(0,min(int(k*nx*ny),nx*ny-1));return j%nx/nx,1-(1+j//nx)/ny,1/nx,1/ny
def render(frame):
 which,step,t,actors,signals=frame
 prog['tick']=t
 light=(0,0,2,0)
 for typ,x,y,dx,dy,k,n in signals:
  if typ=='Arc':light=(x+1.37*dx,y+1.37*dy,1,.77*math.sin(math.pi*k))
  if typ=='Flame':light=(x,y,1.3,1.38*max(0,1-k*1.76))
 prog['flame']=light
 for passnum,target in [(1,shadow),(0,main)]:
  target.use();target.clear(.19,.24,.47,1,depth=1)
  ctx.enable_only(gl.DEPTH_TEST);prog['lightPass']=passnum
  if not passnum:smap.use(1)
  else:world.use(1)
  for v,key,tint,mode in ground:draw(v,key,tint,mode)
  for name,j,x,y,z,flip,alpha,flash,life in actors:
   l,b,w,h,a,d,scale=cels[name,j]
   scale={'Kitsune':1.28,'Gilded':1.73,'Bloom':1.34}.get(name,1.72)/scale
   texture(name);tw,th=textures[name].size
   place(x,y,z,(-1 if flip else 1)*w*scale,h*scale,name,(l/tw,b/th,w/tw,h/th),(1.74,1.16,.87,alpha) if flash>0 else (1,1,1,alpha),(a,d),3)
 main.depth_mask=False
 ctx.enable(gl.BLEND);ctx.blend_func=gl.SRC_ALPHA,gl.ONE_MINUS_SRC_ALPHA
 for name,j,x,y,z,flip,alpha,flash,life in actors:
  place(x,y,min(z+.04,.155),1.41,.78,None,tint=(.02,.01,.08,.79*alpha),mode=5,angle=0)
 for x,y in [(-3.28,-1.03),(2.08,2.45),(5.4,3.31),(-5.09,-3.26),(2.42,7.08),(5.15,7.11)]:
  place(x,y,1.21,.55,.96,'ignite',cell((t*1.5+x)%1,4,4),(1.85,1.23,1,1),(.5,.17))
  place(x,y-.1,1.45,1.74,1.74,None,tint=(1.85,.53,.06,.35),mode=5)
 for typ,x,y,dx,dy,k,n in signals:
  if typ in ('Cut','Arc','Bite'):
   hot=typ=='Arc';r=3.1 if hot else 1.62
   place(x,y,.61,r*1.66,r*2.49,'arc' if hot else 'cut',cell(k,6 if hot else 4,4),(1.35,1.07,1.04,1),(.34/1.66,.5),angle=math.atan2(dy,dx))
  if typ=='Flame':place(x,y,.17,4.27,5.1,'eruption',cell(k,8,4),(1.52,1.19,1,1),(.5,.17))
  if typ=='Ignite':place(x+(.59 if k>.68 else -.38),y,1.37 if k<.68 else .87,.51,.84,'ignite',cell(k,4,4),(1.97,1.4,1,k),(.5,.17))
  if typ=='Mark':place(x,y,.19,3.94,3.94,'sigil',cell(k*2,4,4),(1.84,1.4,1,min(1,(1-k)*2)),angle=k*2)
  if typ=='Impact' and k<.36:place(x,y-.39,.83,1.38,1.38,'impact',cell(k/.36,4,3),(2,1.6,1,1))
  if typ=='Bolt':place(x+k*dx,y+k*dy,.66+.5*math.sin(math.pi*k),.48,.64,'ignite',cell(k,4,4),(1.2,.46,1.8,1))
 main.depth_mask=True
 ctx.enable_only(0);world.build_mipmaps();world.use(0);final.use()
 fullscreen.render(vertices=3)
 return final.read(components=3,alignment=1)
single=len(sys.argv)==4
pipe=subprocess.Popen(['ffmpeg','-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{H}','-r','60','-i','-','-vf',"vflip,drawtext=text='V6   /   ASSET STUDY    ·    OpenGL    ·    NOT UNITY':fontcolor=white:fontsize=18:x=26:y=24:box=1:boxcolor=black@0.60:boxborderw=9"]+(['-frames:v','1'] if single else ['-c:v','libx264','-threads','2','-preset','veryfast','-crf','17','-pix_fmt','yuv420p','-movflags','+faststart'])+[sys.argv[2]],stdin=subprocess.PIPE)
for i,f in enumerate([frames[int(sys.argv[3])]] if single else frames):
 if i%72==0:print(i,ctx.info['GL_RENDERER'],flush=True)
 pipe.stdin.write(render(f))
pipe.stdin.close()
sys.exit(pipe.wait())
