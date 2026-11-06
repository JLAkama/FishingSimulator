"""
Générateur de modèles 3D de poissons (style low-poly) pour Fishing Simulator.

La liste des poissons est lue directement dans src/shared/Config/Fish.lua :
chaque poisson est construit selon sa forme (Shape) et son style (Style),
inspirés des planches de concepts (cristal, toxique, steampunk, espace, tempête,
candy, volcanique, sables, neige, feu, forêt, électrique, pirate, champignon,
nuage, poulpe, squelette, runique, corail, lanterne abyssale, doré, bulle).

Utilisation (Blender 3.6+ / 4.x) :
    blender --background --python blender/generate_fish.py
    blender --background --python blender/generate_fish.py -- --only CandyFish SpaceFish
    blender --background --python blender/generate_fish.py -- --format obj

Résultat :
    blender/export/fish/<FishId>.fbx      -> à importer dans ReplicatedStorage.Assets.FishModels
    blender/export/bosses/<BossId>.fbx    -> à importer dans ReplicatedStorage.Assets.BossModels
    blender/export/fish_library.blend     -> tous les poissons en grille, pour les retoucher

Convention de nommage des objets : Role__RRGGBB__Material__n
Le jeu (FishModelFactory.Prepare) relit ce nom pour appliquer la couleur et le
matériau Roblox à chaque MeshPart après l'import : pas besoin de textures.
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
    ("SnowBoss", (150, 210, 255), "long", "ice"),
    ("VolcanoBoss", (60, 30, 25), "long", "lava"),
    ("PirateBoss", (170, 230, 210), "long", "skeleton"),
    ("AbyssBoss", (60, 30, 140), "octopus", "space"),
]

# largeur (X), longueur (Y), hauteur (Z)
SHAPES = {
    "normal": (0.9, 3.0, 1.5),
    "long": (0.8, 4.0, 1.1),
    "round": (1.4, 2.4, 2.0),
    "flat": (1.6, 3.0, 0.9),
    "octopus": (2.0, 2.0, 2.2),
    "machine": (1.2, 3.4, 1.2),
}


# --------------------------------------------------------------------------- lecture de Fish.lua
def read_fish_list():
    pattern = re.compile(
        r'\{\s*"(\w+)",\s*"([^"]+)",\s*"(\w+)",\s*c\((\d+),\s*(\d+),\s*(\d+)\),\s*"(\w+)",\s*"(\w+)"'
    )
    with open(FISH_LUA, encoding="utf-8") as f:
        text = f.read()
    fishes = []
    for m in pattern.finditer(text):
        fid, name, rarity, r, g, b, shape, style = m.groups()
        fishes.append({
            "id": fid, "name": name, "rarity": rarity,
            "color": (int(r), int(g), int(b)), "shape": shape, "style": style,
        })
    return fishes


# --------------------------------------------------------------------------- utilitaires
def rgb(c):
    return tuple(x / 255 for x in c)


def lighter(c, f=0.5):
    return tuple(int(x + (255 - x) * f) for x in c)


def darker(c, f=0.6):
    return tuple(int(x * f) for x in c)


def hexcolor(c):
    return "%02x%02x%02x" % tuple(max(0, min(255, int(x))) for x in c)


_materials = {}


def get_material(color, mat, emission=0.0, alpha=1.0):
    key = (hexcolor(color), mat, emission, alpha)
    if key in _materials:
        return _materials[key]
    m = bpy.data.materials.new("M_%s_%s" % (hexcolor(color), mat))
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    col = rgb(color) + (1.0,)
    bsdf.inputs["Base Color"].default_value = col
    m.diffuse_color = rgb(color) + (alpha,)  # couleur dans la vue 3D
    if emission > 0:
        for name in ("Emission Color", "Emission"):
            if name in bsdf.inputs:
                bsdf.inputs[name].default_value = col
                break
        if "Emission Strength" in bsdf.inputs:
            bsdf.inputs["Emission Strength"].default_value = emission
    if alpha < 1:
        bsdf.inputs["Alpha"].default_value = alpha
        try:
            m.blend_method = "BLEND"
        except (AttributeError, TypeError):
            pass
    if mat in ("Metal", "CorrodedMetal", "Foil"):
        bsdf.inputs["Metallic"].default_value = 0.8
    _materials[key] = m
    return m


class Builder:
    """Construit les pièces d'un poisson dans une collection."""

    def __init__(self, name):
        self.coll = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(self.coll)
        self.count = 0

    def add(self, role, bm, color, mat="SmoothPlastic", loc=(0, 0, 0), rot=(0, 0, 0),
            scale=(1, 1, 1), emission=0.0, alpha=1.0):
        mtx = (Matrix.Translation(Vector(loc))
               @ Euler(rot).to_matrix().to_4x4()
               @ Matrix.Diagonal(Vector((scale[0], scale[1], scale[2], 1.0))))
        for v in bm.verts:
            v.co = mtx @ v.co
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        self.count += 1
        name = "%s__%s__%s__%d" % (role, hexcolor(color), mat, self.count)
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        bm.free()
        for p in me.polygons:
            p.use_smooth = False
        me.materials.append(get_material(color, mat, emission, alpha))
        obj = bpy.data.objects.new(name, me)
        self.coll.objects.link(obj)
        return obj


