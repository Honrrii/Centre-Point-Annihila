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
part('Shell',(0,0,0))
for x,w in [(-2.59,.82),(1.09,3.82)]:box((x,.1,1.85),(w,.2,3.7),cream)
box((-1.5,.1,3.21),(1.36,.2,.98),cream)
for i in range(12):
 a=i*pi/12;b=(i+1)*pi/12
 poly([(-1.5+.68*cos(u),2.04+.68*sin(u)) for u in (a,b)]+[(-1.5+.68*cos(u),2.73) for u in (b,a)],.1,.2,cream)
for x in [-2.9,2.9]:box((x,2.75,1.89),(.2,5.5,3.7),cream)
box((0,5.4,1.85),(6,.2,3.7),cream)
def height(x):return 6.73-1.35*abs(x)+.11*x*x
for y in [.1,5.4]:
 for i in range(12):
  x=-3+i*.5;poly([(x,3.66),(x+.5,3.66),(x+.5,height(x+.5)),(x,height(x))],y,.2,cream)
part('StoneFooting',(0,0,0))
for j in range(3):
 for x,w,n in [(-2.59,.82,2),(1.09,3.82,6)]:
  for i in range(n):box((x-w/2+(i+.5)*w/n,-.04,.16+j*.32),(w/n-.014,.18+R.random()*.06,.31),pick(stones))
 for x in [-3,3]:
  for i in range(9):box((x,.305+i*.61,.16+j*.32),(.24,.59,.31),pick(stones))
 for i in range(10):box((-2.7+.6*i,5.52,.16+j*.32),(.59,.21,.31),pick(stones))
for i in range(3):box((-1.5,-.3-i*.32,.06+.12*(2-i)),(1.95+.13*i,.52,.12+.24*(2-i)),pick(stones))
for i in range(15):box((-2.8+.4*i,2.75,.26),(.397,5.5,.2),oak)
part('TimberFrame',(0,0,0))
for y in [-.09,5.58]:
 for x in [-2.94,-.38,2.94]:box((x,y,1.83),(.21,.21,3.66),oak)
 for z in [3.13,3.63]:box((0,y,z),(6.27,.24,.2),oak)
 for side in [-1,1]:
  box((side*.94,y,4.28),(.16,.21,2.18),oak)
  beam((side*2.67,y,3.2),(side*.95,y,5.12),.16,oak)
  beam((side*.92,y,4.96),(0,y,6.4),.14,oak)
  for x in [.94,2.94]:ball((side*x,y-.14,3.15),.068,light)
 box((0,y,5.96),(.19,.22,1.4),oak)
for x in [-3.04,3.04]:
 for y in [1.8,3.75]:box((x,y,1.85),(.18,.18,3.7),oak)
 box((x,2.75,3.15),(.18,5.6,.18),oak)
part('StoneArch',(-1.5,0,.36))
for side in [-1,1]:
 for j in range(5):box((-1.5+side*.82,-.11,.528+.336*j),(.285,.36,.325),pick(stones))
for i in range(11):
 a=i*pi/11+.006;b=(i+1)*pi/11-.006
 poly([(-1.5+r*cos(t),2.04+r*sin(t)) for r,t in [(.68,a),(.98,a),(.98,b),(.68,b)]],-.11,.38,pick(stones))
part('Door',(-2.15,0,.36))
arch(-1.5,0,.38,.65,1.66,.125,red)
for i in range(8):
 x=-1.5+(i-3.5)*.16;h=1.65+sqrt(.65**2-(abs(x+1.5)+.068)**2)
 box((x,-.072,.38+h/2),(.151,.036,h),pick([red,'a93821','c24328']))
for z in [.6,1.94]:
 box((-1.77,-.106,z),(.86,.055,.108),iron)
 for x in [-2.09,-1.78,-1.43]:ball((x,-.145,z),.031,gold)
