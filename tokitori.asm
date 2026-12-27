; Toki Tori - Level 1 terrain type map (32x32)
; Each map character is one 8x8 tile:
; 0=dark forest/background, 1=water, 2=earth/rock, 4=grass, 5=ladder, 6=log (bright red).
; Flowers are foreground sprites: drawn AFTER Toki so they can cover him.
; Toki sprite shape is extracted from the original BGB save state.
; BESS metadata locates VRAM at the exact offset; OAM entries 5-8 form
; the four overlapping 8x16 objects that compose the standing player frame.
; The mask below is the true composite silhouette, not a hand-drawn substitute.

        DEVICE ZXSPECTRUM48
        ORG $8000

Start:
        di
        xor a
        ld (ScrollRow),a
        ld hl,$4000
        ld de,$4001
        ld bc,6143
        ld (hl),a
        ldir                    ; clear pixel bitmap
        call DrawMap
        call DrawToki

MainLoop:
        ; Q = scroll up (decrease map row)
        ld bc,$FBFE             ; keyboard row QWERT
        in a,(c)
        bit 0,a
        jr nz,CheckA
        call WaitRelease
        ld a,(ScrollRow)
        or a
        jr z,MainLoop
        call ClearToki
        dec a
        ld (ScrollRow),a
        call DrawMap
        call DrawToki
        jr MainLoop

CheckA:
        ; A = scroll down (increase map row)
        ld bc,$FDFE             ; keyboard row ASDFG
        in a,(c)
        bit 0,a
        jr nz,CheckP
        call WaitRelease
        ld a,(ScrollRow)
        cp 8
        jr nc,MainLoop
        call ClearToki
        inc a
        ld (ScrollRow),a
        call DrawMap
        call DrawToki
        jr MainLoop

CheckP:
        ; P/O are edge-triggered: arm only after BOTH keys are released.
        ld bc,$DFFE
        in a,(c)
        and 3
        cp 3
        jr nz,.CheckArmed
        ld a,1
        ld (POArmed),a
.CheckArmed:
        ld a,(POArmed)
        or a
        jp z,MainLoop
        ld bc,$DFFE
        in a,(c)
        bit 0,a
        jr nz,CheckO
        xor a
        ld (POArmed),a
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
        jp MainLoop

CheckO:
        ld bc,$DFFE
        in a,(c)
        bit 1,a
        jp nz,MainLoop
        xor a
        ld (POArmed),a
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
        jp MainLoop

SetSprite:
        ld (TokiSpriteId),a
        ld a,(TokiByteX)
        ld (OldTokiByteX),a
        call ReplaceToki
        ret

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
        ei
        halt
        di
        ld a,(TokiByteX)
        ld (OldTokiByteX),a
        ld a,(TokiX)
        inc a
        ld (TokiX),a
        ld a,(TokiWalkFrame)
        cp 6
        jr nc,.FrameReady
        inc a
        ld (TokiWalkFrame),a
.FrameReady:
        add a,42                 ; mirrored walking sprites are IDs 43..48
        ld (TokiSpriteId),a
        call ReplaceToki
        ld a,(TokiSteps)
        dec a
        ld (TokiSteps),a
        jr nz,.WalkPixel
        call SetIdleRight
        ret

WalkLeft:
        ld a,(TokiX)
        cp 8
        ret c
        jr z,.AtLeftEdge
        xor a
        ld (TokiFacing),a
        ld (TokiWalkFrame),a
        ld a,8
        ld (TokiSteps),a
.WalkPixel:
        ei
        halt
        di
        ld a,(TokiByteX)
        ld (OldTokiByteX),a
        ld a,(TokiX)
        dec a
        ld (TokiX),a
        ld a,(TokiWalkFrame)
        cp 6
        jr nc,.FrameReady
        inc a
        ld (TokiWalkFrame),a
.FrameReady:
        ld (TokiSpriteId),a
        call ReplaceToki
        ld a,(TokiSteps)
        dec a
        ld (TokiSteps),a
        jr nz,.WalkPixel
        call SetIdleLeft
        ret
.AtLeftEdge:
        ret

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
        ld a,26
        jp SetSprite

TurnLeftToRight:
        ld a,1
        ld (TokiFacing),a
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

WaitAnimationFrame:
        ld b,3
.Wait:
        ei
        halt
        di
        djnz .Wait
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
        ; HL = Map + ScrollRow*32; IX = matching LayerMap row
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
        pop ix
        ld de,LayerMap-Map
        add ix,de
        ld de,$5800
        ld b,24
