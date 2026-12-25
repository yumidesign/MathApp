"""Renders the Home planet for "oomi — The Lost Worlds" with Blender (free, no AI credits).

  pip install bpy numpy
  python render.py <state> <out.png> [width] [samples]

state: frozen | awake | bloom — the same planet with its three biomes at different moments
of incubation. slice.py cuts them into the layers the app fades between.
Also writes anchors.json: where eggs, Orion and the house stand, in 0..1 image coordinates.
"""
import json
import math
import os
import random
import sys

import bpy
import numpy as np
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Matrix, Vector

STATE, OUT = sys.argv[1], sys.argv[2]
W = int(sys.argv[3]) if len(sys.argv) > 3 else 420
SPP = int(sys.argv[4]) if len(sys.argv) > 4 else 24
ASPECT = 1.5
FROZEN, BLOOM = STATE == 'frozen', STATE == 'bloom'
RX, RY = 4.15, 5.5

# egg spots: x, y, radius of the biome
BIOMES = {'tetra': (-2.35, -0.55, 2.15), 'deca': (2.3, 0.35, 2.1), 'triomi': (-0.55, -3.65, 1.95)}
ORION = (0.05, 0.75)
HOUSE = (-1.0, 3.45)
TREE = (2.0, 3.55)
POND = (2.4, -2.7)
POND_Z = .2

rng = random.Random(7)
nr = np.random.default_rng(7)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


def lin(h):
    h = h.lstrip('#')
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c)


_mats = {}


def mat(name, color='#ffffff', rough=.55, emit=None, es=0., sss=0., trans=0., coat=0., vcol=False, metal=0.):
    key = name
    if key in _mats:
        return _mats[key]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
    b.inputs['Base Color'].default_value = (*lin(color), 1)
    b.inputs['Roughness'].default_value = rough
    b.inputs['Metallic'].default_value = metal
    b.inputs['Coat Weight'].default_value = coat
    b.inputs['Transmission Weight'].default_value = trans
    if sss:
        b.inputs['Subsurface Weight'].default_value = sss
        b.inputs['Subsurface Radius'].default_value = (.35, .2, .3)
        b.inputs['Subsurface Scale'].default_value = .4
    if emit:
        b.inputs['Emission Color'].default_value = (*lin(emit), 1)
        b.inputs['Emission Strength'].default_value = es
    if vcol:
        a = nt.nodes.new('ShaderNodeVertexColor')
        a.layer_name = 'Col'
        nt.links.new(a.outputs['Color'], b.inputs['Base Color'])
    _mats[key] = m
    return m


def add(name, verts, faces, m, smooth=True, cols=None, sub=0, bevel=0):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], [tuple(f) for f in faces])
    if cols is not None:
        at = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT')
        c = np.ones((len(verts), 4), 'f')
        c[:, :3] = cols
        at.data.foreach_set('color', c.ravel())
    me.materials.append(m)
    if smooth:
        me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    me.update()
    o = bpy.data.objects.new(name, me)
    scene.collection.objects.link(o)
    if bevel:
        b = o.modifiers.new('b', 'BEVEL')
        b.width = bevel
        b.segments = 3
    if sub:
        s = o.modifiers.new('s', 'SUBSURF')
        s.levels = s.render_levels = sub
    return o


def lathe(name, prof, m, loc=(0, 0, 0), n=40, scale=(1, 1, 1), rot=0., **k):
    vs, fs = [], []
    for r, z in prof:
        for i in range(n):
            a = 2 * math.pi * i / n + rot
            vs.append((loc[0] + r * math.cos(a) * scale[0], loc[1] + r * math.sin(a) * scale[1], loc[2] + z * scale[2]))
    for j in range(len(prof) - 1):
        for i in range(n):
            i2 = (i + 1) % n
            fs.append((j * n + i, j * n + i2, (j + 1) * n + i2, (j + 1) * n + i))
    fs.append(tuple(reversed(range(n))))
    fs.append(tuple((len(prof) - 1) * n + i for i in range(n)))
    return add(name, vs, fs, m, **k)


def fade(m):
    """Uses the 'Col' attribute as opacity."""
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
    a = nt.nodes.new('ShaderNodeVertexColor')
    a.layer_name = 'Col'
    nt.links.new(a.outputs['Color'], b.inputs['Alpha'])


_ico = {}


def ball(loc, r, m, scale=(1, 1, 1), seg=3, wob=0.):
    if seg not in _ico:
        import bmesh
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=seg, radius=1)
        _ico[seg] = (np.array([v.co[:] for v in bm.verts]), [[v.index for v in f.verts] for f in bm.faces])
        bm.free()
    v, f = _ico[seg]
    v = v * (r * np.array(scale))
    if wob:
        v = v * (1 + wob * noise3(v / max(r, .01) * 1.6 + rng.random() * 50))[:, None]
    return add('ball', v + np.array(loc), f, m)


