; Toki Tori - Level 1 terrain type map (32x32)
; Each map character is one 8x8 tile:
; 0=black forest, 1=water, 2=stone, 4=grass, 5=ladder, 6=logs.
; E/F/G/H=egg quadrants, B=flower, R=rail, T/X=tree trunk/hole.
; Flowers are foreground sprites: drawn AFTER Toki so they can cover him.
; Toki sprite shape is extracted from the original BGB save state.
; BESS metadata locates VRAM at the exact offset; OAM entries 5-8 form
; the four overlapping 8x16 objects that compose the left-facing standing frame.
; The mask below is the true composite silhouette, not a hand-drawn substitute.

        DEVICE ZXSPECTRUM48
        ORG $8000

; Walking speed: each 1-pixel step takes WALK_DELAY+1 TV frames.
; 4 = original speed, 3 = a notch faster, 2 = fast.
WALK_DELAY  EQU 3

Start:
        di
        ld sp,IM2_HANDLER
        call InitIM2
        xor a
        ld (ScrollRow),a
        ld hl,$4000
        ld de,$4001
        ld bc,6143
        ld (hl),a
        ldir                    ; clear pixel bitmap
        call DrawMap
        call CaptureBitmap      ; clean background, before Toki is drawn
        call Redraw

MainLoop:
        ei
        halt
        di

        ; Q = scroll up (decrease map row)
        ld bc,$FBFE             ; keyboard row QWERT
        in a,(c)
        bit 0,a
        jr nz,CheckA
        call WaitRelease
        ld a,(ScrollRow)
        or a
        jr z,MainLoop
        dec a
        ld (ScrollRow),a
        call DrawMap
        call Redraw
        jr MainLoop

CheckA:
        ; A = scroll down (increase map row)
        ld bc,$FDFE             ; keyboard row ASDFG
        in a,(c)
        bit 0,a
        jr nz,CheckJump
        call WaitRelease
        ld a,(ScrollRow)
        cp 8
        jr nc,MainLoop
        inc a
        ld (ScrollRow),a
        call DrawMap
        call Redraw
        jr MainLoop

CheckJump:
        ; M = jump. P/O must be held with M for a directional jump.
        ld bc,$7FFE
        in a,(c)
        bit 2,a
        jp nz,CheckP

        ld bc,$DFFE
        in a,(c)
        bit 0,a
        jr z,.JumpRight
        bit 1,a
        jr z,.JumpLeft
        call JumpStanding
        jp MainLoop
.JumpRight:
        ld a,1
        ld (TokiFacing),a
        call JumpRight
        jp MainLoop
.JumpLeft:
        xor a
        ld (TokiFacing),a
        call JumpLeft
        jp MainLoop

CheckP:
        ; P/O repeat for as long as the key is held
        ld bc,$DFFE
        in a,(c)
        bit 0,a
        jr nz,CheckO
        ld a,(TokiFacing)
        or a
        jr z,.TurnRight
        cp 2
        jr z,.FaceRight
        call WalkRight
        jp MainLoop
.TurnRight:
        call TurnLeftToRight
        jp MainLoop
.FaceRight:
        ld a,1
        ld (TokiFacing),a
        ld a,25
        call SetSprite
        call WaitFacing        ; so that a short tap only turns him
        jp MainLoop

CheckO:
        ld bc,$DFFE
        in a,(c)
        bit 1,a
        jp nz,MainLoop
        ld a,(TokiFacing)
        cp 1
        jr z,.TurnLeft
        cp 2
        jr z,.FaceLeft
        call WalkLeft
        jp MainLoop
.TurnLeft:
        call TurnRightToLeft
        jp MainLoop
.FaceLeft:
        xor a
        ld (TokiFacing),a
        ld a,26
        call SetSprite
        call WaitFacing        ; so that a short tap only turns him
        jp MainLoop

SetSprite:
        ld (TokiSpriteId),a
        ld a,(TokiByteX)
        ld (OldTokiByteX),a
        call ReplaceToki
        ret

; Check the tile beneath Toki after a horizontal step. Earth, grass and logs
; support him; water, ladders and background do not.
CheckFall:
.CheckSupport:
        ; Determine the map row immediately below Toki's feet.
        ld a,(TokiY)
        add a,16
        srl a
        srl a
        srl a
        ld b,a
        ld a,(ScrollRow)
        add a,b
        cp 32
        jr nc,.StartFall
        ld (FallMapRow),a

        ; Left foot tile = floor(TokiX / 8).
        ld a,(TokiX)
        srl a
        srl a
        srl a
        ld (FallCol1),a
        ; Right foot tile = floor((TokiX + 15) / 8).
        ld a,(TokiX)
        add a,15
        srl a
        srl a
        srl a
        ld (FallCol2),a

        ; Either foot on solid terrain is enough to keep Toki up.
        ld a,(FallCol1)
        call CheckSupportTile
        jr c,.Supported
        ld a,(FallCol2)
        call CheckSupportTile
        jr c,.Supported

.StartFall:
        ld a,(FallActive)
        or a
        jr nz,.FallStep
        ld a,(TokiY)
        cp 176
        ret nc
        ld a,1
        ld (FallActive),a
        xor a
        ld (FallFrame),a
.FallStep:
        call WaitWalkFrame
        ld a,(TokiY)
        inc a                       ; fall exactly one pixel per frame
        cp 176
        jr c,.StoreFallY
        ld a,176
.StoreFallY:
        ld (TokiY),a
        ld a,(FallFrame)
        add a,30
        ld (TokiSpriteId),a
        call ReplaceToki
        ld a,(FallFrame)
        inc a
        and 7
        ld (FallFrame),a
        ld a,(TokiY)
        cp 176
        jr nc,.ForceLand
        jp .CheckSupport

.Supported:
        ld a,(FallActive)
        or a
        ret z
        call SnapToSupportRow
