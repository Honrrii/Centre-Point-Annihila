import bpy,math,random,os
from math import *
from mathutils import Vector as V,Matrix
R=random.Random(31)
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene
M={}
def mat(h):
 if h in M:return M[h]
 m=bpy.data.materials.new(h);m.use_nodes=True
 c=[(int(h[i:i+2],16)/255)**2.2 for i in (0,2,4)]+[1]
 m.diffuse_color=c;p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=c;p.inputs['Roughness'].default_value=.72
 if h in ('ffbc43','ffda71'):
  p.inputs['Emission Color'].default_value=c;p.inputs['Emission Strength'].default_value=1.55
 M[h]=m;return m
oak='854324';dark='48252a';light='ba6934';gold='edac45';iron='342b32';cream='f4daaa';red='b33324';glass='ffbc43';rope='d69953'
stones='d4b78e e3c69c b19984 f1d3a2 c7a783'.split()
tiles='146478 207f89 2b8d96 186e82 308a8c 1c7888'.split()
def pick(p):return R.choice(p)
parts={};orig={}
def part(name,o):
 global P
 P=parts.setdefault(name,[[],[],[]]);orig[name]=V(o)
def geo(v,f,c):
 a,b,d=P;k=len(a);a.extend(v);b.extend([tuple(k+j for j in x) for x in f]);d.extend([c]*len(f))