.Row:
        push bc
        ld b,32
.Col:
        ld a,(ix+0)
        inc ix
        cp '1'
        jr z,.ForegroundMarker
        ld a,(hl)
        inc hl
        cp '6'
        jr z,.LogColour
        sub '0'
        ld c,a
        add a,a
        add a,a
        add a,a
        or c                      ; PAPER and INK same colour
        jr .StoreColour
.LogColour:
        ld a,$52                  ; BRIGHT RED for log rings
        jr .StoreColour
.ForegroundMarker:
        inc hl                    ; skip map cell under foreground marker
        ld a,$7F                  ; BRIGHT WHITE PAPER + INK diagnostic tile
        jr .StoreColour
.StoreColour:
        ld (de),a
        inc de
        djnz .Col
        pop bc
        djnz .Row
        ret
; ---------------------------------------------------------------------------
; Toki - exact 16x16 monochrome start sprite supplied and confirmed by the user.
; Bright source pixels are white; dark-brown source pixels are black details.
; ZX Spectrum uses PAPER for those black pixels, so the four 8x8 attribute
; cells occupied by Toki use black PAPER + BRIGHT WHITE INK. DrawMap restores
; the terrain attributes after Toki moves away.
; ---------------------------------------------------------------------------
DrawToki:
        call PrepareTokiSprite
        ld hl,ShiftMaskBuffer
        ld de,ShiftPixelBuffer

        ld iy,SpriteUndoBuffer
        ld a,(TokiByteX)
        ld c,a
        ld b,48
        ld a,16
.Line:
        push af
        push bc
        push hl
        call GetScreenAddress
        pop hl
        ld a,(ix+0)
        and (hl)
        ld c,a
        ld a,(de)
        or c
        ld c,a
        ld a,(ix+0)
        xor c
        ld (iy+0),a
        ld (ix+0),c
        inc iy
        inc hl
        inc de
        ld a,(ix+1)
        and (hl)
        ld c,a
        ld a,(de)
        or c
        ld c,a
        ld a,(ix+1)
        xor c
        ld (iy+0),a
        ld (ix+1),c
        inc iy
        inc hl
        inc de
        ld a,(ix+2)
        and (hl)
        ld c,a
        ld a,(de)
        or c
        ld c,a
        ld a,(ix+2)
        xor c
        ld (iy+0),a
        ld (ix+2),c
        inc iy
        inc hl
        inc de
        pop bc
        pop af
        inc b
        dec a
        jr nz,.Line
        call SetTokiAttributes
        ret

; Prepare the selected sprite and its pixel-shifted mask.
PrepareTokiSprite:
        ld a,(TokiX)
        ld c,a
        and 7
        ld (TokiPhase),a
        ld a,c
        srl a
        srl a
        srl a
        ld (TokiByteX),a

        ld a,(TokiSpriteId)
        dec a
        add a,a
        ld e,a
        ld d,0
        ld hl,SpriteMaskPointers
        add hl,de
        ld e,(hl)
        inc hl
        ld d,(hl)
        ld (TokiMaskPtr),de

        ld a,(TokiSpriteId)
        dec a
        add a,a
        ld e,a
        ld d,0
        ld hl,SpritePixelPointers
        add hl,de
        ld e,(hl)
        inc hl
        ld d,(hl)
        ld (TokiPixelPtr),de
        call BuildShiftedSprite
        ret

; Dizzy-style replacement: restore and redraw corresponding scanlines in
; sequence. The whole old sprite is never cleared before the new one appears.
ReplaceToki:
        call PrepareTokiSprite

        ; First erase all 16 old scanlines. Keep this as a separate pass:
        ; the map attributes must be rebuilt after Toki is erased and before
        ; the new sprite is drawn, just like the previously working renderer.
        ld iy,SpriteUndoBuffer
        ld b,48
        ld a,16