# primitives bmesh (centrées sur l'origine, taille ~1)
def p_sphere(seg=12, rings=8):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=1.0)
    return bm


def p_ico(sub=1):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0)
    return bm


def p_cone(seg=6, r1=1.0, r2=0.0, depth=2.0):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg,
                          radius1=r1, radius2=r2, depth=depth)
    return bm


def p_cyl(seg=10):
    return p_cone(seg, 1.0, 1.0, 2.0)


def p_cube():
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    return bm


def p_prism(points, thickness=0.06, plane="YZ"):
    """Polygone 2D extrudé (nageoires, feuilles, flammes, ailes...)."""
    bm = bmesh.new()
    if plane == "YZ":
        to3 = lambda a, b, d: (d, a, b)
    elif plane == "XY":
        to3 = lambda a, b, d: (a, b, d)
    else:  # XZ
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


# --------------------------------------------------------------------------- corps de base
class Fish:
    def __init__(self, b, color, shape, rng):
        self.b = b
        self.color = color
        self.shape = shape
        self.rng = rng
        self.W, self.L, self.H = SHAPES.get(shape, SHAPES["normal"])
        self.parts = {}

    def radius_at(self, y):
        """Demi-largeur / demi-hauteur du corps à la position y (approx)."""
        t = max(-1.0, min(1.0, y / (self.L / 2)))
        base = math.sqrt(max(0.0, 1 - t * t))
        taper = 1 - 0.55 * t if t > 0 else 1.0
        return self.W / 2 * base * taper, self.H / 2 * base * taper

    def body(self, mat="SmoothPlastic", color=None, emission=0.0, alpha=1.0):
        color = color or self.color
        W, L, H = self.W, self.L, self.H
        if self.shape == "machine":
            bm = p_cyl(12)
            self.parts["body"] = self.b.add("Body", bm, color, mat, rot=(math.pi / 2, 0, 0),
                                            scale=(W / 2, H / 2, L / 2))
            return
        bm = p_sphere(14, 9)
        for v in bm.verts:
            v.co.x *= W / 2
            v.co.y *= L / 2
            v.co.z *= H / 2
            t = v.co.y / (L / 2)
            if t > 0:  # queue plus fine
                f = 1 - 0.55 * t
                v.co.x *= f
                v.co.z *= f
        self.parts["body"] = self.b.add("Body", bm, color, mat, emission=emission, alpha=alpha)
        if self.shape != "octopus" and alpha >= 1:
            bm = p_sphere(12, 7)
            self.b.add("Belly", bm, lighter(color, 0.45), mat,
                       loc=(0, -L * 0.05, -H * 0.17), scale=(W * 0.43, L * 0.4, H * 0.3))

    def tail(self, color=None, mat="SmoothPlastic", emission=0.0, ragged=False):
        color = color or darker(self.color, 0.75)
        L, H = self.L, self.H
        tl = L * 0.32
        y0 = L / 2 - 0.15
        pts = [(y0, 0), (y0 + tl, H * 0.5), (y0 + tl * 0.65, 0.0), (y0 + tl, -H * 0.5)]
        if ragged:
            pts = [(y0, 0), (y0 + tl, H * 0.5), (y0 + tl * 0.8, H * 0.2), (y0 + tl * 0.95, H * 0.05),
                   (y0 + tl * 0.7, 0.0), (y0 + tl * 0.95, -H * 0.1), (y0 + tl, -H * 0.5)]
        self.b.add("Fin_Tail", p_prism(pts, 0.07), color, mat, emission=emission)

    def dorsal(self, color=None, mat="SmoothPlastic", emission=0.0, spiky=False):
        color = color or darker(self.color, 0.75)
        L, H = self.L, self.H
        top = H * 0.45
        if spiky:
            pts = [(-L * 0.2, top)]
            for i in range(5):
                y = -L * 0.2 + i * L * 0.1
                pts.append((y + L * 0.03, top + H * 0.45))
                pts.append((y + L * 0.08, top + H * 0.1))
            pts.append((L * 0.3, top - 0.05))
        else:
            pts = [(-L * 0.12, top), (L * 0.05, top + H * 0.4), (L * 0.25, top - 0.05)]
        self.b.add("Fin_Dorsal", p_prism(pts, 0.06), color, mat, emission=emission)

    def side_fins(self, color=None, mat="SmoothPlastic", emission=0.0):
        color = color or darker(self.color, 0.75)
        W, L, H = self.W, self.L, self.H
        for side in (-1, 1):
            pts = [(0, 0), (0.55, 0.25), (0.45, -0.15)]
            self.b.add("Fin_Side", p_prism(pts, 0.05, "XY"), color, mat, emission=emission,
                       loc=(side * W * 0.42, -L * 0.08, -H * 0.18),
                       rot=(0, side * 0.5, 0 if side > 0 else math.pi), scale=(1, 1, 1))

    def eyes(self, iris=(15, 15, 15), glow=False, big=1.0):
        W, L, H = self.W, self.L, self.H
        for side in (-1, 1):
            pos = Vector((side * W * 0.36, -L * 0.33, H * 0.13))
            self.b.add("Eye_White", p_ico(1), (255, 255, 255), "SmoothPlastic", loc=pos,
                       scale=(0.17 * big,) * 3)
            self.b.add("Eye", p_ico(1), iris, "Neon" if glow else "SmoothPlastic",
                       loc=pos + Vector((side * 0.08, -0.04, 0)), scale=(0.1 * big,) * 3,
                       emission=3.0 if glow else 0.0)

    def mouth_teeth(self, n=5, color=(250, 250, 240)):
        W, L, H = self.W, self.L, self.H
        for i in range(n):
            x = (i - (n - 1) / 2) * W * 0.15
            self.b.add("Tooth", p_cone(4, 0.05, 0.0, 0.2), color, "SmoothPlastic",
                       loc=(x, -L * 0.47, -H * 0.05), rot=(math.pi, 0, 0))

    def band(self, y, thickness, color, mat="SmoothPlastic", emission=0.0, grow=1.06):
        rx, rz = self.radius_at(y)
        if rx <= 0.02:
            return
        self.b.add("Band", p_cyl(14), color, mat, loc=(0, y, 0), rot=(math.pi / 2, 0, 0),
                   scale=(rx * grow, rz * grow, thickness / 2), emission=emission)

    def on_surface(self, y, angle):
        """Point à la surface du corps (angle 0 = dessus, pi/2 = côté droit)."""
        rx, rz = self.radius_at(y)
        return Vector((math.sin(angle) * rx, y, math.cos(angle) * rz))

    def standard(self, **kw):
        self.body(kw.get("mat", "SmoothPlastic"), kw.get("color"), kw.get("emission", 0.0), kw.get("alpha", 1.0))
        self.tail(kw.get("fin_color"), kw.get("fin_mat", "SmoothPlastic"), kw.get("fin_emission", 0.0),
                  kw.get("ragged", False))
        self.dorsal(kw.get("fin_color"), kw.get("fin_mat", "SmoothPlastic"), kw.get("fin_emission", 0.0),
                    kw.get("spiky", False))
        self.side_fins(kw.get("fin_color"), kw.get("fin_mat", "SmoothPlastic"), kw.get("fin_emission", 0.0))
        self.eyes(kw.get("iris", (15, 15, 15)), kw.get("glow_eyes", False), kw.get("big_eyes", 1.0))


