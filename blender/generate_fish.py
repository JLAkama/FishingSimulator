"""
Générateur de poissons low-poly style Roblox, riggés et animés (Blender 4.x / 5.x).

Style : corps à facettes construit en sections (référence "REFERENCE 3D ROBLOX LOW-POLY"),
plaque de tête, nageoires plates, décor par style (lave, glace, forêt, cristal, steampunk...).

Chaque poisson est exporté en UN seul mesh texturé (texture "palette" : 1 case de couleur
par matériau, UV aplatis dessus) + un squelette :
    Root -> Body -> Head
                 -> Tail1 -> Tail2
et deux animations : "Swim" (boucle de nage) et "Attack" (recul + morsure en avant).

Utilisation :
    blender --background --python blender/generate_fish.py
    blender --background --python blender/generate_fish.py -- --only VolcanicFish SnowFish ForestFish
    blender --background --python blender/generate_fish.py -- --no-rig      (mesh statique)

Résultat :
    blender/export/fish/<FishId>.fbx (+ .png)     -> ReplicatedStorage.Assets.FishModels.<FishId>
    blender/export/bosses/<BossId>.fbx (+ .png)   -> ReplicatedStorage.Assets.BossModels.<BossId>
    blender/export/fish_library.blend             -> bibliothèque à retoucher

En jeu, FishAnimator anime les os (Head/Body/Tail1/Tail2) par code : pas besoin
d'uploader les animations. Elles sont quand même dans le FBX si tu veux les importer
dans l'Animation Editor de Roblox.
"""

import bpy
import bmesh
import math
import os
import random
import re
import sys
import zlib
from mathutils import Matrix, Euler, Vector

# --------------------------------------------------------------------------- chemins
try:
    SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
    if not os.path.isfile(os.path.join(SCRIPT_DIR, "generate_fish.py")):
        raise NameError
except NameError:
    SCRIPT_DIR = bpy.path.abspath("//")
PROJECT_DIR = os.path.abspath(os.path.join(SCRIPT_DIR, ".."))
FISH_LUA = os.path.join(PROJECT_DIR, "src", "shared", "Config", "Fish.lua")
EXPORT_DIR = os.path.join(SCRIPT_DIR, "export")

# Boss (doivent correspondre à src/shared/Config/Bosses.lua)
BOSSES = [
    ("JungleBoss", (90, 110, 50), "long", "forest"),
    ("DesertBoss", (210, 170, 110), "long", "sand"),
    ("PirateBoss", (170, 230, 210), "long", "skeleton"),
    ("SnowBoss", (150, 210, 255), "long", "ice"),
    ("VolcanoBoss", (60, 30, 25), "long", "lava"),
    ("AbyssBoss", (60, 30, 140), "octopus", "space"),
]

# largeur (X), longueur (Y, tête vers -Y), hauteur (Z)
SHAPES = {
    "normal": (1.0, 3.2, 1.4),
    "long": (0.85, 4.2, 1.05),
    "round": (1.4, 2.6, 1.9),
    "flat": (1.6, 3.0, 0.85),
    "octopus": (2.0, 2.0, 2.2),
    "machine": (1.3, 3.4, 1.3),
}

# Profil du corps : (y en fraction de L, demi-largeur, demi-hauteur, décalage z) en fractions
PROFILES = {
    "normal": [(-0.5, 0.10, 0.12, -0.05), (-0.43, 0.55, 0.62, 0.0), (-0.24, 0.92, 0.98, 0.02),
               (-0.22, 1.0, 1.04, 0.02), (0.02, 1.0, 0.98, 0.04), (0.24, 0.72, 0.7, 0.03),
               (0.42, 0.34, 0.36, 0.01), (0.5, 0.2, 0.22, 0.0)],
    "long": [(-0.5, 0.06, 0.08, -0.08), (-0.38, 0.45, 0.5, -0.02), (-0.22, 0.9, 0.95, 0.0),
             (-0.2, 1.0, 1.04, 0.0), (0.1, 0.92, 0.9, 0.03), (0.3, 0.6, 0.6, 0.02),
             (0.45, 0.28, 0.3, 0.0), (0.5, 0.16, 0.2, 0.0)],
    "round": [(-0.5, 0.2, 0.25, -0.05), (-0.42, 0.7, 0.75, 0.0), (-0.2, 1.0, 1.0, 0.03),
              (-0.18, 1.04, 1.04, 0.03), (0.1, 0.95, 0.95, 0.04), (0.32, 0.55, 0.55, 0.02),
              (0.46, 0.25, 0.28, 0.0), (0.5, 0.18, 0.2, 0.0)],
    "flat": [(-0.5, 0.15, 0.1, -0.05), (-0.4, 0.6, 0.6, 0.0), (-0.2, 0.95, 0.95, 0.02),
             (-0.18, 1.0, 1.02, 0.02), (0.1, 0.95, 0.9, 0.03), (0.3, 0.6, 0.55, 0.02),
             (0.45, 0.3, 0.3, 0.0), (0.5, 0.2, 0.2, 0.0)],
    "machine": [(-0.5, 0.7, 0.7, 0.0), (-0.44, 1.0, 1.0, 0.0), (0.4, 1.0, 1.0, 0.0),
                (0.46, 0.8, 0.8, 0.0), (0.5, 0.4, 0.4, 0.0)],
}

BONES = ("Root", "Body", "Head", "Tail1", "Tail2")


# --------------------------------------------------------------------------- lecture de Fish.lua
def read_fish_list():
    pattern = re.compile(
        r'\{\s*"(\w+)",\s*"([^"]+)",\s*"(\w+)",\s*c\((\d+),\s*(\d+),\s*(\d+)\),\s*"(\w+)",\s*"(\w+)"'
    )
    with open(FISH_LUA, encoding="utf-8") as f:
        text = f.read()
    return [{
        "id": m[0], "name": m[1], "rarity": m[2],
        "color": (int(m[3]), int(m[4]), int(m[5])), "shape": m[6], "style": m[7],
    } for m in pattern.findall(text)]


