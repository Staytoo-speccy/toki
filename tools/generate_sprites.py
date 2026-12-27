#!/usr/bin/env python3
"""Generate phase-shifted Spectrum masked sprites from the original 16x16 PNGs."""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SPRITES = ROOT / "sprites"
OUT = ROOT / "toki_sprites_generated.asm"

FILES = {i: f"{i:02d}_" for i in range(1, 13)}
FILES.update({25: "25_side_right_1.png", 26: "26_side_left_4.png", 40: "40_front_surprised.png"})
NAMES = {
    1:"01_side_left_1.png", 2:"02_side_left_2.png", 3:"03_side_left_3.png",
    4:"04_turn_left_back_1.png", 5:"05_turn_left_back_2.png", 6:"06_turn_left_back_3.png",
    7:"07_turn_left_back_4.png", 8:"08_back_1.png", 9:"09_back_2.png",
    10:"10_back_3.png", 11:"11_turn_right_back_1.png", 12:"12_turn_right_back_2.png",
    25:"25_side_right_1.png", 26:"26_side_left_4.png", 40:"40_front_surprised.png",
}
SOURCES = {i: NAMES[i] for i in NAMES}
# Mirrored copies of walking frames 1..6 are assigned IDs 27..32.
for i in range(1, 7):
    SOURCES[26 + i] = NAMES[i]

def sprite_bytes(path, mirror=False):
    im = Image.open(path).convert("RGBA")
    if im.size != (16, 16):
        raise SystemExit(f"{path}: expected 16x16, got {im.size}")
    result_mask, result_pixels = [], []
    for phase in range(8):
        mask = [[0xFF, 0xFF, 0xFF] for _ in range(16)]
        pixels = [[0, 0, 0] for _ in range(16)]
        for y in range(16):
            for x in range(16):
                r, g, b, a = im.getpixel((x, y))
                if not a:
                    continue
                dx = (15 - x if mirror else x) + phase
                byte, bit = divmod(dx, 8)
                flag = 1 << (7 - bit)
                mask[y][byte] &= ~flag
                if (r + g + b) >= 3 * 128:
                    pixels[y][byte] |= flag
        result_mask.extend(v for row in mask for v in row)
        result_pixels.extend(v for row in pixels for v in row)
    return result_mask, result_pixels

def emit(label, values):
    lines = [label + ":"]
    for i in range(0, len(values), 16):
        lines.append("        db " + ",".join(f"${v:02X}" for v in values[i:i+16]))
    return "\n".join(lines)

out = []
out.append("; Generated from sprites/*.png by tools/generate_sprites.py")
out.append("SpriteMaskPointers:")
for i in range(1, 41):
    out.append(f"        dw SpriteMask_{i:02d}" if i in SOURCES else "        dw 0")
out.append("SpritePixelPointers:")
for i in range(1, 41):
    out.append(f"        dw SpritePixels_{i:02d}" if i in SOURCES else "        dw 0")
out.append("PhaseOffsets:")
out.append("        dw 0,48,96,144,192,240,288,336")
for sprite_id in sorted(SOURCES):
    mirror = 27 <= sprite_id <= 32
    mask, pixels = sprite_bytes(SPRITES / SOURCES[sprite_id], mirror)
    out.append(emit(f"SpriteMask_{sprite_id:02d}", mask))
    out.append(emit(f"SpritePixels_{sprite_id:02d}", pixels))
OUT.write_text("\n\n".join(out) + "\n", encoding="ascii")
print(f"Generated {OUT.name}: {len(SOURCES)} sprites, 8 horizontal phases each")