.ForceLand:
        xor a
        ld (FallActive),a
        ld a,(TokiFacing)
        or a
        jr z,.LandLeft
        ld a,25
        jr .Land
.LandLeft:
        ld a,26
.Land:
        jp SetSprite

; Input A = map column. Carry means solid support (earth, grass, log).
; Water, ladders and background are non-solid.
CheckSupportTile:
        cp 32
        jr nc,.NoSupport
        ld c,a
        ; Waterfall lip: row 12, columns 10-15 (zero-based row 11, cols 9-14).
        ld a,(FallMapRow)
        cp 11
        jr nz,.CheckMapTile
        ld a,c
        cp 9
        jr c,.CheckMapTile
        cp 15
        jr nc,.CheckMapTile
        jr .Solid
.CheckMapTile:
        ld a,(FallMapRow)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld b,0
        add hl,bc
        ld de,Map
        add hl,de
        ld a,(hl)
        cp '2'
        jr z,.Solid
        cp '4'
        jr z,.Solid
        cp '6'
        jr z,.Solid
.NoSupport:
        or a
        ret
.Solid:
        scf
        ret


; Input A = proposed leading-edge pixel X. Carry if the tile at Toki's
; vertical centre is solid, preventing horizontal movement into walls/steps.
CheckSideTile:
        srl a
        srl a
        srl a
        cp 32
        jr nc,.SideClear
        ld c,a
        ld a,(TokiY)
        add a,8
        srl a
        srl a
        srl a
        ld b,a
        ld a,(ScrollRow)
        add a,b
        cp 32
        jr nc,.SideClear
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld b,0
        add hl,bc
        ld de,Map
        add hl,de
        ld a,(hl)
        cp '2'
        jr z,.SideBlocked
        cp '4'
        jr z,.SideBlocked
        cp '6'
        jr z,.SideBlocked
.SideClear:
        or a
        ret
.SideBlocked:
        scf
        ret

; ---------------------------------------------------------------------------
; Jumping. The four-pixel hop is deliberately separate from walking/falling.
; M alone: vertical hop. M+P / M+O: hop while moving in that direction.
; ---------------------------------------------------------------------------
; Carry if the tile immediately above either top corner is solid.
; Unlike CheckSupportTile, this deliberately does not apply the waterfall lip.
CheckCeiling:
        ld a,(TokiY)
        dec a
        srl a
        srl a
        srl a
        ld b,a
        ld a,(ScrollRow)
        add a,b
        cp 32
        ret nc
        ld (FallMapRow),a
        ld a,(TokiX)
        srl a
        srl a
        srl a
        call CheckCeilingColumn
        ret c
        ld a,(TokiX)
        add a,15
        srl a
        srl a
        srl a
        call CheckCeilingColumn
        ret
CheckCeilingColumn:
        cp 32
        jr nc,.CeilingClear
        ld c,a
        ld a,(FallMapRow)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld b,0
        add hl,bc
        ld de,Map
        add hl,de
        ld a,(hl)
        cp '2'
        jr z,.CeilingBlocked
        cp '4'
        jr z,.CeilingBlocked
        cp '6'
        jr z,.CeilingBlocked
.CeilingClear:
        or a
        ret
.CeilingBlocked:
        scf
        ret

JumpStanding:
        ld a,(TokiY)
        ld (JumpStartY),a
        ld a,8
        ld (JumpSteps),a
.Up:
        ; Stop the ascent if either top corner would enter solid terrain.
        call CheckCeiling
        jr c,.StartDown
        call WaitWalkFrame
        ld a,(TokiY)
        dec a
        ld (TokiY),a
        call JumpPose
        ld a,(JumpSteps)
        dec a
        ld (JumpSteps),a
        jr nz,.Up
.StartDown:
        ld a,(TokiY)
        ld b,a
        ld a,(JumpStartY)
        sub b
        ld (JumpSteps),a
        ld a,(JumpSteps)
        or a
        jr z,.StandingDone
.Down:
        call WaitWalkFrame
        ld a,(TokiY)
        inc a
        ld (TokiY),a
        call JumpPose
        ld a,(JumpSteps)
        dec a
        ld (JumpSteps),a
        jr nz,.Down
.StandingDone:
        ld a,(TokiFacing)
        cp 2
        jr z,.FrontIdle
        or a
        jr z,.LeftIdle
        ld a,25
        jp SetSprite
.FrontIdle:
        ld a,40
        jp SetSprite
.LeftIdle:
        ld a,26
        jp SetSprite

JumpRight:
        xor a
        ld (TokiWalkFrame),a
        ld a,(TokiY)
        ld (JumpStartY),a
        ; Rise four pixels before crossing the platform edge.
        ld a,4
        ld (JumpSteps),a
.Up:
        call WaitWalkFrame
        ld a,(TokiY)
        dec a
        ld (TokiY),a
        call JumpPose
        ld a,(JumpSteps)
        dec a
        ld (JumpSteps),a
        jr nz,.Up
        ; Move eight pixels right, checking the raised leading edge each time.
        ld a,8
        ld (JumpSteps),a
.Move:
        ld a,(TokiX)
        add a,16
        call CheckSideTile
        jr c,.Blocked
        call WaitWalkFrame
        ld a,(TokiX)
        inc a
        ld (TokiX),a
        ld a,(TokiWalkFrame)
        ld e,a
        ld d,0
        ld hl,WalkRightFrames
        add hl,de
        ld a,(hl)
        ld (TokiSpriteId),a
        ld a,(TokiWalkFrame)
        inc a
        ld (TokiWalkFrame),a
        call ReplaceToki
        ld a,(JumpSteps)
        dec a
        ld (JumpSteps),a
        jr nz,.Move
        jp JumpFinish

.Blocked:
        jp JumpFinish

JumpLeft:
        xor a
        ld (TokiWalkFrame),a
        ld a,(TokiY)
        ld (JumpStartY),a
        ld a,4
        ld (JumpSteps),a