# --------------------------------------------------------------------------- couleurs
def clamp8(x):
    return max(0, min(255, int(x)))


def lighter(c, f=0.5):
    return tuple(clamp8(x + (255 - x) * f) for x in c)


def darker(c, f=0.6):
    return tuple(clamp8(x * f) for x in c)


def hexcolor(c):
    return "%02x%02x%02x" % tuple(clamp8(x) for x in c)


# --------------------------------------------------------------------------- primitives bmesh
def p_ico(sub=1):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0)
    return bm


def p_cone(seg=6, r1=1.0, r2=0.0, depth=2.0):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg,
                          radius1=r1, radius2=r2, depth=depth)
    return bm


def p_cyl(seg=8):
    return p_cone(seg, 1.0, 1.0, 2.0)


def p_cube():
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    return bm


def p_prism(points, thickness=0.06, plane="YZ"):
    """Polygone 2D extrudé (nageoires, feuilles, flammes...)."""
    bm = bmesh.new()
    if plane == "YZ":
        to3 = lambda a, b, d: (d, a, b)
    elif plane == "XY":
        to3 = lambda a, b, d: (a, b, d)
    else:
        to3 = lambda a, b, d: (a, d, b)
    front = [bm.verts.new(to3(a, b, -thickness / 2)) for a, b in points]
    back = [bm.verts.new(to3(a, b, thickness / 2)) for a, b in points]
    bm.faces.new(front)
    bm.faces.new(list(reversed(back)))
    n = len(points)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new([front[i], back[i], back[j], front[j]])
    return bm


# --------------------------------------------------------------------------- construction
class MeshBuilder:
    """Accumule toutes les pièces dans un seul bmesh, avec un index de couleur par face."""

    def __init__(self):
        self.bm = bmesh.new()
        self.col_layer = self.bm.faces.layers.int.new("col")
        self.palette = []

    def color_index(self, color):
        key = hexcolor(color)
        if key not in self.palette:
            self.palette.append(key)
        return self.palette.index(key)

    def add(self, bm_part, color, loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1), belly=None):
        mtx = (Matrix.Translation(Vector(loc)) @ Euler(rot).to_matrix().to_4x4()
               @ Matrix.Diagonal(Vector((scale[0], scale[1], scale[2], 1.0))))
        for v in bm_part.verts:
            v.co = mtx @ v.co
        bmesh.ops.recalc_face_normals(bm_part, faces=bm_part.faces[:])
        idx = self.color_index(color)
        bidx = self.color_index(belly) if belly else idx
        vmap = {}
        for v in bm_part.verts:
            vmap[v] = self.bm.verts.new(v.co)
        for f in bm_part.faces:
            try:
                nf = self.bm.faces.new([vmap[v] for v in f.verts])
            except ValueError:
                continue
            nf[self.col_layer] = bidx if (belly and f.calc_center_median().z < -0.05 and f.normal.z < -0.25) else idx
        bm_part.free()


