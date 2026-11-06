import bpy, sys, math
from mathutils import Vector

out = sys.argv[sys.argv.index("--") + 1]
names = sys.argv[sys.argv.index("--") + 2:]
scene = bpy.context.scene

# garder seulement les collections demandées, rangées en grille
keep = [c for c in bpy.data.collections if c.name in names]
for c in bpy.data.collections:
    if c not in keep:
        for o in list(c.objects):
            bpy.data.objects.remove(o)
cols = 4
for i, c in enumerate(sorted(keep, key=lambda c: names.index(c.name))):
    objs = list(c.objects)
    center = sum((o.location for o in objs), Vector()) / max(1, len(objs))
    # les objets ont leur géométrie autour de leur location = offset grille
    off = objs[0].location.copy()
    target = Vector((0, (i % cols) * 5.5, -(i // cols) * 4.0))
    for o in objs:
        o.location = o.location - off + target

scene.render.engine = "BLENDER_WORKBENCH"
scene.display.shading.light = "STUDIO"
scene.display.shading.color_type = "MATERIAL"
scene.display.shading.show_shadows = False
scene.render.resolution_x = 1600
scene.render.resolution_y = 900
scene.render.film_transparent = False
world = bpy.data.worlds.new("W")
scene.world = world

rows = math.ceil(len(keep) / cols)
cam_data = bpy.data.cameras.new("Cam")
cam_data.type = "ORTHO"
cam_data.ortho_scale = max(cols * 5.5, rows * 4.0 * 16 / 9) + 2
cam = bpy.data.objects.new("Cam", cam_data)
scene.collection.objects.link(cam)
cx = (cols - 1) * 5.5 / 2
cz = -(rows - 1) * 4.0 / 2
cam.location = (30, cx, cz)
cam.rotation_euler = (math.pi / 2, 0, math.pi / 2)
scene.camera = cam
scene.render.filepath = out
bpy.ops.render.render(write_still=True)