# --------------------------------------------------------------------------- styles
def style_basic(f):
    f.standard()


def style_crystal(f):
    # Poisson Cristallin / Cristal de Glace / Cristal de Feu
    c = f.color
    f.standard(mat="Glass", color=lighter(c, 0.25), fin_color=lighter(c, 0.1), fin_mat="Glass",
               fin_emission=0.5, glow_eyes=True, iris=darker(c, 0.6))
    r = f.rng
    for i in range(7):
        y = -f.L * 0.3 + i * f.L * 0.09
        p = f.on_surface(y, r.uniform(-0.5, 0.5))
        h = r.uniform(0.4, 1.0)
        f.b.add("Crystal", p_cone(5, 0.14, 0.0, h), lighter(c, 0.35), "Glass",
                loc=p + Vector((0, 0, h * 0.35)), rot=(r.uniform(-0.6, 0.2), r.uniform(-0.4, 0.4), r.uniform(0, 6)),
                emission=0.8)
    for side in (-1, 1):  # gemmes sur les flancs
        for y in (-0.1, 0.35):
            f.b.add("Gem", p_ico(0), darker(c, 0.6), "Neon", loc=f.on_surface(y * f.L * 0.6, side * math.pi / 2),
                    scale=(0.12, 0.2, 0.2), emission=2.0)
    for i in range(3):  # éclats sous le ventre
        p = f.on_surface(-f.L * 0.1 + i * 0.4, math.pi)
        f.b.add("Crystal", p_cone(5, 0.12, 0.0, 0.5), lighter(c, 0.4), "Glass", loc=p, rot=(math.pi + 0.4, 0, i), emission=0.8)


def style_ice(f):
    c = f.color
    f.standard(mat="Ice", fin_color=lighter(c, 0.3), fin_mat="Ice", spiky=True)
    for i in range(5):
        y = -f.L * 0.3 + i * f.L * 0.14
        p = f.on_surface(y, 0)
        f.b.add("IceSpike", p_cone(4, 0.12, 0.0, 0.8), lighter(c, 0.45), "Ice", loc=p + Vector((0, 0, 0.3)),
                rot=(-0.5, 0, 0))
    for i in range(4):  # pics sous le ventre
        p = f.on_surface(-f.L * 0.15 + i * 0.4, math.pi)
        f.b.add("IceSpike", p_cone(4, 0.07, 0.0, 0.35), lighter(c, 0.5), "Ice", loc=p, rot=(math.pi + 0.3, 0, 0))