.Up:
        call WaitWalkFrame
        ld a,(TokiY)
        dec a
        ld (TokiY),a
        call JumpPose
        ld a,(JumpSteps)
        dec a
        ld (JumpSteps),a
        jr nz,.Up
        ld a,8
        ld (JumpSteps),a
.Move:
        ld a,(TokiX)
        dec a
        call CheckSideTile
        jr c,.Blocked
        call WaitWalkFrame
        ld a,(TokiX)
        dec a
        ld (TokiX),a
        ld a,(TokiWalkFrame)
        ld e,a
        ld d,0
        ld hl,WalkLeftFrames
        add hl,de
        ld a,(hl)
        ld (TokiSpriteId),a
        ld a,(TokiWalkFrame)
        inc a
        ld (TokiWalkFrame),a
        call ReplaceToki
        ld a,(JumpSteps)
        dec a
        ld (JumpSteps),a
        jr nz,.Move
        jp JumpFinish

.Blocked:
        jp JumpFinish

; At the raised destination, keep the raised position if solid ground is
; directly beneath Toki. Otherwise return to the original platform level.
JumpFinish:
        call JumpHasSupport
        jr c,.LandedHigh
        ld a,4
        ld (JumpSteps),a
.ReturnDown:
        call WaitWalkFrame
        ld a,(TokiY)
        inc a
        ld (TokiY),a
        call JumpPose
        ld a,(JumpSteps)
        dec a
        ld (JumpSteps),a
        jr nz,.ReturnDown
        ret
.LandedHigh:
        call SnapToSupportRow
        ld a,(TokiFacing)
        or a
        jr z,.LandLeft
        ld a,25
        jp SetSprite
.LandLeft:
        ld a,26
        jp SetSprite

; Place Toki flush on the top of the supporting tile row.
; FallMapRow is set by CheckFall or JumpHasSupport.
SnapToSupportRow:
        ld a,(FallMapRow)
        add a,a
        add a,a
        add a,a
        sub 16
        ld (TokiY),a
        ret

; Carry if either foot is supported at the current (raised) Y coordinate.
JumpHasSupport:
        ld a,(TokiY)
        add a,16
        srl a
        srl a
        srl a
        ld b,a
        ld a,(ScrollRow)
        add a,b
        cp 32
        jr nc,.No
        ld (FallMapRow),a
        ld a,(TokiX)
        srl a
        srl a
        srl a
        call CheckSupportTile
        ret c
        ld a,(TokiX)
        add a,15
        srl a
        srl a
        srl a
        call CheckSupportTile
        ret
.No:
        or a
        ret

JumpPose:
        ld a,(TokiFacing)
        cp 2
        jr z,.Front
        or a
        jr z,.Left
        ld a,25
        jr .Show
.Front:
        ld a,40
        jr .Show
.Left:
        ld a,26
.Show:
        ld (TokiSpriteId),a
        jp ReplaceToki

WalkRight:
        ld a,(TokiX)
        cp 224
        ret nc
        ld a,1
        ld (TokiFacing),a
        xor a
        ld (TokiWalkFrame),a
        ld a,8
        ld (TokiSteps),a
.WalkPixel:
        ; Check the tile at the leading edge before moving one pixel.
        ld a,(TokiX)
        add a,16
        call CheckSideTile
        jr c,.Blocked
        call WaitWalkFrame
        ld a,(TokiByteX)
        ld (OldTokiByteX),a
        ld a,(TokiX)
        inc a
        ld (TokiX),a

        ; Cycle the three side-walk poses and finish on the facing idle frame.
        ld a,(TokiWalkFrame)
        ld e,a
        ld d,0
        ld hl,WalkRightFrames
        add hl,de
        ld a,(hl)
        ld (TokiSpriteId),a
        ld a,(TokiWalkFrame)
        inc a
        ld (TokiWalkFrame),a

        call ReplaceToki
        ld a,(TokiSteps)
        dec a
        ld (TokiSteps),a
        jr nz,.WalkPixel
        call CheckFall
        ret
.Blocked:
        ld a,25
        jp SetSprite

WalkLeft:
        ld a,(TokiX)
        cp 8
        ret c                       ; already covers ≤ 7
        xor a
        ld (TokiFacing),a
        ld (TokiWalkFrame),a
        ld a,8
        ld (TokiSteps),a
.WalkPixel:
        ; Check the tile at the leading edge before moving one pixel.
        ld a,(TokiX)
        dec a
        call CheckSideTile
        jr c,.Blocked
        call WaitWalkFrame
        ld a,(TokiByteX)
        ld (OldTokiByteX),a
        ld a,(TokiX)
        dec a
        ld (TokiX),a

        ; Mirroring is only used for right-facing walk frames.
        ld a,(TokiWalkFrame)
        ld e,a
        ld d,0
        ld hl,WalkLeftFrames
        add hl,de
        ld a,(hl)
        ld (TokiSpriteId),a
        ld a,(TokiWalkFrame)
        inc a
        ld (TokiWalkFrame),a

        call ReplaceToki
        ld a,(TokiSteps)
        dec a
        ld (TokiSteps),a
        jr nz,.WalkPixel
        call CheckFall
        ret
.Blocked:
        ld a,26
        jp SetSprite

WalkRightFrames:
        ; Mirror the left walk cadence: three extracted poses across seven
        ; one-pixel steps, then settle on the right-facing idle pose.
        db 43,44,45,44,43,44,45,25
WalkLeftFrames:
        ; Use the three extracted walk poses across seven one-pixel steps,
        ; then settle on the extracted left-facing idle pose.
        db 1,2,3,2,1,2,3,26

SetIdleRight:
        ld a,25
        jp SetSprite
SetIdleLeft:
        ld a,26
        jp SetSprite

