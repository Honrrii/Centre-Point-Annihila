import bpy,os,random
from mathutils import Vector as V
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene
bpy.ops.import_scene.gltf(filepath=os.path.abspath('game/assets/bellhaven/market_art.glb'))
with bpy.data.libraries.load(os.path.abspath('art/source/bellhaven/fish_stall/fish_stall.blend')) as (a,b):b.objects=[o for o in a.objects if 'convcol' not in o]
for o in b.objects:
 if o.type=='MESH':s.collection.objects.link(o);o.location+=V((-3,38,0))
def floor(z,col,size,x):
 bpy.ops.mesh.primitive_plane_add(size=size,location=(x,36,z))
 m=bpy.data.materials.new('surface');m.diffuse_color=(*col,1);bpy.context.object.data.materials.append(m)
floor(.055,(.48,.34,.22),70,-28)
floor(-.55,(.06,.34,.43),500,0)
s.world=bpy.data.worlds.new('Sky');s.world.use_nodes=True;s.world.node_tree.nodes['Background'].inputs[0].default_value=(.58,.76,1,1)
bpy.ops.object.light_add(type='SUN',location=(2,-6,10));sun=bpy.context.object;sun.rotation_euler=V((-.52,.54,-1)).to_track_quat('-Z','Y').to_euler();sun.data.energy=4;sun.data.angle=.13;sun.data.color=(1,.81,.59)
bpy.ops.object.camera_add(location=(.8,23,6));s.camera=cam=bpy.context.object;cam.data.lens=32;cam.rotation_euler=(V((-3.4,39,2.86))-cam.location).to_track_quat('-Z','Y').to_euler()
s.render.engine='CYCLES';s.cycles.use_denoising=False;s.cycles.samples=16;s.render.resolution_x=1440;s.render.resolution_y=720;s.render.resolution_percentage=100;s.render.filepath=os.path.abspath('MarketRow.png');s.view_settings.look='AgX - Medium High Contrast'
bpy.ops.render.render(write_still=True)
