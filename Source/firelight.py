import bpy,os
from mathutils import Vector as V
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene
bpy.ops.import_scene.gltf(filepath=os.path.abspath("game/assets/bellhaven/hearth.glb"))
bpy.ops.object.camera_add(location=(.53,-3.48,1.65));s.camera=c=bpy.context.object;c.data.lens=16
s.render.engine="CYCLES";s.cycles.use_denoising=False;s.cycles.samples=24;s.render.resolution_x=1200;s.render.resolution_y=720;s.render.resolution_percentage=100;s.view_settings.look="AgX - Medium High Contrast"
for pos,e,col in [((0,2.23,1.14),190,(1,.285,.048)),((-2.55,3.12,2.22),290,(.68,.8,1)),((0,-1.2,2.8),330,(1,.68,.4)),((2,1.74,2.68),135,(1,.68,.34))]:
 bpy.ops.object.light_add(type='POINT',location=pos);l=bpy.context.object.data;l.energy=e;l.color=col;l.shadow_soft_size=.61
for room in ['Hearth','Loft']:
 for n in ['Hearth','Loft']:bpy.data.objects[n].hide_render=n!=room
 c.rotation_euler=(V((-.26,1,1.46))-c.location).to_track_quat('-Z','Y').to_euler()
 s.render.filepath=os.path.abspath(room+'.png');bpy.ops.render.render(write_still=True)
