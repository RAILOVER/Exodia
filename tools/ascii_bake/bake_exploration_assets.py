"""bake_exploration_assets.py -- produit l'asset pre-cuit de l'ecran d'exploration (R3).

Replication exacte du pipeline de la maquette validee (v9d.py) avec les
parametres documentes dans tools/ascii_mock/README.md :
    SRC=v9/map_src2.png DK=0.16 python3 v9d.py 97 v9/map_k.png 12 0.10
(P=97, QN=12, LT=0.10, DK=0.16). La maquette garde ses héros composites ;
le décor de jeu et les sprites de la cordée sont cuits séparément.

Usage : python3 tools/ascii_bake/bake_exploration_assets.py
"""
import argparse
import json
import os
import tempfile
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont
from bake import bake_map, bake_sprite, glyph_dims

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
MOCK = os.path.join(ROOT, "tools", "ascii_mock")
OUT = os.path.join(ROOT, "game", "assets", "baked", "explore")
FONT = os.path.join(ROOT, "game", "assets", "fonts", "JetBrainsMono-Bold.ttf")
HERO_SOURCE = os.path.join(MOCK, "v7", "heroes_src.png")
HERO_CROPS = [(100, 180, 520, 820), (600, 180, 950, 820), (1080, 180, 1420, 820)]
ROOM_DIR = os.path.join(os.path.dirname(OUT), "zones", "z0_gates")
ROOM_SOURCE = os.path.join(ROOT, "game", "art_source", "zones")
ZONE_DATA = os.path.join(ROOT, "game", "data", "zones")

# parametres de la maquette validee (README)
P, QN, LT, DK = 97.0, 12, 0.10, 0.16
RAMP = " .,:;-=+*cxoeaO#%@"


def trim(im, thr=12):
    a = np.asarray(im.convert('L'))
    ys, xs = np.where(a > thr)
    return im.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))


def bmask(im, thr=14):
    a = np.asarray(im.convert('L'))
    return Image.fromarray(((a > thr) * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(3))


def bake_courtyard(out_path, compose_heroes):
    src = Image.open(os.path.join(MOCK, "v9", "map_src2.png")).convert('RGB')
    comp = src.copy()
    hm = Image.new('L', src.size, 0)
    if compose_heroes:
        paintings = Image.open(HERO_SOURCE).convert('RGB')
        heroes = [trim(paintings.crop(crop)) for crop in HERO_CROPS]
        for h, (x, y) in zip(heroes, [(760, 400), (690, 590), (800, 770)]):
            h = h.resize((int(h.width * 230 / h.height), 230), Image.LANCZOS)
            m = bmask(h)
            x -= h.width // 2
            comp.paste(h, (x, y), m)
            hm.paste(m, (x, y), m)
    cw, ch, fs = 5, 8, 8
    Hh, Ww = comp.height, comp.width
    rows, cols = Hh // ch, Ww // cw

    def cellmean(a):
        a = a[:rows * ch, :cols * cw]
        return a.reshape(rows, ch, cols, cw, *a.shape[2:]).mean((1, 3))

    a = np.asarray(comp).astype(np.float32) / 255
    col = cellmean(a)
    hmc = cellmean(np.asarray(hm).astype(np.float32) / 255) > 0.4
    sm = np.asarray(comp.filter(ImageFilter.MedianFilter(11)).convert('L')).astype(np.float32) / 255
    gx = np.zeros_like(sm)
    gy = np.zeros_like(sm)
    gx[:, 2:-2] = sm[:, 4:] - sm[:, :-4]
    gy[2:-2] = sm[4:] - sm[:-4]
    g = np.hypot(gx, gy)
    gc = cellmean(g)
    gxc = cellmean(gx)
    gyc = cellmean(gy)
    ang = (np.degrees(np.arctan2(gyc, gxc)) + 180) % 180
    lum = col @ np.array([.299, .587, .114])
    lo, hi = np.percentile(lum, 2), np.percentile(lum, 99.7)
    v = np.clip((lum - lo) / (hi - lo), 0, 1) ** 0.62
    t1 = np.percentile(gc, P)
    t0 = np.percentile(gc, P - 6)
    dil = np.zeros_like(hmc)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            dil |= np.roll(np.roll(hmc, dy, 0), dx, 1)
    ring = dil & ~hmc
    cim = Image.fromarray((cellmean(np.asarray(comp.filter(ImageFilter.MedianFilter(9))).astype(np.float32))).astype(np.uint8))
    q = cim.quantize(colors=QN, method=Image.Quantize.MEDIANCUT).filter(ImageFilter.ModeFilter(5))
    lab = np.asarray(q)
    pal = np.array(q.getpalette()[:QN * 3]).reshape(-1, 3) / 255
    ll = pal @ np.array([.299, .587, .114])
    bd = np.zeros_like(hmc)
    if DK > 0:
        L = src.convert('L')
        sl = np.asarray(L).astype(np.float32) / 255
        cl = np.asarray(L.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MinFilter(9))).astype(np.float32) / 255
        bd |= cellmean(((cl - sl) > DK).astype(np.float32)) > 0.3
    for dy, dx in ((0, 1), (1, 0)):
        o = np.roll(np.roll(lab, -dy, 0), -dx, 1)
        diff = (lab != o) & (np.abs(ll[lab] - ll[o]) > LT)
        bd |= diff
    m_ = col.mean(-1, keepdims=True)
    col = np.clip(m_ + (col - m_) * 1.2, 0, 1)
    font = ImageFont.truetype(FONT, fs)
    bx = font.getbbox("M")
    gw = bx[2] - bx[0] + 1
    gh = int(fs * 1.25)
    img = Image.new('RGB', (cols * gw, rows * gh))
    d = ImageDraw.Draw(img)
    for r in range(rows):
        for c in range(cols):
            if ring[r, c]:
                continue
            cc = col[r, c]
            vv = v[r, c]
            hero = hmc[r, c]
            if hero:
                mm = cc.mean()
                cc = np.clip(mm + (cc - mm) * 1.3, 0, 1)
                vv = min(1, 0.3 + vv * 1.3)
            mx = cc.max() + 1e-4
            cc = np.clip(cc / mx * (0.22 + 0.9 * vv), 0, 1)
            if not hero and (gc[r, c] > t1 or bd[r, c]):
                continue
            if vv < 0.05:
                continue
            if not hero and gc[r, c] > t0:
                t = ang[r, c]
                chx = '|' if (t < 22 or t > 158) else ('-' if 68 < t < 112 else ('/' if t < 68 else '\\'))
                cc = cc * 0.8
            else:
                chx = RAMP[min(len(RAMP) - 1, int(vv * (len(RAMP) - 1)))]
            d.rectangle([c * gw, r * gh, c * gw + gw - 1, r * gh + gh - 1], fill=tuple(int(x * 255 * 0.08) for x in cc))
            if chx != ' ':
                d.text((c * gw, r * gh), chx, font=font, fill=tuple(int(x * 255) for x in cc))
    glow = img.filter(ImageFilter.GaussianBlur(4))
    img = ImageChops.add(img, glow.point(lambda x: int(x * 0.3)))
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    img.save(out_path)
    print(os.path.basename(out_path), img.size)