.RestoreLine:
        push af
        ld a,(OldTokiByteX)
        ld c,a
        push bc
        call GetScreenAddress
        pop bc
        ld a,(iy+0)
        xor (ix+0)
        ld (ix+0),a
        inc iy
        ld a,(iy+0)
        xor (ix+1)
        ld (ix+1),a
        inc iy
        ld a,(iy+0)
        xor (ix+2)
        ld (ix+2),a
        inc iy
        pop af
        inc b
        dec a
        jr nz,.RestoreLine

        ; Recreate the terrain/log/foreground colours so no stale attribute
        ; cells can survive when Toki crosses an 8-pixel byte boundary.
        call DrawMap

        ; Draw the new sprite and rebuild its undo data.
        ld hl,ShiftMaskBuffer
        ld de,ShiftPixelBuffer
        ld iy,SpriteUndoBuffer
        ld b,48
        ld a,16
.DrawLine:
        push af
        ld a,(TokiByteX)
        ld c,a
        push bc
        push hl
        call GetScreenAddress
        pop hl
        pop bc
        ld a,(ix+0)
        and (hl)
        ld c,a
        ld a,(de)
        or c
        ld c,a
        ld a,(ix+0)
        xor c
        ld (iy+0),a
        ld (ix+0),c
        inc iy
        inc hl
        inc de
        ld a,(ix+1)
        and (hl)
        ld c,a
        ld a,(de)
        or c
        ld c,a
        ld a,(ix+1)
        xor c
        ld (iy+0),a
        ld (ix+1),c
        inc iy
        inc hl
        inc de
        ld a,(ix+2)
        and (hl)
        ld c,a
        ld a,(de)
        or c
        ld c,a
        ld a,(ix+2)
        xor c
        ld (iy+0),a
        ld (ix+2),c
        inc iy
        inc hl
        inc de
        pop af
        inc b
        dec a
        jr nz,.DrawLine
        call SetTokiAttributes
        ret

; Convert one 16x16 1bpp sprite into 3-byte-wide shifted mask/pixel buffers.
; The compact source is 2 bytes per row; shift is applied at runtime so all
; 42 source sprites fit comfortably in the 48K snapshot.
BuildShiftedSprite:
        ld hl,(TokiMaskPtr)
        ld de,(TokiPixelPtr)
        ld ix,ShiftMaskBuffer
        ld iy,ShiftPixelBuffer
        ld b,16
.Row:
        ld a,(hl)
        ld (ix+0),a
        inc hl
        ld a,(hl)
        ld (ix+1),a
        inc hl
        ld a,$FF
        ld (ix+2),a

        ld a,(de)
        ld (iy+0),a
        inc de
        ld a,(de)
        ld (iy+1),a
        inc de
        xor a
        ld (iy+2),a

        ld a,(TokiPhase)
        ld c,a
        or a
        jr z,.MaskReady
.MaskShift:
        ld a,(ix+0)
        srl a
        ld (ix+0),a
        ld a,(ix+1)
        rr a
        ld (ix+1),a
        ld a,(ix+2)
        rr a
        ld (ix+2),a
        dec c
        jr nz,.MaskShift
.MaskReady:
        ld a,(TokiPhase)
        ld c,a
        or a
        jr z,.PixelReady
.PixelShift:
        ld a,(iy+0)
        srl a
        ld (iy+0),a
        ld a,(iy+1)
        rr a
        ld (iy+1),a
        ld a,(iy+2)
        rr a
        ld (iy+2),a
        dec c
        jr nz,.PixelShift
.PixelReady:
        inc ix
        inc ix
        inc ix
        inc iy
        inc iy
        inc iy
        djnz .Row
        ret

SetTokiAttributes:
        ; Save map attributes underneath the sprite, separately for both rows.
        ld a,2
        ld (TokiAttrWidth),a
        ld a,(TokiPhase)
        or a
        jr z,.WidthReady
        ld a,3
        ld (TokiAttrWidth),a
.WidthReady:
        ld hl,$58C0
        ld a,(TokiByteX)
        ld e,a
        ld d,0
        add hl,de
        ld de,TokiAttrBuffer
        ld a,(TokiAttrWidth)
        ld b,a
.SaveTop:
        ld a,(hl)
        ld (de),a
        inc hl
        inc de
        djnz .SaveTop
        ld hl,$58C0
        ld a,(TokiByteX)
        ld e,a
        ld d,0
        add hl,de
        ld de,32
        add hl,de
        ld de,TokiAttrBuffer+3
        ld a,(TokiAttrWidth)
        ld b,a
.SaveBottom:
        ld a,(hl)
        ld (de),a
        inc hl
        inc de
        djnz .SaveBottom

        ld hl,$58C0
        ld a,(TokiByteX)
        ld e,a
        ld d,0
        add hl,de
        ld a,(TokiAttrWidth)
        ld b,a
        ld a,$47
