# Sprite inventory and Spectrum conversion

The numbered PNGs in this directory are 16×16 player graphics from the Game Boy Color build. They are the source assets for `tools/generate_sprites.py`; the generated assembly stores one 16×16 1-bit mask and one 16×16 1-bit image for each PNG.

## Categories

| IDs | Files | Role |
|---|---|---|
| 01–03 | `side_left_1..3` | Left-facing walking frames. The Spectrum build uses these directly for left movement. |
| 04–12 | `turn_left_back_1..4`, `back_1..3`, `turn_right_back_1..2` | Turning animation through the rear-facing pose. Used by the Spectrum turn routines. |
| 13–22 | `front_dot_eyes_1..2`, `front_head_down_1..3`, `front_half_closed_eyes`, `front_walk_1..4` | Front-facing idle and walking variants, available for later animation work. |
| 23–26 | `side_no_eye_right`, `side_no_eye_left`, `side_right_1`, `side_left_4` | Side-facing alternatives and idle frames. 25 and 26 are the current right/left idle poses. |
| 27–29 | `outline_large`, `outline_small`, `outline_tiny` | Silhouette candidates from the extraction work; these are not movement frames. |
| 30–36 | `front_flap_1..4`, `front_wave_1..3` | Front-facing action frames. The current Spectrum fall animation cycles through IDs 30–37. |
| 37–40 | `front_squash`, `front_crouch`, `back_4`, `front_surprised` | Squash/crouch, rear pose, and surprised front pose. ID 40 is the initial Spectrum facing pose. |
| 41–42 | `side_right_2`, `side_left_5` | Additional side-facing movement variants. |

## Spectrum data

Run `python3 tools/generate_sprites.py` to regenerate `toki_sprites_generated.asm`. Each source image becomes 32 bytes of mask data and 32 bytes of monochrome pixel data. The generator also emits IDs 43–45 by mirroring left-walk frames 01–03 for right-facing movement.

The current game code uses IDs 01–12, 25–26, 30–37, and 40, plus generated IDs 43–45. The remaining converted frames are available but not yet used by the game loop.

## Extraction scope

The repository now includes the 1 MiB Game Boy Color ROM, a BGB save state, a level tile viewer capture, and a gameplay screenshot/video. The 42 numbered PNGs cover Toki’s player animation; they do not include the flowers, eggs, or terrain objects visible in the level.

The existing generator converts those pre-cropped PNGs to Spectrum data. It does not yet extract graphics from the ROM. The level captures help identify the flowers, eggs, and terrain objects, but those assets still need their own extraction and conversion pass.

A frame-by-frame review found that IDs 04–06 are turning frames, not walking frames. The original walk tables incorrectly used them and their generated mirrors. This branch changes walking to cycle IDs 01–03, adds IDs 04–06 to both directions of the full turn sequence, and emits only the three valid mirrored walk frames.
