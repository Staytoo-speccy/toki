# Game Boy graphics review sheets

These indexed contact sheets are generated from the repository's `.gbc` ROM and BGB `.sna` state.

## BGB state VRAM

`state-vram-bank-0.png` and `state-vram-bank-1.png` show the 512 8x8 tiles currently loaded in each 8 KiB VRAM bank at the saved moment. Pixel values are displayed as four gray levels.

Each sheet has 32 columns. Read tile IDs left to right, then top to bottom. For the state sheets, tile ID 0 is the top-left cell and each bank has IDs 0–511. The files are 2x scaled for readability.

## ROM scan

`rom-bank-00.png` through `rom-bank-63.png` decode every 16-byte aligned 8x8 2bpp block in each 16 KiB ROM bank. Each sheet has 32 columns and 32 rows; the tile index is row * 32 + column (0–1023). A source byte offset is:

`bank * 0x4000 + tile_index * 16`

Some ROM data may be compressed or executable code, so these pages are exhaustive candidates rather than a claim that every cell is a real sprite. The state VRAM sheets are the strongest source for graphics actually loaded by the game at this save point.

Please label candidates by sheet filename and tile index. For multi-tile sprites, note the top-left tile index and the width/height in tiles.
