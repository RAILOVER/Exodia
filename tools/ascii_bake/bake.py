"""bake.py -- convertit une illustration source en ASCII colore pre-cuit.

Generalise tools/ascii_mock/ascii.py, v9d.py, v9batt3.py et v8c.py en un outil
en ligne de commande. Voir docs/ROADMAP.md (tache R1).

Usage :
    python3 tools/ascii_bake/bake.py --kind map|sprite|portrait --src X.png --out Y.png [options]

Kinds :
    map      decor d'exploration : contours vides, quantification, lueur, HUD facultatif
    sprite   personnage/monstre : fond transparent, anneau de cellules vides noires
    portrait portrait de carte heros : conversion fine 2x3 pour le HUD de combat
"""
import argparse
import json
import os
import sys

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont, ImageOps

FONT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "game", "assets", "fonts", "JetBrainsMono-Bold.ttf")
RAMP = " .,:;-=+*cxoeaO#%@"
LUMW = np.array([.299, .587, .114])


# ---------------------------------------------------------------------------
# helpers partages (copie exacte de la mathematique des scripts de maquettes)
# ---------------------------------------------------------------------------

def trim(im, thr=12):
    a = np.asarray(im.convert('L'))
    ys, xs = np.where(a > thr)
    return im.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))


def bmask(im, thr=14):
    a = np.asarray(im.convert('L'))
    return Image.fromarray(((a > thr) * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(3))


def glyph_dims(fs):
    font = ImageFont.truetype(FONT, fs)
    bx = font.getbbox("M")
    return font, bx[2] - bx[0] + 1, int(fs * 1.25)


def parse_box(s):
    return tuple(int(x) for x in s.split(','))


# ---------------------------------------------------------------------------
# conversion generique (port de ascii.py convert : utilisee pour les portraits)
# ---------------------------------------------------------------------------

def convert(src, out, cw=4, ch=6, fs=14, grade=None, torch=None, gamma=1.0, sat=1.0,
            edges=True, bg=0.22, crop=None, scale=1, vivid=0.0, void=0.0, ramp=None,
            auto=0, lift=1.0):
    im = Image.open(src).convert('RGB')
    if crop:
        im = im.crop(crop)
    if scale != 1:
        im = im.resize((im.width * scale, im.height * scale), Image.NEAREST)
    if auto:
        im = ImageOps.autocontrast(im, cutoff=auto)
    if lift != 1.0:
        im = im.point(lambda x: int(255 * ((x / 255) ** lift)))
    a = np.asarray(im).astype(np.float32) / 255
    H, W = a.shape[:2]
    rows, cols = H // ch, W // cw
    a = a[:rows * ch, :cols * cw]
    cell = a.reshape(rows, ch, cols, cw, 3).mean((1, 3))
    lum = cell @ LUMW
    g = np.asarray(im.convert('L')).astype(np.float32)[:rows * ch, :cols * cw] / 255
    gx = np.zeros_like(g)
    gy = np.zeros_like(g)
    gx[:, 1:-1] = g[:, 2:] - g[:, :-2]
    gy[1:-1] = g[2:] - g[:-2]
    gxc = gx.reshape(rows, ch, cols, cw).mean((1, 3))
    gyc = gy.reshape(rows, ch, cols, cw).mean((1, 3))
    mag = np.hypot(gxc, gyc)
    ang = (np.degrees(np.arctan2(gyc, gxc)) + 180) % 180
    yy, xx = np.mgrid[0:rows, 0:cols]
    light = np.ones_like(lum)
    if torch:
        light = np.zeros_like(lum) + torch.get('ambient', 0.15)
        for (tx, ty, r, col_) in torch['lights']:
            d = np.hypot((xx - tx * cols) * cw, (yy - ty * rows) * ch) / (r * W)
            light += np.clip(1 - d, 0, 1) ** 1.6
        light = np.clip(light, 0, 1.25)
    col = cell.copy()
    m = col.mean(-1, keepdims=True)
    col = m + (col - m) * sat
    if torch:
        warm = np.array([1.0, 0.78, 0.5])
        col = col * (1 - 0.35 * np.clip(light, 0, 1)[..., None]) + col * warm * 0.35 * np.clip(light, 0, 1)[..., None]
    v = np.clip(lum * light, 0, 1) ** gamma
    col = np.clip(col * light[..., None], 0, 1)
    mx = col.max(-1, keepdims=True) + 1e-4
    col = np.clip(col / mx * np.clip(mx * 1.6, 0, 1), 0, 1)
    if vivid > 0:
        mx = col.max(-1, keepdims=True) + 1e-4
        col = np.clip(col / mx * np.clip(vivid + (1 - vivid) * mx * 1.4, 0, 1), 0, 1)
    font, gw, gh = glyph_dims(fs)
    img = Image.new('RGB', (cols * gw, rows * gh), (0, 0, 0))
    d = ImageDraw.Draw(img)
    for r in range(rows):
        for c in range(cols):
            L = v[r, c]
            if lum[r, c] < void:
                continue
            if bg > 0:
                cc = tuple(int(x * 255 * bg) for x in col[r, c])
                d.rectangle([c * gw, r * gh, c * gw + gw - 1, r * gh + gh - 1], fill=cc)
            if L < 0.04:
                continue
            if edges and mag[r, c] > 0.09 and L > 0.12:
                t = ang[r, c]
                chr_ = '|' if (t < 22 or t > 158) else ('-' if 68 < t < 112 else ('/' if t < 68 else '\\'))
            else:
                R = ramp or " .:-=+*x#%@"
                chr_ = R[min(len(R) - 1, int(L * (len(R) - 1)))]
            if chr_ == ' ':
                continue
            d.text((c * gw, r * gh), chr_, font=font, fill=tuple(int(x * 255) for x in col[r, c]))
    if grade == 'glow':
        glow = img.filter(ImageFilter.GaussianBlur(6))
        img = Image.blend(img, Image.eval(Image.composite(glow, img, glow.convert('L')), lambda x: x), 0.0)
        img = ImageChops.add(img, glow.point(lambda x: int(x * 0.55)))
    img.save(out)
    return img


# ---------------------------------------------------------------------------
# kind map (port exact de v9d.py)
# ---------------------------------------------------------------------------

def bake_map(src_path, out_path, cell=(5, 8), fs=8, p=97, qn=12, lt=0.10, dk=0.0,
             compose=None, hud_left=None, hud_right=None):
    cw, ch = cell
    src = Image.open(src_path).convert('RGB')
    comp = src.copy()
    hm = Image.new('L', src.size, 0)
    if compose:
        for spec in compose:
            h = Image.open(spec['src']).convert('RGB')
            if 'crop' in spec:
                h = h.crop(tuple(spec['crop']))
            h = trim(h)
            th = spec['height']
            h = h.resize((int(h.width * th / h.height), th), Image.LANCZOS)
            x, y = spec['pos']
            m = bmask(h)
            x -= h.width // 2
            comp.paste(h, (x, y), m)
            hm.paste(m, (x, y), m)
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
    lum = col @ LUMW
    lo, hi = np.percentile(lum, 2), np.percentile(lum, 99.7)
    v = np.clip((lum - lo) / (hi - lo), 0, 1) ** 0.62
    t1 = np.percentile(gc, p)
    t0 = np.percentile(gc, p - 6)
    dil = np.zeros_like(hmc)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            dil |= np.roll(np.roll(hmc, dy, 0), dx, 1)
    ring = dil & ~hmc
    cim = Image.fromarray((cellmean(np.asarray(comp.filter(ImageFilter.MedianFilter(9))).astype(np.float32))).astype(np.uint8))
    q = cim.quantize(colors=qn, method=Image.Quantize.MEDIANCUT).filter(ImageFilter.ModeFilter(5))
    lab = np.asarray(q)
    pal = np.array(q.getpalette()[:qn * 3]).reshape(-1, 3) / 255
    ll = pal @ LUMW
    bd = np.zeros_like(hmc)
    if dk > 0:
        L = src.convert('L')
        sl = np.asarray(L).astype(np.float32) / 255
        cl = np.asarray(L.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MinFilter(9))).astype(np.float32) / 255
        bd |= cellmean(((cl - sl) > dk).astype(np.float32)) > 0.3
    for dy, dx in ((0, 1), (1, 0)):
        o = np.roll(np.roll(lab, -dy, 0), -dx, 1)
        diff = (lab != o) & (np.abs(ll[lab] - ll[o]) > lt)
        bd |= diff
    m_ = col.mean(-1, keepdims=True)
    col = np.clip(m_ + (col - m_) * 1.2, 0, 1)
    font, gw, gh = glyph_dims(fs)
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
    if hud_left is not None or hud_right is not None:
        ui = ImageFont.truetype(FONT, 18)
        W = img.width
        out = Image.new('RGB', (W, img.height + 48))
        out.paste(img, (0, 0))
        d = ImageDraw.Draw(out)
        d.line([0, img.height, W, img.height], fill=(110, 30, 28), width=2)
        if hud_left is not None:
            d.text((18, img.height + 13), hud_left, font=ui, fill=(210, 195, 165))
        if hud_right is not None:
            d.text((W - 520, img.height + 13), hud_right, font=ui, fill=(130, 125, 115))
        img = out
    img.save(out_path)
    print(out_path, img.size)
    return img


