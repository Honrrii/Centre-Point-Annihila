exec(open('Source/neighbors.py').read().split("exec(('mat1=")[0])
exec('mat1='+open('Source/grove.py').read().split('mat1=')[1].split('bpy.ops.export_scene')[0])
for n in list(bpy.data.objects):
 name=n.name
 for idx,person in enumerate(['Nell','Iva','Orren','Jo','Mina','Miso']):
  if name.startswith(person) or (idx==5 and name.startswith(('Paw','Minnow'))):
   a=[-.26,-.15,.11,.05,.29,-.26][idx]
   n.location=V(([-2.6,-1.3,0,1.33,2.55,.51][idx],[0,.1,.21,.19,0,-.72][idx],0))+Matrix.Rotation(a,3,'Z')@orig[name]
   n.rotation_euler.z=a
   if name=='Minnow':n.location+=V((-.13,-.51,.376))
   break
bpy.ops.mesh.primitive_plane_add(size=160,location=(0,0,-.003));bpy.context.object.data.materials.append(mat('c8a980'))
for i in range(30):
 bpy.ops.mesh.primitive_cube_add(size=1,location=(0,(i-10)*.45,-.026))
 o=bpy.context.object;o.scale=(15,.44,.05);o.data.materials.append(mat(pick(['b57d58','cc9166','a4694e'])))
s.world=bpy.data.worlds.new('Sky');s.world.use_nodes=True;s.world.node_tree.nodes['Background'].inputs[0].default_value=(.78,.86,1,1)
bpy.ops.object.light_add(type='SUN');l=bpy.context.object;l.rotation_euler=V((.46,.61,-1)).to_track_quat('-Z','Y').to_euler();l.data.energy=3.8;l.data.angle=.23;l.data.color=(1,.83,.67)
bpy.ops.object.camera_add(location=(0,-9,3));s.camera=c=bpy.context.object;c.data.lens=44
c.rotation_euler=(V((0,0,1.11))-c.location).to_track_quat('-Z','Y').to_euler()
s.render.engine="CYCLES";s.cycles.use_denoising=False;s.cycles.samples=20;s.render.resolution_x=1440;s.render.resolution_y=660;s.render.resolution_percentage=100;s.view_settings.look="AgX - Medium High Contrast"
s.render.filepath=os.path.abspath('Neighbors.png');bpy.ops.render.render(write_still=True)
