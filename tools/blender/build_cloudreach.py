# Run with Blender 4.x:
# blender --background --python tools/blender/build_cloudreach.py
#
# Generates a modular, original Art Deco Cloudreach environment and exports GLB
# for Godot. This script intentionally uses only Blender's built-in primitives.

import bpy
import math
import os
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_DIR = os.path.join(ROOT, "assets", "environment")
os.makedirs(OUT_DIR, exist_ok=True)
OUT_FILE = os.path.join(OUT_DIR, "cloudreach_artdeco_kit.glb")

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)

def material(name, color, metallic=0.0, roughness=0.65, emission=None):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1.0)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emission:
        bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
        bsdf.inputs["Emission Strength"].default_value = 1.6
    return mat

limestone = material("Cloudreach | aged ivory limestone", (0.68, 0.62, 0.50))
shadow_stone = material("Cloudreach | shadow stone", (0.19, 0.27, 0.27))
brass = material("Cloudreach | brushed antique brass", (0.48, 0.31, 0.13), 0.72, 0.28)
glass = material("Cloudreach | sea-glass teal", (0.055, 0.28, 0.30), 0.28, 0.2, (0.04, 0.24, 0.25))
rift = material("Rift | violet emission", (0.25, 0.10, 0.40), 0.1, 0.22, (0.38, 0.10, 0.72))

def cube(name, location, scale, mat, bevel=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(mat)
    if bevel:
        mod = obj.modifiers.new("Soft worn stone edges", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        obj.modifiers.new("Weighted corner normals", "WEIGHTED_NORMAL")
    return obj

def cylinder(name, location, radius, depth, mat, vertices=16):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.data.materials.append(mat)
    return obj

def building(name, x, y, z, width, depth, height, mat):
    cube(name + " | facade mass", (x, y + height/2, z), (width, height, depth), mat, 0.12)
    cube(name + " | brass cornice", (x, y + height + 0.12, z), (width + 0.45, 0.24, depth + 0.45), brass, 0.04)
    cube(name + " | upper setback", (x, y + height + 0.48, z), (width * 0.72, 0.48, depth * 0.72), limestone, 0.06)
    for side in (-1, 1):
        for i in range(3):
            px = x + side * width * 0.34
            pz = z - depth * 0.34 + i * depth * 0.34
            cube(name + " | vertical pilaster", (px, y + height * 0.5, pz),
                 (0.22, height * 0.86, 0.22), limestone, 0.025)
    # Recessed window modules on the street-facing side.
    for i in range(3):
        px = x - width * 0.28 + i * width * 0.28
        cube(name + " | window brass surround", (px, y + height * 0.58, z - depth/2 - 0.035),
             (0.72, 1.35, 0.10), brass, 0.025)
        cube(name + " | stained glass", (px, y + height * 0.58, z - depth/2 - 0.095),
             (0.54, 1.12, 0.035), glass, 0.01)

# Monumental plaza and three distinct city masses.
cube("Promenade | marble plaza", (0, -0.28, 0), (30, 0.56, 30), limestone, 0.08)
building("North civic hall", -7.2, 0, -8.0, 7.2, 7.0, 6.4, shadow_stone)
building("East gallery", 8.1, 0, -8.0, 6.2, 8.0, 4.8, limestone)
building("West archive", -9.0, 0, 8.0, 5.0, 6.0, 4.1, shadow_stone)

# Monumental portal with an original luminous Rift insert.
cube("Portal | left pier", (-2.0, 2.1, -9.2), (0.85, 4.2, 1.0), limestone, 0.08)
cube("Portal | right pier", (2.0, 2.1, -9.2), (0.85, 4.2, 1.0), limestone, 0.08)
cube("Portal | stepped crown", (0, 4.25, -9.2), (5.0, 0.8, 1.0), brass, 0.06)
cube("Portal | rift glass", (0, 2.0, -9.75), (2.65, 3.0, 0.06), rift, 0.015)

# Elevated transit bridge, balustrades and support piers.
cube("Transit bridge | deck", (0, 3.0, 5.8), (18, 0.5, 2.4), shadow_stone, 0.06)
for x in range(-8, 9, 2):
    cube("Transit bridge | brass baluster", (x, 3.55, 4.72), (0.16, 0.65, 0.16), brass, 0.025)
    cube("Transit bridge | brass baluster", (x, 3.55, 6.88), (0.16, 0.65, 0.16), brass, 0.025)
for x in (-7.0, 7.0):
    cube("Transit bridge | support pier", (x, 1.35, 5.8), (0.65, 2.7, 0.65), limestone, 0.05)

# Riveted pressure line and fittings.
cube("Pressure pipe | main run", (-12.0, 1.75, 0), (0.42, 0.42, 22), shadow_stone, 0.06)
for z in range(-10, 11, 2):
    cube("Pressure pipe | brass collar", (-12.0, 1.75, float(z)), (0.56, 0.56, 0.14), brass, 0.025)

# Deco lamps: post, housing and emissive glass.
for x in (-4.2, 4.2):
    for z in (-3.0, 3.0, 9.0):
        cylinder("Street lamp | post", (x, 1.15, z), 0.075, 2.3, brass)
        cube("Street lamp | housing", (x, 2.38, z), (0.48, 0.42, 0.48), brass, 0.05)
        cube("Street lamp | glowing glass", (x, 2.38, z), (0.26, 0.25, 0.26), glass, 0.03)

# Low-poly buttresses and roof ornaments add a recognisable skyline.
for x in (-10.5, -7.2, -3.9, 5.2, 8.1, 11.0):
    cube("Roof ornament | plinth", (x, 5.05, -8.0), (0.75, 0.5, 0.75), brass, 0.04)
    bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=0.42, radius2=0.0, depth=1.15,
                                    location=(x, 5.85, -8.0))
    bpy.context.object.name = "Roof ornament | Deco spire"
    bpy.context.object.data.materials.append(limestone)

# Export selected geometry as a single GLB asset kit.
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=OUT_FILE, export_format="GLB",
                          use_selection=True, export_apply=True)
print("Exported Cloudreach Art Deco kit:", OUT_FILE)