class Fish:
    def __init__(self, mb, color, shape, rng):
        self.mb = mb
        self.color = color
        self.shape = shape
        self.rng = rng
        self.W, self.L, self.H = SHAPES.get(shape, SHAPES["normal"])
        self.profile = PROFILES.get(shape, PROFILES["normal"])

    # demi-largeur / demi-hauteur / décalage z du corps à la position y
    def section(self, y):
        t = y / self.L
        prof = self.profile
        if t <= prof[0][0]:
            p = prof[0]
            return p[1] * self.W / 2, p[2] * self.H / 2, p[3] * self.H
        for a, b in zip(prof, prof[1:]):
            if a[0] <= t <= b[0]:
                k = (t - a[0]) / max(1e-6, (b[0] - a[0]))
                return tuple(((a[i] + (b[i] - a[i]) * k) * (self.W / 2 if i == 1 else self.H / 2 if i == 2 else self.H))
                             for i in (1, 2, 3))
        p = prof[-1]
        return p[1] * self.W / 2, p[2] * self.H / 2, p[3] * self.H

    def surface(self, y, angle, out=1.0):
        """Point à la surface (angle 0 = dessus, pi/2 = flanc droit)."""
        rx, rz, oz = self.section(y)
        return Vector((math.sin(angle) * rx * out, y, oz + math.cos(angle) * rz * out))

    def body(self, color=None, belly=True):
        color = color or self.color
        bm = bmesh.new()
        rings = []
        sides = 8
        for (t, rx, rz, oz) in self.profile:
            y = t * self.L
            ring = []
            for k in range(sides):
                a = (k + 0.5) / sides * math.pi * 2
                ring.append(bm.verts.new((math.cos(a) * rx * self.W / 2, y, oz * self.H + math.sin(a) * rz * self.H / 2)))
            rings.append(ring)
        for r0, r1 in zip(rings, rings[1:]):
            for k in range(sides):
                j = (k + 1) % sides
                bm.faces.new([r0[k], r0[j], r1[j], r1[k]])
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])
        self.mb.add(bm, color, belly=lighter(color, 0.45) if belly else None)

    def mouth(self):
        rx, rz, oz = self.section(-self.L * 0.45)
        self.mb.add(p_cube(), darker(self.color, 0.35), loc=(0, -self.L * 0.47, oz - rz * 0.35),
                    scale=(rx * 1.6, 0.25, 0.06))

    def eyes(self, iris=(20, 20, 20), white=(255, 255, 255), size=1.0, single=False):
        y = -self.L * 0.34
        rx, rz, oz = self.section(y)
        for side in (-1, 1):
            pos = Vector((side * rx * 0.86, y, oz + rz * 0.3))
            if not single:
                self.mb.add(p_ico(1), white, loc=pos, scale=(0.08 * size, 0.17 * size, 0.17 * size))
            self.mb.add(p_ico(1), iris, loc=pos + Vector((side * 0.05, -0.02, 0)),
                        scale=(0.07 * size, 0.1 * size, 0.1 * size))

    def tail(self, color=None, style="fork"):
        color = color or darker(self.color, 0.75)
        L, H = self.L, self.H
        y0 = L * 0.47
        tl = L * 0.3
        if style == "leaf":
            for k, a in enumerate((-0.6, -0.2, 0.2, 0.6)):
                leaf = [(0, 0), (tl * 0.45, tl * 0.18), (tl, 0), (tl * 0.45, -tl * 0.18)]
                self.mb.add(p_prism(leaf, 0.05, "YZ"), (70 + k * 12, 160 + k * 8, 60), loc=(0, y0, 0), rot=(a, 0, 0))
            return
        if style == "flame":
            for k in range(5):
                a = -0.7 + k * 0.35
                pts = [(0, -0.12), (tl * (0.8 + 0.3 * (k % 2)), 0), (0, 0.12)]
                self.mb.add(p_prism(pts, 0.05, "YZ"), (255, 120 + k * 20, 20), loc=(0, y0, 0), rot=(a, 0, 0))
            return
        pts = [(0, 0), (tl, H * 0.55), (tl * 0.7, H * 0.18), (tl * 0.62, 0), (tl * 0.7, -H * 0.18), (tl, -H * 0.55)]
        self.mb.add(p_prism(pts, 0.07, "YZ"), color, loc=(0, y0, 0))

    def dorsal(self, color=None, spikes=0):
        color = color or darker(self.color, 0.75)
        L, H = self.L, self.H
        _, rz, oz = self.section(-L * 0.05)
        top = oz + rz * 0.85
        if spikes:
            for i in range(spikes):
                y = -L * 0.2 + i * L * 0.5 / max(1, spikes - 1)
                _, rzi, ozi = self.section(y)
                h = H * (0.5 - abs(i - spikes / 2) * 0.05)
                pts = [(-0.12, 0), (0.2, h), (0.18, 0)]
                self.mb.add(p_prism(pts, 0.06), color, loc=(0, y, ozi + rzi * 0.8))
            return
        pts = [(-L * 0.12, 0), (L * 0.02, H * 0.42), (L * 0.2, H * 0.3), (L * 0.24, 0)]
        self.mb.add(p_prism(pts, 0.06), color, loc=(0, 0, top))

    def side_fins(self, color=None, style="flat"):
        color = color or darker(self.color, 0.75)
        y = -self.L * 0.12
        rx, rz, oz = self.section(y)
        s = self.L / 3.2
        for side in (-1, 1):
            # nageoire pectorale : plaque verticale (plan YZ) inclinée vers l'extérieur et vers le bas
            if style == "leaf":
                pts = [(0, 0), (0.25 * s, -0.12 * s), (0.7 * s, -0.42 * s), (0.2 * s, -0.4 * s)]
            else:
                pts = [(0, 0), (0.45 * s, -0.12 * s), (0.6 * s, -0.42 * s), (0.12 * s, -0.36 * s)]
            self.mb.add(p_prism(pts, 0.05, "YZ"), color, loc=(side * rx * 0.9, y, oz - rz * 0.35),
                        rot=(0, side * 0.75, 0))
        # nageoire ventrale
        pts = [(0, 0), (self.L * 0.15, -self.H * 0.25), (self.L * 0.2, 0)]
        _, rz2, oz2 = self.section(self.L * 0.15)
        self.mb.add(p_prism(pts, 0.05), color, loc=(0, self.L * 0.1, oz2 - rz2 * 0.85))

    def band(self, y, thickness, color, grow=1.04):
        rx, rz, oz = self.section(y)
        if rx < 0.03:
            return
        bm = p_cyl(8)
        for v in bm.verts:
            v.co.x, v.co.y, v.co.z = v.co.x, v.co.z, v.co.y
        self.mb.add(bm, color, loc=(0, y, oz), rot=(0, 0, math.pi / 8), scale=(rx * grow, thickness / 2, rz * grow))

    def standard(self, color=None, fin=None, iris=(20, 20, 20), tail="fork", spikes=0, fins="flat", eye=1.0):
        self.body(color)
        self.mouth()
        self.tail(fin, tail)
        self.dorsal(fin, spikes)
        self.side_fins(fin, fins)
        self.eyes(iris, size=eye)


# --------------------------------------------------------------------------- styles
def style_basic(f):
    f.standard()


def style_lava(f):
    # Poisson Volcanique : roche noire + glyphes de lave + nageoires de feu (référence n°1)
    rock, lava = (50, 42, 42), (255, 110, 25)
    f.standard(color=rock, fin=lava, iris=lava, tail="flame", spikes=0)
    for side in (-1, 1):
        x_of = lambda y: f.section(y)[0] * side * 1.02
        glyphs = [(-0.22, 0.12, 0.3, 0.05), (-0.05, 0.2, 0.05, 0.25), (0.05, 0.0, 0.25, 0.05),
                  (0.18, 0.15, 0.05, 0.28), (0.25, -0.1, 0.2, 0.05), (-0.15, -0.25, 0.25, 0.05),
                  (0.32, 0.05, 0.12, 0.05)]
        for (gy, gz, ly, lz) in glyphs:
            y = gy * f.L
            rx, rz, oz = f.section(y)
            f.mb.add(p_cube(), lava, loc=(x_of(y), y, oz + gz * rz * 2), scale=(0.05, ly * f.L * 0.5, lz * rz * 2))
        # plaque de tête lumineuse (chevron)
        y = -f.L * 0.22
        rx, rz, oz = f.section(y)
        for sz in (-1, 1):
            f.mb.add(p_cube(), lava, loc=(side * rx * 1.02, y + 0.12, oz + sz * rz * 0.35), rot=(sz * 0.6, 0, 0), scale=(0.05, 0.08, rz * 0.8))
    # nageoire dorsale en flammes
    for i in range(4):
        y = -f.L * 0.15 + i * f.L * 0.12
        _, rz, oz = f.section(y)
        pts = [(-0.15, 0), (0.25, 0.55 + 0.15 * (i % 2)), (0.2, 0)]
        f.mb.add(p_prism(pts, 0.06), (255, 90 + i * 30, 20), loc=(0, y, oz + rz * 0.8))