ball((-1.04,-.14,1.38),.073,gold);ring((-1.04,-.18,1.28),.108,.023,gold)
# Fish crest and wave inlay
ring((-1.5,-.113,1.43),.274,.016,gold,n=36)
rod((-1.5,-.089,1.43),(-1.5,-.115,1.43),.263,'135260',36)
poly([(-1.65,1.45),(-1.56,1.39),(-1.46,1.38),(-1.35,1.45),(-1.43,1.52),(-1.54,1.53)],-.126,.018,gold)
poly([(-1.69,1.38),(-1.61,1.45),(-1.69,1.53)],-.126,.018,gold)
ball((-1.42,-.14,1.465),.016,iron)
for j in range(16):
 def wave(k):return (-1.66+.02*k,-.13,1.30+.018*sin(k*.63))
 rod(wave(j),wave(j+1),.009,gold)
for j in [-1,0,1]:ball((-1.5+.062*j,-.13,1.613-.025*abs(j)),.014,gold)
def window(name,x,y,z,w,h):
 part(name,(x,y,z));r=w/2
 arch(x,y-.06,z,r+.1,h,.15,dark);arch(x,y-.16,z+.07,r,h-.07,.063,glass)
 for j in [-1,0,1]:
  u=j*r*.62;l=h+sqrt(r*r-u*u)
  box((x+u,y-.207,z+l/2),(.055,.055,l),oak)
 for side in [-1,1]:
  for i in range(-5,6):
   pts=[]
   for k in range(41):
    u=-r+2*r*k/40;v=i*.59+side*u*1.48
    if .07<v<h+sqrt(max(0,r*r-u*u)):pts.append((x+u,y-.21,z+v))
   if len(pts)>1:rod(pts[0],pts[-1],.014,dark,5)
 box((x,y-.18,z),(w+.37,.45,.13),light)
window('WindowBroad',1.16,0,1.23,1.64,.79)
window('WindowLoft',0,0,3.83,1.31,.84)
def flowers(name,x,y,z,w):
 part(name,(x,y,z));box((x,y,z),(w,.35,.27),oak)
 for i in range(32):
  u=x+R.uniform(-.47,.47)*w;v=y+R.uniform(-.19,.12);h=z+R.uniform(.16,.43)
  ball((u,v,z+.19),(.146,.128,.18),pick(['4d802d','779633','31552d']))
  if i%2:continue
  for j in range(5):ball((u+.063*cos(j*tau/5),v-.1,h+.063*sin(j*tau/5)),.056,['ff4736','fff1cc','ee7693'][i%3])
  ball((u,v-.142,h),.037,gold)
flowers('Planter',1.16,-.36,1.13,1.94);flowers('LoftFlowers',0,-.33,3.73,1.51)
def roof(name,f,start,end,ya,yb,rows,cols):
 part(name,(f(start),ya,start))
 dx=(end-start)/rows
 for side in [-1,1]:
  def pt(u,v,t):return (side*u,v,f(u)+t)
  for i in range(rows):
   a=start+i*dx;b=a+dx
   poly([(side*u,f(u)+t) for u,t in [(a,-.16),(b,-.16),(b,0),(a,0)]],(ya+yb)/2,yb-ya,oak)
   for y in (ya,yb):rod(pt(a,y,0),pt(b,y,0),.14,light,8)
   w=(yb-ya)/cols
   for j in range(cols+i%2):
    l=max(ya,ya+(j-.5*(i%2))*w)+.006;h=min(yb,ya+(j+1-.5*(i%2))*w)-.006
    outline=[(a,l),(a,h),(b,h)]+[(b+.09*sin(k*pi/6),(l+h)/2+(h-l)*.5*cos(k*pi/6)) for k in range(1,7)]
    loft(*[[pt(u,v,.04+.077*(u-a)/dx+t) for u,v in outline] for t in (-.055,0)],pick(tiles))
  rod(pt(end,ya-.08,0),pt(end,yb+.08,0),.14,oak)
 rod(pt(0,ya-.18,.1),pt(0,yb+.18,.1),.17,light)
roof('SweptRoof',height,0,3.53,-.64,6.12,12,16)
orig['SweptRoof']=V((0,0,6.73))
part('Chimney',(-1.72,3.86,4))
for j in range(10):
 for i in [-1,1]:box((-1.72+i*.229,3.86,4.12+.26*j),(.448,.82,.251),pick(stones))