def noise2(x, y, s=0):
    x, y = np.asarray(x, float) + 100 + s * 17.3, np.asarray(y, float) + 100 + s * 9.1
    xi, yi = np.floor(x).astype(int), np.floor(y).astype(int)
    xf, yf = x - xi, y - yi
    u, v = xf * xf * (3 - 2 * xf), yf * yf * (3 - 2 * yf)
    h = lambda a, b: np.modf(np.abs(np.sin(a * 127.1 + b * 311.7) * 43758.5453))[0]
    return ((h(xi, yi) * (1 - u) + h(xi + 1, yi) * u) * (1 - v) + (h(xi, yi + 1) * (1 - u) + h(xi + 1, yi + 1) * u) * v) * 2 - 1


def noise3(p):
    return (noise2(p[:, 0] + p[:, 2] * .7, p[:, 1] - p[:, 2] * .6) + .5 * noise2(p[:, 0] * 2.1 - p[:, 2], p[:, 1] * 2.1 + p[:, 2])) / 1.5


def edge(a):
    """Island outline: a wobbly ellipse, 1 = nominal radius."""
    a = np.asarray(a, float)
    return 1 + .035 * np.sin(3 * a + 1) + .03 * np.sin(5 * a + 2.2) + .015 * np.sin(11 * a)


def biome_w(x, y):
    x, y = np.asarray(x, float), np.asarray(y, float)
    out = {}
    for k, (bx, by, r) in BIOMES.items():
        d = np.hypot(x - bx, y - by) / r + .16 * noise2(x * 1.7, y * 1.7, 3)
        t = np.clip((1.02 - d) / .22, 0, 1)
        out[k] = t * t * (3 - 2 * t)
    return out


def height(x, y):
    x, y = np.asarray(x, float), np.asarray(y, float)
    q = np.sqrt((x / RX) ** 2 + (y / RY) ** 2)
    z = .75 * (1 - q ** 2) + .07 * noise2(x * .9, y * .9) + .03 * noise2(x * 2.3, y * 2.3, 1)
    z = z + .35 * np.clip((y - 1.9) / 1.0, 0, 1) ** 2 * (3 - 2 * np.clip((y - 1.9) / 1.0, 0, 1))  # house terrace
    d = np.hypot((x - POND[0]) / 1.15, (y - POND[1]) / .95)
    t = np.clip((1.22 - d) / .3, 0, 1)
    t = t * t * (3 - 2 * t)
    return z * (1 - t) + (POND_Z - .3 * np.clip((1.05 - d) / .3, 0, 1)) * t


GROUND = {'home': ('#36a08f', '#79d3a6'),
          'tetra': ('#7c70e2', '#ab9cf8'), 'deca': ('#e39a3c', '#fbcb66'), 'triomi': ('#e472ab', '#ffaccf')}
ICE = ('#a9c9f2', '#e6f3ff')


def ground_col(x, y, tip=0.):
    x, y = np.asarray(x, float), np.asarray(y, float)
    n = np.clip(.5 + .5 * noise2(x * 1.3, y * 1.3, 5) + tip, 0, 1)[:, None]
    mix = lambda p: np.array(lin(p[0])) * (1 - n) + np.array(lin(p[1])) * n
    c = mix(GROUND['home'])
    for k, w in biome_w(x, y).items():
        c = c * (1 - w[:, None]) + mix(ICE if FROZEN else GROUND[k]) * w[:, None]
    return c


# ---------------------------------------------------------------- island
def island():
    N, R = 360, 70
    vs, cs, fs = [], [], []
    for j in range(R + 1):
        a = np.arange(N) / N * 2 * math.pi
        q = (j / R) ** .8
        e = edge(a)
        x, y = RX * q * e * np.cos(a), RY * q * e * np.sin(a)
        z = height(x, y) - .22 * max(0, (q - .93) / .07) ** 2
        vs.append(np.stack([x, y, z], 1))
        cs.append(ground_col(x, y))
    K = 80
    top = vs[-1]
    turf, rock, dark = (np.array(lin(c)) for c in ('#2a7d78', '#8d7ad0', '#3b2f80'))
    for j in range(1, K + 1):
        t = j / K
        s = (1 + .03 * math.sin(min(t * 14, math.pi))) * (1 - t ** 2.3) ** .85 if t < 1 else .001
        a = np.arange(N) / N * 2 * math.pi
        strata = .05 * math.sin(t * 34) * (1 - t)
        n = noise2(np.cos(a) * 3.2 + t * 3, np.sin(a) * 3.2 + t * 6, 2)
        n2 = noise2(np.cos(a) * 9 + t * 2, np.sin(a) * 9 + t * 11, 4)
        n3 = noise2(np.cos(a) * 19 + t * 5, np.sin(a) * 19 + t * 24, 6)
        k = s * (1 + (strata + .1 * n + .08 * n2 + .045 * n3 - .12) * min(1, t * 6) * (1 - t * .5))
        z = top[:, 2] * (1 - t) - 4.6 * t + .3 * n * t
        vs.append(np.stack([top[:, 0] * k, top[:, 1] * k, z], 1))
        g = np.clip((.012 + .012 * n2 - t) / .006, 0, 1)[:, None]
        r = rock * (1 - t) + dark * t
        r = r[None] * (1 + .3 * n2[:, None] + .3 * n3[:, None])
        cs.append(cs[R] * .75 * g + r * (1 - g))
    for j in range(len(vs) - 1):
        for i in range(N):
            i2 = (i + 1) % N
            fs.append((j * N + i, j * N + i2, (j + 1) * N + i2, (j + 1) * N + i))
    fs = [f[::-1] for f in fs]
    add('island', np.concatenate(vs), fs, mat('ground', rough=.9, vcol=True), cols=np.concatenate(cs))