# ---------------------------------------------------------------------------
# kind sprite
# ---------------------------------------------------------------------------

def bake_sprite(src_path, out_path, cell=(5, 8), fs=8, height=None, ring=1,
                floor=0.3, sat=None, dim=1.0, crop=None, do_trim=True, style="lit"):
    lit = style == "lit"
    if sat is None:
        sat = 1.2 if lit else 1.1
    if height is None and lit:
        height = 1600
    cw, ch = cell
    im = Image.open(src_path).convert('RGB')
    if crop:
        im = im.crop(crop)
    if do_trim and im.convert('L').getextrema()[1] > 12:
        im = trim(im)
    if height:
        im = im.resize((int(im.width * height / im.height), height), Image.LANCZOS)
    font, gw, gh = glyph_dims(fs)
    a = np.asarray(im).astype(np.float32) / 255
    rows, cols = im.height // ch, im.width // cw
    a = a[:rows * ch, :cols * cw]
    col = a.reshape(rows, ch, cols, cw, 3).mean((1, 3))
    m = (np.asarray(im.convert('L'))[:rows * ch, :cols * cw] > 16).reshape(rows, ch, cols, cw).mean((1, 3)) > 0.4
    m = np.pad(m, ring)
    col = np.pad(col, ((ring, ring), (ring, ring), (0, 0)))
    rows += 2 * ring
    cols += 2 * ring
    # contour noir fin : dilation iterative 4-connexe (comme le monstre de la
    # maquette de combat) — la silhouette reste detachee du decor une fois collee
    dil = m.copy()
    for _ in range(ring):
        step = dil.copy()
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            step |= np.roll(np.roll(dil, dy, 0), dx, 1)
        dil = step
    lum = col @ LUMW
    v = np.zeros_like(lum)
    if m.any():
        hi = np.percentile(lum[m], 99.5)
        if lit:
            v = np.clip(lum / hi, 0, 1)
        else:
            lo = np.percentile(lum[m], 2)
            if hi > lo:
                v = np.clip((lum - lo) / (hi - lo), 0, 1) ** 0.7
    img = Image.new('RGBA', (cols * gw, rows * gh), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for r in range(rows):
        for c in range(cols):
            if not dil[r, c]:
                continue
            d.rectangle([c * gw, r * gh, c * gw + gw - 1, r * gh + gh - 1], fill=(0, 0, 0, 255))
            if not m[r, c]:
                continue
            cc = col[r, c]
            mm = cc.mean()
            cc = np.clip(mm + (cc - mm) * sat, 0, 1)
            if lit:
                vv = v[r, c]
                bg = tuple(int(x * 255 * 0.75) for x in np.clip(cc * dim, 0, 1))
                glyph = np.clip(cc * dim * 1.6 + 0.10 * vv, 0, 1)
                chx = RAMP[max(1, int(vv ** 0.8 * (len(RAMP) - 1)))]
            else:
                vv = min(1, floor + v[r, c] * 1.2)
                glyph = np.clip(cc / (cc.max() + 1e-4) * (0.1 + 0.85 * vv) * dim, 0, 1)
                bg = tuple(int(x * 255 * 0.08) for x in glyph)
                chx = RAMP[min(len(RAMP) - 1, int(vv * (len(RAMP) - 1)))]
            d.rectangle([c * gw, r * gh, c * gw + gw - 1, r * gh + gh - 1],
                        fill=bg + (255,))
            d.text((c * gw, r * gh), chx, font=font, fill=tuple(int(x * 255) for x in glyph) + (255,))
    img.save(out_path)
    print(out_path, img.size)
    return img


# ---------------------------------------------------------------------------
# kind portrait (port exact de v8c.py port())
# ---------------------------------------------------------------------------

def bake_portrait(src_path, out_path, crop, size=120):
    im = Image.open(src_path).convert('RGB')
    im = im.crop(crop).resize((size, size), Image.LANCZOS)
    tmp_in = out_path + '.tmp_in.png'
    im.save(tmp_in)
    img = convert(tmp_in, out_path, cw=2, ch=3, fs=6, ramp=RAMP, edges=False, sat=1.15,
                  bg=0.12, gamma=0.8, vivid=0.5, void=0.03, auto=1, lift=0.75)
    os.remove(tmp_in)
    print(out_path, img.size)
    return img


# ---------------------------------------------------------------------------

def main():
    ap = argparse.ArgumentParser(description='Convertit une illustration en ASCII colore pre-cuit.')
    ap.add_argument('--kind', required=True, choices=['map', 'sprite', 'portrait'])
    ap.add_argument('--src', required=True)
    ap.add_argument('--out', required=True)
    ap.add_argument('--cell', default='5x8', help='taille de cellule source, ex 5x8')
    ap.add_argument('--fs', type=int, default=8, help='taille de police des glyphes')
    # map
    ap.add_argument('--p', type=float, default=97, help='percentile des contours forts (map)')
    ap.add_argument('--qn', type=int, default=12, help='couleurs de quantification (map)')
    ap.add_argument('--lt', type=float, default=0.10, help='seuil de frontiere de teinte (map)')
    ap.add_argument('--dk', type=float, default=0.0, help='seuil de lignes sombres (map)')
    ap.add_argument('--compose', help='JSON: [{"src","crop","height","pos"}, ...] colles avant conversion (map)')
    ap.add_argument('--hud-left', help='texte de la barre HUD, a gauche (map)')
    ap.add_argument('--hud-right', help='texte de la barre HUD, a droite (map)')
    # sprite
    ap.add_argument('--style', choices=['classic', 'lit'], default='lit',
                    help='style de conversion (sprite, lit par defaut)')
    ap.add_argument('--height', type=int, help='hauteur source (sprite, 1600 par defaut en style lit)')
    ap.add_argument('--ring', type=int, default=1, help='epaisseur de l\'anneau vide (sprite)')
    ap.add_argument('--floor', type=float, default=0.3, help='luminosite plancher (sprite classic)')
    ap.add_argument('--sat', type=float, help='saturation (sprite, 1.2 en lit, 1.1 en classic)')
    ap.add_argument('--dim', type=float, default=1.0, help='attenuation globale (sprite)')
    ap.add_argument('--crop', help='decoupage x0,y0,x1,y1 avant conversion (sprite, portrait)')
    ap.add_argument('--no-trim', action='store_true', help='ne pas rogner les bords noirs (sprite)')
    # portrait
    ap.add_argument('--size', type=int, default=120, help='taille du carre avant conversion (portrait)')
    args = ap.parse_args()

    cell = tuple(int(x) for x in args.cell.split('x'))
    if args.kind == 'map':
        compose = None
        if args.compose:
            with open(args.compose, encoding='utf-8') as f:
                compose = json.load(f)
        bake_map(args.src, args.out, cell=cell, fs=args.fs, p=args.p, qn=args.qn, lt=args.lt,
                 dk=args.dk, compose=compose, hud_left=args.hud_left, hud_right=args.hud_right)
    elif args.kind == 'sprite':
        bake_sprite(args.src, args.out, cell=cell, fs=args.fs, height=args.height, ring=args.ring,
                    floor=args.floor, sat=args.sat, dim=args.dim,
                    crop=parse_box(args.crop) if args.crop else None, do_trim=not args.no_trim, style=args.style)
    else:
        if not args.crop:
            ap.error('--kind portrait exige --crop x0,y0,x1,y1')
        bake_portrait(args.src, args.out, crop=parse_box(args.crop), size=args.size)


if __name__ == '__main__':
    main()