TurnRightToLeft:
        xor a
        ld (TokiFacing),a
        ld a,12
        call ShowTurnFrame
        ld a,11
        call ShowTurnFrame
        ld a,10
        call ShowTurnFrame
        ld a,9
        call ShowTurnFrame
        ld a,8
        call ShowTurnFrame
        ld a,7
        call ShowTurnFrame
        ld a,6
        call ShowTurnFrame
        ld a,5
        call ShowTurnFrame
        ld a,4
        call ShowTurnFrame
        ld a,26
        jp SetSprite

TurnLeftToRight:
        ld a,1
        ld (TokiFacing),a
        ld a,4
        call ShowTurnFrame
        ld a,5
        call ShowTurnFrame
        ld a,6
        call ShowTurnFrame
        ld a,7
        call ShowTurnFrame
        ld a,8
        call ShowTurnFrame
        ld a,9
        call ShowTurnFrame
        ld a,10
        call ShowTurnFrame
        ld a,11
        call ShowTurnFrame
        ld a,12
        call ShowTurnFrame
        ld a,25
        jp SetSprite

ShowTurnFrame:
        push af
        call WaitAnimationFrame
        pop af
        jp SetSprite

; The renderer adds one more HALT, so these counts are one lower than before.
WaitAnimationFrame:
        ld b,2
.Wait:
        ei
        halt
        di
        djnz .Wait
        ret

; Pause after turning from the front view, before walking starts.
WaitFacing:
        ld b,12
.FacingWait:
        ei
        halt
        di
        djnz .FacingWait
        ret

; Walking frames are held slightly longer than turning frames.
WaitWalkFrame:
        ld b,WALK_DELAY
.WalkWait:
        ei
        halt
        di
        djnz .WalkWait
        ret

WaitRelease:
.Wait:
        ld bc,$FBFE
        in a,(c)
        bit 0,a
        jr z,.Wait
        ld bc,$FDFE
        in a,(c)
        bit 0,a
        jr z,.Wait
        ret

DrawMap:
        ; HL = Map + ScrollRow*32; IY = matching extracted tile-pattern row.
        ld a,(ScrollRow)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld de,Map
        add hl,de
        push hl
        ld a,(ScrollRow)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld de,LevelTilePatternMap
        add hl,de
        push hl
        pop iy
        pop hl
        ld de,$5800
        xor a
        ld (DrawRow),a
        ld b,24
.Row:
        push bc
        xor a
        ld (DrawCol),a
        ld b,32
.Col:
        ; Preserve the extracted tile pattern, except in forest background.
        ; Pattern 0 is all black, so foliage disappears on Spectrum.
        push hl
        push de
        ld a,(iy+0)
        inc iy
        ld c,a
        ld a,(hl)
        cp '0'
        ld a,c
        jr nz,.UseTilePattern
        xor a
.UseTilePattern:
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        ld de,LevelTilePatterns
        add hl,de
        call DrawTileBitmap
        pop de
        pop hl

        ; Keep the existing collision map's terrain classes for Spectrum colours.
        ld a,(hl)
        inc hl
        cp '6'
        jr z,.LogColour
        cp '5'
        jr z,.LadderColour
        cp '1'
        jr z,.WaterColour
        cp '2'
        jr z,.RockColour
        cp '4'
        jr z,.GrassColour
        ld a,$04                  ; dark foliage: black with green detail
        jr .StoreColour
.WaterColour:
        ; Highlight the walkable waterfall lip in the visible start viewport.
        ld a,(DrawRow)
        cp 10
        jr nz,.NormalWater
        ld a,(DrawCol)
        cp 9
        jr c,.NormalWater
        cp 15
        jr nc,.NormalWater
        ld a,$4D                  ; BRIGHT BLUE PAPER + CYAN INK
        jr .StoreColour
.NormalWater:
        ld a,$0D                  ; BLUE PAPER + CYAN INK
        jr .StoreColour
.RockColour:
        ld a,$10                  ; RED PAPER + BLACK INK
        jr .StoreColour
.GrassColour:
        ld a,$26                  ; GREEN PAPER + YELLOW INK
        jr .StoreColour
.LadderColour:
        ld a,$1F                  ; MAGENTA PAPER + WHITE INK
        jr .StoreColour
.LogColour:
        ld a,$56                  ; BRIGHT RED PAPER + YELLOW INK
.StoreColour:
        ld (de),a
        inc de
        ld a,(DrawCol)
        inc a
        ld (DrawCol),a
        djnz .Col
        pop bc
        ld a,(DrawRow)
        inc a
        ld (DrawRow),a
        djnz .Row
        ret

DrawMap:
        ; HL = Map + ScrollRow*32; IY = matching extracted tile-pattern row.
        ld a,(ScrollRow)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld de,Map
        add hl,de
        push hl
        ld a,(ScrollRow)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld de,LevelTilePatternMap
        add hl,de
        push hl
        pop iy
        pop hl
        ld de,$5800
        xor a
        ld (DrawRow),a
        ld b,24
.Row:
        push bc
        xor a
        ld (DrawCol),a
        ld b,32
.Col:
        push hl
        push de
        ld a,(iy+0)
        inc iy
        ld (TilePatternIndex),a
        ld a,(hl)
        ld (TileMapType),a
        call DrawMapTile
        pop de
        pop hl
        call GetMapTileAttribute
        ld (de),a
        inc de
        inc hl
        ld a,(DrawCol)
        inc a
        ld (DrawCol),a
        djnz .Col
        pop bc
        ld a,(DrawRow)
        inc a
        ld (DrawRow),a
        djnz .Row
        ret