CLEAR = [(ORION[0], ORION[1], .85), (HOUSE[0], HOUSE[1], 1.35), (TREE[0], TREE[1], .3)] + \
        [(b[0], b[1], .62) for b in BIOMES.values()]


def on_path(x, y):
    """Distance to the stepping-stone paths from Orion's nest to the house and the eggs."""
    d = np.full(np.shape(x), 9.)
    for b in [(HOUSE[0] + .1, HOUSE[1] - 1.2), *[(b[0], b[1]) for b in BIOMES.values()]]:
        ax, ay = ORION
        t = np.clip(((x - ax) * (b[0] - ax) + (y - ay) * (b[1] - ay)) / ((b[0] - ax) ** 2 + (b[1] - ay) ** 2), 0, 1)
        d = np.minimum(d, np.hypot(x - ax - t * (b[0] - ax), y - ay - t * (b[1] - ay)))
    return d


def grass(n=70000):
    x, y = nr.uniform(-RX, RX, n) * 1.08, nr.uniform(-RY, RY, n) * 1.08
    a = np.arctan2(y / RY, x / RX)
    ok = np.hypot(x / RX, y / RY) < edge(a) * 1.0
    for cx, cy, r in CLEAR:
        ok &= np.hypot(x - cx, y - cy) > r * nr.uniform(.85, 1.1, n)
    ok &= np.hypot((x - POND[0]) / 1.15, (y - POND[1]) / .95) > 1.0
    ok &= on_path(x, y) > nr.uniform(.12, .3, n)
    x, y = x[ok], y[ok]
    # a fringe that hangs over the rim
    m = 5200
    a = nr.uniform(0, 2 * math.pi, m)
    q = edge(a) * nr.uniform(.985, 1.012, m)
    fx, fy = RX * q * np.cos(a), RY * q * np.sin(a)
    keep = np.hypot((fx - POND[0]) / 1.15, (fy - POND[1]) / .95) > 1.05
    x, y = np.append(x, fx[keep]), np.append(y, fy[keep])
    hang = np.append(np.zeros(ok.sum(), bool), np.ones(keep.sum(), bool))
    n = len(x)
    z = height(x, y) - np.where(hang, nr.uniform(.1, .3, n), 0)
    ang, h, w = nr.uniform(0, 6.28, n), nr.uniform(.06, .14, n), nr.uniform(.022, .036, n)
    h *= 1 + .6 * noise2(x * 1.4, y * 1.4, 8)
    lean = nr.uniform(.02, .09, n)
    out = np.arctan2(y, x) + nr.uniform(-.7, .7, n)
    ang = np.where(hang, out, ang)
    lean = np.where(hang, nr.uniform(.12, .2, n), lean)
    h = np.where(hang, nr.uniform(-.14, .05, n), h)
    w = np.where(hang, w * 1.25, w)
    dx, dy = np.cos(ang), np.sin(ang)
    b = np.stack([x, y, z - .02], 1)
    side = np.stack([-dy * w, dx * w, 0 * w], 1)
    mid = b + np.stack([dx * lean * .35, dy * lean * .35, h * .6], 1)
    tip = b + np.stack([dx * lean, dy * lean, h], 1)
    v = np.stack([b - side, b + side, mid + side * .8, mid - side * .8, tip], 1).reshape(-1, 3)
    c0, c1 = ground_col(x, y, -.1) * 1.0, ground_col(x, y, .25) * 1.2
    c = np.stack([c0, c0, (c0 + c1) / 2, (c0 + c1) / 2, c1], 1).reshape(-1, 3)
    i = np.arange(n)[:, None] * 5
    f = [tuple(q) for q in (i + np.array([0, 1, 2, 3])).tolist()] + [tuple(q) for q in (i + np.array([3, 2, 4])).tolist()]
    add('grass', v, f, mat('grass', rough=.7, vcol=True), cols=c)


