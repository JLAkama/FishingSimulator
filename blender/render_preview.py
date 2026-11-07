"""
Planche d'aperçu des poissons (vues côté / face / dessus + poses de nage et d'attaque).

    blender --background blender/export/fish_library.blend --python blender/render_preview.py -- sortie.png VolcanicFish SnowFish ForestFish
"""
import bpy
import math
import sys
import numpy as np
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
out, names = args[0], args[1:]
scene = bpy.context.scene

scene.render.engine = "BLENDER_WORKBENCH"
scene.display.shading.light = "STUDIO"
scene.display.shading.color_type = "TEXTURE"
scene.display.shading.show_cavity = True
scene.display.shading.show_object_outline = True
scene.render.resolution_x = 480
scene.render.resolution_y = 300
scene.render.film_transparent = False
scene.world = bpy.data.worlds.new("W")
scene.world.color = (0.03, 0.12, 0.25)

cam_data = bpy.data.cameras.new("Cam")
cam_data.type = "ORTHO"
cam = bpy.data.objects.new("Cam", cam_data)
scene.collection.objects.link(cam)
scene.camera = cam

VIEWS = [
    ("side", None, (1, 0, 0)),
    ("front", None, (0, -1, 0)),
    ("top", None, (0, 0, 1)),
    ("swim", ("Swim", 6), (0.35, 0.15, 1)),
    ("attack", ("Attack", 6), (1, 0, 0.35)),
]


def isolate(name):
    for c in bpy.data.collections:
        hide = c.name != name
        for o in c.objects:
            o.hide_render = hide


tiles = []
for name in names:
    coll = bpy.data.collections.get(name)
    if not coll:
        continue
    isolate(name)
    arm = next((o for o in coll.objects if o.type == "ARMATURE"), None)
    mesh = next(o for o in coll.objects if o.type == "MESH")
    center = arm.location if arm else mesh.location
    row = []
    for view, anim, d in VIEWS:
        if arm and arm.animation_data:
            if anim:
                arm.animation_data.action = bpy.data.actions.get(anim[0])
                scene.frame_set(anim[1])
            else:
                arm.animation_data.action = None
                for pb in arm.pose.bones:
                    pb.rotation_euler = (0, 0, 0)
                    pb.location = (0, 0, 0)
                bpy.context.view_layer.update()
        d = Vector(d).normalized()
        cam.location = center + Vector((0, 0, 0)) + d * 20
        cam.rotation_euler = (center - cam.location).to_track_quat("-Z", "Y" if view != "top" else "Y").to_euler()
        if view == "top":
            cam.rotation_euler = (0, 0, 0)
        cam_data.ortho_scale = 6.5 if view != "front" else 3.6
        scene.render.filepath = out + "_tmp.png"
        bpy.ops.render.render(write_still=True)
        img = bpy.data.images.load(out + "_tmp.png", check_existing=False)
        px = np.array(img.pixels[:]).reshape(img.size[1], img.size[0], 4)
        row.append(px)
        bpy.data.images.remove(img)
    tiles.append(np.concatenate(row, axis=1))

sheet = np.concatenate(list(reversed(tiles)), axis=0)
h, w = sheet.shape[:2]
res = bpy.data.images.new("sheet", width=w, height=h)
res.pixels = sheet.flatten().tolist()
res.filepath_raw = out
res.file_format = "PNG"
res.save()
print("Planche :", out)