; Draw the Spectrum version of the tile selected by TileMapType.
DrawMapTile:
        ld a,(TileMapType)
        cp '0'
        jp z,.Blank
        cp '2'
        jp z,.Stone
        cp '4'
        jp z,.Grass
        cp '6'
        jp z,.Log
        cp 'E'
        jp z,.EggTopLeft
        cp 'F'
        jp z,.EggTopRight
        cp 'G'
        jp z,.EggBottomLeft
        cp 'H'
        jp z,.EggBottomRight
        cp 'B'
        jp z,.Flower
        cp 'R'
        jp z,.Rail
        cp 'T'
        jp z,.Trunk
        cp 'X'
        jp z,.TrunkHole

        ; Water, ladders and other map details keep their extracted 1bpp tile.
        ld a,(TilePatternIndex)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        ld de,LevelTilePatterns
        add hl,de
        jp DrawTileBitmap

.Blank:
        ld hl,BlankMapTile
        jp DrawTileBitmap
.Stone:
        ; Interleave four 8x8 corner patterns into 16x16 stone blocks.
        ld a,(ScrollRow)
        ld e,a
        ld a,(DrawRow)
        add a,e
        and 1
        add a,a
        ld e,a
        ld a,(DrawCol)
        and 1
        or e
        add a,a
        add a,a
        add a,a
        ld l,a
        ld h,0
        ld de,StoneMapTiles
        add hl,de
        jp DrawTileBitmap
.Grass:
        ld hl,GrassMapTile
        jp DrawTileBitmap
.Log:
        ld hl,LogMapTile
        jp DrawTileBitmap
.EggTopLeft:
        ld hl,EggTopLeftTile
        jp DrawTileBitmap
.EggTopRight:
        ld hl,EggTopRightTile
        jp DrawTileBitmap
.EggBottomLeft:
        ld hl,EggBottomLeftTile
        jp DrawTileBitmap
.EggBottomRight:
        ld hl,EggBottomRightTile
        jp DrawTileBitmap
.Flower:
        ld hl,FlowerMapTile
        jp DrawTileBitmap
.Rail:
        ld hl,RailMapTile
        jp DrawTileBitmap
.Trunk:
        ld hl,TrunkMapTile
        jp DrawTileBitmap
.TrunkHole:
        ld hl,TrunkHoleMapTile
        jp DrawTileBitmap

GetMapTileAttribute:
        ld a,(TileMapType)
        cp '0'
        jr z,.Black
        cp '2'
        jr z,.Stone
        cp '4'
        jr z,.Grass
        cp '6'
        jr z,.Log
        cp 'E'
        jr z,.EggWhite
        cp 'F'
        jr z,.EggWhite
        cp 'G'
        jr z,.EggYellow
        cp 'H'
        jr z,.EggYellow
        cp 'B'
        jr z,.Flower
        cp 'R'
        jr z,.Rail
        cp 'T'
        jr z,.Trunk
        cp 'X'
        jr z,.Trunk
        cp '1'
        jr z,.Water
        cp '5'
        jr z,.Ladder
.Black:
        ld a,$00                  ; BLACK INK + BLACK PAPER
        ret
.Stone:
        ld a,$10                  ; BLACK INK + RED PAPER
        ret
.Grass:
        ld a,$20                  ; BLACK INK + GREEN PAPER
        ret
.Log:
        ld a,$16                  ; YELLOW INK + RED PAPER
        ret
.EggWhite:
        ld a,$07                  ; WHITE INK + BLACK PAPER
        ret
.EggYellow:
        ld a,$06                  ; YELLOW INK + BLACK PAPER
        ret
.Flower:
        ld a,$27                  ; BRIGHT WHITE INK + GREEN PAPER
        ret
.Rail:
        ld a,$06                  ; YELLOW INK + BLACK PAPER
        ret
.Trunk:
        ld a,$16                  ; YELLOW INK + RED PAPER
        ret
.Ladder:
        ld a,$1F                  ; MAGENTA PAPER + WHITE INK
        ret
.Water:
        ; Keep the highlighted waterfall lip from the current layout.
        ld a,(DrawRow)
        cp 10
        jr nz,.NormalWater
        ld a,(DrawCol)
        cp 9
        jr c,.NormalWater
        cp 15
        jr nc,.NormalWater
        ld a,$4D                  ; BRIGHT BLUE PAPER + CYAN INK
        ret
.NormalWater:
        ld a,$0D                  ; BLUE PAPER + CYAN INK
        ret

; HL points to one 8-byte monochrome tile; draw at DrawRow/DrawCol.
DrawTileBitmap:
        push bc
        ld a,(DrawRow)
        and 7
        add a,a
        add a,a
        add a,a
        add a,a
        add a,a
        ld e,a
        ld a,(DrawCol)
        or e
        ld e,a
        ld a,(DrawRow)
        and $18
        add a,$40
        ld d,a
        ld b,8
.BitmapRow:
        ld a,(hl)
        ld (de),a
        inc hl
        inc d
        djnz .BitmapRow
        pop bc
        ret

; Repaint marked foreground tiles after Toki so flowers and rails cover him.
DrawForegroundTiles:
        ; IX = layer mask, IY = extracted tile indices, HL = collision/object map.
        ld a,(ScrollRow)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld de,LayerMap
        add hl,de
        push hl
        pop ix

        ld a,(ScrollRow)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld de,LevelTilePatternMap
        add hl,de
        push hl
        pop iy

        ld a,(ScrollRow)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld de,Map
        add hl,de

        xor a
        ld (DrawRow),a
        ld b,24
.FgRow:
        push bc
        xor a
        ld (DrawCol),a
        ld b,32
.FgCol:
        ld a,(iy+0)
        inc iy
        ld (TilePatternIndex),a
        ld a,(hl)
        inc hl
        ld (TileMapType),a
        ld a,(ix+0)
        inc ix
        cp '1'
        jr nz,.Next

        push hl
        ld a,(TileMapType)
        cp 'E'
        jr z,.CustomForeground
        cp 'F'
        jr z,.CustomForeground
        cp 'G'
        jr z,.CustomForeground
        cp 'H'
        jr z,.CustomForeground
        cp 'B'
        jr z,.CustomForeground
        cp 'R'
        jr z,.CustomForeground
        cp 'T'
        jr z,.CustomForeground
        cp 'X'
        jr z,.CustomForeground

        call RestoreForegroundAttribute
        ld a,(TilePatternIndex)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        ld de,LevelTilePatterns
        add hl,de
        call DrawTileBitmap
        pop hl
        jr .Next