def style_ice(f):
    # Poisson de Neige : cristal à facettes + pics de glace (référence n°2)
    ice = (170, 215, 255)
    f.standard(color=ice, fin=lighter(ice, 0.3), iris=(30, 40, 90), spikes=0, eye=1.2)
    for i in range(6):
        y = -f.L * 0.25 + i * f.L * 0.12
        _, rz, oz = f.section(y)
        h = 0.55 + 0.25 * math.sin(i * 1.3)
        f.mb.add(p_cone(4, 0.14, 0.0, h), lighter(ice, 0.45), loc=(0, y, oz + rz * 0.8 + h * 0.4), rot=(-0.35, 0, 0.785))
    for i in range(4):
        y = -f.L * 0.15 + i * f.L * 0.15
        _, rz, oz = f.section(y)
        f.mb.add(p_cone(4, 0.08, 0.0, 0.35), lighter(ice, 0.5), loc=(0, y, oz - rz * 0.9 - 0.12), rot=(math.pi + 0.3, 0, 0.785))
    for side in (-1, 1):
        for y in (-0.05, 0.12, 0.27):
            p = f.surface(y * f.L, side * math.pi / 2, 1.0)
            f.mb.add(p_cone(4, 0.12, 0.0, 0.28), lighter(ice, 0.6), loc=p, rot=(0, side * math.pi / 2, 0.785))


def style_forest(f):
    # Poisson de la Forêt : bûche moussue + feuilles + branche (référence n°3)
    wood, leaf = (105, 80, 45), (80, 165, 60)
    f.standard(color=wood, fin=leaf, iris=(20, 20, 20), tail="leaf", fins="leaf")
    # écorce : rainures sombres
    for side in (-1, 1):
        for gy, gz in ((-0.1, 0.2), (0.1, -0.1), (0.25, 0.15), (-0.2, -0.25)):
            y = gy * f.L
            rx, rz, oz = f.section(y)
            f.mb.add(p_cube(), darker(wood, 0.7), loc=(side * rx * 1.01, y, oz + gz * rz * 2), scale=(0.04, f.L * 0.08, 0.04))
    # feuilles sur le dos
    for i in range(4):
        y = -f.L * 0.15 + i * f.L * 0.1
        _, rz, oz = f.section(y)
        leafp = [(0, 0), (0.15, 0.3), (0, 0.65), (-0.15, 0.3)]
        f.mb.add(p_prism(leafp, 0.04, "YZ"), (70 + i * 10, 160 + i * 10, 55), loc=(0, y, oz + rz * 0.8), rot=(-0.3, 0, 0))
    # branche
    y = f.L * 0.12
    _, rz, oz = f.section(y)
    base = Vector((0.05, y, oz + rz * 0.8))
    tip = base + Vector((0.1, 0.25, 0.6))
    d = tip - base
    f.mb.add(p_cyl(5), darker(wood, 0.8), loc=(base + tip) / 2, rot=d.to_track_quat("Z", "Y").to_euler(), scale=(0.05, 0.05, d.length / 2))
    f.mb.add(p_cyl(5), darker(wood, 0.8), loc=tip + Vector((0.1, 0.05, 0.12)), rot=(0.5, 0.6, 0), scale=(0.035, 0.035, 0.15))
    # mousse
    _, rz, oz = f.section(-f.L * 0.05)
    f.mb.add(p_ico(1), (90, 145, 50), loc=(0, -f.L * 0.05, oz + rz * 0.75), scale=(f.W * 0.35, f.L * 0.18, 0.12))


def style_crystal(f):
    c = f.color
    f.standard(color=lighter(c, 0.2), fin=lighter(c, 0.4), iris=darker(c, 0.5))
    r = f.rng
    for i in range(7):
        y = -f.L * 0.28 + i * f.L * 0.09
        p = f.surface(y, r.uniform(-0.5, 0.5))
        h = r.uniform(0.4, 0.95)
        f.mb.add(p_cone(5, 0.13, 0.0, h), lighter(c, 0.45), loc=p + Vector((0, 0, h * 0.35)),
                 rot=(r.uniform(-0.6, 0.2), r.uniform(-0.4, 0.4), r.uniform(0, 6)))
    for side in (-1, 1):
        for y in (-0.08, 0.15):
            f.mb.add(p_ico(0), darker(c, 0.65), loc=f.surface(y * f.L, side * math.pi / 2), scale=(0.08, 0.18, 0.18))


def style_fire(f):
    orange, yellow = (255, 120, 20), (255, 210, 60)
    f.standard(fin=orange, iris=(255, 240, 120), tail="flame")
    for i in range(7):
        y = -f.L * 0.15 + i * f.L * 0.09
        _, rz, oz = f.section(y)
        h = f.rng.uniform(0.5, 1.1)
        pts = [(-0.15, 0), (0.3, h), (0.18, 0)]
        f.mb.add(p_prism(pts, 0.05), yellow if i % 2 else orange, loc=(0, y, oz + rz * 0.8))
    rx, rz, oz = f.section(-f.L * 0.47)
    f.mb.add(p_cone(4, 0.18, 0.0, 0.45), (255, 190, 40), loc=(0, -f.L * 0.55, oz - 0.05), rot=(math.pi / 2, 0, 0.785))


