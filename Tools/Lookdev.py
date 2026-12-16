"""Blender-only material & framing study of the Unity mesh, not a game capture.
blender -b -t 4 -P Tools/Lookdev.py
"""
import bpy as b,struct,math,pathlib,csv
from mathutils import Vector
b.ops.wm.read_factory_settings(use_empty=True)
root=pathlib.Path(__file__).resolve().parents[1];art=root/'Assets/Art';res=root/'Assets/Resources'
s=b.context.scene
s.render.engine='CYCLES';s.cycles.samples=48;s.cycles.use_denoising=False;s.cycles.max_bounces=3;s.cycles.transparent_max_bounces=16
s.render.resolution_x=1600;s.render.resolution_y=900;s.render.resolution_percentage=100
s.view_settings.view_transform='AgX';s.view_settings.look='AgX - Medium High Contrast'
s.world=b.data.worlds.new('Twilight')
s.world.use_nodes=True
bg=s.world.node_tree.nodes.get('Background');bg.inputs[0].default_value=(.18,.23,.52,1);bg.inputs[1].default_value=.67
colors={'Moss':(.06,.19,.094),'Grass':(.11,.29,.09),'Water':(.014,.22,.34),'Bronze':(.12,.046,.02),'Trim':(.68,.31,.058),'Bark':(.125,.064,.095),'Vine':(.032,.14,.082),'Ember':(1,.26,.018)}
def material(name,image=None,cutout=False,emission=0,pixel=False):
 m=b.data.materials.new(name);m.use_nodes=True;n=m.node_tree.nodes;link=m.node_tree.links.new
 bs=n.get('Principled BSDF')
 bs.inputs['Roughness'].default_value=.22 if name=='Water' else .87
 if name=='Trim':bs.inputs['Metallic'].default_value=.57
 bs.inputs['Base Color'].default_value=(*colors.get(name,(.58,.55,.53)),1)
 if image:
  im=n.new('ShaderNodeTexImage');im.image=b.data.images.load(str(art/(image+'.png')),check_existing=True)
  if pixel:
   im.interpolation='Closest'
   tc=n.new('ShaderNodeTexCoord');snap=n.new('ShaderNodeVectorMath');snap.operation='SNAP'
   snap.inputs[1].default_value=(1/388,1/388,1)
   link(tc.outputs['UV'],snap.inputs[0]);link(snap.outputs[0],im.inputs[0])
  link(im.outputs[0],bs.inputs['Base Color'])
  if cutout:
   compare=n.new('ShaderNodeMath');compare.operation='GREATER_THAN';compare.inputs[1].default_value=.37
   link(im.outputs[1],compare.inputs[0]);link(compare.outputs[0],bs.inputs['Alpha'])
  if emission:link(im.outputs[0],bs.inputs['Emission Color'])
 else:bs.inputs['Emission Color'].default_value=(*colors.get(name,(1,.3,.05)),1)
 bs.inputs['Emission Strength'].default_value=emission
 return m
def mesh(name,verts,tris,mat):
 data=b.data.meshes.new(name)
 data.from_pydata([p[:3] for p in verts],[],tris);data.update()
 layer=data.uv_layers.new()
 for loop in data.loops:layer.data[loop.index].uv=verts[loop.vertex_index][3:]
 obj=b.data.objects.new(name,data);s.collection.objects.link(obj);data.materials.append(mat)
 return obj