.CustomForeground:
        call SetForegroundMapAttribute
        call DrawMapTile
        pop hl
.Next:
        ld a,(DrawCol)
        inc a
        ld (DrawCol),a
        djnz .FgCol
        pop bc
        ld a,(DrawRow)
        inc a
        ld (DrawRow),a
        djnz .FgRow
        ret

SetForegroundMapAttribute:
        call GetMapTileAttribute
        ld c,a
        ld a,(DrawRow)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld a,(DrawCol)
        ld e,a
        ld d,0
        add hl,de
        ld de,$5800
        add hl,de
        ld (hl),c
        ret

RestoreForegroundAttribute:
        ld a,(DrawRow)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld a,(DrawCol)
        ld e,a
        ld d,0
        add hl,de
        ld de,CleanAttr
        add hl,de
        ld a,(hl)
        push af
        ld a,(DrawRow)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld a,(DrawCol)
        ld e,a
        ld d,0
        add hl,de
        ld de,$5800
        add hl,de
        ex de,hl
        pop af
        ld (de),a
        ret

; ---------------------------------------------------------------------------
; Flicker-free Toki renderer (16x16, horizontal + 8-pixel vertical movement)
; Compose each frame from a saved clean bitmap/attribute screen, then blit it.
; TokiY is kept 8-pixel aligned so the sprite occupies exactly two attr rows.
; ---------------------------------------------------------------------------
IM2_TABLE   EQU $FE00           ; 257 bytes, $FE00-$FF00
IM2_HANDLER EQU $FDFD           ; EI : RETI
ROW6_ATTR   EQU $58C0           ; attributes under Toki (char rows 6 and 7)

; Call once, with interrupts disabled. The CALLER must set SP first.
; Replaces the ROM interrupt, which writes through IY and costs time.
InitIM2:
        ld hl,IM2_TABLE
        ld de,IM2_TABLE+1
        ld bc,256
        ld (hl),high IM2_HANDLER
        ldir
        ld hl,IM2_HANDLER
        ld (hl),$FB             ; EI
        inc hl
        ld (hl),$ED             ; RETI
        inc hl
        ld (hl),$4D
        ld a,high IM2_TABLE
        ld i,a
        im 2
        ret

; Save the complete clean Spectrum bitmap and attribute area.
; This lets Toki move vertically without ever erasing the visible frame.
CaptureBitmap:
        ld hl,$4000
        ld de,CleanBits
        ld bc,6144
        ldir
        ret

; Call after every DrawMap: remember the clean colours, then draw Toki.
Redraw:
        ld hl,$5800
        ld de,CleanAttr
        ld bc,768
        ldir
        ; fall through

; Same name as before, so SetSprite and the walk loops need no changes.
ReplaceToki:
        call PrepareFrame
        ei
        halt
        di
        call BlitFrame
        call DrawForegroundTiles
        ld a,(TokiByteX)
        ld (OldTokiByteX),a
        ld a,(TokiY)
        ld (OldTokiY),a
        ret

PrepareFrame:
        ld a,(TokiX)
        ld c,a
        and 7
        ld (TokiPhase),a
        ld a,c
        rrca
        rrca
        rrca
        and 31
        ld (TokiByteX),a
        ; window = leftmost of old and new column
        ld c,a
        ld a,(OldTokiByteX)
        cp c
        jr c,.HaveWin
        ld a,c
.HaveWin:
        ld (WinX),a
        ld b,a
        ld a,c
        sub b
        ld (WinOffset),a        ; 0 or 1

        ; --- background bitmap -> OutBits (16 physical scanlines x 4 bytes)
        xor a
        ld (TokiLine),a
        ld de,OutBits
        ld b,16
.CopyLine:
        push bc
        call GetCleanLine
        ld bc,4
        ldir
        pop bc
        ld a,(TokiLine)
        inc a
        ld (TokiLine),a
        djnz .CopyLine

        ; --- background attributes -> OutAttr (up to three character rows)
        ld a,(TokiY)
        srl a
        srl a
        srl a
        and 31
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl             ; row * 32
        ld a,(WinX)
        ld e,a
        ld d,0
        add hl,de
        ld de,CleanAttr
        add hl,de
        ld de,OutAttr
        ld b,3
.AttrCopyRow:
        push bc
        ld bc,4
        ldir
        ld bc,28
        add hl,bc
        pop bc
        djnz .AttrCopyRow

        ; A non-aligned Y spans three attribute rows; aligned Y spans two.
        ld a,(TokiY)
        and 7
        ld a,2
        jr z,.HaveAttrRows
        inc a
.HaveAttrRows:
        ld (AttrRows),a
        ld a,(TokiPhase)
        or a
        ld a,2
        jr z,.HaveAttrCols
        inc a
.HaveAttrCols:
        ld (AttrCols),a

        ; Paint the cells occupied by Toki in the compact 4-byte row buffer.
        ld a,(WinOffset)
        ld e,a
        ld d,0
        ld hl,OutAttr
        add hl,de
        ld a,(AttrRows)
        ld b,a
.PaintAttrRow:
        push bc
        ld a,(AttrCols)
        ld c,a
.PaintAttrCol:
        ld (hl),$47
        inc hl
        dec c
        jr nz,.PaintAttrCol
        ; Use AttrCols to reach the next 4-byte row.
        ld a,(AttrCols)
        ld e,a
        ld a,4
        sub e
        ld e,a
        ld d,0
        add hl,de
        pop bc
        djnz .PaintAttrRow
        ; --- apply mask, then pixels
        ld hl,SpriteMaskPointers
        call GetSpritePtr
        call ApplyMask
        ld hl,SpritePixelPointers
        call GetSpritePtr
        jp ApplyPixels

