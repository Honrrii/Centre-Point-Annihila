# Builds lod_test.blend: one pillar with three authored LOD levels, the test
# asset for the manual LOD convention (<name>_lod0, _lod1, _lod2).
#   python art/source/pipeline_test/lod_test.py   (needs the bpy module)
#   then: python pipeline/blender/cpa_asset.py art/source/pipeline_test/lod_test.blend \
#         --category prop_medium export game/assets/pipeline_test/lod_test.glb
import os
import bpy

bpy.ops.wm.read_factory_settings(use_empty=True)
mat = bpy.data.materials.new("pillar_stone")
mat.diffuse_color = (0.55, 0.47, 0.38, 1.0)
for level, segments in enumerate([48, 16, 6]):
    bpy.ops.mesh.primitive_cylinder_add(vertices=segments, radius=0.3, depth=2.0, location=(0, 0, 1.0))
    obj = bpy.context.object
    obj.name = obj.data.name = f"pillar_lod{level}"
    obj.data.materials.append(mat)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
here = os.path.dirname(os.path.abspath(__file__))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(here, "lod_test.blend"))