def style_toxic(f):
    green = (130, 255, 60)
    f.standard(fin=(150, 200, 120), spikes=5, iris=green)
    r = f.rng
    for _ in range(7):
        p = f.surface(r.uniform(-f.L * 0.3, f.L * 0.25), r.uniform(-0.8, 0.8))
        s = r.uniform(0.1, 0.22)
        f.mb.add(p_ico(1), green, loc=p, scale=(s, s, s))
    for i in range(5):
        y = -f.L * 0.45 + i * 0.07
        rx, rz, oz = f.section(y)
        f.mb.add(p_cone(4, 0.04, 0.0, 0.18), (240, 240, 220), loc=(-0.15 + i * 0.07, y, oz - rz * 0.4), rot=(math.pi, 0, 0))


def style_steampunk(f):
    copper, brass = (180, 110, 60), (205, 150, 70)
    f.body(copper, belly=False)
    L, H, W = f.L, f.H, f.W
    f.mb.add(p_cyl(8), (110, 110, 115), loc=(0, -L * 0.58, 0), rot=(math.pi / 2, 0, 0), scale=(0.3, 0.3, 0.2))
    f.mb.add(p_cyl(8), darker(copper, 0.8), loc=(0, -L * 0.05, H * 0.72), scale=(0.18, 0.18, 0.3))
    for side in (-1, 1):
        f.mb.add(p_cyl(10), (120, 200, 230), loc=(side * W * 0.5, -L * 0.25, H * 0.1), rot=(0, math.pi / 2, 0), scale=(0.25, 0.25, 0.05))
        for gy in (0.05, 0.25):
            f.mb.add(p_cyl(8), brass, loc=(side * W * 0.52, gy * L, -H * 0.12), rot=(0, math.pi / 2, 0), scale=(0.28, 0.28, 0.05))
            for t in range(6):
                a = t / 6 * math.pi * 2
                f.mb.add(p_cube(), brass, loc=(side * W * 0.52, gy * L + math.cos(a) * 0.32, -H * 0.12 + math.sin(a) * 0.32),
                         rot=(a, 0, 0), scale=(0.08, 0.08, 0.1))
    for i in range(3):
        pts = [(0, 0), (0.12, 0.55), (-0.12, 0.55)]
        f.mb.add(p_prism(pts, 0.05, "XZ"), brass, loc=(0, L * 0.55, 0), rot=(0, i * 2 * math.pi / 3, 0))
    f.eyes(size=0.8, single=True)


def style_space(f):
    c = f.color
    f.standard(color=darker(c, 0.8), fin=(150, 110, 255), iris=(220, 220, 255))
    r = f.rng
    for _ in range(18):
        p = f.surface(r.uniform(-f.L * 0.4, f.L * 0.4), r.uniform(-2.5, 2.5), 1.01)
        s = r.uniform(0.03, 0.07)
        f.mb.add(p_ico(0), (255, 255, 255), loc=p, scale=(s, s, s))


def style_storm(f):
    f.standard(fin=(80, 85, 100), iris=(255, 240, 80))
    r = f.rng
    for i in range(6):
        p = f.surface(r.uniform(-f.L * 0.3, f.L * 0.4), r.uniform(-1.5, 1.5), 1.01)
        f.mb.add(p_cube(), (255, 240, 80) if i % 2 else (90, 220, 255), loc=p,
                 rot=(r.random() * 3, r.random() * 3, r.random() * 3), scale=(0.04, 0.5, 0.04))
    for _ in range(5):
        p = f.surface(r.uniform(0, f.L * 0.45), r.uniform(-1, 1))
        s = r.uniform(0.25, 0.45)
        f.mb.add(p_ico(1), (115, 120, 135), loc=p + Vector((0, 0.15, 0.15)), scale=(s, s, s * 0.8))


def style_electric(f):
    cyan = (60, 220, 255)
    f.standard(color=(30, 40, 60), fin=cyan, iris=cyan)
    for i in range(6):
        f.band(-f.L * 0.3 + i * f.L * 0.12, 0.05, cyan, 1.02)


def style_candy(f):
    f.standard(color=(255, 235, 235), fin=(255, 110, 160))
    for y in (-0.05, 0.25):
        f.band(y * f.L, 0.25, (225, 30, 50), 1.03)
    colors = [(80, 200, 255), (255, 220, 60), (120, 230, 90), (200, 100, 255)]
    r = f.rng
    for i in range(12):
        p = f.surface(r.uniform(-f.L * 0.35, f.L * 0.4), r.uniform(-1.4, 1.4), 1.01)
        f.mb.add(p_ico(0), colors[i % 4], loc=p, scale=(0.06, 0.06, 0.06))


def style_sand(f):
    f.standard(fin=lighter(f.color, 0.2), spikes=6, iris=(200, 170, 60))
    y, z = f.L * 0.45, f.H * 0.3
    for i in range(5):
        s = 0.2 - i * 0.02
        f.mb.add(p_ico(1), darker(f.color, 0.9), loc=(0, y, z), scale=(s, s, s))
        y -= 0.1
        z += 0.28
    f.mb.add(p_cone(4, 0.09, 0.0, 0.32), darker(f.color, 0.6), loc=(0, y - 0.08, z - 0.05), rot=(2.2, 0, 0))


def style_pirate(f):
    f.standard(fin=(130, 90, 50))
    for i in range(3):
        f.band(-f.L * 0.02 + i * f.L * 0.13, 0.16, (25, 25, 25))
    y = -f.L * 0.3
    rx, rz, oz = f.section(y)
    f.mb.add(p_cube(), (200, 30, 30), loc=(0, y, oz + rz * 0.75), scale=(rx * 2.1, f.L * 0.16, 0.2))
    f.mb.add(p_cyl(8), (10, 10, 10), loc=(rx * 0.95, -f.L * 0.34, oz + rz * 0.3), rot=(0, math.pi / 2, 0), scale=(0.17, 0.17, 0.04))