def style_lava(f):
    # Poisson Volcanique : roche sombre + fissures de lave
    lava = (255, 110, 20)
    f.standard(mat="Basalt", fin_color=lava, fin_mat="Neon", fin_emission=3.0, glow_eyes=True, iris=(255, 230, 60))
    r = f.rng
    for i in range(10):  # plaques de roche
        y = r.uniform(-f.L * 0.35, f.L * 0.35)
        ang = r.uniform(-2.2, 2.2)
        p = f.on_surface(y, ang)
        f.b.add("Rock", p_cube(), darker(f.color, 1.2), "Basalt", loc=p, rot=(r.random(), r.random(), r.random()),
                scale=(0.35, 0.35, 0.18))
    for i in range(6):  # fissures
        y = -f.L * 0.3 + i * f.L * 0.12
        f.band(y, 0.04, lava, "Neon", emission=4.0, grow=1.03)


def style_fire(f):
    # Poisson de Feu : nageoires en flammes
    orange, yellow = (255, 120, 20), (255, 210, 60)
    f.standard(mat="SmoothPlastic", fin_color=orange, fin_mat="Neon", fin_emission=3.0, glow_eyes=True,
               iris=(255, 240, 120))
    r = f.rng
    L, H = f.L, f.H
    for i in range(9):  # flammes le long du dos et de la queue
        y = -L * 0.15 + i * L * 0.11
        h = r.uniform(0.6, 1.3)
        pts = [(y - 0.2, 0), (y + 0.35, h), (y + 0.2, 0)]
        f.b.add("Flame", p_prism(pts, 0.05), yellow if i % 2 else orange, "Neon",
                loc=(0, 0, f.radius_at(y)[1] * 0.8), emission=4.0)
    f.b.add("Beak", p_cone(4, 0.2, 0.0, 0.5), (255, 190, 40), "SmoothPlastic", loc=(0, -L * 0.53, -H * 0.05),
            rot=(math.pi / 2, 0, 0))


def style_forest(f):
    # Poisson de la Forêt : bûche moussue + feuilles
    green = (80, 170, 60)
    f.standard(mat="Wood", fin_color=green, fin_mat="Grass")
    r = f.rng
    leaf = [(0, 0), (0.25, 0.12), (0.6, 0), (0.25, -0.12)]
    for i in range(8):
        y = r.uniform(-f.L * 0.3, f.L * 0.45)
        p = f.on_surface(y, r.uniform(-1.2, 1.2))
        f.b.add("Leaf", p_prism(leaf, 0.03, "XY"), (70 + r.randint(0, 40), 160 + r.randint(0, 40), 60), "Grass",
                loc=p, rot=(r.uniform(-0.5, 0.5), r.uniform(-0.8, 0.8), r.uniform(0, 6)), scale=(1.4, 1.4, 1))
    for i in range(3):  # brindilles
        p = f.on_surface(-f.L * 0.1 + i * 0.5, r.uniform(-0.5, 0.5))
        f.b.add("Twig", p_cyl(5), (100, 70, 40), "Wood", loc=p + Vector((0, 0, 0.3)), rot=(r.uniform(-0.6, 0.6), 0.3, 0),
                scale=(0.05, 0.05, 0.4))
    f.b.add("Moss", p_sphere(10, 6), (90, 140, 50), "Grass", loc=(0, -f.L * 0.05, f.H * 0.38),
            scale=(f.W * 0.4, f.L * 0.3, 0.12))


def style_toxic(f):
    # Poisson Toxique : bulles vertes + épines
    green = (130, 255, 60)
    f.standard(fin_color=(150, 200, 120), ragged=True, spiky=True, glow_eyes=True, iris=green)
    r = f.rng
    for i in range(7):
        p = f.on_surface(r.uniform(-f.L * 0.3, f.L * 0.25), r.uniform(-0.8, 0.8))
        s = r.uniform(0.12, 0.28)
        f.b.add("Blob", p_ico(1), green, "Neon", loc=p, scale=(s, s, s), emission=2.5)
    for i in range(5):
        p = f.on_surface(-f.L * 0.2 + i * 0.35, math.pi)
        f.b.add("Spike", p_cone(4, 0.06, 0.0, 0.35), (200, 200, 170), "SmoothPlastic", loc=p, rot=(math.pi + 0.3, 0, 0))
    f.mouth_teeth(5)