with (res/'Hollow.bytes').open('rb') as f:
 def read(fmt):return struct.unpack(fmt,f.read(struct.calcsize(fmt)))
 count,obs=read('<ii');f.read(obs*12)
 for i in range(count):
  name,n,m=read('<16sii');name=name.rstrip(b'\0').decode()
  v=[read('<5f') for j in range(n)]
  t=[read('<3i') for j in range(m//3)]
  albedo={'Grove':'Grove','Petals':'Grove','Ground':'Meadow','Pillar':'Stone','Slate':'Stone','Rock':'Stone','Path':'Stone'}.get(name)
  mesh(name,v,t,material(name,albedo,name in ['Grove','Petals'],{'Petals':.72,'Grove':.22}.get(name,0)))
def light(name,p,kind,color,energy,size):
 lamp=b.data.lights.new(name,kind);lamp.energy=energy;lamp.color=color
 obj=b.data.objects.new(name,lamp);s.collection.objects.link(obj);obj.location=p
 if kind=='SUN':
  obj.rotation_euler=(math.radians(33),math.radians(-38),.2);lamp.angle=.14
 else:lamp.shadow_soft_size=size
light('Sky',(-9,2,12),'SUN',(1,.86,.71),2.4,1)
light('Veil',(1,3,3),'POINT',(.3,.55,1),165,1.2)
light('Wisp',(-3,0,2),'POINT',(.43,.37,1.),95,.62)
light('Gate',(3.82,8,2),'POINT',(.46,.39,1.),530,1.)
angle=math.asin(.65)
def card(img,uv,p,size,anchor,emission=.35,pixel=False):
 points=[]
 for i,j in [(0,0),(1,0),(1,1),(0,1)]:
  dx=(i-anchor[0])*size[0];dh=(j-anchor[1])*size[1]
  points.append((p[0]+dx,p[1]+dh*math.sin(angle),p[2]+dh*math.cos(angle),uv[0]+i*uv[2],uv[1]+j*uv[3]))
 mesh(img,points,[(0,1,2),(0,2,3)],material(img,img,True,emission,pixel))
for x,y,z in [(-3.28,-1.03,0),(2.08,2.45,0),(5.4,3.31,0),(2.42,7.08,.06),(5.15,7.11,.06),(-5.09,-3.26,0)]:
 light('Lantern',(x,y,1.44+z),'POINT',(1,.21,.037),235,.37)
 light('Amber',(x,y-.24,.66+z),'POINT',(1,.24,.04),63,.32)
 card('ignite',(.25,.25,.25,.25),(x,y,1.45+z),(.54,.87),(.5,.5),6.5)
for x,y in [(-4.22,1.02),(4.94,-.51),(-5.6,-2.87),(1.05,-4.57),(-1.45,3.3),(6.47,-2.1),(1.3,3.31)]:
 light('Fireflies',(x+.17,y-.25,.53),'POINT',(.08,.6,1),36,.21)
for row in csv.reader(open(res/'Cells.csv')):
 pos={'Southeast':(0,0,.1,1.72),'Kitsune':(-1.22,-.63,.07,1.28),'Gilded':(2.07,-.11,.05,1.73),'Bloom':(1.27,2.05,.85,1.34)}
 if row[0] not in pos or row[1]!='0':continue
 x,y,z,scale=pos[row[0]]
 l,bot,w,h,a,d,unit=map(float,row[2:])
 W,H=b.data.images.load(str(art/(row[0]+'.png')),check_existing=True).size
 card(row[0],(l/W,bot/H,w/W,h/H),(x,y,z),(w*scale/unit,h*scale/unit),(a,d),.61,True)
cam=b.data.cameras.new('Ortho');cam.type='ORTHO';cam.ortho_scale=16.8;cam.dof.use_dof=True;cam.dof.focus_distance=23.9;cam.dof.aperture_fstop=1.7
o=b.data.objects.new('Camera',cam);s.collection.objects.link(o);s.camera=o
o.location=(0,-math.cos(angle)*24,math.sin(angle)*24+.24)
o.rotation_euler=(math.pi/2-angle,0,0)
s.use_nodes=True
nt=s.node_tree;nt.nodes.clear()
source=nt.nodes.new('CompositorNodeRLayers');glare=nt.nodes.new('CompositorNodeGlare');glare.glare_type='FOG_GLOW';glare.threshold=1.22;glare.size=7
sink=nt.nodes.new('CompositorNodeComposite')
nt.links.new(source.outputs[0],glare.inputs[0]);nt.links.new(glare.outputs[0],sink.inputs[0])
s.render.filepath=str(root/'Validation'/'Blender-Study.png')
b.ops.render.render(write_still=True)