def style_mushroom(f):
    f.standard(iris=(220, 180, 40))
    r = f.rng
    for i in range(3):
        y = -f.L * 0.15 + i * f.L * 0.15
        p = f.surface(y, r.uniform(-0.3, 0.3))
        h = r.uniform(0.3, 0.6)
        f.mb.add(p_cyl(6), (240, 230, 210), loc=p + Vector((0, 0, h / 2)), scale=(0.07, 0.07, h / 2))
        f.mb.add(p_cone(8, 0.35, 0.05, 0.25), (220, 60, 40), loc=p + Vector((0, 0, h + 0.05)))


def style_cloud(f):
    f.body((200, 230, 255))
    f.eyes(size=1.3)
    r = f.rng
    for _ in range(7):
        s = r.uniform(0.3, 0.5)
        f.mb.add(p_ico(1), (255, 255, 255), loc=(r.uniform(-0.4, 0.4), f.L * 0.3 + r.uniform(0, 0.6), r.uniform(-0.4, 0.3)), scale=(s, s, s))
    wing = [(0, 0), (0.4, 0.25), (0.9, 0.5), (0.8, 0.15), (0.6, -0.05)]
    for side in (-1, 1):
        f.mb.add(p_prism(wing, 0.05, "XZ"), (255, 255, 255), loc=(side * f.W * 0.35, -f.L * 0.05, f.H * 0.3), scale=(side, 1, 1))


def style_skeleton(f):
    bone = (235, 235, 225)
    L, H, W = f.L, f.H, f.W
    f.mb.add(p_cyl(6), bone, loc=(0, L * 0.05, 0), rot=(math.pi / 2, 0, 0), scale=(0.07, 0.07, L * 0.42))
    for i in range(7):
        y = -L * 0.12 + i * L * 0.08
        rx, rz, oz = f.section(y)
        for sz in (-1, 1):
            f.mb.add(p_cube(), bone, loc=(0, y, sz * rz * 0.5), rot=(0.3 * sz, 0, 0), scale=(rx * 1.8, 0.06, rz * 0.9))
    f.mb.add(p_ico(1), bone, loc=(0, -L * 0.33, 0), scale=(W * 0.5, L * 0.17, H * 0.45))
    for side in (-1, 1):
        f.mb.add(p_ico(1), (20, 20, 20), loc=(side * W * 0.36, -L * 0.37, H * 0.1), scale=(0.14, 0.14, 0.14))
    for i in range(6):
        f.mb.add(p_cone(4, 0.05, 0.0, 0.2), bone, loc=(-0.25 + i * 0.1, -L * 0.47, -0.1), rot=(math.pi, 0, 0))
    f.tail(bone)
    f.dorsal(bone, spikes=5)


def style_rune(f):
    f.standard(color=(130, 125, 115), fin=(100, 95, 90), iris=(255, 200, 60))
    r = f.rng
    for _ in range(8):
        p = f.surface(r.uniform(-f.L * 0.35, f.L * 0.35), r.choice([-1, 1]) * r.uniform(0.9, 2.0))
        f.mb.add(p_cube(), (140, 135, 125), loc=p, rot=(r.random(), r.random(), r.random()), scale=(0.3, 0.3, 0.1))
    for i in range(8):
        side = 1 if i % 2 else -1
        f.mb.add(p_cube(), (255, 200, 60), loc=f.surface(-f.L * 0.3 + i * 0.3, side * math.pi / 2, 1.02), scale=(0.03, 0.16, 0.05))


def style_coral(f):
    f.standard(fin=(255, 90, 170), iris=(30, 30, 60))
    r = f.rng
    colors = [(255, 90, 140), (60, 220, 210), (255, 160, 60)]
    for i in range(7):
        p = f.surface(r.uniform(-f.L * 0.25, f.L * 0.25), r.uniform(-0.6, 0.6))
        h = r.uniform(0.3, 0.6)
        f.mb.add(p_cone(5, 0.06, 0.03, h), colors[i % 3], loc=p + Vector((0, 0, h / 2)), rot=(r.uniform(-0.5, 0.5), r.uniform(-0.5, 0.5), 0))


def style_angler(f):
    f.standard(fin=(130, 80, 200), spikes=5, iris=(140, 230, 255), eye=1.4)
    L, H = f.L, f.H
    pos = Vector((0, -L * 0.25, H * 0.45))
    for d in (Vector((0, -0.2, 0.35)), Vector((0, -0.3, 0.15)), Vector((0, -0.25, -0.15))):
        nxt = pos + d
        f.mb.add(p_cyl(5), darker(f.color, 0.7), loc=(pos + nxt) / 2, rot=d.to_track_quat("Z", "Y").to_euler(), scale=(0.035, 0.035, d.length / 2))
        pos = nxt
    f.mb.add(p_ico(1), (150, 230, 255), loc=pos, scale=(0.16, 0.16, 0.16))
    for i in range(7):
        f.mb.add(p_cone(4, 0.05, 0.0, 0.22), (240, 240, 230), loc=(-0.3 + i * 0.1, -L * 0.47, -0.08), rot=(math.pi, 0, 0))


def style_gold(f):
    f.standard(color=(255, 200, 40), fin=(255, 150, 30), eye=1.2)
    for y in (-0.1, 0.15):
        f.band(y * f.L, 0.05, (230, 80, 20), 1.02)


def style_bubble(f):
    f.standard(color=f.color, fin=lighter(f.color, 0.3), eye=1.3)
    r = f.rng
    for _ in range(8):
        s = r.uniform(0.06, 0.18)
        f.mb.add(p_ico(1), (210, 255, 255), loc=(r.uniform(-0.8, 0.8), r.uniform(-1, 1), r.uniform(0.6, 1.3)), scale=(s, s, s))