def style_steampunk(f):
    # Poisson Steampunk : sous-marin en cuivre
    copper, brass = (180, 110, 60), (200, 150, 70)
    f.body("CorrodedMetal", copper)
    L, H, W = f.L, f.H, f.W
    f.b.add("Nose", p_cyl(10), (110, 110, 115), "Metal", loc=(0, -L * 0.6, 0), rot=(math.pi / 2, 0, 0),
            scale=(0.3, 0.3, 0.25))
    f.b.add("Chimney", p_cyl(8), darker(copper, 0.8), "Metal", loc=(0, -L * 0.05, H * 0.75), scale=(0.18, 0.18, 0.35))
    f.b.add("Pipe", p_cyl(6), brass, "Metal", loc=(0, -L * 0.25, H * 0.62), rot=(math.pi / 2, 0, 0),
            scale=(0.07, 0.07, 0.35))
    for side in (-1, 1):
        f.b.add("Porthole", p_cyl(12), (120, 200, 230), "Glass", loc=(side * W * 0.52, -L * 0.25, H * 0.1),
                rot=(0, math.pi / 2, 0), scale=(0.25, 0.25, 0.05))
        for k, y in enumerate((0.05, 0.4)):  # engrenages
            gy = y * L * 0.6
            f.b.add("Gear", p_cyl(12), brass, "Metal", loc=(side * W * 0.55, gy, -H * 0.15), rot=(0, math.pi / 2, 0),
                    scale=(0.3, 0.3, 0.05))
            for t in range(8):
                a = t / 8 * math.pi * 2
                f.b.add("GearTooth", p_cube(), brass, "Metal",
                        loc=(side * W * 0.55, gy + math.cos(a) * 0.33, -H * 0.15 + math.sin(a) * 0.33),
                        rot=(a, 0, 0), scale=(0.08, 0.08, 0.1))
        f.b.add("Gauge", p_cyl(10), (240, 235, 220), "SmoothPlastic", loc=(side * W * 0.55, L * 0.2, H * 0.25),
                rot=(0, math.pi / 2, 0), scale=(0.15, 0.15, 0.04))
    for i in range(3):  # hélice
        pts = [(0, 0), (0.12, 0.6), (-0.12, 0.6)]
        f.b.add("Propeller", p_prism(pts, 0.05, "XZ"), brass, "Metal", loc=(0, L * 0.58, 0), rot=(0, i * 2 * math.pi / 3, 0))


def style_space(f):
    # Poisson de l'Espace : corps nuit étoilée
    c = f.color
    f.standard(mat="Neon", color=darker(c, 0.7), emission=0.6, fin_color=(150, 110, 255), fin_mat="Glass",
               fin_emission=1.0, glow_eyes=True, iris=(220, 220, 255))
    r = f.rng
    for i in range(18):
        p = f.on_surface(r.uniform(-f.L * 0.4, f.L * 0.4), r.uniform(-2.5, 2.5))
        s = r.uniform(0.03, 0.08)
        f.b.add("Star", p_ico(0), (255, 255, 255), "Neon", loc=p, scale=(s, s, s), emission=5.0)


def style_storm(f):
    # Poisson Tempête : nuages + éclairs
    f.standard(fin_color=(80, 85, 100), glow_eyes=True, iris=(255, 240, 80))
    f.mouth_teeth(6)
    r = f.rng
    for i in range(6):
        p = f.on_surface(r.uniform(-f.L * 0.3, f.L * 0.4), r.uniform(-1.5, 1.5))
        f.b.add("Bolt", p_cube(), (255, 240, 80) if i % 2 else (90, 220, 255), "Neon", loc=p,
                rot=(r.random() * 3, r.random() * 3, r.random() * 3), scale=(0.04, 0.6, 0.04), emission=5.0)
    for i in range(6):
        p = f.on_surface(r.uniform(0, f.L * 0.5), r.uniform(-1, 1))
        s = r.uniform(0.3, 0.55)
        f.b.add("Cloud", p_ico(1), (115, 120, 135), "SmoothPlastic", loc=p + Vector((0, 0.2, 0.15)), scale=(s, s, s * 0.8))


def style_electric(f):
    # Poisson Électrique : circuits néon
    cyan = (60, 220, 255)
    f.standard(fin_color=cyan, fin_mat="Neon", fin_emission=2.0, glow_eyes=True, iris=cyan)
    for i in range(6):
        f.band(-f.L * 0.3 + i * f.L * 0.12, 0.05, cyan, "Neon", emission=3.0, grow=1.03)
    for side in (-1, 1):
        f.b.add("Circuit", p_cube(), cyan, "Neon", loc=(side * f.W * 0.4, 0, 0), scale=(0.03, f.L * 0.6, 0.04),
                emission=3.0)


def style_candy(f):
    # Poisson Candy : bonbon menthe + sucres colorés
    f.standard(color=(255, 235, 235), fin_color=(255, 110, 160), fin_mat="Glass", fin_emission=0.3)
    for y in (-0.05, 0.35):
        yy = y * f.L
        rx, rz = f.radius_at(yy)
        for side in (-1, 1):
            f.b.add("Swirl", p_cyl(16), (255, 255, 255), "SmoothPlastic", loc=(side * rx * 0.85, yy, 0),
                    rot=(0, math.pi / 2, 0), scale=(rz * 0.8, rz * 0.8, 0.06))
            for k in range(4):
                f.b.add("SwirlRed", p_prism([(0, 0), (rz * 0.8, 0.12), (rz * 0.8, -0.25)], 0.03, "YZ"),
                        (225, 30, 50), "SmoothPlastic", loc=(side * (rx * 0.85 + 0.04), yy, 0), rot=(k * math.pi / 2, 0, 0))
    colors = [(80, 200, 255), (255, 220, 60), (120, 230, 90), (200, 100, 255), (255, 120, 40)]
    r = f.rng
    for i in range(14):
        p = f.on_surface(r.uniform(-f.L * 0.35, f.L * 0.4), r.uniform(-1.4, 1.4))
        f.b.add("Sprinkle", p_ico(0), colors[i % 5], "SmoothPlastic", loc=p, scale=(0.07, 0.07, 0.07))