box((-1.72,3.86,6.62),(1.12,1.03,.21),stones[0])
for x in [-1.95,-1.49]:
 rod((x,3.86,6.72),(x,3.86,7.12),.18,red,12,.15);rod((x,3.86,7.1),(x,3.86,7.19),.2,light,12)
part('Porch',(3,0,0))
for i in range(10):box((3.15+i*.3,2.24,.14),(.293,4.6,.28),pick(stones))
for y in [.05,2.3,4.4]:
 box((5.7,y,1.46),(.22,.22,2.76),oak);box((5.7,y,.48),(.37,.37,.48),stones[2])
 beam((5.7,y,1.82),(4.84,y,2.91),.16,oak)
for x in [3.15,5.7]:box((x,2.26,2.67),( .22,4.94,.21),oak)
for y in [.05,2.3,4.4]:beam((3,y,3.44),(6,y,2.8),.18,oak)
for i in range(9):
 for j in range(12):
  x=3.14+i*.34
  box((x,-.2+.43*j,3.54-.184*(x-3)),(.37,.422,.105),pick(tiles),Matrix.Rotation(.19,3,'Y'))
for y in [-.43,4.77]:beam((3,y,3.5),(6.11,y,2.92),.19,light)
part('Workbench',(4.44,.5,.28))
for x in [3.55,5.33]:
 for y in [.22,.8]:box((x,y,.73),(.12,.12,.9),oak)
for i in range(4):box((4.44,.14+i*.22,1.19),(2.14,.21,.115),light)
part('FishingNet',(4.54,.24,2.78))
def net(i,j):
 t=i/12;return (3.52+2.01*t,.31-.15*sin(pi*t),2.8-.46*sin(pi*t)-j*.123)
for i in range(13):
 for j in range(8):
  for d in (-1,1):
   if 0<=i+d<=12 and (i+j)%2==0:rod(net(i,j),net(i+d,j+1),.012,rope,5)
 if i<12:rod(net(i,0),net(i+1,0),.026,rope,6)
 if i in [2,9,11]:ball(net(i,1),.093,'d7381d')
part('Creel',(5.07,-.25,.01))
for j in range(7):ring((5.07,-.25,.06+j*.1),.324-.11*(j/6)**3,.024,rope,True,12)
for i in range(12):
 t=i*pi/6;rod((5.07+.33*cos(t),-.25+.33*sin(t),.04),(5.07+.22*cos(t),-.25+.22*sin(t),.67),.024,light)
part('Oar',(3.24,-.51,0));beam((3.24,-.51,.04),(3.68,-.29,1.84),.07,light)
beam((3.24,-.51,.04),(3.37,-.445,.56),.238,red,.08)
part('Coil',(3.91,.27,1.27))
for i in range(4):ring((3.91,.27,1.29+i*.054),.245,.034,rope,True)
part('Lantern',(-2.67,0,2.3));box((-2.67,-.32,2.41),(.08,.65,.08),iron)
rod((-2.67,-.56,1.78),(-2.67,-.56,2.19),.175,'ffda71',6)
for z in [1.76,2.19]:rod((-2.67,-.56,z),(-2.67,-.56,z+.08),.2,iron,6)
rod((-2.67,-.56,2.27),(-2.67,-.56,2.42),.21,gold,6,.04)
for i in range(6):
 x=-2.67+.175*cos(i*pi/3);y=-.56+.175*sin(i*pi/3);rod((x,y,1.79),(x,y,2.2),.018,iron)
part('FishSign',(0,-.18,5.45))
for k in [-1,1]:
 ball((.37*k,-.26,5.47),(.235,.058,.1),gold)
 poly([(.54*k,5.47),(.74*k,5.6),(.74*k,5.34)],-.26,.055,gold)
 ball((.23*k,-.32,5.5),.027,iron)
part('Jetty',(6,.64,0))
for i in range(18):box((6.15+.3*i,1.64,.159),(.288,2,.17),pick([oak,light,'a96438']))
for x in [6.3,8.6,11.05]:
 for y in [.71,2.57]:
  rod((x,y,-1),(x,y,.9),.125,oak,10)
  for i in range(3):ring((x,y,.61+i*.06),.131,.032,rope,True,8)
  beam((x-.29,y,-.02),(x+.29,y,-.02),.14,dark)
