"""Retouches des sources de marque avant bake.py (contours vides, lisibilite).

    python3 game/art_source/branding/prepare.py <dossier_de_sortie>
"""
import os
import sys

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))

# coordonnees du recadrage (300,480) agrandi 3 fois de emblem_a.png
JESTER = [(235, 0), (370, 0), (385, 180), (340, 300), (330, 380), (370, 420), (520, 370), (530, 290),
          (455, 290), (470, 245), (545, 195), (615, 225), (700, 235), (750, 290), (750, 390),
          (710, 400), (655, 330), (640, 370), (700, 460), (730, 540), (715, 600), (760, 700),
          (775, 800), (765, 900), (720, 915), (735, 1040), (735, 1180), (750, 1290), (815, 1370),
          (790, 1405), (665, 1405), (650, 1260), (610, 1150), (590, 1100), (580, 1260), (545, 1150),
          (500, 1150), (480, 1260), (470, 1380), (330, 1400), (285, 1350), (300, 1310), (380, 1320),
          (390, 1140), (335, 1080), (350, 960), (370, 880), (375, 750), (430, 700), (420, 620),
          (400, 560), (340, 560), (290, 520), (245, 430), (250, 330), (265, 180)]


def emblem():
    im = Image.open(os.path.join(HERE, "emblem_a.png")).convert("RGB")
    points = [(300 + x / 3, 480 + y / 3) for x, y in JESTER]
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).polygon(points, fill=255)
    out = Image.composite(ImageEnhance.Brightness(im).enhance(1.45), ImageEnhance.Brightness(im).enhance(0.92), mask)
    ImageDraw.Draw(out).line(points + points[:1], fill=(0, 0, 0), width=11, joint="curve")
    return out


def ouroboros():
    im = Image.open(os.path.join(HERE, "ouroboros.png")).convert("RGB")
    # reperes releves sur le recadrage (150,0) de la tete, facteur 0.684
    def src(points):
        return [(150 + x * 0.684, y * 0.684) for x, y in points]

    lit = Image.new("L", im.size, 0)
    ImageDraw.Draw(lit).polygon(src([(270, 130), (400, 60), (560, 48), (680, 90), (775, 170), (760, 205),
                                     (700, 240), (730, 290), (600, 265), (440, 240), (330, 260)]), fill=255)
    lit = lit.filter(ImageFilter.GaussianBlur(6))
    out = Image.composite(ImageEnhance.Brightness(im).enhance(1.5), im, lit)
    d = ImageDraw.Draw(out)
    for line in ([(440, 205), (520, 212), (620, 218), (715, 214), (775, 188)],
                 [(330, 215), (440, 245), (560, 262), (690, 292), (735, 292), (705, 225)],
                 [(330, 70), (300, 130), (320, 215), (300, 290)]):
        d.line(src(line), fill=(0, 0, 0), width=15, joint="curve")
    x, y = src([(565, 132)])[0]
    d.ellipse((x - 40, y - 34, x + 40, y + 34), fill=(0, 0, 0))
    d.ellipse((x - 29, y - 24, x + 29, y + 24), fill=(215, 40, 30))
    d.ellipse((x - 6, y - 24, x + 6, y + 24), fill=(0, 0, 0))
    return out


def key_art():
    im = Image.open(os.path.join(HERE, "key_art.png")).convert("RGB")
    return ImageEnhance.Contrast(im.point(lambda v: int(255 * (v / 255) ** 0.72))).enhance(1.12)


if __name__ == "__main__":
    target = sys.argv[1]
    os.makedirs(target, exist_ok=True)
    for name, build in (("emblem_a", emblem), ("ouroboros", ouroboros), ("key_art", key_art)):
        build().save(os.path.join(target, name + ".png"))