def style_sand(f):
    # Poisson des Sables : épines + queue de scorpion
    f.standard(fin_color=lighter(f.color, 0.2), spiky=True, iris=(200, 170, 60))
    r = f.rng
    for i in range(6):
        p = f.on_surface(r.uniform(-f.L * 0.3, f.L * 0.3), r.uniform(-1.6, 1.6))
        f.b.add("Rock", p_cube(), darker(f.color, 0.85), "Sand", loc=p, rot=(r.random(), r.random(), r.random()),
                scale=(0.2, 0.2, 0.12))
    y, z = f.L * 0.45, f.H * 0.3
    for i in range(5):
        s = 0.22 - i * 0.025
        f.b.add("Stinger", p_ico(1), darker(f.color, 0.9), "Sand", loc=(0, y, z), scale=(s, s, s))
        y -= 0.12
        z += 0.3
    f.b.add("Stinger", p_cone(5, 0.1, 0.0, 0.35), darker(f.color, 0.6), "Sand", loc=(0, y - 0.1, z - 0.05),
            rot=(2.2, 0, 0))
    for side in (-1, 1):  # barbillons
        f.b.add("Whisker", p_cyl(4), darker(f.color, 0.8), "Sand", loc=(side * 0.2, -f.L * 0.5, -f.H * 0.2),
                rot=(1.2, side * 0.6, 0), scale=(0.025, 0.025, 0.3))


def style_pirate(f):
    f.standard(fin_color=(130, 90, 50))
    L, H, W = f.L, f.H, f.W
    for i in range(3):
        f.band(-L * 0.05 + i * L * 0.13, 0.18, (25, 25, 25))
    f.b.add("Bandana", p_sphere(12, 6), (200, 30, 30), "Fabric", loc=(0, -L * 0.3, H * 0.28), scale=(W * 0.55, L * 0.16, H * 0.2))
    f.b.add("BandanaKnot", p_ico(1), (200, 30, 30), "Fabric", loc=(0, -L * 0.15, H * 0.45), scale=(0.15, 0.15, 0.15))
    f.b.add("EyePatch", p_cyl(10), (10, 10, 10), "Fabric", loc=(W * 0.45, -L * 0.33, H * 0.13), rot=(0, math.pi / 2, 0),
            scale=(0.2, 0.2, 0.05))


def style_mushroom(f):
    f.standard(fin_color=darker(f.color, 0.8), iris=(220, 180, 40))
    f.mouth_teeth(4)
    r = f.rng
    for i in range(4):
        y = -f.L * 0.2 + i * f.L * 0.15
        p = f.on_surface(y, r.uniform(-0.4, 0.4))
        h = r.uniform(0.3, 0.7)
        f.b.add("Stem", p_cyl(8), (240, 230, 210), "SmoothPlastic", loc=p + Vector((0, 0, h / 2)), scale=(0.08, 0.08, h / 2))
        cap = p_sphere(10, 6)
        for v in cap.verts:
            v.co.z = max(v.co.z, 0)
        s = r.uniform(0.25, 0.4)
        f.b.add("Cap", cap, (220, 60, 40), "SmoothPlastic", loc=p + Vector((0, 0, h)), scale=(s, s, s * 0.7))
        f.b.add("CapDot", p_ico(0), (255, 240, 220), "SmoothPlastic", loc=p + Vector((s * 0.4, 0, h + s * 0.5)),
                scale=(0.05, 0.05, 0.05))


def style_cloud(f):
    # Poisson Nuage : boule de nuage avec ailes
    f.body(color=(200, 230, 255))
    f.eyes(big=1.3)
    r = f.rng
    for i in range(8):
        s = r.uniform(0.35, 0.6)
        f.b.add("Puff", p_ico(1), (255, 255, 255), "SmoothPlastic",
                loc=(r.uniform(-0.5, 0.5), f.L * 0.3 + r.uniform(0, 0.7), r.uniform(-0.5, 0.4)), scale=(s, s, s))
    wing = [(0, 0), (0.4, 0.25), (0.9, 0.5), (0.8, 0.15), (0.6, -0.05)]
    for side in (-1, 1):
        f.b.add("Wing", p_prism(wing, 0.05, "XZ"), (255, 255, 255), "SmoothPlastic",
                loc=(side * f.W * 0.35, -f.L * 0.05, f.H * 0.3), scale=(side, 1, 1))