def style_octopus(f):
    c = f.color
    bm = p_ico(2)
    f.mb.add(bm, c, loc=(0, 0, 0.3), scale=(f.W / 2, f.W / 2 * 0.95, f.H / 2))
    f.eyes(iris=(200, 120, 255), size=1.4)
    for i in range(8):
        a = i / 8 * math.pi * 2
        d = Vector((math.cos(a), math.sin(a), 0))
        pos = Vector((0, 0, -f.H * 0.2)) + d * 0.6
        radius = 0.25
        for seg in range(4):
            nxt = pos + d * 0.45 + Vector((0, 0, -0.25 + seg * 0.12))
            dd = nxt - pos
            f.mb.add(p_cone(6, radius, radius * 0.75, dd.length), darker(c, 0.85), loc=(pos + nxt) / 2,
                     rot=dd.normalized().to_track_quat("Z", "Y").to_euler())
            pos = nxt
            radius *= 0.75


STYLES = {
    "basic": style_basic, "crystal": style_crystal, "ice": style_ice, "lava": style_lava,
    "fire": style_fire, "forest": style_forest, "toxic": style_toxic, "steampunk": style_steampunk,
    "space": style_space, "storm": style_storm, "electric": style_electric, "candy": style_candy,
    "sand": style_sand, "pirate": style_pirate, "mushroom": style_mushroom, "cloud": style_cloud,
    "octopus": style_octopus, "skeleton": style_skeleton, "rune": style_rune, "coral": style_coral,
    "angler": style_angler, "gold": style_gold, "bubble": style_bubble,
}


# --------------------------------------------------------------------------- texture palette
def make_palette_material(name, palette):
    n = len(palette)
    cell = 4
    img = bpy.data.images.new(name + "_Palette", width=n * cell, height=cell, alpha=False)
    pixels = []
    for _y in range(cell):
        for i in range(n):
            r, g, b = (int(palette[i][k:k + 2], 16) / 255 for k in (0, 2, 4))
            for _x in range(cell):
                pixels.extend((r, g, b, 1.0))
    img.pixels = pixels
    mat = bpy.data.materials.new(name + "_Mat")
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = img
    tex.interpolation = "Closest"
    mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.8
    return mat, img


def finalize_mesh(name, mb, coll):
    bm = mb.bm
    uv = bm.loops.layers.uv.new("UVMap")
    n = len(mb.palette)
    for f in bm.faces:
        i = f[mb.col_layer]
        u = (i + 0.5) / n
        for loop in f.loops:
            loop[uv].uv = (u, 0.5)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = False
    mat, img = make_palette_material(name, mb.palette)
    me.materials.append(mat)
    # couleur d'aperçu dans la vue 3D (moyenne)
    obj = bpy.data.objects.new(name, me)
    coll.objects.link(obj)
    return obj, img


# --------------------------------------------------------------------------- squelette + animations
def bone_layout(L, shape):
    if shape == "octopus":
        return {
            "Root": ((0, 0, 0), (0, 0, 0.4), None),
            "Body": ((0, 0, 0), (0, 0, 0.8), "Root"),
            "Head": ((0, 0, 0.8), (0, 0, 1.4), "Body"),
            "Tail1": ((0, 0, -0.2), (0, 0, -0.9), "Body"),
            "Tail2": ((0, 0, -0.9), (0, 0, -1.5), "Tail1"),
        }
    return {
        "Root": ((0, 0, 0), (0, L * 0.1, 0), None),
        "Body": ((0, -L * 0.18, 0), (0, L * 0.12, 0), "Root"),
        "Head": ((0, -L * 0.18, 0), (0, -L * 0.5, 0), "Body"),
        "Tail1": ((0, L * 0.12, 0), (0, L * 0.32, 0), "Body"),
        "Tail2": ((0, L * 0.32, 0), (0, L * 0.75, 0), "Tail1"),
    }


def weights_for(co, L, shape):
    """Poids par os selon la position du sommet (le long du corps)."""
    if shape == "octopus":
        z = co.z
        if z > -0.2:
            return {"Body": 1.0} if z < 0.8 else {"Head": 1.0}
        t = min(1.0, (-0.2 - z) / 1.2)
        return {"Tail1": 1 - t, "Tail2": t}
    y = co.y / L
    keys = [(-0.5, "Head"), (-0.25, "Head"), (-0.1, "Body"), (0.1, "Body"), (0.25, "Tail1"), (0.4, "Tail2"), (1.0, "Tail2")]
    for (a, ba), (b, bb) in zip(keys, keys[1:]):
        if a <= y <= b:
            k = (y - a) / (b - a)
            if ba == bb:
                return {ba: 1.0}
            return {ba: 1 - k, bb: k}
    return {"Head": 1.0} if y < -0.5 else {"Tail2": 1.0}


def make_rig(name, mesh_obj, L, shape, coll):
    arm_data = bpy.data.armatures.new(name + "_Rig")
    arm = bpy.data.objects.new(name + "_Rig", arm_data)
    coll.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    layout = bone_layout(L, shape)
    eb = {}
    for bname in BONES:
        head, tail, parent = layout[bname]
        b = arm_data.edit_bones.new(bname)
        b.head = head
        b.tail = tail
        b.roll = 0
        eb[bname] = b
    for bname in BONES:
        parent = layout[bname][2]
        if parent:
            eb[bname].parent = eb[parent]
            eb[bname].use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")

    groups = {b: mesh_obj.vertex_groups.new(name=b) for b in BONES if b != "Root"}
    for v in mesh_obj.data.vertices:
        for bname, w in weights_for(v.co, L, shape).items():
            if w > 0.001:
                groups[bname].add([v.index], w, "REPLACE")
    mod = mesh_obj.modifiers.new("Armature", "ARMATURE")
    mod.object = arm
    mesh_obj.parent = arm
    return arm


