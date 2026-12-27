"""Fabrique le mot-symbole, le logo a aplats, les icones, les capsules et la planche.

Depuis la racine du depot (apres prepare.py et bake.py, voir docs/art/prompts/branding.md) :

    python3 game/art_source/branding/make_branding.py
"""
import math
import os
import subprocess
import sys
import tempfile

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
GAME = os.path.join(ROOT, "game")
BAKED = os.path.join(GAME, "assets", "baked", "branding")
STORE = os.path.join(ROOT, "docs", "store")
BOARD = os.path.join(ROOT, "docs", "art", "review", "branding_candidates.png")
BAKE = os.path.join(ROOT, "tools", "ascii_bake", "bake.py")
FONT = os.path.join(GAME, "assets", "fonts", "JetBrainsMono-Bold.ttf")

BONE = (226, 212, 180)
GREY = (120, 116, 108)
RED = (200, 40, 36)
VIOLET = (46, 27, 50)
RUST = (128, 66, 34)
TOXIC = (148, 188, 52)
TOXIC_DARK = (66, 92, 30)
BLACK = (0, 0, 0)

U = 2048  # repere du logo a aplats, dessine en double resolution


def bezier(p0, p1, p2, p3, n=40):
    points = []
    for i in range(n + 1):
        t = i / n
        u = 1 - t
        points.append(tuple(u ** 3 * p0[k] + 3 * u * u * t * p1[k] + 3 * u * t * t * p2[k] + t ** 3 * p3[k]
                            for k in (0, 1)))
    return points


def path(*curves):
    return [point for curve in curves for point in bezier(*curve)]


class Canvas:
    def __init__(self, size):
        self.image = Image.new("RGBA", (size * 2, size * 2), (0, 0, 0, 0))
        self.draw = ImageDraw.Draw(self.image)
        self.k = size * 2 / U

    def pts(self, points):
        return [(x * self.k, y * self.k) for x, y in points]

    def poly(self, points, fill, ring=0):
        scaled = self.pts(points)
        if ring:
            self.draw.line(scaled + scaled[:2], fill=BLACK, width=int(ring * 2 * self.k), joint="curve")
        self.draw.polygon(scaled, fill=fill)

    def circle(self, x, y, r, fill, ring=0):
        for radius, color in ((r + ring, BLACK), (r, fill)):
            if radius:
                self.draw.ellipse([v * self.k for v in (x - radius, y - radius, x + radius, y + radius)], fill=color)

    def line(self, points, fill, width):
        self.draw.line(self.pts(points), fill=fill, width=max(1, int(width * self.k)), joint="curve")


def draw_screen(c, cx, cy, r):
    c.circle(cx, cy, r, RUST, 0)
    for i in range(16):
        a = math.tau * i / 16
        c.circle(cx + math.cos(a) * (r - 34), cy + math.sin(a) * (r - 34), 15, (70, 34, 20))
    c.circle(cx, cy, r - 70, TOXIC_DARK, 20)
    # halo : aplats concentriques, plus clairs au centre
    for i in range(1, 7):
        t = i / 6
        color = tuple(int(a + (b - a) * t) for a, b in zip(TOXIC_DARK, TOXIC))
        c.circle(cx, cy - r * 0.04 * i, (r - 70) * (1 - 0.075 * i), color)
    for crack in (((-0.86, -0.28), (-0.6, -0.34), (-0.52, -0.55)), ((0.88, 0.12), (0.62, 0.22), (0.58, 0.45),
                  (0.42, 0.52)), ((0.3, -0.9), (0.34, -0.7), (0.5, -0.62))):
        c.line([(cx + x * (r - 70), cy + y * (r - 70)) for x, y in crack], (52, 72, 24), 10)