; HL = pointer table -> IX = data for the current sprite
GetSpritePtr:
        ld a,(TokiSpriteId)
        dec a
        add a,a
        ld e,a
        ld d,0
        add hl,de
        ld e,(hl)
        inc hl
        ld d,(hl)
        push de
        pop ix
        ret

OutStart:                       ; DE = first output byte
        ld a,(WinOffset)
        ld e,a
        ld d,0
        ld hl,OutBits
        add hl,de
        ex de,hl
        ret

ApplyMask:
        call OutStart
        ld b,16
.Row:
        push bc
        ld h,(ix+0)
        ld l,(ix+1)
        inc ix
        inc ix
        ld c,$FF
        ld a,(TokiPhase)
        or a
        jr z,.Ready
        ld b,a
        ld a,c
.Shift:
        scf                     ; shift 1s in: keep the background
        rr h
        rr l
        rra
        djnz .Shift
        ld c,a
.Ready:
        ld a,(de)
        and h
        ld (de),a
        inc de
        ld a,(de)
        and l
        ld (de),a
        inc de
        ld a,(de)
        and c
        ld (de),a
        inc de
        inc de                  ; next line (4 bytes per line)
        pop bc
        djnz .Row
        ret

ApplyPixels:
        call OutStart
        ld b,16
.Row:
        push bc
        ld h,(ix+0)
        ld l,(ix+1)
        inc ix
        inc ix
        ld c,0
        ld a,(TokiPhase)
        or a
        jr z,.Ready
        ld b,a
        xor a
.Shift:
        srl h
        rr l
        rra
        djnz .Shift
        ld c,a
.Ready:
        ld a,(de)
        or h
        ld (de),a
        inc de
        ld a,(de)
        or l
        ld (de),a
        inc de
        ld a,(de)
        or c
        ld (de),a
        inc de
        inc de
        pop bc
        djnz .Row
        ret

; Restore the old sprite footprint, then blit the newly composed frame.
; This is required when TokiY changes by a single pixel.
BlitFrame:
        ; Restore the old 16 bitmap scanlines from the clean background.
        ld a,(TokiY)
        push af
        ld a,(OldTokiY)
        ld (TokiY),a
        xor a
        ld (TokiLine),a
        ld b,16
.RestoreOldLine:
        push bc
        call GetCleanLine
        push hl
        ld bc,CleanBits
        or a
        sbc hl,bc
        ld bc,$4000
        add hl,bc
        pop de
        ex de,hl
        ld bc,4
        ldir
        pop bc
        ld a,(TokiLine)
        inc a
        ld (TokiLine),a
        djnz .RestoreOldLine
        pop af
        ld (TokiY),a

        ; Restore the old sprite's two or three attribute rows.
        ld a,(OldTokiY)
        and 7
        ld b,2
        jr z,.OldAttrRowsReady
        inc b
.OldAttrRowsReady:
        ld a,(OldTokiY)
        srl a
        srl a
        srl a
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld a,(WinX)
        ld e,a
        ld d,0
        add hl,de
        ld de,CleanAttr
        add hl,de
        push hl                 ; clean attribute source

        ld a,(OldTokiY)
        srl a
        srl a
        srl a
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld a,(WinX)
        ld e,a
        ld d,0
        add hl,de
        ld de,$5800
        add hl,de
        ex de,hl                ; screen attribute destination
        pop hl                  ; clean attribute source
.RestoreOldAttrRow:
        push bc
        ld bc,4
        ldir
        ld bc,28
        add hl,bc
        ex de,hl
        add hl,bc
        ex de,hl
        pop bc
        djnz .RestoreOldAttrRow

        ; Blit the newly composed attribute rows (two or three).
        ld a,(TokiY)
        srl a
        srl a
        srl a
        and 31
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld a,(WinX)
        ld e,a
        ld d,0
        add hl,de
        ld de,$5800
        add hl,de
        ex de,hl
        ld hl,OutAttr
        ld a,(AttrRows)
        ld b,a
.NewAttrRow:
        push bc
        ld bc,4
        ldir
        ld bc,28
        ex de,hl
        add hl,bc
        ex de,hl
        pop bc
        djnz .NewAttrRow

        ; Blit the new 16-line bitmap frame.
        xor a
        ld (TokiLine),a
        ld de,OutBits
        ld b,16
.Line:
        push bc
        push de
        call GetCleanLine
        ld bc,CleanBits
        or a
        sbc hl,bc
        ld bc,$4000
        add hl,bc
        pop de
        ex de,hl
        ld bc,4
        ldir
        ex de,hl               ; DE = next OutBits source position
        pop bc
        ld a,(TokiLine)
        inc a
        ld (TokiLine),a
        djnz .Line
        ret

; HL = CleanBits + bitmap offset for scanline TokiY+TokiLine,
;      horizontal byte WinX.  Correct Spectrum interleaving.
GetCleanLine:
        ld a,(TokiY)
        ld b,a
        ld a,(TokiLine)
        add a,b                 ; A = absolute pixel y (0-191)
        ld c,a                  ; save y

        ; H = (y & 7) | ((y & $C0) >> 3)
        and 7
        ld h,a
        ld a,c
        and $C0
        rrca
        rrca
        rrca                    ; (y & $C0) >> 3
        add a,h
        ld h,a

        ; L = ((y & $38) << 2) | WinX
        ld a,c
        and $38
        add a,a                 ; << 1
        add a,a                 ; << 2
        ld l,a
        ld a,(WinX)
        add a,l
        ld l,a

        ld bc,CleanBits
        add hl,bc
        ret

WinX:       db 0
WinOffset:  db 0
TokiLine:   db 0
OutAttr:    defs 12,0
AttrRows:   db 0
AttrCols:   db 0
OutBits:    defs 64,0
CleanAttr:  defs 768,0
CleanBits:  defs 6144,0