def bake_exploration_room(source, out_path):
    cw, ch, fs = 5, 8, 8
    _, gw, gh = glyph_dims(fs)
    with tempfile.TemporaryDirectory() as temporary:
        prepared = os.path.join(temporary, "room.png")
        painting = Image.open(source).convert("RGB")
        painting.filter(ImageFilter.UnsharpMask(radius=2, percent=115, threshold=4)).save(prepared)
        baked = bake_map(prepared, prepared, cell=(cw, ch), fs=fs, p=99, qn=18, lt=0.16)

    cols, rows = baked.width // gw, baked.height // gh
    source_cells = np.asarray(painting.crop((0, 0, cols * cw, rows * ch)).resize((cols, rows), Image.Resampling.BOX))
    pixels = np.asarray(baked).reshape(rows, gh, cols, gw, 3).astype(np.float32)
    ink = pixels.max(axis=(1, 3, 4)) > 22
    ink &= (pixels.max(axis=(1, 3, 4)) - pixels.min(axis=(1, 3, 4))) > 20
    underpaint = (source_cells * 0.43) * ink[:, :, None]
    result = np.maximum(pixels, underpaint[:, None, :, None, :])
    image = Image.fromarray(result.reshape(baked.height, baked.width, 3).astype(np.uint8))
    image.save(out_path, optimize=True)
    print(out_path, image.size)


def main():
    parser = argparse.ArgumentParser()
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--heroes-only", action="store_true")
    group.add_argument("--rooms-only", action="store_true")
    parser.add_argument("--jobs", type=int, default=1)
    args = parser.parse_args()
    if not (args.heroes_only or args.rooms_only):
        bake_courtyard(os.path.join(OUT, "courtyard.png"), compose_heroes=True)
    if not args.heroes_only:
        jobs = []
        for zone in sorted(os.listdir(ZONE_DATA)):
            zone_file = os.path.join(ZONE_DATA, zone, "zone.json")
            if not os.path.isfile(zone_file):
                continue
            with open(zone_file, encoding="utf-8") as definition:
                rooms = json.load(definition)["rooms"]
            for room in rooms:
                source = os.path.join(ROOM_SOURCE, zone, room + ".png")
                if room == "z0_outside":
                    source = os.path.join(MOCK, "v9", "map_src2.png")
                if os.path.isfile(source):
                    out = os.path.join(os.path.dirname(ROOM_DIR), zone, room + ".png")
                    jobs.append((source, out))
                else:
                    print("Salle sans peinture source :", room)
        if args.jobs == 1:
            for source, out in jobs:
                bake_exploration_room(source, out)
        else:
            with ProcessPoolExecutor(max_workers=args.jobs) as executor:
                for job in [executor.submit(bake_exploration_room, *paths) for paths in jobs]:
                    job.result()
    if not args.rooms_only:
        for slot, crop in enumerate(HERO_CROPS):
            bake_sprite(HERO_SOURCE, os.path.join(OUT, f"hero_{slot}.png"), crop=crop, height=180)
    print("Assets exploration produits dans", os.path.relpath(OUT, ROOT))


if __name__ == "__main__":
    main()
