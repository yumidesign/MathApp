"""Cuts the renders and the approved pet art into the layers used by lib/lost_worlds.

  python slice.py <dir with frozen.png awake.png bloom.png anchors.json> <dir with pet_*.png 1024px> <assets/lost_worlds>
"""
import json
import math
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd

R, PETS, OUT = sys.argv[1], sys.argv[2], sys.argv[3]
A = json.load(open(f'{R}/anchors.json'))


def save(im, name, q=86):
    im.save(f'{OUT}/{name}.webp', quality=q, method=4, alpha_quality=90)


def noise(h, w, cell, seed):
    r = np.random.default_rng(seed)
    n = r.random((h // cell + 3, w // cell + 3)).astype('f4')
    return nd.zoom(n, cell, order=3)[:h, :w]


# ---- planet: one base picture + a frozen and a blooming layer for each biome
base = Image.open(f'{R}/awake.png').convert('RGBA')
W, H = base.size
save(base, 'home')
yy, xx = np.mgrid[0:H, 0:W].astype('f4')
dist = {}
for k, b in A['biomes'].items():
    cx, cy, r = b['c'][0] * W, b['c'][1] * H, b['r'] * W
    dy = yy - cy
    dy = np.where(dy < 0, dy * .82, dy * 1.12)  # props stand up behind the egg
    dist[k] = np.hypot(xx - cx, dy) / r
layers = {}
for k in dist:
    other = np.min([d for j, d in dist.items() if j != k], axis=0)
    m = np.clip((1.45 - dist[k]) / .3, 0, 1) * np.clip((other - dist[k]) / .12 + .5, 0, 1)
    ys, xs = np.where(m > 0)
    box = (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1)
    layers[k] = [box[0] / W, box[1] / H, box[2] / W, box[3] / H]
    for s in ('frozen', 'bloom'):
        im = Image.open(f'{R}/{s}.png').convert('RGBA')
        al = np.asarray(im.getchannel('A')).astype('f4') * m
        im.putalpha(Image.fromarray(al.astype('u1')))
        save(im.crop(box), f'{k}_{s}')
json.dump({**A, 'layers': layers}, open(f'{R}/layout.json', 'w'), indent=1)

# ---- eggs
BOX, S = (190, 330, 834, 974), 600
EGGS = {'tetra': ('smok_', (497, 700, 133, 194), '#7ff4ff'), 'deca': ('lis_', (512, 706, 160, 206), '#fff0a0'),
        'triomi': ('', (512, 706, 160, 206), '#ffd0f4')}


def egg_curve(e, n=90, k=1.):
    cx, cy, rx, ry = e
    return [(cx + k * rx * math.sin(t) * (1 + .13 * math.cos(t)) , cy + k * ry * math.cos(t)) for t in np.linspace(0, 2 * math.pi, n)]


def cracks(kind, e, level, rnd):
    """Polylines of a crack; every egg breaks in its own way."""
    cx, cy, rx, ry = e
    out = []

    def walk(x, y, a, n, step, turn, w, depth):
        p = [(x, y)]
        for i in range(n):
            a += rnd.uniform(-turn, turn)
            x, y = x + math.cos(a) * step, y + math.sin(a) * step
            p.append((x, y))
            if depth and rnd.random() < .42:
                walk(x, y, a + rnd.choice((-1, 1)) * rnd.uniform(.5, 1.1), max(2, n // 2), step * .8, turn, w * .65, depth - 1)
        out.append((p, w))

    if kind == 'tetra':  # facets: straight, angular
        for a in ((1.2, 1.9) if level == 1 else (.5, 1.2, 1.9, 2.6)):
            walk(cx + 6, cy - ry * .82, a, 3 if level == 1 else 6, 46, .55, 5 if level == 1 else 6.5, 1 if level == 1 else 2)
    elif kind == 'deca':  # sun rays from the emblem
        for i in range(5 if level == 1 else 9):
            a = i * 2 * math.pi / (5 if level == 1 else 9) + .3
            walk(cx - 6 + 52 * math.cos(a), cy - 10 + 52 * math.sin(a), a, 3 if level == 1 else 6, 22, .45, 5, 0 if level == 1 else 1)
    else:  # pearl: long curling lines around the shell
        for i, y0 in enumerate((-.35,) if level == 1 else (-.45, .0, .4)):
            p = []
            m = 14 if level == 1 else 26
            for j in range(m):
                t = j / 25
                p.append((cx - rx * .95 + 2 * rx * .95 * t, cy + ry * y0 + 34 * math.sin(t * 9 + i * 2) + (16 if j % 2 else -10)))
            out.append((p, 5.5))
            for j in range(3, m - 2, 5):
                walk(*p[j], rnd.choice((-1.4, 1.4)), 3, 20, .5, 3.5, 0)
    return out


for k, (pet, e, col) in EGGS.items():
    src = Image.open(f'{PETS}/pet_{pet}0.png').convert('RGBA')
    n = src.size[0]
    shell = Image.new('L', src.size)
    ImageDraw.Draw(shell).polygon(egg_curve(e), fill=255)
    shell = Image.fromarray(np.minimum(np.asarray(shell.filter(ImageFilter.GaussianBlur(3))), np.asarray(src.getchannel('A'))))
    fin = lambda im: im.crop(BOX).resize((S, S), Image.LANCZOS)
    for i in range(3):
        im = Image.open(f'{PETS}/pet_{pet}{i}.png').convert('RGBA')
        a = np.asarray(im).copy()
        if k == 'tetra' and i == 1:  # leftover smoke of the old background
            xs = np.mgrid[0:n, 0:n][1]
            a[..., 3] = (a[..., 3] * np.clip((738 - xs) / 30, 0, 1)).astype('u1')
        # pinholes left by background removal
        solid = a[..., 3] > 128
        holes, cnt = nd.label(~solid)
        small = np.isin(holes, 1 + np.where(nd.sum(~solid, holes, range(1, cnt + 1)) < 900)[0])
        near = nd.distance_transform_edt(nd.binary_dilation(~solid, iterations=2), return_distances=False, return_indices=True)
        a[small] = a[near[0], near[1]][small]
        a[..., 3][small] = 255
        save(fin(Image.fromarray(a)), f'{k}_{i}', 90)
    # frozen egg: the shell's colours sink under a crust of frost, thickest on the crown
    a = np.asarray(src).astype('f4') / 255
    lum = a[..., :3] @ np.array([.3, .59, .11], 'f4')
    ice = np.stack([.42 + .5 * lum, .58 + .42 * lum, .84 + .2 * lum], -1)
    yy2 = np.mgrid[0:n, 0:n][0]
    f = noise(n, n, 26, 4) * .55 + noise(n, n, 9, 5) * .45
    down = np.clip((yy2 - (e[1] - e[3])) / (2 * e[3]), 0, 1)
    edge = 1 - np.clip(nd.distance_transform_edt(np.asarray(src.getchannel('A')) > 128) / 34, 0, 1)
    frost = np.clip((f + .55 * (1 - down) + .4 * edge - .78) / .16, 0, 1)
    rgb = a[..., :3] * .16 + ice * .84
    rgb = rgb * (1 - frost[..., None] * .8) + np.array([.93, .98, 1.]) * frost[..., None] * .8
    out = np.dstack([np.clip(rgb, 0, 1), a[..., 3]])
    save(fin(Image.fromarray((out * 255).astype('u1'))), f'{k}_ice', 90)
    # light inside the shell, and two stages of cracks
    c = tuple(int(col[i:i + 2], 16) for i in (1, 3, 5))
    d = np.hypot((np.mgrid[0:n, 0:n][1] - e[0]) / e[2], (yy2 - e[1] - e[3] * .15) / e[3])
    lt = Image.new('RGBA', src.size, c)
    lt.putalpha(Image.fromarray((np.clip(1.15 - d, 0, 1) ** 1.3 * np.asarray(shell)).astype('u1')))
    save(fin(lt), f'{k}_light')
    for lv in (1, 2):
        core = Image.new('L', src.size)
        dr = ImageDraw.Draw(core)
        for p, w in cracks(k, e, lv, random.Random(11)):
            dr.line(p, fill=255, width=round(w), joint='curve')
        g1, g2 = (np.asarray(core.filter(ImageFilter.GaussianBlur(s))).astype('f4') / 255 for s in (6, 16))
        cr = np.asarray(core.filter(ImageFilter.GaussianBlur(.8))).astype('f4') / 255
        al = np.clip(cr + g1 * 1.3 + g2 * 1.2, 0, 1) * np.asarray(shell) / 255
        wh = np.clip(cr * 1.1, 0, 1)[..., None]
        rgb = np.array(c, 'f4') * (1 - wh) + 255 * wh
        save(fin(Image.fromarray(np.dstack([rgb, al * 255]).astype('u1'))), f'{k}_crack{lv}', 90)
ori = Image.open(f'{PETS}/pet_kot_2.png').convert('RGBA')
save(fin(ori), 'orion', 90)
