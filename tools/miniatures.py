"""blender -b --factory-startup -P tools/miniatures.py
Komponen bergerak, sumbu depan +X. Semua titik putar di nol.
"""
from pathlib import Path
from math import pi, radians
import bpy
from mathutils import Vector

OUT = Path(__file__).resolve().parents[1] / "assets" / "animated"
RED, GOLD, CREAM, INK = "db4329", "ffb632", "fff4d6", "283448"
JADE, GLASS, MINT = "018577", "8de3ed", "55c496"
parts = []


def paint(color):
    obj = bpy.context.object
    attr = obj.data.color_attributes.new(name="paper", type="FLOAT_COLOR", domain="POINT")
    rgb = [c / 255 for c in bytes.fromhex(color)]
    for point in attr.data:
        point.color = (*rgb, 1)
    parts.append(obj)
    return obj


def box(center, size, color, tilt=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=center)
    obj = paint(color)
    obj.scale = size
    obj.rotation_euler.y = radians(tilt)
    return obj


def oval(center, radii, color, n=8):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=n, ring_count=5, location=center)
    obj = paint(color)
    obj.scale = radii
    return obj


def rod(a, b, r, color, tip=None, n=8):
    axis = Vector(b) - Vector(a)
    bpy.ops.mesh.primitive_cone_add(vertices=n, radius1=r, radius2=r if tip is None else tip,
                                    depth=axis.length, location=(Vector(a)+Vector(b))/2)
    paint(color).rotation_euler = axis.to_track_quat('Z', 'Y').to_euler()


def joint(name):
    bpy.ops.object.select_all(action='DESELECT')
    for obj in parts:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = obj.data.name = name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    assert 0 < len(obj.data.loop_triangles) <= 1500, name
    parts.clear()


def export(name):
    path = OUT / (name + ".gltf")
    bpy.ops.export_scene.gltf(filepath=str(path), export_format='GLTF_SEPARATE',
                              export_materials='NONE', export_vertex_color='ACTIVE',
                              export_animations=False, export_cameras=False, export_lights=False)
    bpy.ops.wm.read_factory_settings(use_empty=True)


bpy.ops.wm.read_factory_settings(use_empty=True)
# Lokomotif dan gerbong wisata dengan lis warna gading.
for engine in [True, False]:
    box((0, 0, .19), (1.05, .46, .13), RED)
    for x in [-.32, .32]:
        rod((x, -.26, .12), (x, .26, .12), .12, INK)
        rod((x, -.27, .12), (x, .27, .12), .06, GOLD)
    if engine:
        rod((-.18, 0, .435), (.46, 0, .435), .203, JADE, n=12)
        rod((.44, 0, .435), (.49, 0, .435), .209, GOLD, n=12)
        rod((.49, 0, .435), (.52, 0, .435), .136, INK)
        rod((.28, 0, .54), (.28, 0, .84), .07, INK, .116)
        rod((.28, 0, .82), (.28, 0, .87), .13, RED)
        oval((.52, 0, .435), (.057, .075, .075), CREAM)
        x, w = -.302, .435
    else:
        x, w = 0, .98
    box((x, 0, .5), (w, .46, .49), GOLD if engine else JADE)
    box((x, 0, .585), (w+.01, .468, .225), GLASS)
    for j in range(3 if engine else 5):
        box((x-w/2+j*w/(2 if engine else 4), 0, .58), (.036, .486, .26), CREAM)
    box((x, 0, .773), (w+.11, .57, .092), RED)
    joint("Lokomotif" if engine else "Gerbong")

# Pesawat amfibi, dua pelampung dan baling-baling terpisah.
oval((0, 0, 0), (1.15, .241, .25), CREAM, 12)
oval((.33, 0, .158), (.406, .216, .193), INK)
rod((.83, 0, 0), (1.11, 0, 0), .216, RED, .134)
box((.055, 0, .018), (.428, 2.68, .094), GOLD)
box((-.88, 0, .04), (.31, 1.04, .066), GOLD)
box((-.9, 0, .225), (.23, .065, .47), RED, -22)
for s in [-1, 1]:
    box((.055, 1.236*s, .018), (.43, .214, .097), RED)
    oval((.077, .395*s, -.386), (.74, .11, .118), RED)
    for x in [-.27, .39]:
        rod((x, .16*s, 0), (x, .395*s, -.38), .032, INK, n=5)
joint("Pesawat")
box((0, 0, 0), (.056, .085, .874), INK)
oval((.04, 0, 0), (.097, .091, .091), GOLD)
joint("Baling")
export("wisata")

# Naga laut bermahkota, sisik punggung dan ekor meruncing.
oval((0, 0, 0), (.59, .51, .47), JADE, 12)
oval((.49, 0, -.1), (.43, .41, .265), MINT)
oval((.46, 0, -.273), (.397, .348, .151), CREAM)
for s in [-1, 1]:
    oval((.247, .389*s, .126), (.183, .111, .176), CREAM)
    oval((.313, .47*s, .14), (.077, .041, .091), INK)
    oval((.73, .18*s, .064), (.061, .045, .045), INK, 6)
    rod((.36, .4*s, .268), (-.256, .483*s, .453), .067, GOLD, .108)
    rod((-.15, .24*s, .23), (-.59, .463*s, .84), .145, GOLD, 0)
    rod((-.14, .34*s, 0), (-.647, .69*s, .163), .197, RED, 0)
    rod((.62, .263*s, -.105), (.238, .71*s, -.157), .039, GOLD, .032, 5)
    rod((.238, .71*s, -.157), (-.197, .803*s, .018), .033, GOLD, .009, 5)
    rod((.67, .282*s, -.134), (.68, .286*s, -.358), .064, CREAM, 0)
rod((-.1, 0, .3), (-.42, 0, .69), .171, RED, 0)
joint("Naga")
oval((0, 0, 0), (.372, .291, .285), JADE)
oval((.017, 0, -.11), (.334, .253, .19), GOLD)
rod((0, 0, .18), (-.18, 0, .51), .138, RED, 0, 6)
joint("Sisik")
export("naga")
