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
floor(-.015,(.31,.4,.092),70,-28)
bpy.ops.mesh.primitive_cube_add(size=1,location=(-1.56,23,.024))
path=bpy.context.object;path.scale=(4.2,15,.049);path.rotation_euler.z=.15
m=bpy.data.materials.new("stone");m.diffuse_color=(.48,.34,.22,1);path.data.materials.append(m)
bpy.ops.mesh.primitive_cube_add(size=1,location=(-3,38,.038));path=bpy.context.object;path.scale=(18,16,.076);path.data.materials.append(m)
import json
bpy.ops.import_scene.gltf(filepath=os.path.abspath('game/assets/bellhaven/grove.glb'))
for key,rows in json.load(open("game/world/bellhaven/grove.json")).items():
 src=bpy.data.objects[key];src.hide_render=True
 for x,h,z,r,a in rows:
  obj=bpy.data.objects.new(key,src.data);s.collection.objects.link(obj);obj.location=(x,-z,h);obj.rotation_euler.z=a;obj.scale=(r,r,r)

floor(-.55,(.06,.34,.43),500,0)
s.world=bpy.data.worlds.new('Sky');s.world.use_nodes=True;s.world.node_tree.nodes['Background'].inputs[0].default_value=(.58,.76,1,1)
bpy.ops.object.light_add(type='SUN',location=(2,-6,10));sun=bpy.context.object;sun.rotation_euler=V((-.52,.54,-1)).to_track_quat('-Z','Y').to_euler();sun.data.energy=4;sun.data.angle=.13;sun.data.color=(1,.81,.59)
bpy.ops.object.camera_add(location=(.72,14.7,2.45));s.camera=cam=bpy.context.object;cam.data.lens=25;cam.rotation_euler=(V((-4.7,27,2.98))-cam.location).to_track_quat('-Z','Y').to_euler()
s.render.engine='CYCLES';s.cycles.use_denoising=False;s.cycles.samples=16;s.render.resolution_x=1440;s.render.resolution_y=720;s.render.resolution_percentage=100;s.render.filepath=os.path.abspath('ChimecupLane.png');s.view_settings.look='AgX - Medium High Contrast'
bpy.ops.render.render(write_still=True)