def paths():
    m = mat('stone', '#b9aee0', .8)
    ice = mat('stone_ice', '#dcebff', .4, coat=.4)
    ax, ay = ORION
    for bx, by in [(HOUSE[0] + .1, HOUSE[1] - 1.15), *[(b[0], b[1]) for b in BIOMES.values()]]:
        L = math.hypot(bx - ax, by - ay)
        s = .95
        while s < L - .6:
            t = s / L
            px, py = ax + (bx - ax) * t + rng.uniform(-.07, .07), ay + (by - ay) * t + rng.uniform(-.07, .07)
            w = max(float(v[0]) for v in biome_w([px], [py]).values())
            r = rng.uniform(.14, .2)
            lathe('step', [(r * .9, 0), (r, .03), (r * .95, .06), (r * .7, .075)], ice if FROZEN and w > .5 else m,
                  (px, py, float(height(px, py)) - .02), n=9, scale=(1.15, .9, 1), rot=rng.random() * 6, sub=1)
            s += rng.uniform(.38, .46)


# ---------------------------------------------------------------- home
def house():
    x, y = HOUSE
    z = float(height(x, y)) - .06
    wall, roof = mat('wall', '#cdbff0', .85, sss=.1), mat('roof', '#6a50c9', .5, coat=.25)
    trim, wood = mat('trim', '#8a76cf', .6), mat('wood', '#6b4338', .6)
    glow = mat('window', '#ffd58a', .4, emit='#ffb24d', es=5.5)

    def dome(cx, cy, r, h, cz=z):
        lathe('wall', [(r * 1.0, 0), (r * 1.04, h * .4), (r * 1.0, h)], wall, (cx, cy, cz), n=48)
        lathe('trim', [(r * 1.1, 0), (r * 1.13, .05), (r * 1.1, .1)], trim, (cx, cy, cz + h - .04), n=48)
        prof = [(r * 1.12 * math.cos(t), r * .98 * math.sin(t)) for t in np.linspace(0, math.pi / 2 - .02, 14)]
        lathe('roof', prof, roof, (cx, cy, cz + h + .04), n=48)
        # rows of soft shingles
        for row in range(6):
            t = .1 + row * .235
            rr, zz = r * 1.13 * math.cos(t), r * .99 * math.sin(t)
            n = max(6, int(rr * 2 * math.pi / .2))
            for i in range(n):
                a = 2 * math.pi * (i + .5 * (row % 2)) / n
                if math.sin(a) > .5:
                    continue
                ball((cx + rr * math.cos(a), cy + rr * math.sin(a), cz + h + .04 + zz), .125, roof,
                     (1, 1, .55), seg=2)
        ball((cx, cy, cz + h + r * 1.05), .1, mat('gold', '#ffd58a', .3, emit='#ffc35a', es=1.2, metal=.3))

    def arch(cx, cy, ang, r, zc, w, h, door=False):
        """Arched window/door on the wall of a round room, facing angle ang."""
        pts = [(-w, 0), (w, 0), (w, h)] + [(w * math.cos(t), h + w * math.sin(t)) for t in np.linspace(.2, math.pi - .2, 9)] + [(-w, h)]
        for scale, off, m in ((1.28, .02, trim), (1, .06, wood if door else glow)):
            vs = []
            for d in (0, .06):
                for px, pz in pts:
                    q = (px * scale, (pz - h / 2) * scale + h / 2)
                    rr = r + off + d
                    vs.append((cx + rr * math.cos(ang) - q[0] * math.sin(ang), cy + rr * math.sin(ang) + q[0] * math.cos(ang), z + zc + q[1]))
            n = len(pts)
            fs = [tuple(range(n))[::-1], tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
            add('arch', vs, fs, m, smooth=False, bevel=.015)
        if not door:
            for bar in ((.02, h + w, 0), (w, .02, 1)):
                vs = [(sx * bar[0], sz) for sx in (-1, 1) for sz in ((0, bar[1]) if not bar[2] else (h * .75, h * .75 + .04))]
                rr = r + .135
                v3 = [(cx + (rr + d) * math.cos(ang) - q[0] * math.sin(ang), cy + (rr + d) * math.sin(ang) + q[0] * math.cos(ang), z + zc + q[1]) for d in (0, .03) for q in vs]
                add('bar', v3, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], trim, smooth=False)
        else:
            ball((cx + (r + .16) * math.cos(ang) - .14 * math.sin(ang), cy + (r + .16) * math.sin(ang) + .14 * math.cos(ang), z + zc + .34), .035, mat('gold'))

    dome(x + .25, y + .1, .98, 1.0)
    dome(x - .95, y - .2, .6, .7)
    arch(x + .25, y + .1, -math.pi / 2 - .28, .98, .02, .24, .5, door=True)
    arch(x + .25, y + .1, -math.pi / 2 + .52, .98, .36, .2, .26)
    arch(x - .95, y - .2, -math.pi / 2 - .05, .6, .26, .16, .2)
    lathe('chimney', [(.13, 0), (.13, .55), (.17, .56), (.17, .66), (.1, .67)], trim, (x + .8, y + .5, z + 1.55), n=20)
    # doorstep and lantern
    for k, r in enumerate((.42, .3)):
        lathe('stepstone', [(r, 0), (r, .06), (r * .9, .08)], mat('stone', '#b9aee0', .8), (x - .03, y - 1.02 + k * .1, z + k * .07), n=24)
    lx, ly = x + 1.42, y - .95
    lz = float(height(lx, ly))
    lathe('post', [(.035, 0), (.03, .62)], wood, (lx, ly, lz), n=10)
    ball((lx, ly, lz + .7), .1, glow, (1, 1, 1.2))
    lathe('cap', [(.14, 0), (.02, .1)], trim, (lx, ly, lz + .78), n=16)
    L = bpy.data.lights.new('door', 'POINT')
    L.energy, L.color, L.shadow_soft_size = 45, lin('#ffb866'), .3
    o = bpy.data.objects.new('door', L)
    o.location = (x + .35, y - 1.55, z + .85)
    scene.collection.objects.link(o)