def style_octopus(f):
    # Poulpe des Ombres / Kraken
    c = f.color
    f.body("SmoothPlastic", c)
    f.eyes(iris=(200, 120, 255), glow=True, big=1.4)
    for i in range(8):
        a = i / 8 * math.pi * 2
        d = Vector((math.cos(a), math.sin(a), 0))
        pos = Vector((0, 0, -f.H * 0.3)) + d * 0.6
        radius = 0.25
        for seg in range(4):
            nxt = pos + d * 0.45 + Vector((0, 0, -0.25 + seg * 0.12))
            mid = (pos + nxt) / 2
            direction = (nxt - pos).normalized()
            rot = direction.to_track_quat("Z", "Y").to_euler()
            f.b.add("Tentacle", p_cone(8, radius, radius * 0.75, (nxt - pos).length), darker(c, 0.85), "SmoothPlastic",
                    loc=mid, rot=rot)
            pos = nxt
            radius *= 0.75
    for i in range(10):  # ventouses / taches
        p = f.on_surface(f.rng.uniform(-0.8, 0.8), f.rng.uniform(-2, 2))
        f.b.add("Spot", p_ico(0), (160, 100, 220), "Neon", loc=p, scale=(0.07, 0.07, 0.07), emission=1.5)


def style_skeleton(f):
    # Poisson Squelette
    bone = (235, 235, 225)
    L, H, W = f.L, f.H, f.W
    f.b.add("Spine", p_cyl(6), bone, "SmoothPlastic", loc=(0, L * 0.05, 0), rot=(math.pi / 2, 0, 0), scale=(0.07, 0.07, L * 0.42))
    for i in range(7):
        y = -L * 0.12 + i * L * 0.09
        rx, rz = f.radius_at(y)
        for sgn in (-1, 1):
            f.b.add("Rib", p_cube(), bone, "SmoothPlastic", loc=(0, y, sgn * rz * 0.5), rot=(0.3 * sgn, 0, 0),
                    scale=(rx * 1.8, 0.06, rz * 0.9))
    f.b.add("Skull", p_sphere(10, 7), bone, "SmoothPlastic", loc=(0, -L * 0.35, 0), scale=(W * 0.5, L * 0.18, H * 0.45))
    for side in (-1, 1):
        f.b.add("EyeSocket", p_ico(1), (20, 20, 20), "SmoothPlastic", loc=(side * W * 0.38, -L * 0.38, H * 0.1),
                scale=(0.15, 0.15, 0.15))
    f.mouth_teeth(6, bone)
    f.tail(bone)
    f.dorsal(bone, spiky=True)


def style_rune(f):
    # Poisson Runique : pierre gravée
    f.standard(mat="Slate", fin_color=darker(f.color, 0.8), fin_mat="Slate", glow_eyes=True, iris=(255, 200, 60))
    r = f.rng
    for i in range(8):
        p = f.on_surface(r.uniform(-f.L * 0.35, f.L * 0.35), r.choice([-1, 1]) * r.uniform(0.9, 2.0))
        f.b.add("Plate", p_cube(), darker(f.color, 1.1), "Slate", loc=p, rot=(r.random(), r.random(), r.random()),
                scale=(0.35, 0.35, 0.12))
    for i in range(8):
        side = 1 if i % 2 else -1
        p = f.on_surface(-f.L * 0.3 + i * 0.3, side * math.pi / 2)
        f.b.add("Rune", p_cube(), (255, 200, 60), "Neon", loc=p, rot=(0, 0, r.uniform(-0.5, 0.5)),
                scale=(0.03, 0.18, 0.06), emission=3.0)


def style_coral(f):
    f.standard(fin_color=(255, 90, 170), fin_mat="SmoothPlastic", iris=(30, 30, 60))
    r = f.rng
    colors = [(255, 90, 140), (60, 220, 210), (255, 160, 60)]
    for i in range(8):
        p = f.on_surface(r.uniform(-f.L * 0.25, f.L * 0.25), r.uniform(-0.6, 0.6))
        h = r.uniform(0.3, 0.7)
        f.b.add("Coral", p_cone(6, 0.07, 0.03, h), colors[i % 3], "SmoothPlastic", loc=p + Vector((0, 0, h / 2)),
                rot=(r.uniform(-0.5, 0.5), r.uniform(-0.5, 0.5), 0))
        f.b.add("CoralTip", p_ico(0), colors[i % 3], "SmoothPlastic", loc=p + Vector((0, 0, h)), scale=(0.08, 0.08, 0.08))
    f.b.add("Moss", p_sphere(10, 6), (60, 210, 190), "Grass", loc=(0, 0, f.H * 0.4), scale=(f.W * 0.35, f.L * 0.25, 0.12))


