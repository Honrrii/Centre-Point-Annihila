exec(open('Source/build.py').read().split("part('Shell'")[0])
import bmesh
R.seed(603)
u=R.uniform
def polar(a,r,z):return V((cos(a)*r,sin(a)*r,z))
def leaf(p,a,r,h,c):
 v=polar(a,r,h);w=polar(a+pi/2,r*.33,.01)
 geo([p,p+v*.45+w,p+v,p+v*.45-w,p+v*.5+V((0,0,.029))],[(i,(i+1)%4,4) for i in range(4)],c)
for typ,palette in enumerate(['b3481d eb7522 ffad25 ffd752','798432 a2b83e e9c339 f9df62','813428 b74322 e75c27 ff922d']):
 part(['HoneyOak','RiverBirch','EmberMaple'][typ],(0,0,0))
 colors=palette.split();bark=['75422b','ede0c4','603731'][typ];r=[.4,.19,.31][typ]
 for j in range(7):
  a=j*.898;rod((0,0,.47),polar(a,r*2.9,.025),r*.6,bark,6,.04)
 p=V((0,0,0))
 for j in range(9):
  q=V((.18*sin(j*.62),.13*sin(j*.8),.65*(j+1)))
  rod(p,q,r*(1-j*.09),bark,9,r*(.92-j*.09))
  if typ==1:rod(p,p.lerp(q,.095),r*(1.03-j*.09),'675845',8)
  if j>=3:
   for k in range(2):
    a=j*2.4+k*pi;span=(2.52-.23*(j-3))*([1,.59,.89][typ])
    end=p+polar(a,span,u(1.26,1.78));m=p.lerp(end,.53)+polar(a+1.57,.24,-.21)
    rod(p,m,.13,bark,7,.09);rod(m,end,.094,bark,6,.04)
    for n in [-1,0,1]:
     tip=end+polar(a+n*1.83,.66,u(-.2,.55))
     rod(m,tip,.064,bark,5,.014)
     radius=u(.74,1.14)*[1,.7,.88][typ]
     ball(tip,(radius,radius*.92,radius*.64),colors[R.choice([0,1,1,2]) if n else 2])
     for i in range(35):
      t=i*2.4;h=u(-.74,.96)
      leaf(tip+polar(t,radius*.79*sqrt(1-h*h),radius*.54*h),t,u(.22,.51),h*.26+.03,colors[R.choice([1,2,2,3]) if h>0 else R.choice([0,1,2])])
  p=q
part('Sedge',(0,0,0))
for j in range(10):
 a=j*2.4;leaf(polar(a,.08,0),a,u(.06,.21),u(.12,.38),pick('626e29 a3af39 839f38 c8c456'.split()))
part('Chimecup',(0,0,0))
for j in range(5):
 a=j*2.4;p=polar(a,.17,u(.3,.63));rod((0,0,0),p,.013,'527437',4)
 leaf(p*.26,a,.18,.17,'8caf3b')
 rod(p,p+V((0,0,-.116)),.029,'ad66c2',7,.087)
 rod(p+V((0,0,-.113)),p+V((0,0,-.133)),.089,'f5c25a',7)
 ball(p+V((0,0,-.153)),.034,'ffe191')
part('Rush',(0,0,0))
for j in range(8):
 a=j*2.4;p=polar(a,.2,u(.7,1.3));rod(p*.12,p,.017,'89a141',4);rod(p,p*1.2,.042,'934224',6)
 leaf(p*.2,a,.24,.75,'adb74a')
part('Bank',(0,0,0))
for j in range(6):
 a=j*2.4;p=polar(a,u(.15,.7),-.16);h=u(.26,.52)
 ball(p,(.63,.51,h),pick('8a7566 b7a489 a1957a'.split()))
 ball(p+V((0,0,h*.69)),(.49,.39,h*.39),'889242')
part('Litter',(0,0,0))
for j in range(6):leaf(polar(j*2.4,u(.01,.45),.006),j,.14,.008,pick('f6b137 d45221 e88721'.split()))
part('Summit',(0,0,0))
for j in range(4):
 p=polar(j*2.4,j*.25,0);q=p+polar(j,.24,u(.55,1.13))
 rod(p,q,.72,'75899c',8,.135);rod(q,q+(q-p)*.19,.142,'f0f5ff',8,.014)
part('Skiff',(8.57,-.36,-.43))
exec('def hull'+open('Source/details.py').read().split('def hull')[1].split("part('Gables'")[0])
mat1=mat('ffffff');nt=mat1.node_tree
vc=nt.nodes.new('ShaderNodeVertexColor');vc.layer_name='Tint';nt.links.new(vc.outputs[0],nt.nodes.get('Principled BSDF').inputs['Base Color'])
mat1.use_backface_culling=False
for name,(v,f,colors) in parts.items():
 mesh=bpy.data.meshes.new(name);mesh.from_pydata([V(pt)-orig[name] for pt in v],[],f);mesh.update()
 mesh.materials.append(mat1);t=mesh.color_attributes.new(name='Tint',type='BYTE_COLOR',domain='CORNER');mesh.color_attributes.active_color=t
 for face,c in zip(mesh.polygons,colors):
  rgb=[int(c[i:i+2],16)/255 for i in (0,2,4)]+[1]
  for l in face.loop_indices:t.data[l].color_srgb=rgb
 bm=bmesh.new();bm.from_mesh(mesh);bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:]);bm.to_mesh(mesh);bm.free()
 o=bpy.data.objects.new(name,mesh);s.collection.objects.link(o)
bpy.ops.export_scene.gltf(filepath=os.path.abspath('game/assets/bellhaven/grove.glb'),export_vertex_color='ACTIVE',export_animations=False)