def leaves(name, blobs, per, size, cols, m):
    """Puffy crown made of thousands of little petals."""
    P, Nn = [], []
    for (cx, cy, cz, r) in blobs:
        d = nr.normal(size=(int(per * r * r), 3))
        d /= np.linalg.norm(d, axis=1)[:, None]
        P.append(np.array([cx, cy, cz]) + d * r * nr.uniform(.86, 1.05, len(d))[:, None] * np.array([1, 1, .82]))
        Nn.append(d)
    p, n = np.concatenate(P), np.concatenate(Nn)
    n = n + nr.normal(scale=.45, size=n.shape)
    n /= np.linalg.norm(n, axis=1)[:, None]
    t = np.cross(n, nr.normal(size=n.shape))
    t /= np.linalg.norm(t, axis=1)[:, None]
    b = np.cross(n, t)
    s = size * nr.uniform(.7, 1.25, len(p))[:, None]
    v = np.stack([p - t * s, p + b * s * .6 + n * s * .2, p + t * s, p - b * s * .6 + n * s * .2], 1).reshape(-1, 3)
    A, B = np.array(lin(cols[0])), np.array(lin(cols[1]))
    k = np.clip(nr.uniform(0, 1, len(p)) * .6 + .5 * (n[:, 2] * .5 + .3), 0, 1)[:, None]
    c = np.repeat(A * (1 - k) + B * k, 4, 0)
    i = np.arange(len(p))[:, None] * 4
    add(name, v, (i + np.arange(4)).tolist(), m, cols=c)


def tree(x, y, s, cols, trunk='#6b4a63', dens=1700):
    z = float(height(x, y)) - .08
    pts = [(0, 0, 0, .2), (.05, 0, .35, .13), (-.04, .02, .8, .1), (.05, 0, 1.25, .08)]
    m = mat('trunk' + trunk, trunk, .8)
    for (a, b) in zip(pts, pts[1:]):
        limb([x + a[0] * s, y + a[1] * s, z + a[2] * s], [x + b[0] * s, y + b[1] * s, z + b[2] * s], a[3] * s, b[3] * s, m)
    top = (x - .04 * s, y, z + .85 * s)
    B = []
    for dx, dy, dz, r in ((-.55, 0, .65, .46), (.55, .1, .7, .5), (0, -.25, .95, .55), (-.15, .3, 1.2, .5), (.3, 0, 1.3, .4), (-.45, -.1, 1.0, .4)):
        limb(top, [x + dx * s * .8, y + dy * s, z + dz * s + .3 * s], .06 * s, .03 * s, m)
        B.append((x + dx * s, y + dy * s, z + (dz + .35) * s, r * s))
        ball((x + dx * s, y + dy * s, z + (dz + .35) * s), r * s * .84, mat('core' + cols[0], cols[0], .9), (1, 1, .8))
    leaves('crown', B, dens / s ** .8, .075 * s ** .5, cols, mat('leaf', rough=.55, vcol=True, sss=.0))


def limb(a, b, r0, r1, m, n=12):
    a, b = Vector(a), Vector(b)
    q = (b - a).to_track_quat('Z', 'Y').to_matrix()
    vs = [a + q @ Vector((r0 * math.cos(t), r0 * math.sin(t), 0)) for t in np.arange(n) / n * 2 * math.pi] + \
         [b + q @ Vector((r1 * math.cos(t), r1 * math.sin(t), 0)) for t in np.arange(n) / n * 2 * math.pi]
    fs = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [tuple(range(n))[::-1], tuple(range(n, 2 * n))]
    return add('limb', vs, fs, m)