def style_angler(f):
    # Lanterne Abyssale
    f.standard(fin_color=(130, 80, 200), spiky=True, glow_eyes=True, iris=(140, 230, 255), big_eyes=1.4)
    f.mouth_teeth(7)
    L, H = f.L, f.H
    pos = Vector((0, -L * 0.25, H * 0.45))
    for i, d in enumerate([Vector((0, -0.2, 0.35)), Vector((0, -0.3, 0.15)), Vector((0, -0.25, -0.15))]):
        nxt = pos + d
        mid = (pos + nxt) / 2
        rot = (nxt - pos).normalized().to_track_quat("Z", "Y").to_euler()
        f.b.add("Stalk", p_cyl(5), darker(f.color, 0.7), "SmoothPlastic", loc=mid, rot=rot, scale=(0.04, 0.04, d.length / 2))
        pos = nxt
    f.b.add("Lure", p_ico(1), (150, 230, 255), "Neon", loc=pos, scale=(0.18, 0.18, 0.18), emission=6.0)
    for i in range(6):
        f.band(-L * 0.2 + i * L * 0.12, 0.03, (90, 160, 255), "Neon", emission=1.5, grow=1.02)


def style_gold(f):
    f.standard(mat="Foil", fin_color=(255, 160, 30), fin_mat="Foil", iris=(30, 20, 10), big_eyes=1.2)
    for y in (-0.1, 0.15):
        f.band(y * f.L, 0.05, (230, 80, 20), "SmoothPlastic", grow=1.02)
    r = f.rng
    for i in range(6):
        p = f.on_surface(r.uniform(-f.L * 0.4, f.L * 0.4), r.uniform(-2, 2)) * 1.2
        f.b.add("Sparkle", p_ico(0), (255, 245, 180), "Neon", loc=p, scale=(0.05, 0.05, 0.05), emission=6.0)


def style_bubble(f):
    f.body("Glass", f.color, alpha=0.5)
    f.tail(lighter(f.color, 0.3), "Glass")
    f.side_fins(lighter(f.color, 0.3), "Glass")
    f.eyes(big=1.3)
    r = f.rng
    for i in range(10):
        s = r.uniform(0.06, 0.22)
        f.b.add("Bubble", p_ico(1), (210, 255, 255), "Glass",
                loc=(r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(0.3, 1.4)), scale=(s, s, s), alpha=0.4)


STYLES = {
    "basic": style_basic, "crystal": style_crystal, "ice": style_ice, "lava": style_lava,
    "fire": style_fire, "forest": style_forest, "toxic": style_toxic, "steampunk": style_steampunk,
    "space": style_space, "storm": style_storm, "electric": style_electric, "candy": style_candy,
    "sand": style_sand, "pirate": style_pirate, "mushroom": style_mushroom, "cloud": style_cloud,
    "octopus": style_octopus, "skeleton": style_skeleton, "rune": style_rune, "coral": style_coral,
    "angler": style_angler, "gold": style_gold, "bubble": style_bubble,
}


# --------------------------------------------------------------------------- export
def export(builder, path, fmt):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in builder.coll.objects:
        obj.select_set(True)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if fmt == "obj":
        bpy.ops.wm.obj_export(filepath=path, export_selected_objects=True, export_materials=True,
                              forward_axis="NEGATIVE_Z", up_axis="Y")
    else:
        bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={"MESH"},
                                 axis_forward="-Z", axis_up="Y", apply_scale_options="FBX_SCALE_ALL",
                                 mesh_smooth_type="FACE")


def build(name, color, shape, style, seed):
    b = Builder(name)
    f = Fish(b, color, shape, random.Random(seed))
    STYLES.get(style, style_basic)(f)
    return b


def parse_args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    only, fmt = None, "fbx"
    i = 0
    while i < len(argv):
        if argv[i] == "--only":
            only = []
            i += 1
            while i < len(argv) and not argv[i].startswith("--"):
                only.append(argv[i])
                i += 1
            continue
        if argv[i] == "--format" and i + 1 < len(argv):
            fmt = argv[i + 1]
            i += 2
            continue
        i += 1
    return only, fmt


def main():
    only, fmt = parse_args()
    # scène vide
    bpy.ops.wm.read_factory_settings(use_empty=True)

    fishes = read_fish_list()
    print("[generate_fish] %d poissons trouvés dans Fish.lua" % len(fishes))

    jobs = [(f["id"], f["color"], f["shape"], f["style"], "fish") for f in fishes]
    jobs += [(bid, col, shape, style, "bosses") for bid, col, shape, style in BOSSES]
    if only:
        jobs = [j for j in jobs if j[0] in only]

    cols = 8
    for index, (fid, color, shape, style, kind) in enumerate(jobs):
        builder = build(fid, color, shape, style, seed=zlib.crc32(fid.encode()))
        path = os.path.join(EXPORT_DIR, kind, "%s.%s" % (fid, fmt))
        export(builder, path, fmt)
        print("  -> %s (%s, %s)" % (path, shape, style))
        # rangement en grille pour la bibliothèque .blend
        offset = Vector(((index % cols) * 6.0, (index // cols) * 7.0, 0))
        for obj in builder.coll.objects:
            obj.location += offset

    os.makedirs(EXPORT_DIR, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(EXPORT_DIR, "fish_library.blend"))
    print("[generate_fish] Terminé : %d modèles exportés dans %s" % (len(jobs), EXPORT_DIR))


if __name__ == "__main__":
    main()