; 32x32 tiles, one character per tile.
Map:    db '22222222222222222222222222222222'
        db '22222222222222222222222222220002'
        db '22222222222222222222222222000002'
        db '2222222000000000000000000000B002'
        db '22220000000000000000000000004442'
        db '20000000000000000000000000002222'
        db '20000000000000000554444000000022'
        db '2000BBB0RRR000000552222440000002'
        db '244444444660000EF552222224400002'
        db '222222222000000GH552222222200002'
        db '22222222211111144442222222200002'
        db '20022222211111122222222222200002'
        db '20000022211111122222222220000002'
        db '200000000111111222222000000EFB02'
        db '200000000111111000000000000GHBB2'
        db '2000EF000111111EF0000B0000044442'
        db '2B00GH000111111GH0000B0044422222'
        db '2B000044411111144444444422222222'
        db '24004422211111122222222222222222'
        db '22002222211111122222222222222222'
        db '22000022211111122222222222000002'
        db '220000022111111EF0000000B00EF002'
        db '220000022111111GH0000000B00GH002'
        db '22000000011111144466666444455442'
        db '22440000011111122200000222255222'
        db '2222EF00011111100000000000055002'
        db '2222GH0001111110000TTTTTT0055002'
        db '2222440B01111110000TTTXTTEF55062'
        db '2222220B01111110044444440GH55662'
        db '22222244411111144222222244444442'
        db '22222222211111122222222222222222'
        db '22222222211111122222222222222222'
MapEnd:

; Per-cell layer mask, aligned with Map (32x32).
; 0 = static background; 1 = foreground object to be drawn as a sprite later.
LayerMap:
        db '00000000000000000000000000000000'
        db '00000000000000000000000000000000'
        db '00000000000000000000000000000000'
        db '00000000000000000000000000001000'
        db '00000000000000000000000000000000'
        db '00000000000000000000000000000000'
        db '00220100000000000000000000000000'
        db '00221110111000000000000000000000'
        db '00000000000000011000000000000000'
        db '00000000000000011000000000000000'
        db '00000000000000000000000000000000'
        db '00000000000000000000000000000000'
        db '00000000000000000000000000000000'
        db '00000000000000000000000000011100'
        db '00000000000000000000000000011110'
        db '00000000000000011000010000000000'
        db '00001100000000011000010000000000'
        db '00001100000000000000000000000000'
        db '00000000000000000000000000000000'
        db '00000000000000000000000000000000'
        db '00000000000000000000000000000000'
        db '00000000000000011000000010011000'
        db '00000000000000011000000010011000'
        db '00000000000000000000000000000000'
        db '00000000000000000000000000000000'
        db '00001100000000000000000000000000'
        db '00001100000000000001111110000000'
        db '00000001000000011001110111100000'
        db '00000001000000011000000001100000'
        db '00000000000000000000000000000000'
        db '00000000000000000000000000000000'
        db '00000000000000000000000000000000'
        ASSERT MapEnd-Map=1024

; Simple Spectrum tile art for level objects.
; 1=black pixel on the category paper/ink attribute.
BlankMapTile:
        db $00,$00,$00,$00,$00,$00,$00,$00
StoneMapTiles:
        db $FF,$80,$80,$80,$80,$80,$80,$80
        db $FF,$01,$01,$01,$01,$01,$01,$01
        db $80,$80,$80,$80,$80,$80,$80,$FF
        db $01,$01,$01,$01,$01,$01,$01,$FF
GrassMapTile:
        db $AA,$55,$10,$00,$24,$00,$42,$00
LogMapTile:
        db $FF,$81,$A5,$81,$BD,$81,$99,$FF
EggTopLeftTile:
        db $03,$0F,$1F,$3F,$3F,$3F,$1F,$0E
EggTopRightTile:
        db $C0,$F0,$F8,$FC,$FC,$FC,$F8,$70
EggBottomLeftTile:
        db $1E,$1F,$0F,$07,$0E,$1C,$08,$00
EggBottomRightTile:
        db $78,$F8,$F0,$E0,$70,$38,$10,$00
FlowerMapTile:
        db $18,$3C,$7E,$3C,$18,$18,$24,$42
RailMapTile:
        db $00,$FF,$00,$18,$18,$FF,$00,$00
TrunkMapTile:
        db $FF,$81,$BD,$A5,$81,$A5,$BD,$FF
TrunkHoleMapTile:
        db $FF,$81,$81,$00,$00,$81,$81,$FF

; Flower clusters from level1.png.
FlowerCount:
        db 7
FlowerPositions:
        db 28,3,4,7,29,13,21,15,1,16,24,21,7,27

; Rail across the two logs over the waterfall.
RailingCount:
        db 3
RailingPositions:
        db 8,7,9,7,10,7


DrawRow:
        db 0
DrawCol:
        db 0
ScrollRow:
        db 0
TokiX:
        db 16                  ; horizontal pixel coordinate
TokiY:
        db 48                  ; vertical pixel coordinate
OldTokiY:
        db 48                  ; previous sprite top for background restoration
FallFrame:
        db 0
FallActive:
        db 0
FallMapRow:
        db 0
FallCol1:
        db 0
FallCol2:
        db 0
TokiSpriteId:
        db 40                  ; front / player-facing pose
TokiFacing:
        db 2                   ; 0 = left, 1 = right, 2 = front
TokiWalkFrame:
        db 0
TokiPhase:
        db 0
TokiByteX:
        db 2
OldTokiByteX:
        db 2
TokiSteps:
        db 0
JumpStartY:
        db 0
JumpSteps:
        db 0
TilePatternIndex:
TileMapType:
        db '0'
        db 0

        INCLUDE "toki_sprites_generated.asm"
        INCLUDE "level1_tiles_generated.asm"
        ASSERT $ <= IM2_HANDLER
        SAVESNA "tokitori.sna",Start
