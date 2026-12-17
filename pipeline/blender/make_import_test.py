"""Build the Blender-to-Godot import test asset: a market crate at real scale.

Run with Blender 4.5+ or the bpy module (5.3.1 was used for the first run):
    blender --background --python pipeline/blender/make_import_test.py -- OUTPUT.glb
    python make_import_test.py OUTPUT.glb   (with the bpy package installed)

Conventions this asset demonstrates (see docs/asset-import-test.md):
- 1 Blender unit = 1 metre, transforms applied, origin at the base centre.
- glTF 2.0 binary (.glb), +Y up, so Godot needs no axis fix.
- A box named "<asset>-convcolonly" becomes a convex, collision-only StaticBody3D
  in Godot ("-colonly" gives a trimesh shape, which suits static level geometry).
- One base-colour texture, painted here procedurally in place of a Krita PNG.
"""
import sys

import bpy

WIDTH, DEPTH, HEIGHT = 1.0, 0.6, 0.5  # metres (Blender X, Y, Z)


def output_path():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    paths = [a for a in args if a.endswith(".glb")]
    if not paths:
        raise SystemExit("usage: ... OUTPUT.glb")
    return paths[0]


def painted_texture():
    """A 64x64 plank pattern standing in for a Krita export."""
    size = 64
    image = bpy.data.images.new("crate_albedo", size, size)
    pixels = []
    for y in range(size):
        for x in range(size):
            seam = y % 16 in (0, 1)
            grain = 0.06 * ((x * 7 + y * 3) % 5) / 4
            if seam:
                rgb = (0.22, 0.14, 0.09)
            else:
                rgb = (0.55 + grain, 0.37 + grain, 0.21)
            pixels.extend((*rgb, 1.0))
    image.pixels = pixels
    image.pack()
    return image


def crate_material():
    material = bpy.data.materials.new("crate_wood")
    material.use_nodes = True
    nodes = material.node_tree.nodes
    shader = nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = 0.85
    tex = nodes.new("ShaderNodeTexImage")
    tex.image = painted_texture()
    tex.interpolation = "Closest"
    material.node_tree.links.new(tex.outputs["Color"], shader.inputs["Base Color"])
    return material


def box(name, width, depth, height):
    bpy.ops.mesh.primitive_cube_add(size=1.0)
    obj = bpy.context.active_object
    obj.name = name
    obj.data.name = name
    obj.scale = (width, depth, height)
    obj.location = (0.0, 0.0, height / 2)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    # Move the origin to the base centre, then keep the object at the world origin.
    bpy.context.scene.cursor.location = (0.0, 0.0, 0.0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    return obj


def main():
    path = output_path()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.unit_settings.system = "METRIC"
    bpy.context.scene.unit_settings.scale_length = 1.0

    crate = box("import_test_crate", WIDTH, DEPTH, HEIGHT)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.uv.cube_project(cube_size=1.0)
    bpy.ops.object.mode_set(mode="OBJECT")
    crate.data.materials.append(crate_material())

    collider = box("import_test_crate-convcolonly", WIDTH, DEPTH, HEIGHT)
    collider.parent = crate

    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        export_yup=True,
        export_apply=True,
        export_materials="EXPORT",
        export_image_format="AUTO",
    )
    print("EXPORTED", path, "blender", bpy.app.version_string)


main()