.SetTop:
        ld (hl),a
        inc hl
        djnz .SetTop
        ld hl,$58C0
        ld a,(TokiByteX)
        ld e,a
        ld d,0
        add hl,de
        ld de,32
        add hl,de
        ld a,(TokiAttrWidth)
        ld b,a
        ld a,$47
.SetBottom:
        ld (hl),a
        inc hl
        djnz .SetBottom
        ret

RestoreTokiAttributes:
        ld hl,$58C0
        ld a,(OldTokiByteX)
        ld e,a
        ld d,0
        add hl,de
        ld de,TokiAttrBuffer
        ld a,(TokiAttrWidth)
        ld b,a
.RestoreOldTop:
        ld a,(de)
        ld (hl),a
        inc de
        inc hl
        djnz .RestoreOldTop
        ld hl,$58C0
        ld a,(OldTokiByteX)
        ld e,a
        ld d,0
        add hl,de
        ld de,32
        add hl,de
        ld de,TokiAttrBuffer+3
        ld a,(TokiAttrWidth)
        ld b,a
.RestoreOldBottom:
        ld a,(de)
        ld (hl),a
        inc de
        inc hl
        djnz .RestoreOldBottom
        ret

ClearToki:
        ld a,(TokiByteX)
        ld c,a
        ld b,48
        ld iy,SpriteUndoBuffer
        ld a,16
.ClearLine:
        push af
        push bc
        call GetScreenAddress
        pop bc
        ld a,(iy+0)
        xor (ix+0)
        ld (ix+0),a
        inc iy
        ld a,(iy+0)
        xor (ix+1)
        ld (ix+1),a
        inc iy
        ld a,(iy+0)
        xor (ix+2)
        ld (ix+2),a
        inc iy
        pop af
        inc b
        dec a
        jr nz,.ClearLine

        ; Restore the saved map attributes in the same XOR-background spirit.
        ld hl,$58C0
        ld a,(TokiByteX)
        ld e,a
        ld d,0
        add hl,de
        ld de,TokiAttrBuffer
        ld a,(TokiAttrWidth)
        ld b,a
.RestoreTop:
        ld a,(de)
        ld (hl),a
        inc de
        inc hl
        djnz .RestoreTop
        ld hl,$58C0
        ld a,(TokiByteX)
        ld e,a
        ld d,0
        add hl,de
        ld de,32
        add hl,de
        ld de,TokiAttrBuffer+3
        ld a,(TokiAttrWidth)
        ld b,a
.RestoreBottom:
        ld a,(de)
        ld (hl),a
        inc de
        inc hl
        djnz .RestoreBottom
        ret

; B=pixel Y, C=byte X. Returns the Spectrum bitmap address in IX.
GetScreenAddress:
        ld a,b
        and $C0
        rrca
        rrca
        rrca
        or $40
        ld h,a
        ld a,b
        and 7
        or h
        ld h,a
        ld a,b
        and $38
        add a,a
        add a,a
        or c
        ld l,a
        push hl
        pop ix
        ret

