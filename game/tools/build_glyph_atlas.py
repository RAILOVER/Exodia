"""Build the glyph atlas used by ascii/ascii_post.gdshader.

Usage: python3 tools/build_glyph_atlas.py   (run from game/, needs Pillow)

Output: ascii/glyph_atlas.png, LEVELS columns x len(RAMPS) rows of CELL px cells.
Each row is one glyph ramp, sorted from the lightest glyph (left) to the
heaviest (right) by measured ink coverage. Column 0 is always blank.
Row order must match AsciiView.GlyphClass; row 5 holds the edge glyphs and
rows 6-7 the pattern glyphs that draw tiles (paving, grass, bricks, wood).
"""
from PIL import Image, ImageDraw, ImageFont

FONT = "assets/fonts/JetBrainsMono-Bold.ttf"
CELL = 48
LEVELS = 16
RAMPS = [
    # 0 environment: dim lowercase and punctuation (floors, walls, props)
    " .,:;-~=+icuoaenx",
    # 1 characters (heroes, NPCs): dense letters
    " .:-=+szSZNGHM#W",
    # 2 monsters: broken, hostile shapes
    " .'^x%XYVK&$@",
    # 3 light and fire
    " .'\"^*!|)(}{#",
    # 4 corruption (demon, vats): binary and machine marks
    " .:01/\\|01#01",
]
# 5 silhouette edges: fixed order, indexed by the edge normal angle in the shader
# (normal along x, normal along +x+y, normal along y, normal along -x+y).
EDGES = "|/-\\"
# 6-7 tile patterns: fixed order, indexed by column in ascii_post.gdshader.
PATTERNS = [
    " .,:;'\"`_-=+|/\\#",
    " %&*~o^v()[]IXHN",
]


def coverage(font, ch):
    img = Image.new("L", (CELL, CELL), 0)
    ImageDraw.Draw(img).text((CELL / 2, CELL / 2), ch, font=font, fill=255, anchor="mm")
    return sum(img.getdata()) / (255.0 * CELL * CELL), img


def main():
    font = ImageFont.truetype(FONT, int(CELL * 0.82))
    atlas = Image.new("L", (CELL * LEVELS, CELL * (len(RAMPS) + 1 + len(PATTERNS))), 0)
    for row, ramp in enumerate(RAMPS):
        glyphs = sorted({c for c in ramp if c != " "}, key=lambda c: coverage(font, c)[0])
        for level in range(1, LEVELS):
            ch = glyphs[min(len(glyphs) - 1, (level - 1) * len(glyphs) // (LEVELS - 1))]
            atlas.paste(coverage(font, ch)[1], (level * CELL, row * CELL))
        print(row, "".join(glyphs))
    for i, ch in enumerate(EDGES):
        atlas.paste(coverage(font, ch)[1], ((i + 1) * CELL, len(RAMPS) * CELL))
    for row, glyphs in enumerate(PATTERNS):
        assert len(glyphs) == LEVELS, glyphs
        for i, ch in enumerate(glyphs):
            if ch != " ":
                atlas.paste(coverage(font, ch)[1], (i * CELL, (len(RAMPS) + 1 + row) * CELL))
    atlas.save("ascii/glyph_atlas.png")


if __name__ == "__main__":
    main()
