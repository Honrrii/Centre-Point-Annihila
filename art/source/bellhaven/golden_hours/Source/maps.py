atlas=mat('fefefe');atlas.name='Harbor painted surfaces'
nt=atlas.node_tree
def node(s,x,y):
 n=nt.nodes.new('ShaderNode'+s);n.location=(x,y);return n
def texture(key,y):
 n=node('TexImage',-1030,y)
 n.image=bpy.data.images.load(os.path.abspath('Textures/'+key+'.png'))
 if key!='Pigment':n.image.colorspace_settings.name='Non-Color'
 n.image.pack()
 return n.outputs[0]
bs=nt.nodes.get('Principled BSDF')
v=node('VertexColor',-730,570);v.layer_name='Tint'
mix=node('MixRGB',-442,346);mix.blend_type='MULTIPLY';mix.inputs[0].default_value=1
nt.links.new(v.outputs[0],mix.inputs[1]);nt.links.new(texture('Pigment',350),mix.inputs[2]);nt.links.new(mix.outputs[0],bs.inputs['Base Color'])
norm=node('NormalMap',-455,-320);norm.inputs[0].default_value=.74
nt.links.new(texture('Relief',-360),norm.inputs['Color']);nt.links.new(norm.outputs[0],bs.inputs['Normal'])
nt.links.new(texture('Roughness',-10),bs.inputs['Roughness'])
for c in [gold,iron]:
 p=mat(c).node_tree.nodes.get('Principled BSDF');p.inputs['Metallic'].default_value=.68;p.inputs['Roughness'].default_value=.34
def shade(m,colors):
 uv=m.uv_layers.new(name='Harbor')
 tint=m.color_attributes.new(name='Tint',type='BYTE_COLOR',domain='CORNER')
 m.color_attributes.active_color=tint
 uv=m.uv_layers["Harbor"];tint=m.color_attributes["Tint"]
 for h in (glass,'ffda71',gold,iron):m.materials.append(mat(h))
 m.materials.append(atlas)
 special=[glass,'ffda71',gold,iron]
 for face,c in zip(m.polygons,colors):
  specialface=c in special
  face.material_index=special.index(c) if specialface else 4
  n=face.normal;ps=[m.vertices[i].co for i in face.vertices]
  u=max((p-ps[i-1] for i,p in enumerate(ps)),key=lambda a:a.length_squared).normalized()
  w=n.cross(u)
  a=[p.dot(u) for p in ps];b=[p.dot(w) for p in ps];l=min(a);r=min(b)
  dx=max(a)-l;dy=max(b)-r
  kind=1 if c in stones else 2 if c in tiles else 0 if c in [oak,dark,light,red,'a93821','c24328','a96438'] else 3
  sx=min(.46/max(.01,dx),.21 if kind!=2 else .74);sy=min(.46/max(.01,dy),.43 if kind!=2 else .68)
  offx=(kind%2)*.5+.02+R.random()*(.46-sx*dx)
  offy=(1-kind//2)*.5+.02+R.random()*(.46-sy*dy)
  factor=1.16*R.uniform(.945,1.055)
  col=[min(1,int(c[i:i+2],16)/255*factor) for i in (0,2,4)]+[1]
  for j,k in enumerate(face.loop_indices):
   uv.data[k].uv=(offx+(a[j]-l)*sx,offy+(b[j]-r)*sy)
   tint.data[k].color_srgb=[1]*4 if specialface else col