def nest():
    """Orion's bed: a round lavender cushion with a golden moon."""
    x, y = ORION
    z = float(height(x, y))
    cu, rim = mat('cushion', '#8f7fe6', .9, sss=.15), mat('rim', '#c9b8ff', .9, sss=.15)
    lathe('cushion', [(.62, 0), (.7, .08), (.62, .16), (.3, .13), (.02, .12)], cu, (x, y, z), n=48)
    for i in range(16):
        a = 2 * math.pi * i / 16
        ball((x + .72 * math.cos(a), y + .72 * math.sin(a), z + .12), .18, rim, (1, 1, .85))
    ball((x + .0, y - .9, z + .13), .06, mat('gold', '#ffd58a', .3, emit='#ffc35a', es=1.2, metal=.3))


def pond():
    x, y = POND
    z = POND_Z - .05
    water = mat('water', '#43b9e8', .08, emit='#2a8fd0', es=.35, coat=.6)
    a = np.arange(64) / 64 * 2 * math.pi
    r = 1.02 + .05 * np.sin(3 * a)
    vs = np.stack([x + 1.15 * r * np.cos(a), y + .95 * r * np.sin(a), 0 * a + z], 1)
    add('pond', vs, [tuple(range(64))], water, smooth=False)
    for i in range(21):
        t = 2 * math.pi * i / 21 + rng.uniform(-.06, .06)
        if -1.45 < math.atan2(math.sin(t), math.cos(t)) < -.3:
            continue
        ball((x + 1.2 * math.cos(t), y + 1.0 * math.sin(t), z + .03), rng.uniform(.11, .19), mat('stone', '#b9aee0', .8), (1.1, 1, .75), wob=.15)
    # waterfall over the front edge
    a0 = math.atan2((y - .95) / RY, (x + .55) / RX)
    fall = mat('fall', '#bfeaff', .25, emit='#7fd0ff', es=.55)
    fade(fall)
    N, vs, fs, al = 40, [], [], []
    ex, ey = RX * math.cos(a0) * 1.0, RY * math.sin(a0) * 1.0
    tx, ty = -math.sin(a0) * .8, math.cos(a0) * .6
    path = [(ex * .93, ey * .93, z + .012), (ex * .965, ey * .965, z + .012), (ex, ey, z - .02), (ex * 1.06, ey * 1.05, z - .16), (ex * 1.09, ey * 1.075, z - .6), (ex * 1.1, ey * 1.08, z - 1.5), (ex * 1.1, ey * 1.08, z - 2.6)]
    for j, (px, py, pz) in enumerate(path):
        for i in range(N):
            u = i / (N - 1) - .5
            w = .85 - .05 * j
            rip = .035 * math.sin(i * 1.9 + j) * min(1, j / 2)
            vs.append((px + tx * u * w + rip, py + ty * u * w - rip, pz))
            al.append([(0, .7, 1, .97, .85, .45, 0)[j] * (1 - .5 * (i % 7 == 0))] * 3)
    for j in range(len(path) - 1):
        for i in range(N - 1):
            fs.append((j * N + i, j * N + i + 1, (j + 1) * N + i + 1, (j + 1) * N + i))
    add('fall', vs, fs, fall, sub=2, cols=np.array(al))
    foam = mat('foam', '#eefaff', .7, emit='#cfeeff', es=.4)
    for i in range(16):
        u = i / 15 - .5
        ball((ex * .955 + tx * u, ey * .955 + ty * u, z + .0), rng.uniform(.04, .075), foam, (1, 1, .6), seg=2)


# ---------------------------------------------------------------- biomes
def crystal(x, y, h, r, tilt, m, z=None):
    z = float(height(x, y)) - .1 if z is None else z
    n, rot = 6, rng.random() * 6
    R = Matrix.Rotation(tilt[0], 3, 'X') @ Matrix.Rotation(tilt[1], 3, 'Y')
    vs = []
    for rr, zz in ((r * .82, 0), (r, h * .72)):
        for i in range(n):
            a = 2 * math.pi * i / n + rot
            vs.append(Vector((rr * math.cos(a), rr * math.sin(a), zz)))
    vs.append(Vector((r * .15, 0, h)))
    fs = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [(n + i, n + (i + 1) % n, 2 * n) for i in range(n)]
    add('crystal', [R @ v + Vector((x, y, z)) for v in vs], fs, m, smooth=False, bevel=min(.02, r * .12))


def ring(k, a, d):
    """A point around the egg of biome k; a in degrees, 90 = behind the egg."""
    bx, by, r = BIOMES[k]
    return bx + math.cos(math.radians(a)) * d * r, by + math.sin(math.radians(a)) * d * r


ICEM = lambda: mat('ice', '#d4e8ff', .18, sss=.35, coat=.7)