for y in [1,2.28]:box((8.7,y,.0),(5.42,.18,.17),dark)
# mesh construction
part('Dormer',(2.67,1.82,4))
def endcap(points,x,t,c):
 loft(*[[(X,y,z) for y,z in points] for X in (x-t/2,x+t/2)],c)
endcap([(1,4.04),(2.64,4.04),(2.64,4.95),(1.82,5.82),(1,4.95)],2.62,.19,cream)
for k in [-1,1]:
 y=1.82+k*.79
 box((2.05,y,4.52),(1.31,.12,.93),oak)
 box((2.75,y,4.52),(.14,.14,.95),light)
 beam((2.93,1.82,5.88),(2.93,1.82+k*1.04,4.81),.15,light)
 for j in range(5):
  for i in range(6):
   box((1.06+.334*i,1.82+k*(j+.5)*.21,5.86-(j+.5)*.21),(.333,.315,.1),pick(tiles),Matrix.Rotation(-k*.8,3,'X'))
rod((.89,1.82,5.91),(3.06,1.82,5.91),.093,oak)
box((2.75,1.82,4.15),(.32,1.73,.14),light)
for r,x,c in [(.6,2.74,dark),(.51,2.8,glass)]:
 endcap([(1.82-r,4.18),(1.82+r,4.18)]+[(1.82+r*cos(i*pi/12),4.66+r*sin(i*pi/12)) for i in range(13)],x,.062,c)
for y in [1.58,2.06]:box((2.85,y,4.62),(.062,.054,1),oak)
box((2.85,1.82,4.64),(.061,1.06,.06),oak)
part('PorchTrim',(3,0,0))
for y in [.05,2.3,4.4]:beam((3.24,y,3.41),(6.09,y,2.85),.15,oak)
for i in range(9):
 x=3.19+i*.34
 box((x,-.431,3.46-.19*(x-3)),(.35,.1,.135),light,Matrix.Rotation(.19,3,'Y'))
for i in range(3):
 x=4.29+i*.11
 box((x,.26,1.26),(.109,.72,.026),cream if i!=1 else red)
 box((x,.009,1.105),(.109,.024,.31),cream if i!=1 else red)
import bmesh,json
for file in ('details','maps'):
 exec(compile(open('Source/'+file+'.py').read(),file,'exec'))
objs=[];manifest={}
for name,(v,f,colors) in parts.items():
 print(name,len(v),len(f),flush=True);assert all(0<=k<len(v) for face in f for k in face)
 m=bpy.data.meshes.new(name);m.from_pydata([V(p)-orig[name] for p in v],[],f);m.update()
 obj=bpy.data.objects.new(name,m);s.collection.objects.link(obj);obj.location=orig[name];objs.append(obj)
 shade(m,colors)
 bm=bmesh.new();bm.from_mesh(m);bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:]);bm.to_mesh(m);bm.free()
 if name not in ['SweptRoof','Planter','LoftFlowers','Coil','Creel','FishingNet','Lantern','FishSign','Jetty','Shore','Wildflowers','Vines','Joinery','Barrel','PorchGear','Skiff','Gables']:
  mod=obj.modifiers.new('Edge highlights','BEVEL');mod.width=.013;mod.segments=1;mod.limit_method='ANGLE';mod.angle_limit=1.04
 obj.asset_mark()
 manifest[name]=[round(q,4) for q in (obj.location.x,obj.location.z,-obj.location.y)]
json.dump(manifest,open('Source/placements.json','w'),indent=2)
def export(path):
 bpy.ops.export_scene.gltf(filepath=os.path.abspath(path+'.glb'),export_format='GLB',use_selection=True,export_apply=True,export_vertex_color="ACTIVE",export_tangents=True,export_yup=True,export_cameras=False,export_animations=False)
for obj in objs:obj.modifiers.new("Export triangles","TRIANGULATE")
for o in objs:o.select_set(True)
export('Standalone/Cottage')
bpy.ops.object.select_all(action='DESELECT')
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('Source/FishermansCottage.blend'))
