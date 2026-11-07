"""
Découpe les planches d'interface en icônes PNG séparées (à importer dans Roblox).

    blender --background --python assets/ui/slice_icons.py

Entrées  : assets/ui/source/menu_icons.webp, assets/ui/source/stats_ui.webp
Sorties  : assets/ui/icons/<nom>.png  +  assets/ui/icons/_planche.png (contrôle)
Les boîtes sont exprimées dans une image de référence de 1024 x 572 px (mises à l'échelle
automatiquement si la source a une autre taille).
"""
import os
import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "source")
OUT = os.path.join(HERE, "icons")
REF_W, REF_H = 1024, 572

# nom -> (x0, y0, x1, y1) dans l'image de référence (origine en haut à gauche)
MENU = {}
cols = [(196, 331), (444, 580), (692, 828)]
rows = [(68, 199), (236, 367), (403, 534)]
names = [["backpack", "shop", "quests"], ["fish_index", "rods", "boats"], ["talents", "clan", "settings"]]
for r, (y0, y1) in enumerate(rows):
    for c, (x0, x1) in enumerate(cols):
        MENU[names[r][c]] = (x0, y0, x1, y1)

STATS = {
    "xp_badge": (40, 124, 212, 240),
    "gold_badge": (566, 122, 692, 244),
    "gems_badge": (66, 376, 192, 500),
    "level_badge": (650, 372, 860, 530),
}


def load(path):
    img = bpy.data.images.load(path)
    w, h = img.size
    px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)
    return px, w, h


def save(arr, path):
    h, w = arr.shape[:2]
    img = bpy.data.images.new(os.path.basename(path), width=w, height=h, alpha=True)
    img.pixels = arr.flatten().tolist()
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def crop(px, w, h, box):
    sx, sy = w / REF_W, h / REF_H
    x0, y0, x1, y1 = int(box[0] * sx), int(box[1] * sy), int(box[2] * sx), int(box[3] * sy)
    # pixels Blender : origine en bas à gauche
    return px[h - y1:h - y0, x0:x1, :].copy()


def main():
    os.makedirs(OUT, exist_ok=True)
    tiles = []
    for sheet, boxes in (("menu_icons.webp", MENU), ("stats_ui.webp", STATS)):
        px, w, h = load(os.path.join(SRC, sheet))
        print("%s : %dx%d" % (sheet, w, h))
        for name, box in boxes.items():
            arr = crop(px, w, h, box)
            save(arr, os.path.join(OUT, name + ".png"))
            tiles.append(arr)
            print("  ->", name, arr.shape[1], "x", arr.shape[0])
    # planche de contrôle
    size = 160
    sheet = np.zeros((size, size * len(tiles), 4), dtype=np.float32)
    for i, t in enumerate(tiles):
        th, tw = t.shape[:2]
        ys = np.linspace(0, th - 1, size).astype(int)
        xs = np.linspace(0, tw - 1, size).astype(int)
        sheet[:, i * size:(i + 1) * size, :] = t[ys][:, xs]
    save(sheet, os.path.join(OUT, "_planche.png"))


main()