def tetra():
    k = 'tetra'
    ms = [ICEM()] * 3 if FROZEN else [
        mat('cr1', '#a38bff', .12, emit='#7a4dff', es=1.5 if BLOOM else .45, coat=1, sss=.2),
        mat('cr2', '#7fd6ff', .12, emit='#38a7ff', es=1.3 if BLOOM else .35, coat=1, sss=.2),
        mat('cr3', '#f0a8ff', .12, emit='#d450ff', es=1.2 if BLOOM else .35, coat=1, sss=.2)]
    spots = [(100, .62, 1.25, .2), (125, .66, .85, .16), (74, .6, .8, .15), (152, .62, 1.0, .17), (172, .7, .55, .12), (52, .66, .5, .11)]
    if BLOOM:
        spots += [(112, .82, 1.6, .22), (140, .84, 1.2, .18), (86, .84, 1.0, .16), (190, .66, .7, .13), (212, .68, .42, .1), (34, .6, .62, .12), (330, .62, .36, .09), (300, .62, .28, .08)]
    for i, (a, d, h, r) in enumerate(spots):
        x, y = ring(k, a, d)
        out = math.radians(a)
        crystal(x, y, h, r, (-math.sin(out) * .22, math.cos(out) * .28), ms[i % 3])
        for _ in range(2):
            crystal(x + rng.uniform(-.26, .26), y + rng.uniform(-.2, .1), h * rng.uniform(.3, .5), r * .6,
                    (rng.uniform(-.4, .4), rng.uniform(-.4, .4)), ms[(i + 1) % 3])


def deca():
    k = 'deca'
    leaf = ('#c9dcf7', '#f4faff') if FROZEN else ('#e8622a', '#ffc04a')
    st = rng.getstate()
    tree(*ring(k, 82, .82), .72 if not BLOOM else .86, leaf, '#7a4a35')
    tree(*ring(k, 38, .74), .46 if not BLOOM else .6, leaf if FROZEN else ('#f08a24', '#ffe07a'), '#7a4a35')
    rng.setstate(st)
    amber = ICEM() if FROZEN else mat('amber', '#ffa726', .1, emit='#ff8a10', es=2.0 if BLOOM else .7, coat=1, sss=.3)
    spots = [(128, .62, .17), (146, .72, .12), (5, .66, .15), (-12, .72, .1)]
    if BLOOM:
        spots += [(110, .55, .13), (160, .6, .16), (-32, .68, .17), (-50, .72, .11), (205, .68, .13), (222, .74, .09)]
    for a, d, r in spots:
        x, y = ring(k, a, d)
        ball((x, y, float(height(x, y)) + r * .8), r, amber, (.85, .85, 1.25))
        ball((x + r * 1.1, y - r * .4, float(height(x, y)) + r * .3), r * .5, amber)


def shroom(x, y, h, r, hot):
    z = float(height(x, y)) - .05
    if FROZEN:
        cap, stem, spot = mat('sh_ice', '#cfe2fb', .4, coat=.5, sss=.2), mat('st_ice', '#e8f2ff', .6), ICEM()
    else:
        cap = mat('cap', '#e0489a', .35, coat=.5, sss=.25)
        stem = mat('stem', '#ffe0c0', .6, emit='#ff9d5c', es=1.0 if BLOOM else .3, sss=.2)
        spot = mat('spot', '#ffc4e2', .5, sss=.2)
    lathe('stem', [(r * .32, 0), (r * .2, h * .5), (r * .24, h)], stem, (x, y, z), n=24)
    prof = [(r * .2, -.02), (r * .9, -.06), (r * 1.02, 0)] + [(r * math.cos(t), r * .72 * math.sin(t)) for t in np.linspace(.12, 1.55, 10)]
    lathe('cap', prof, cap, (x, y, z + h), n=40)
    for a, e in ((-1.7, .55), (-1.0, .9), (-2.4, .95), (-.4, .5), (3.6, .55), (-1.6, 1.25)):
        ball((x + r * math.cos(a) * math.cos(e), y + r * math.sin(a) * math.cos(e), z + h + r * .72 * math.sin(e)), r * .13, spot, (1, 1, .7), seg=2)


def triomi():
    k = 'triomi'
    spots = [(142, .72, .55, .36), (165, .74, .3, .22), (62, .74, .36, .25)]
    if BLOOM:
        spots = [(142, .74, .78, .46), (165, .76, .42, .3), (62, .76, .52, .34), (118, .78, .3, .2), (192, .72, .24, .17), (28, .74, .28, .2)]
    for a, d, h, r in spots:
        shroom(*ring(k, a, d), h, r, BLOOM)
    # low cushions of blossom
    n = 26 if BLOOM else 11
    st = np.random.default_rng(3)
    pet = ICEM() if FROZEN else None
    for i in range(n):
        a, d = st.uniform(150, 395), st.uniform(.5, .82)
        x, y = ring(k, a, d)
        if (x / RX) ** 2 + (y / RY) ** 2 > .9:
            continue
        z = float(height(x, y)) + .1
        m = pet or mat(f'pet{i % 3}', ('#ffd1e6', '#fff0c9', '#e3b5ff')[i % 3], .6, sss=.2)
        s = st.uniform(.05, .075)
        for j in range(5):
            t = j * 2 * math.pi / 5
            ball((x + s * math.cos(t), y + s * math.sin(t), z), s * .72, m, (1, 1, .5), seg=2)
        ball((x, y, z + s * .3), s * .5, pet or mat('gold', '#ffd58a', .3, emit='#ffc35a', es=1.2, metal=.3), seg=2)


