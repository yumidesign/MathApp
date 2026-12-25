"""Renders the three pieces that fly out of the eggs: python pieces.py <outdir>"""
import math
import sys

import bpy
from mathutils import Vector

lin = lambda h: tuple(((int(h[i:i + 2], 16) / 255 + .055) / 1.055) ** 2.4 for i in (1, 3, 5))


def scene_for(name, verts, faces, col, emit, es, solid, sub, smooth):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    me = bpy.data.meshes.new('m')
    me.from_pydata(verts, [], faces)
    me.polygons.foreach_set('use_smooth', [smooth] * len(me.polygons))
    o = bpy.data.objects.new('o', me)
    sc.collection.objects.link(o)
    if solid:
        m = o.modifiers.new('t', 'SOLIDIFY')
        m.thickness = solid
        m.offset = 0
    b = o.modifiers.new('b', 'BEVEL')
    b.width, b.segments = .025, 3
    if sub:
        o.modifiers.new('s', 'SUBSURF').render_levels = sub
    m = bpy.data.materials.new('m')
    m.use_nodes = True
    p = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED').inputs
    p['Base Color'].default_value = (*lin(col), 1)
    p['Emission Color'].default_value = (*lin(emit), 1)
    p['Emission Strength'].default_value = es
    p['Roughness'].default_value, p['Coat Weight'].default_value = .25, .8
    p['Subsurface Weight'].default_value, p['Subsurface Scale'].default_value = .25, .3
    me.materials.append(m)
    sc.world = bpy.data.worlds.new('w')
    sc.world.use_nodes = True
    bg = next(n for n in sc.world.node_tree.nodes if n.type == 'BACKGROUND')
    bg.inputs[0].default_value, bg.inputs[1].default_value = (*lin('#b8b0ff'), 1), .55
    for loc, e in (((-3, -3, 4), 170), ((3, -1, 2), 60)):
        L = bpy.data.lights.new('l', 'AREA')
        L.energy, L.size = e, 2
        lo = bpy.data.objects.new('l', L)
        lo.location = loc
        lo.rotation_euler = (-Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
        sc.collection.objects.link(lo)
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c'))
    cam.data.type, cam.data.ortho_scale = 'ORTHO', 2.2
    cam.location, cam.rotation_euler = (0, 0, 6), (0, 0, 0)
    sc.collection.objects.link(cam)
    sc.camera = cam
    r = sc.render
    r.engine, r.film_transparent, r.resolution_x, r.resolution_y = 'CYCLES', True, 192, 192
    sc.cycles.samples, sc.view_settings.view_transform = 48, 'Standard'
    r.filepath = f'{sys.argv[1]}/{name}_piece.png'
    bpy.ops.render.render(write_still=True)


# crystal shard: a tilted six-sided double point
n = 6
v = [(.3 * math.cos(a) , -.25 if j == 0 else .35, .3 * math.sin(a)) for j in (0, 1) for a in [i * math.pi / 3 + .35 for i in range(n)]] + [(0, -.95, 0), (0, 1.0, 0)]
f = [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)] + [((i + 1) % n, 2 * n, i) for i in range(n)] + [(n + i, 2 * n + 1, n + (i + 1) % n) for i in range(n)]
scene_for('tetra', v, f, '#8fe6ff', '#4a9dff', .5, 0, 0, False)

# maple leaf: outline fan, gently cupped
half = [(0, 1.0), (.14, .62), (.36, .72), (.33, .4), (.86, .5), (.7, .2), (.92, .02), (.42, -.2), (.5, -.42), (.07, -.36), (.05, -.95)]
pts = half + [(-x, y) for x, y in reversed(half[1:])]
v = [(0, -.05, .1)] + [(x, y, .22 * abs(x) - .1 * y * y) for x, y in pts]
f = [(0, i + 1, (i + 1) % len(pts) + 1) for i in range(len(pts))]
scene_for('deca', v, f, '#ff8a2a', '#ff6a10', .45, .06, 0, True)

# petal: a cupped grid
N = 10
v, f = [], []
for j in range(N + 1):
    y = -.95 + 1.9 * j / N
    w = .62 * math.sin(math.pi * (.06 + .86 * (j / N) ** .8)) ** .75
    for i in range(N + 1):
        u = i / N * 2 - 1
        v.append((u * w, y - (.1 * (1 - abs(u)) if j == N else 0), .35 * u * u * w + .18 * (j / N) ** 2))
for j in range(N):
    for i in range(N):
        a = j * (N + 1) + i
        f.append((a, a + 1, a + N + 2, a + N + 1))
scene_for('triomi', v, f, '#ff9ad0', '#ff5cb4', .3, .05, 2, True)
