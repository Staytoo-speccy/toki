# Game Boy graphics review sheets

These indexed contact sheets are generated from the repository's `.gbc` ROM and BGB `.sna` state.

## BGB state VRAM

`state-vram-bank-0.png` and `state-vram-bank-1.png` show each 8 KiB VRAM bank at the saved moment. Only the first 384 cells per bank (bytes 0x0000–0x17FF) are graphics tiles. The last 128 cells are tile-map bytes (0x1800–0x1FFF), shown only so the full raw bank is indexed. Do not treat those last cells as sprite tiles. Rendered in black and white: 2bpp values 0–1 become white; values 2–3 become black.

Each sheet has 32 columns. Read tile IDs left to right, then top to bottom. For the state sheets, cell ID 0 is the top-left cell; cells 0–383 are tile data and cells 384–511 are tile-map bytes. The files are 2x scaled for readability.

## ROM scan

`rom-bank-00.png` through `rom-bank-63.png` decode every 16-byte aligned 8x8 2bpp block in each 16 KiB ROM bank. Each sheet has 32 columns and 32 rows; the tile index is row * 32 + column (0–1023). A source byte offset is:

`bank * 0x4000 + tile_index * 16`

Some ROM data may be compressed or executable code, so these pages are exhaustive candidates rather than a claim that every cell is a real sprite. The state VRAM sheets are the strongest source for graphics actually loaded by the game at this save point.

Please label candidates by sheet filename and tile index. For multi-tile sprites, note the OAM slot(s), tile index(es), screen positions and dimensions. A 16×16 character may be assembled from two adjacent 8×16 OAM entries, so check position and attributes instead of assuming four consecutive tile IDs.

## Confirmed ROM-to-VRAM matches

The BGB state contains the live 16 KiB VRAM image. Comparing its 16-byte tiles with 16-byte-aligned ROM data found these exact contiguous matches:

| ROM byte range (end exclusive) | ROM bank / tile range | VRAM bank / tile range | Tiles |
| --- | --- | --- | ---: |
| `0x24000–0x24800` | bank 9, tiles 0–127 | bank 1, tiles 256–383 | 128 |
| `0x27000–0x28000` | bank 9, tiles 768–1023 | bank 1, tiles 0–255 | 256 |
| `0x17E00–0x18000` | bank 5, tiles 992–1023 | bank 0, tiles 208–239 | 32 |
| `0x29E00–0x29E80` | bank 10, tiles 440–447 | bank 0, tiles 28–35 | 8 |
| `0x63F80–0x64000` | bank 24, tiles 1016–1023 | bank 0, tiles 0–7 | 8 |
| `0x84000–0x84080` | bank 33, tiles 0–7 | bank 0, tiles 16–23 | 8 |
| `0x84980–0x84A00` | bank 33, tiles 152–159 | bank 0, tiles 8–15 | 8 |

These are byte-identical copies, so they identify actual raw graphics payloads. Tile art is still assembled into objects by OAM and backgrounds by tile maps; a tile number alone is not a complete sprite.

[rom-bank-09-confirmed.png](rom-bank-09-confirmed.png) compacts the 384-tile bank 9 match: its first four rows are bank 9 tiles 0–127 (VRAM bank 1 tiles 256–383), and its remaining eight rows are bank 9 tiles 768–1023 (VRAM bank 1 tiles 0–255). This is an actual ROM-derived extraction, not a reconstruction from the screenshot.

[state-standing-toki.png](state-standing-toki.png) is the monochrome 16×16 composite of OAM slots 5–8, showing Toki facing left. The slots overlap at X=24 and X=32; each uses an 8×16 tile pair. OAM color 0 is transparent. The saved CGB palette luminance selects black or white. Color 0 remains transparent, and the PNG keeps transparency for the Spectrum mask conversion. This is the saved-state standing pose, not a complete animation set.

## Saved OAM objects

[state-oam-objects.png](state-oam-objects.png) reconstructs all 40 OAM slots from the BGB state as 8×16 objects, including tile-bank selection and flip flags. The saved LCDC register is 0xE7, whose sprite-size bit selects 8×16 objects. Each OAM slot provides Y, X, tile number and attributes; it is the live display list for this one saved instant, not an animation table. Slots are laid out 10 columns by 4 rows in OAM order (slot 0 at top-left). Offscreen/unused slots can appear blank or show tile 0. Tile color 0 is rendered white; all tile values use the same black/white threshold as the contact sheets.

### OAM slot metadata

Slot, screen position, first tile, VRAM bank, palette and flips (from the saved state):

| Slot | X | Y | Tile | VRAM bank | Palette | Flip X/Y |
| ---: | ---: | ---: | ---: | ---: | ---: | --- |
| 5 | 24 | 48 | 0 | 0 | 0 | 0/0 |
| 6 | 24 | 48 | 2 | 0 | 1 | 0/0 |
| 7 | 32 | 48 | 4 | 0 | 0 | 0/0 |
| 8 | 32 | 48 | 6 | 0 | 1 | 0/0 |
| 9 | 8 | 8 | 8 | 0 | 6 | 0/0 |
| 10 | 8 | 8 | 10 | 0 | 5 | 0/0 |
| 11 | 16 | 8 | 12 | 0 | 6 | 0/0 |
| 12 | 16 | 8 | 14 | 0 | 5 | 0/0 |
| 13 | 24 | 8 | 32 | 0 | 5 | 0/0 |
| 14 | 32 | 8 | 34 | 0 | 5 | 0/0 |
| 15 | 8 | 120 | 16 | 0 | 6 | 0/0 |
| 16 | 8 | 120 | 18 | 0 | 5 | 0/0 |
| 17 | 16 | 120 | 20 | 0 | 6 | 0/0 |
| 18 | 16 | 120 | 22 | 0 | 5 | 0/0 |
| 19 | 24 | 120 | 72 | 0 | 5 | 0/0 |
| 20 | 32 | 120 | 74 | 0 | 5 | 0/0 |