def draw_joker(c, cx, cy, s):
    """Ombre du bouffon : coiffe a trois pointes, grelots, sourire peint."""
    def at(points):
        return [(cx + x * s, cy + y * s) for x, y in points]

    # col en dents
    collar = [(-430, 520), (-330, 290), (-150, 250), (150, 250), (330, 290), (430, 520), (300, 440), (220, 600),
              (120, 470), (0, 650), (-120, 470), (-220, 600), (-300, 440)]
    c.poly(at(collar), VIOLET)
    # pointes de la coiffe
    horns = [
        (((-250, -150), (-300, -430), (-560, -360), (-570, -60)), ((-570, -60), (-490, -200), (-360, -180), (-270, 30))),
        (((270, 30), (360, -180), (490, -200), (570, -60)), ((570, -60), (560, -360), (300, -430), (250, -150))),
        (((-240, -150), (-150, -300), (-90, -470), (30, -600)), ((30, -600), (80, -440), (150, -290), (250, -150))),
    ]
    for up, down in horns:
        c.poly(at(path(up, down)), VIOLET)
    for x, y in ((-570, -30), (570, -30), (38, -610)):
        c.circle(cx + x * s, cy + y * s, 52 * s, RUST, 12 * s)
        c.line(at([(x - 26, y + 18), (x + 26, y + 18)]), BLACK, 12 * s)
    face = path(((-290, -60), (-260, -240), (260, -240), (290, -60)),
                ((290, -60), (300, 180), (130, 320), (0, 390)),
                ((0, 390), (-130, 320), (-300, 180), (-290, -60)))
    c.poly(at(face), VIOLET)
    # yeux rieurs
    for side in (-1, 1):
        eye = path(((side * 55, -20), (side * 100, -95), (side * 190, -130), (side * 250, -120)),
                   ((side * 250, -120), (side * 210, -55), (side * 130, -35), (side * 55, -20)))
        c.poly(at(eye), BONE)
    grin = path(((-260, 50), (-130, 140), (130, 140), (260, 50)),
                ((260, 50), (170, 320), (-170, 320), (-260, 50)))
    c.poly(at(grin), BONE)
    c.line(at(bezier((-232, 100), (-110, 205), (110, 205), (232, 100))), VIOLET, 14 * s)
    for x in (-150, -75, 0, 75, 150):
        c.line(at([(x, 112), (x * 0.82, 250 - abs(x) * 0.25)]), VIOLET, 10 * s)


def figure_mask(height):
    source = Image.open(os.path.join(HERE, "jester_shadow.png")).convert("L")
    mask = source.point(lambda v: 255 if v > 24 else 0)
    mask = mask.crop(mask.getbbox())
    return mask.resize((max(1, int(mask.width * height / mask.height)), height), Image.LANCZOS)


def draw_figure(c, cx, bottom, height, color, ring):
    mask = figure_mask(int(height * c.k))
    pad = int(ring * c.k) * 2 + 4
    big = Image.new("L", (mask.width + pad * 2, mask.height + pad * 2), 0)
    big.paste(mask, (pad, pad))
    outline = big.filter(ImageFilter.GaussianBlur(ring * c.k * 0.6)).point(lambda v: 255 if v > 8 else 0)
    origin = (int(cx * c.k - big.width / 2), int(bottom * c.k - mask.height - pad))
    c.image.paste(Image.new("RGBA", big.size, BLACK + (255,)), origin, outline)
    c.image.paste(Image.new("RGBA", big.size, color + (255,)), origin, big)


def draw_word(draw, center_x, top, size, fill, stroke, spacing):
    font = ImageFont.truetype(FONT, size)
    advance = font.getlength("E")
    width = 6 * advance + 5 * spacing
    x = center_x - width / 2
    for letter in "EXODIA":
        draw.text((x, top), letter, font=font, fill=fill, stroke_width=stroke, stroke_fill=BLACK)
        x += advance + spacing


def flat_logo(size, figure=True, word=True):
    c = Canvas(size)
    cy, r = (760, 710) if word else (1024, 1000)
    scale = r / 710
    draw_screen(c, 1024, cy, r)
    draw_joker(c, 1024, cy - 20 * scale, 0.82 * scale)
    if figure:
        draw_figure(c, 480, cy + r + 90, 700 * scale, RED, 22)
    if word:
        draw_word(c.draw, 1024 * c.k, 1540 * c.k, int(400 * c.k), BONE + (255,), int(18 * c.k), 24 * c.k)
    return c.image.resize((size, size), Image.LANCZOS)


def on_black(image):
    out = Image.new("RGBA", image.size, (0, 0, 0, 255))
    out.alpha_composite(image)
    return out.convert("RGB")


def bake(source, out, *args):
    subprocess.run([sys.executable, BAKE, "--kind", "sprite", "--src", source, "--out", out, *args], check=True)


def wordmark(tmp):
    """Lettres os rouillees et coulures rouges, puis conversion ASCII."""
    size = (840, 190)
    letters = Image.new("L", size, 0)
    draw_word(ImageDraw.Draw(letters), 420, -18, 180, 255, 0, 18)
    ramp = Image.new("RGB", size)
    d = ImageDraw.Draw(ramp)
    for y in range(size[1]):
        t = min(1.0, max(0.0, (y - 60) / 110))
        d.line((0, y, size[0], y), fill=tuple(int(a + (b - a) * t) for a, b in zip((246, 232, 198), (168, 98, 56))))
    source = Image.composite(ramp, Image.new("RGB", size), letters)
    d = ImageDraw.Draw(source)
    bottom = letters.getbbox()[3]
    columns = [x for x in range(size[0]) if letters.getpixel((x, bottom - 6))]
    for index, length in ((0.07, 38), (0.36, 24), (0.71, 42), (0.95, 20)):
        x = columns[int(len(columns) * index)]
        d.rectangle((x - 4, bottom - 8, x + 4, bottom + length), fill=(190, 34, 30))
        d.ellipse((x - 7, bottom + length - 7, x + 7, bottom + length + 7), fill=(190, 34, 30))
    path_ = os.path.join(tmp, "wordmark.png")
    source.save(path_)
    bake(path_, os.path.join(BAKED, "wordmark.png"), "--height", "152")


