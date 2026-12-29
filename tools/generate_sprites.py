#!/usr/bin/env python3
"""Convert all 42 original 16x16 Game Boy sprites to compact ZX Spectrum 1bpp data."""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SPRITES = ROOT / "sprites"
OUT = ROOT / "toki_sprites_generated.asm"

files = sorted(SPRITES.glob("[0-9][0-9]_*.png"))
if len(files) != 42:
    raise SystemExit(f"Expected exactly 42 numbered PNG sprites, found {len(files)}")

def convert(path, mirror=False):
    im = Image.open(path).convert("RGBA")
    if im.size != (16, 16):
        raise SystemExit(f"{path.name}: expected 16x16, got {im.size}")
    mask, pixels = [], []
    for y in range(16):
        mb = [0, 0]
        pb = [0, 0]
        for x in range(16):
            sx = 15 - x if mirror else x
            r, g, b, alpha = im.getpixel((sx, y))
            byte, bit = divmod(x, 8)
            flag = 1 << (7 - bit)
            if alpha:
                # Opaque dark pixels remain black; opaque light pixels become white.
                mb[byte] &= ~flag
                if (r + g + b) >= 3 * 128:
                    pb[byte] |= flag
            else:
                mb[byte] |= flag
        mask.extend(mb)
        pixels.extend(pb)
    return mask, pixels

def emit(label, data):
    lines = [label + ":"]
    for i in range(0, len(data), 16):
        lines.append("        db " + ",".join(f"${v:02X}" for v in data[i:i+16]))
    return "\n".join(lines)

sources = {i: p for i, p in enumerate(files, 1)}
out = [
    "; Generated from all 42 original 16x16 PNG sprites by tools/generate_sprites.py",
    "; Each sprite stores 16 rows of 2 mask bytes followed by 16 rows of 2 pixel bytes.",
    "; IDs 1..42 are the original sheet order; IDs 43..45 mirror left-walking sprites 1..3.",
    "SpriteMaskPointers:",
]
for i in range(1, 46):
    out.append(f"        dw SpriteMask_{i:02d}")
out.append("SpritePixelPointers:")
for i in range(1, 46):
    out.append(f"        dw SpritePixels_{i:02d}")

for sprite_id in range(1, 46):
    original_id = sprite_id - 42 if sprite_id >= 43 else sprite_id
    path = sources[original_id]
    mirrored = sprite_id >= 43
    mask, pixels = convert(path, mirrored)
    out.append(emit(f"SpriteMask_{sprite_id:02d}", mask))
    out.append(emit(f"SpritePixels_{sprite_id:02d}", pixels))

OUT.write_text("\n\n".join(out) + "\n", encoding="ascii")
print(f"Generated all 42 originals + 3 mirrored walking frames ({OUT.stat().st_size} bytes)")