def loft(a,b,c):
 n=len(a);geo(a+b,[list(reversed(range(n))),list(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],c)
def poly(points,y,t,c):
 loft(*[[(x,Y,z) for x,z in points] for Y in (y+t/2,y-t/2)],c)
def box(p,d,c,q=None):
 p=V(p);a,b,h=[i/2 for i in d];loft(*[[p+(q@V((x,y,z)) if q else V((x,y,z))) for x,y in [(-a,-b),(a,-b),(a,b),(-a,b)]] for z in (-h,h)],c)
def beam(a,b,w,c,d=None):
 a,b=V(a),V(b);v=b-a;box((a+b)/2,(w,d or w,v.length),c,v.to_track_quat('Z','Y').to_matrix())
def rod(a,b,r,c,n=8,r2=None):
 a,b=V(a),V(b);q=(b-a).to_track_quat('Z','Y')
 loft(*[[p+q@V((cos(i*tau/n)*u,sin(i*tau/n)*u,0)) for i in range(n)] for p,u in [(a,r),(b,r2 or r)]],c)
def ball(p,r,c):
 x,y,z=p;a,b,h=(r,r,r) if type(r)!=tuple else r
 if max(a,b,h)<.19:
  geo([(x+a,y,z),(x,y+b,z),(x-a,y,z),(x,y-b,z),(x,y,z+h),(x,y,z-h)],[(i,(i+1)%4,4) for i in range(4)]+[((i+1)%4,i,5) for i in range(4)],c);return
 def loop(t):return [(x+a*cos(t)*cos(i*pi/4),y+b*cos(t)*sin(i*pi/4),z+h*sin(t)) for i in range(8)]
 v=sum([loop(t) for t in [-1.55,-.7,0,.7,1.55]],[])
 geo(v,[list(reversed(range(8))),list(range(32,40))]+[(j+i,j+(i+1)%8,j+(i+1)%8+8,j+i+8) for j in [0,8,16,24] for i in range(8)],c)
def ring(p,r,w,c,flat=False,n=16):
 x,y,z=p
 def pt(t):return (x+r*cos(t),y+(r*sin(t) if flat else 0),z+(0 if flat else r*sin(t)))
 for i in range(n):rod(pt(tau*i/n),pt(tau*(i+1)/n),w,c,6)
def arch(x,y,z,r,h,t,c):
 poly([(x-r,z),(x+r,z)]+[(x+r*cos(i*pi/16),z+h+r*sin(i*pi/16)) for i in range(17)],y,t,c)
out='game/assets/bellhaven/fish_stall/'
sun='ffb524';amber='ed7111'; sea='195b65'; linen='ffe19a';brass='e6993c'
part('counter',(0,0,0))
box((0,0,.46),(3.31,1.125,.91),dark)
for i in range(18):
 x=-1.615+i*.19
 box((x,-.567,.49),(.18,.05,.86),pick([oak,light,'a5512b','944021']))
for z in [.1,.86]:
 box((0,-.596,z),(3.4,.075,.088),dark)
 for x in [-1.52,-.7,0,.7,1.52]:ball((x,-.643,z),.026,gold)
for i in range(6):box((0,-.5+i*.2,.956),(3.4,.195,.087),light if i%2 else oak)
for x in [-1.6,1.6]:
 for y in [-.5,.5]:
  rod((x,y,0),(x,y,2.75+y*.22),.078,oak)
  for z in [1.02,2.2,2.28]:rod((x,y,z),(x,y,z+.054),.091,rope)
  beam((x,y,2.09),(x*.72,y,2.60+y*.22),.081,light)
for y in [-.5,.5]:box((0,y,2.60+y*.22),(3.75,.115,.134),oak)
# canvas strips with a hanging scalloped hem
part('awning',(0,0,0))
for j in range(12):
 x=-1.9+j*3.8/12;w=3.8/12
 def sheet(t,u):
  return (x+w*t,-1.2+2*u,2.58+.53*u-.145*sin(u*pi)+.058*sin(t*pi)+.11*((x+w*t)/1.9)**2)
 c=pick([sun,'ff9d12','ffc035']) if j not in [1,10] else 'ef661b'
 for i in range(4):
  for k in range(6):
   a=[sheet(t/4,u/6) for t,u in [(i,k),(i+1,k),(i+1,k+1),(i,k+1)]]
   loft([V(p)-V((0,0,.027)) for p in a],a,c)
  def hem(t,h):
   a,b,d=sheet(t,0);return (a,b,d-h*(.164+.101*sin(t*pi)))
  for a,b,m in [(0,.84,c),(.84,1,linen)]:
   v=[hem(t/4,h) for t,h in [(i,a),(i+1,a),(i+1,b),(i,b)]]
   loft(v,[V(p)+V((0,.033,0)) for p in v],m)
for x in [-1.77,1.77]:beam((x,-1.21,2.54),(x,.82,2.91),.067,oak)
part('catch',(0,0,0))
for x in [-.96,.99]:
 box((x,.01,1.012),(1.06,.86,.024),sea)
 for j in range(5):
  y=-.316+.16*j
  ball((x,y,1.09),(.238,.069,.081),pick(['70a3a8','b4d1cf','6992a3']))
  ball((x-.14,y-.05,1.14),.025,iron)
  poly([(x+.18,1.085),(x+.33,1.175),(x+.33,1.026)],y,.035,sea)
  rod((x-.1,y-.06,1.125),(x+.145,y-.053,1.122),.009,cream,5)
for x in [-1.38,-1.19,-1.03]:
 z=1.81+R.random()*.31
 rod((x,-.75,z),(x,-.75,2.7),.012,rope)
 ball((x,-.75,z),(.096,.096,.128),red)
 ring((x,-.75,z),.091,.011,linen,True,8)
poly([(-.45,.91),(.45,.91),(.34,.44),(0,.22),(-.34,.44)],-.666,.041,sea)
ball((-.045,-.702,.632),(.212,.034,.091),gold)
poly([(.079,.635),(.257,.746),(.257,.506)],-.709,.048,gold)
ball((-.16,-.738,.65),.018,dark)
part('tower',(0,2.5,0))
for sign in [-1,1]:
 x=sign*1.4
 box((x,2.5,2.9),(.3,.3,5.8),oak)
 for j in range(4):box((x,2.5,.113+.232*j),(.47-.024*j,.47-.024*j,.221),pick(stones))
 for z in [.92,3.43,5.47]:
  box((x,2.5,z),(.35,.35,.148),dark);ball((x,2.31,z),.056,gold)
 beam((x,2.5,4.81),(.57*sign,2.5,5.89),.178,light)
 poly([(x-.21,4.56),(x+.21,4.56),(x+.21,3.49),(x,3.72),(x-.21,3.49)],2.275,.05,red)
 poly([(x,4.39),(x+.11,4.14),(x,3.9),(x-.11,4.14)],2.239,.023,gold)
 for y in [1.91,3.09]:
  beam((0,y,6.87),(sign*1.94,y,5.73),.186,light)
  beam((x,2.5,5.22),(x,y,5.96),.125,oak)
 for j in range(6):
  for k in range(7):
   box((sign*(j+.51)*.318,1.94+k*.188,6.99-(j+.51)*.185),(.395,.185,.086),pick(tiles),Matrix.Rotation(sign*.55,3,'Y'))
box((0,2.5,5.9),(3.4,.35,.35),oak)
rod((0,1.76,7.02),(0,3.23,7.02),.102,light)
rod((0,2.5,6.92),(0,2.5,7.37),.053,brass)
ball((0,2.5,7.36),.132,gold)
part('bronze_bell',(0,2.5,5.7))
for (a,r),(b,r2) in zip([(5.7,.093),(5.56,.12),(5.47,.32),(5.33,.39),(4.83,.475),(4.65,.634)],[(5.56,.12),(5.47,.32),(5.33,.39),(4.83,.475),(4.65,.634),(4.59,.644)]):
 rod((0,2.5,a),(0,2.5,b),r,brass,32,r2)
for z,r in [(5.34,.398),(5.26,.414),(4.84,.48),(4.61,.645)]:rod((0,2.5,z),(0,2.5,z+.038),r+.02,gold,32)
rod((0,2.5,4.58),(0,2.5,4.59),.58,dark,24)
ball((0,2.5,4.52),.138,light)
for name,p,d in [('counter',(0,0,.5),(3.4,1.2,1)),('west',(-1.4,2.5,2.9),(.3,.3,5.8)),('east',(1.4,2.5,2.9),(.3,.3,5.8))]:
 part(name+'-convcolonly',(0,0,0));box(p,d,oak)
import bmesh
for name,(v,f,colors) in parts.items():
 m=bpy.data.meshes.new(name);m.from_pydata([V(p)-orig[name] for p in v],[],f);m.update()
 obj=bpy.data.objects.new(name,m);s.collection.objects.link(obj);obj.location=orig[name]
 bm=bmesh.new();bm.from_mesh(m);bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:]);bm.to_mesh(m);bm.free()
 attr=m.color_attributes.new(name='Pigment',type='BYTE_COLOR',domain='CORNER');m.color_attributes.active_color=attr
 for face,h in zip(m.polygons,colors):
  value=[int(h[i:i+2],16)/255 for i in (0,2,4)]+[1]
  for k in face.loop_indices:attr.data[k].color_srgb=value
 metal=name=='bronze_bell'
 material=mat('e3aa55' if metal else 'fffefe');nt=material.node_tree;p=nt.nodes.get('Principled BSDF')
 if not nt.nodes.get('Pigment'):
  col=nt.nodes.new('ShaderNodeVertexColor');col.name='Pigment';col.layer_name='Pigment';col.location=(-520,260)
  nt.links.new(col.outputs[0],p.inputs['Base Color']);p.inputs['Metallic'].default_value=.48 if metal else 0
  p.inputs['Roughness'].default_value=.34 if metal else .76
 m.materials.append(material)
 if name.endswith('convcolonly'):obj.hide_render=True
empty=bpy.data.objects.new('interact_tintinnel',None);s.collection.objects.link(empty);empty.location=(.2,-.25,1.12)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('art/source/bellhaven/fish_stall/fish_stall.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath(out+'fish_stall.glb'),export_vertex_color='ACTIVE',export_animations=False)