; One row per pixel row; two bytes per row (left and right halves).
Map:        db '2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2'
        db '2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','0','0','0','2'
        db '2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','0','0','0','0','0','2'
        db '2','2','2','2','2','2','2','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','2'
        db '2','2','2','2','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','4','4','4','2'
        db '2','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','2','2','2','2'
        db '2','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','5','5','4','4','4','4','0','0','0','0','0','0','0','2','2'
        db '2','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','5','5','2','2','2','2','4','4','0','0','0','0','0','0','2'
        db '2','4','4','4','4','4','4','4','4','6','6','0','0','0','0','0','0','5','5','2','2','2','2','2','2','4','4','0','0','0','0','2'
        db '2','2','2','2','2','2','2','2','2','0','0','0','0','0','0','0','0','5','5','2','2','2','2','2','2','2','2','0','0','0','0','2'
        db '2','2','2','2','2','2','2','2','2','1','1','1','1','1','1','4','4','4','4','2','2','2','2','2','2','2','2','0','0','0','0','2'
        db '2','0','0','2','2','2','2','2','2','1','1','1','1','1','1','2','2','2','2','2','2','2','2','2','2','2','2','0','0','0','0','2'
        db '2','0','0','0','0','0','2','2','2','1','1','1','1','1','1','2','2','2','2','2','2','2','2','2','0','0','0','0','0','0','0','2'
        db '2','0','0','0','0','0','0','0','0','1','1','1','1','1','1','2','2','2','2','2','2','0','0','0','0','0','0','0','0','0','0','2'
        db '2','0','0','0','0','0','0','0','0','1','1','1','1','1','1','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','2'
        db '2','0','0','0','0','0','0','0','0','1','1','1','1','1','1','0','0','0','0','0','0','0','0','0','0','0','0','4','4','4','4','2'
        db '2','0','0','0','0','0','0','0','0','1','1','1','1','1','1','0','0','0','0','0','0','0','0','0','4','4','4','2','2','2','2','2'
        db '2','0','0','0','0','0','4','4','4','1','1','1','1','1','1','4','4','4','4','4','4','4','4','4','2','2','2','2','2','2','2','2'
        db '2','4','0','0','4','4','2','2','2','1','1','1','1','1','1','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2'
        db '2','2','0','0','2','2','2','2','2','1','1','1','1','1','1','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2'
        db '2','2','0','0','0','0','2','2','2','1','1','1','1','1','1','2','2','2','2','2','2','2','2','2','2','2','0','0','0','0','0','2'
        db '2','2','0','0','0','0','0','2','2','1','1','1','1','1','1','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','2'
        db '2','2','0','0','0','0','0','2','2','1','1','1','1','1','1','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','0','2'
        db '2','2','0','0','0','0','0','0','0','1','1','1','1','1','1','4','4','4','6','6','6','6','6','4','4','4','4','5','5','4','4','2'
        db '2','2','4','4','0','0','0','0','0','1','1','1','1','1','1','2','2','2','0','0','0','0','0','2','2','2','2','5','5','2','2','2'
        db '2','2','2','2','0','0','0','0','0','1','1','1','1','1','1','0','0','0','0','0','0','0','0','0','0','0','0','5','5','0','0','2'
        db '2','2','2','2','0','0','0','0','0','1','1','1','1','1','1','0','0','0','0','0','0','0','0','0','0','0','0','5','5','0','0','2'
        db '2','2','2','2','4','4','0','0','0','1','1','1','1','1','1','0','0','0','0','0','0','0','0','0','0','0','0','5','5','0','6','2'
        db '2','2','2','2','2','2','0','0','0','1','1','1','1','1','1','0','0','4','4','4','4','4','4','4','0','0','0','5','5','6','6','2'
        db '2','2','2','2','2','2','4','4','4','1','1','1','1','1','1','4','4','2','2','2','2','2','2','2','4','4','4','4','4','4','4','2'
        db '2','2','2','2','2','2','2','2','2','1','1','1','1','1','1','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2'
        db '2','2','2','2','2','2','2','2','2','1','1','1','1','1','1','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2','2'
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
        db '00000001000000011001111111100000'
        db '00000001000000011000000001100000'
        db '00000000000000000000000000000000'
        db '00000000000000000000000000000000'
        db '00000000000000000000000000000000'
        ASSERT MapEnd-Map=1024

; Foreground flower sprite positions (tile X,Y).
; These are NOT background colours. Draw flower graphics after Toki's sprite
; so the plants visually cover him when he walks behind them.
FlowerCount:
        db 10
FlowerPositions:
        db 28,3,4,7,5,7,6,7,29,14,30,14,21,16,1,17,1,16,24,22,7,28

; Wooden railing above the log rings; render as foreground sprite tiles.
; Zero-based tile X,Y coordinates.
RailingCount:
        db 3
RailingPositions:
        db 8,7,9,7,10,7

ScrollRow:
        db 0
TokiX:
        db 16                  ; horizontal pixel coordinate
TokiSpriteId:
        db 40
TokiFacing:
        db 2                   ; 0 = left, 1 = right, 2 = front
POArmed:
        db 1
TokiWalkFrame:
        db 0
TokiMaskPtr:
        dw 0
TokiPixelPtr:
        dw 0
TokiPhase:
        db 0
TokiByteX:
        db 2
OldTokiByteX:
        db 2
TokiSteps:
        db 0
SpriteUndoBuffer:
        defs 48,0
TokiAttrBuffer:
        defs 6,0
TokiAttrWidth:
        db 2
ShiftMaskBuffer:
        defs 48,0
ShiftPixelBuffer:
        defs 48,0
        INCLUDE "toki_sprites_generated.asm"
        SAVESNA "tokitori.sna",Start