def rocks():
    rng.seed(99)  # the same stones in every state
    m = mat('stone', '#b9aee0', .8)
    for a in range(0, 360, 14):
        t = math.radians(a + rng.uniform(-5, 5))
        q = rng.uniform(.9, .96)
        x, y = RX * q * math.cos(t), RY * q * math.sin(t)
        if rng.random() < .55 or math.hypot(x - POND[0], y - POND[1]) < 1.7 or max(float(v[0]) for v in biome_w([x], [y]).values()) > .2:
            continue
        ball((x, y, float(height(x, y)) + .02), rng.uniform(.1, .2), m, (1.2, 1, .8), wob=.2)
    chunk = mat('chunk', '#8d7ad0', .85)
    for a in range(-168, -10, 7):
        t = math.radians(a + rng.uniform(-3, 3))
        if -48 < a < -22:
            continue
        x, y = RX * math.cos(t) * float(edge(t)) * .96, RY * math.sin(t) * float(edge(t)) * .96
        ball((x, y, float(height(x, y)) - rng.uniform(.55, 1.15)), rng.uniform(.24, .46), chunk, (1.15, .9, .8), wob=.35)
    under = mat('under', '#a38bff', .15, emit='#7a4dff', es=1.1, coat=1)
    for a, d, z, h in ((-100, .72, -1.5, .9), (-85, .6, -2.0, 1.1), (-70, .74, -1.35, .6), (-125, .75, -1.2, .6), (-150, .8, -.95, .55)):
        t = math.radians(a)
        crystal(RX * d * math.cos(t), RY * d * math.sin(t), h, .15, (math.pi * .72, .25 * math.cos(t)), under, z=z)


island()
grass()
paths()
house()
tree(*TREE, 1.32, ('#b14fd6', '#ff9be0'))
nest()
pond()
tetra()
deca()
triomi()
rocks()

# ---------------------------------------------------------------- light, camera, render
world = bpy.data.worlds.new('w')
scene.world = world
world.use_nodes = True
bg = next(n for n in world.node_tree.nodes if n.type == 'BACKGROUND')
bg.inputs[0].default_value = (*lin('#9a92ec'), 1)
bg.inputs[1].default_value = .85


def area(loc, target, e, col, size):
    L = bpy.data.lights.new('a', 'AREA')
    L.energy, L.color, L.size = e, lin(col), size
    o = bpy.data.objects.new('a', L)
    o.location = loc
    o.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    scene.collection.objects.link(o)


area((-7, -5, 12), (0, 0, 0), 1900, '#fff0dc', 4)
area((8, 7, 6), (0, 0, 0), 1300, '#b48cff', 5)
area((0, -10, -3), (0, -2, -2), 420, '#6f8cff', 6)

cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam'))
scene.collection.objects.link(cam)
scene.camera = cam
cam.data.lens = 85
pitch, dist, tgt = math.radians(47), 26, Vector((0, .1, -.95))
cam.location = tgt + Vector((0, -math.cos(pitch) * dist, math.sin(pitch) * dist))
cam.rotation_euler = (tgt - cam.location).to_track_quat('-Z', 'Y').to_euler()
cam.data.sensor_fit = 'HORIZONTAL'
cam.data.sensor_width = 85 * 9.5 / dist
r = scene.render
r.resolution_x, r.resolution_y, r.resolution_percentage = W, round(W * ASPECT), 100
r.film_transparent = True
r.engine = 'CYCLES'
r.image_settings.file_format, r.image_settings.color_mode = 'PNG', 'RGBA'
scene.view_settings.view_transform = 'Standard'
scene.view_settings.look = 'None'
c = scene.cycles
c.samples, c.use_denoising, c.max_bounces, c.use_adaptive_sampling = SPP, True, 5, True
c.adaptive_threshold = .03
bpy.context.view_layer.update()


def uv(x, y, dz=0.):
    p = world_to_camera_view(scene, cam, Vector((x, y, float(height(x, y)) + dz)))
    return [round(p.x, 4), round(1 - p.y, 4)]


json.dump({'aspect': ASPECT, 'eggs': {k: uv(b[0], b[1]) for k, b in BIOMES.items()},
           'biomes': {k: {'c': uv(b[0], b[1], .2), 'r': round(b[2] / 9.5, 4)} for k, b in BIOMES.items()},
           'orion': uv(ORION[0], ORION[1], .12), 'house': uv(HOUSE[0], HOUSE[1])},
          open(os.path.join(os.path.dirname(os.path.abspath(OUT)), 'anchors.json'), 'w'), indent=1)
r.filepath = os.path.abspath(OUT)
bpy.ops.render.render(write_still=True)