def key_pose(arm, frame, pose):
    for bname, (rot, loc) in pose.items():
        pb = arm.pose.bones[bname]
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = rot
        pb.location = loc
        pb.keyframe_insert("rotation_euler", frame=frame)
        pb.keyframe_insert("location", frame=frame)


def make_actions(arm, L, shape):
    if arm.animation_data is None:
        arm.animation_data_create()
    zero = (0, 0, 0)
    octo = shape == "octopus"

    # Nage : ondulation de la tête vers la queue (rotation autour de l'axe vertical)
    swim = bpy.data.actions.new("Swim")
    swim.use_fake_user = True
    arm.animation_data.action = swim
    for f in range(0, 25, 3):
        ph = f / 24 * math.pi * 2
        if octo:
            pose = {
                "Root": (zero, (0, math.sin(ph) * 0.15, 0)),
                "Body": ((math.sin(ph) * 0.05, 0, 0), zero),
                "Head": (zero, zero),
                "Tail1": ((math.sin(ph - 0.8) * 0.35, 0, 0), zero),
                "Tail2": ((math.sin(ph - 1.6) * 0.5, 0, 0), zero),
            }
        else:
            pose = {
                "Root": (zero, zero),
                "Body": ((0, 0, math.sin(ph - 0.6) * 0.08), zero),
                "Head": ((0, 0, math.sin(ph) * 0.1), zero),
                "Tail1": ((0, 0, math.sin(ph - 1.2) * 0.32), zero),
                "Tail2": ((0, 0, math.sin(ph - 1.9) * 0.5), zero),
            }
        key_pose(arm, f, pose)

    # Attaque : recul, puis morsure vers l'avant
    attack = bpy.data.actions.new("Attack")
    attack.use_fake_user = True
    arm.animation_data.action = attack
    poses = [
        (0, {"Root": (zero, zero), "Body": (zero, zero), "Head": (zero, zero), "Tail1": (zero, zero), "Tail2": (zero, zero)}),
        (6, {"Root": (zero, (0, L * 0.12, 0)), "Body": ((0.08, 0, 0), zero), "Head": ((-0.35, 0, 0), zero),
             "Tail1": ((0, 0, 0.45), zero), "Tail2": ((0, 0, 0.6), zero)}),
        (10, {"Root": (zero, (0, -L * 0.25, 0)), "Body": ((-0.05, 0, 0), zero), "Head": ((0.25, 0, 0), zero),
              "Tail1": ((0, 0, -0.35), zero), "Tail2": ((0, 0, -0.5), zero)}),
        (20, {"Root": (zero, zero), "Body": (zero, zero), "Head": (zero, zero), "Tail1": (zero, zero), "Tail2": (zero, zero)}),
    ]
    for frame, pose in poses:
        key_pose(arm, frame, pose)
    arm.animation_data.action = swim


# --------------------------------------------------------------------------- export
def export_fbx(objs, path):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.fbx(
        filepath=path, use_selection=True, object_types={"MESH", "ARMATURE"},
        axis_forward="-Z", axis_up="Y", apply_scale_options="FBX_SCALE_ALL",
        mesh_smooth_type="FACE", add_leaf_bones=False, primary_bone_axis="Y", secondary_bone_axis="X",
        bake_anim=True, bake_anim_use_all_actions=True, bake_anim_use_nla_strips=False,
        bake_anim_force_startend_keying=True, path_mode="COPY", embed_textures=True,
    )


def build(name, color, shape, style, seed, rig=True):
    coll = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(coll)
    mb = MeshBuilder()
    f = Fish(mb, color, shape, random.Random(seed))
    STYLES.get(style, style_basic)(f)
    mesh_obj, img = finalize_mesh(name, mb, coll)
    objs = [mesh_obj]
    if rig:
        arm = make_rig(name, mesh_obj, f.L, shape, coll)
        make_actions(arm, f.L, shape)
        objs.append(arm)
    return coll, objs, img


def parse_args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    only, rig = None, True
    i = 0
    while i < len(argv):
        if argv[i] == "--only":
            only = []
            i += 1
            while i < len(argv) and not argv[i].startswith("--"):
                only.append(argv[i])
                i += 1
            continue
        if argv[i] == "--no-rig":
            rig = False
        i += 1
    return only, rig


def main():
    only, rig = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.fps = 24

    fishes = read_fish_list()
    print("[generate_fish] %d poissons trouvés dans Fish.lua" % len(fishes))
    jobs = [(f["id"], f["color"], f["shape"], f["style"], "fish") for f in fishes]
    jobs += [(bid, col, shape, style, "bosses") for bid, col, shape, style in BOSSES]
    if only:
        jobs = [j for j in jobs if j[0] in only]

    cols = 8
    for index, (fid, color, shape, style, kind) in enumerate(jobs):
        coll, objs, img = build(fid, color, shape, style, zlib.crc32(fid.encode()), rig)
        folder = os.path.join(EXPORT_DIR, kind)
        os.makedirs(folder, exist_ok=True)
        img.filepath_raw = os.path.join(folder, fid + ".png")
        img.file_format = "PNG"
        img.save()
        export_fbx(objs, os.path.join(folder, fid + ".fbx"))
        print("  -> %s (%s, %s)" % (fid, shape, style))
        offset = Vector(((index % cols) * 6.0, (index // cols) * 7.0, 0))
        root = objs[-1]
        root.location += offset

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(EXPORT_DIR, "fish_library.blend"))
    print("[generate_fish] Terminé : %d modèles exportés dans %s" % (len(jobs), EXPORT_DIR))


if __name__ == "__main__":
    main()
