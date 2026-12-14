import json
import math
from pathlib import Path

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
TILE_DIR = ROOT / "art_source" / "tiles" / "dcss"
ATLAS_DIR = ROOT / "assets" / "tiles"
TILE_SIZE = 32
COLUMNS = 16
SOBEL_X = (-1, 0, 1, -2, 0, 2, -1, 0, 1)
SOBEL_Y = (-1, -2, -1, 0, 0, 0, 1, 2, 1)


def normal_map(tile: Image.Image) -> Image.Image:
    pixels = tile.load()
    luminance = tile.convert("L").load()
    result = Image.new("RGBA", tile.size)
    output = result.load()
    width, height = tile.size

    for y in range(height):
        for x in range(width):
            samples = []
            for dy in (-1, 0, 1):
                sample_y = min(max(y + dy, 0), height - 1)
                for dx in (-1, 0, 1):
                    sample_x = min(max(x + dx, 0), width - 1)
                    samples.append(luminance[sample_x, sample_y] / 255.0)

            gradient_x = sum(value * weight for value, weight in zip(samples, SOBEL_X)) / 8.0
            gradient_y = sum(value * weight for value, weight in zip(samples, SOBEL_Y)) / 8.0
            nx = -2.0 * gradient_x
            ny = 2.0 * gradient_y
            nz = 1.0
            length = math.sqrt(nx * nx + ny * ny + nz * nz)
            red = round((nx / length * 0.5 + 0.5) * 255)
            green = round((ny / length * 0.5 + 0.5) * 255)
            blue = round((nz / length * 0.5 + 0.5) * 255)
            output[x, y] = (red, green, blue, pixels[x, y][3])

    return result


def main() -> None:
    sources = sorted(TILE_DIR.glob("*.png"), key=lambda path: path.name)
    if not sources:
        raise SystemExit(f"No PNG files found in {TILE_DIR}")

    rows = math.ceil(len(sources) / COLUMNS)
    atlas_size = (COLUMNS * TILE_SIZE, rows * TILE_SIZE)
    color_atlas = Image.new("RGBA", atlas_size, (0, 0, 0, 0))
    normal_atlas = Image.new("RGBA", atlas_size, (0, 0, 0, 0))
    mapping = {}

    for index, path in enumerate(sources):
        column = index % COLUMNS
        row = index // COLUMNS
        tile = Image.open(path).convert("RGBA")
        if tile.size != (TILE_SIZE, TILE_SIZE):
            tile = tile.resize((TILE_SIZE, TILE_SIZE), Image.Resampling.LANCZOS)
        origin = (column * TILE_SIZE, row * TILE_SIZE)
        color_atlas.alpha_composite(tile, origin)
        normal_atlas.alpha_composite(normal_map(tile), origin)
        mapping[path.stem] = [column, row]

    ATLAS_DIR.mkdir(parents=True, exist_ok=True)
    color_atlas.save(ATLAS_DIR / "dcss_atlas.png")
    normal_atlas.save(ATLAS_DIR / "dcss_atlas_n.png")
    (ATLAS_DIR / "dcss_atlas.json").write_text(
        json.dumps(mapping, indent=2) + "\n", encoding="utf-8"
    )
    print(f"Packed {len(sources)} tiles into {atlas_size[0]}x{atlas_size[1]}")


if __name__ == "__main__":
    main()