def save_icons():
    icon = flat_logo(1024, figure=False, word=False)
    icon.resize((256, 256), Image.LANCZOS).save(os.path.join(GAME, "icon.png"))
    icon.save(os.path.join(GAME, "icon.ico"), sizes=[(s, s) for s in (16, 32, 48, 64, 128, 256)])


def save_logos():
    for size in (1024, 2048):
        logo = flat_logo(size)
        logo.save(os.path.join(STORE, "logo_%d_transparent.png" % size), optimize=True)
        on_black(logo).save(os.path.join(STORE, "logo_%d_black.png" % size), optimize=True)


def cover(image, size, focus=(0.5, 0.5)):
    scale = max(size[0] / image.width, size[1] / image.height)
    image = image.resize((math.ceil(image.width * scale), math.ceil(image.height * scale)), Image.LANCZOS)
    x = int((image.width - size[0]) * focus[0])
    y = int((image.height - size[1]) * focus[1])
    return image.crop((x, y, x + size[0], y + size[1]))


def shade(image, side):
    """Assombrit le bord ou se pose le mot-symbole."""
    w, h = image.size
    mask = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(mask)
    if side == "left":
        for x in range(w):
            d.line((x, 0, x, h), fill=int(235 * max(0.0, 1 - x / (w * 0.62))))
    else:
        for y in range(h):
            d.line((0, y, w, y), fill=int(240 * max(0.0, (y - h * 0.52) / (h * 0.48))))
    return Image.composite(Image.new("RGB", (w, h)), image, mask)


def capsules():
    art = on_black(Image.open(os.path.join(BAKED, "key_art.png")).convert("RGBA"))
    art = art.crop((12, 14, art.width - 12, art.height - 14))
    for name, size, focus in (("capsule_small", (460, 215), (0.5, 0.42)), ("capsule_main", (616, 353), (0.5, 0.3)),
                              ("header", (1920, 620), (0.5, 0.3))):
        w, h = size
        side = "left" if name == "header" else "bottom"
        image = shade(cover(art, size, focus), side)
        k = 3
        layer = Image.new("RGBA", (w * k, h * k), (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        if side == "left":
            draw_word(d, int(w * 0.215) * k, int(h * 0.34) * k, 175 * k, BONE, 7 * k, 8 * k)
        else:
            font_size = int(h * 0.27)
            draw_word(d, w // 2 * k, (h - int(font_size * 1.3)) * k, font_size * k, BONE, max(3, h // 70) * k, 4 * k)
        out = image.convert("RGBA")
        out.alpha_composite(layer.resize(size, Image.LANCZOS))
        out.convert("RGB").save(os.path.join(STORE, "%s_%dx%d.png" % (name, w, h)), optimize=True)


def board(tmp):
    font = ImageFont.truetype(FONT, 22)
    entries = []
    for key, label, height in (("emblem_a", "A - écran de Medusa (RETENU)", None), ("emblem_b", "B - carte joker", 640),
                               ("emblem_c", "C - bouffon greffé", 640), ("emblem_d", "D - masque", 640)):
        if height is None:
            entries.append((Image.open(os.path.join(BAKED, key + ".png")), label))
            continue
        out = os.path.join(tmp, key + ".png")
        bake(os.path.join(HERE, key + ".png"), out, "--height", str(height))
        entries.append((Image.open(out), label))
    cell = 700
    sheet = Image.new("RGB", (cell * 4, cell + 50), (16, 12, 12))
    d = ImageDraw.Draw(sheet)
    for i, (image, label) in enumerate(entries):
        image = image.convert("RGBA")
        image.thumbnail((cell - 30, cell - 20), Image.LANCZOS)
        sheet.paste(image, (i * cell + (cell - image.width) // 2, 10 + (cell - 20 - image.height) // 2), image)
        d.text((i * cell + 24, cell + 8), label, font=font, fill=RED if i == 0 else GREY)
    d.rectangle((3, 3, cell - 3, cell + 46), outline=RED, width=3)
    sheet.save(BOARD, optimize=True)


def main():
    for directory in (BAKED, STORE, os.path.dirname(BOARD)):
        os.makedirs(directory, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        wordmark(tmp)
        save_icons()
        save_logos()
        capsules()
        board(tmp)


if __name__ == "__main__":
    main()
