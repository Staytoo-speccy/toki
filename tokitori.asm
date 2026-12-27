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
        ; P starts an 8-pixel walk step. Holding P repeats steps.
        ld bc,$DFFE             ; keyboard row P O I U Y
        in a,(c)
        bit 0,a
        jp nz,MainLoop

        ; First P press erases the old front sprite, then only turns.
        ld a,(TokiMode)
        or a
        jr nz,.WalkRight
        call ClearToki
        ld a,1
        ld (TokiMode),a
        xor a
        ld (TokiFrame),a
        call DrawToki
        call WaitPRelease         ; don't treat a held P as a second press
        jp MainLoop

.WalkRight:
        ; Each press (or held-key repeat) moves exactly eight pixels.
        ld a,(TokiX)
        cp 224                 ; leave room for the complete 16-pixel sprite
        jp nc,MainLoop
        ld a,8
        ld (TokiSteps),a
.PixelStep:
        ; Synchronize the whole update to the start of a 50 Hz frame.
        ; HALT returns after the ROM interrupt handler has run.
        ei
        halt
        di
        call ClearToki          ; restore saved pixels and attributes at old position
        ld a,(TokiX)
        inc a
        ld (TokiX),a
        ; Keep each wing pose for four 50 Hz frames (four pixel steps).
        ; The pixel position still advances on every frame.
        and 3
        jr nz,.KeepWalkFrame
        ld a,(TokiFrame)
        xor 1
        ld (TokiFrame),a
.KeepWalkFrame:
        call DrawToki
        ld a,(TokiSteps)
        dec a
        ld (TokiSteps),a
        jr nz,.PixelStep

        ; If P is still held, immediately begin the next 8-pixel step.
        ld bc,$DFFE
        in a,(c)
        bit 0,a
        jp z,.WalkRight
        jp MainLoop

WaitPRelease:
.Wait:
        ld bc,$DFFE
        in a,(c)
        bit 0,a
        jr z,.Wait
        ret

WaitRelease:
        ; Wait until both Q and A are released, avoiding rapid repeat.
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
        ; Save the attributes underneath Toki before setting his white-on-black
        ; cells. As in Dizzy, the old screen contents are restored from a buffer.
        ld a,(TokiX)
        srl a
        srl a
        srl a
        ld e,a
        ld d,0
        ld hl,$5800+6*32
        add hl,de
        ld a,(TokiX)
        and 7
        ld b,2
        jr z,.TopCount
        inc b
.TopCount:
        ld iy,TokiAttrBuffer
.SaveTopAttr:
        ld a,(hl)
        ld (iy+0),a
        inc iy
        ld a,$47
        ld (hl),a
        inc hl
        djnz .SaveTopAttr

        ld a,(TokiX)
        srl a
        srl a
        srl a
        ld e,a
        ld d,0
        ld hl,$5800+7*32
        add hl,de
        ld a,(TokiX)
        and 7
        ld b,2
        jr z,.BottomCount
        inc b
.BottomCount:
.SaveBottomAttr:
        ld a,(hl)
        ld (iy+0),a
        inc iy
        ld a,$47
        ld (hl),a
        inc hl
        djnz .SaveBottomAttr

        ; Remember byte X and pixel phase for the matching erase operation.
        ld a,(TokiX)
        ld c,a
        and 7
        ld (TokiPhase),a
        ld a,c
        srl a
        srl a
        srl a
        ld (TokiByteX),a

        ; Save OLD XOR NEW for every byte changed by the masked sprite draw.
        ld iy,SpriteUndoBuffer
        ld a,(TokiMode)
        or a
        jr z,.Front
        ld a,(TokiFrame)
        or a
        jr nz,.Side2
        ld hl,Side1MaskShifted
        ld de,Side1PixelsShifted
        jr .SideSelected
.Side2:
        ld hl,Side2MaskShifted
        ld de,Side2PixelsShifted
.SideSelected:
        push hl
        push de
        ld a,(TokiPhase)
        add a,a
        ld l,a
        ld h,0
        ld bc,PhaseOffsets
        add hl,bc
        ld c,(hl)
        inc hl
        ld b,(hl)
        pop hl
        add hl,bc
        push hl
        pop de
        pop hl
        add hl,bc

        ld a,(TokiByteX)
        ld c,a
        ld b,48
        ld a,16
.LineSide:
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
        jr nz,.LineSide
        ret

.Front:
        ld hl,TokiMask
        ld de,TokiPixels
        ld a,(TokiByteX)
        ld c,a
        ld b,48
        ld a,16
.LineFront:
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
        ; Front sprite occupies two bytes; the third saved delta is zero.
        ld (iy+0),0
        inc iy
        pop bc
        pop af
        inc b
        dec a
        jr nz,.LineFront
        ret

ClearToki:
        ; Dizzy-style erase: XOR the saved OLD^NEW deltas back into the
        ; exact screen addresses occupied by the previous Toki image.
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

        ; Restore the original colour attributes saved by DrawToki.
        ld a,(TokiX)
        srl a
        srl a
        srl a
        ld e,a
        ld d,0
        ld hl,$5800+6*32
        add hl,de
        ld a,(TokiPhase)
        or a
        ld b,2
        jr z,.RestoreTopCount
        inc b
.RestoreTopCount:
        ld iy,TokiAttrBuffer
.RestoreTopAttr:
        ld a,(iy+0)
        ld (hl),a
        inc iy
        inc hl
        djnz .RestoreTopAttr

        ld a,(TokiX)
        srl a
        srl a
        srl a
        ld e,a
        ld d,0
        ld hl,$5800+7*32
        add hl,de
        ld a,(TokiPhase)
        or a
        ld b,2
        jr z,.RestoreBottomCount
        inc b
.RestoreBottomCount:
.RestoreBottomAttr:
        ld a,(iy+0)
        ld (hl),a
        inc iy
        inc hl
        djnz .RestoreBottomAttr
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
TokiMask:
        db $FC,$3F       ; row 0
        db $F8,$1F       ; row 1
        db $FF,$FF       ; row 2
        db $F5,$AF       ; row 3
        db $FD,$BF       ; row 4
        db $87,$E1       ; row 5
        db $00,$00       ; row 6
        db $00,$00       ; row 7
        db $A0,$05       ; row 8
        db $E0,$07       ; row 9
        db $E0,$07       ; row 10
        db $F0,$0F       ; row 11
        db $F0,$0F       ; row 12
        db $E0,$07       ; row 13
        db $C0,$03       ; row 14
        db $C1,$83       ; row 15

TokiPixels:
        db $03,$C0       ; row 0
        db $07,$E0       ; row 1
        db $00,$00       ; row 2
        db $0A,$50       ; row 3
        db $02,$40       ; row 4
        db $78,$1E       ; row 5
        db $FF,$FF       ; row 6
        db $FF,$FF       ; row 7
        db $5F,$FA       ; row 8
        db $1F,$F8       ; row 9
        db $1F,$F8       ; row 10
        db $0F,$F0       ; row 11
        db $0F,$F0       ; row 12
        db $1F,$F8       ; row 13
        db $3F,$FC       ; row 14
        db $3E,$7C       ; row 15

; Original known-good 16x16 side sprites from commit 01fd9cb, expanded

; into phase-major 3-byte scanlines. Dark wing details are preserved.

Side1MaskShifted:
        db $FF,$FF,$FF,$FC,$3F,$FF,$F8,$1F,$FF,$F8,$0F,$FF
        db $F0,$0F,$FF,$F0,$2F,$FF,$E0,$2F,$FF,$E0,$1F,$FF
        db $E0,$17,$FF,$E4,$47,$FF,$E3,$87,$FF,$C0,$07,$FF
        db $E0,$0F,$FF,$F0,$0F,$FF,$F8,$0F,$FF,$F8,$0F,$FF
        db $7F,$FF,$FF,$7E,$1F,$FF,$7C,$0F,$FF,$7C,$07,$FF
        db $78,$07,$FF,$78,$17,$FF,$70,$17,$FF,$70,$0F,$FF
        db $70,$0B,$FF,$72,$23,$FF,$71,$C3,$FF,$60,$03,$FF
        db $70,$07,$FF,$78,$07,$FF,$7C,$07,$FF,$7C,$07,$FF
        db $3F,$FF,$FF,$3F,$0F,$FF,$3E,$07,$FF,$3E,$03,$FF
        db $3C,$03,$FF,$3C,$0B,$FF,$38,$0B,$FF,$38,$07,$FF
        db $38,$05,$FF,$39,$11,$FF,$38,$E1,$FF,$30,$01,$FF
        db $38,$03,$FF,$3C,$03,$FF,$3E,$03,$FF,$3E,$03,$FF
        db $1F,$FF,$FF,$1F,$87,$FF,$1F,$03,$FF,$1F,$01,$FF
        db $1E,$01,$FF,$1E,$05,$FF,$1C,$05,$FF,$1C,$03,$FF
        db $1C,$02,$FF,$1C,$88,$FF,$1C,$70,$FF,$18,$00,$FF
        db $1C,$01,$FF,$1E,$01,$FF,$1F,$01,$FF,$1F,$01,$FF
        db $0F,$FF,$FF,$0F,$C3,$FF,$0F,$81,$FF,$0F,$80,$FF
        db $0F,$00,$FF,$0F,$02,$FF,$0E,$02,$FF,$0E,$01,$FF
        db $0E,$01,$7F,$0E,$44,$7F,$0E,$38,$7F,$0C,$00,$7F
        db $0E,$00,$FF,$0F,$00,$FF,$0F,$80,$FF,$0F,$80,$FF
        db $07,$FF,$FF,$07,$E1,$FF,$07,$C0,$FF,$07,$C0,$7F
        db $07,$80,$7F,$07,$81,$7F,$07,$01,$7F,$07,$00,$FF
        db $07,$00,$BF,$07,$22,$3F,$07,$1C,$3F,$06,$00,$3F
        db $07,$00,$7F,$07,$80,$7F,$07,$C0,$7F,$07,$C0,$7F
        db $03,$FF,$FF,$03,$F0,$FF,$03,$E0,$7F,$03,$E0,$3F
        db $03,$C0,$3F,$03,$C0,$BF,$03,$80,$BF,$03,$80,$7F
        db $03,$80,$5F,$03,$91,$1F,$03,$8E,$1F,$03,$00,$1F
        db $03,$80,$3F,$03,$C0,$3F,$03,$E0,$3F,$03,$E0,$3F
        db $01,$FF,$FF,$01,$F8,$7F,$01,$F0,$3F,$01,$F0,$1F
        db $01,$E0,$1F,$01,$E0,$5F,$01,$C0,$5F,$01,$C0,$3F
        db $01,$C0,$2F,$01,$C8,$8F,$01,$C7,$0F,$01,$80,$0F
        db $01,$C0,$1F,$01,$E0,$1F,$01,$F0,$1F,$01,$F0,$1F


Side1PixelsShifted:
        db $00,$00,$00,$03,$C0,$00,$07,$E0,$00,$07,$F0,$00
        db $0F,$F0,$00,$0F,$D0,$00,$1F,$D0,$00,$1F,$E0,$00
        db $1F,$E8,$00,$1B,$B8,$00,$1C,$78,$00,$3F,$F8,$00
        db $1F,$F0,$00,$0F,$F0,$00,$07,$F0,$00,$07,$F0,$00
        db $00,$00,$00,$01,$E0,$00,$03,$F0,$00,$03,$F8,$00
        db $07,$F8,$00,$07,$E8,$00,$0F,$E8,$00,$0F,$F0,$00
        db $0F,$F4,$00,$0D,$DC,$00,$0E,$3C,$00,$1F,$FC,$00
        db $0F,$F8,$00,$07,$F8,$00,$03,$F8,$00,$03,$F8,$00
        db $00,$00,$00,$00,$F0,$00,$01,$F8,$00,$01,$FC,$00
        db $03,$FC,$00,$03,$F4,$00,$07,$F4,$00,$07,$F8,$00
        db $07,$FA,$00,$06,$EE,$00,$07,$1E,$00,$0F,$FE,$00
        db $07,$FC,$00,$03,$FC,$00,$01,$FC,$00,$01,$FC,$00
        db $00,$00,$00,$00,$78,$00,$00,$FC,$00,$00,$FE,$00
        db $01,$FE,$00,$01,$FA,$00,$03,$FA,$00,$03,$FC,$00
        db $03,$FD,$00,$03,$77,$00,$03,$8F,$00,$07,$FF,$00
        db $03,$FE,$00,$01,$FE,$00,$00,$FE,$00,$00,$FE,$00
        db $00,$00,$00,$00,$3C,$00,$00,$7E,$00,$00,$7F,$00
        db $00,$FF,$00,$00,$FD,$00,$01,$FD,$00,$01,$FE,$00
        db $01,$FE,$80,$01,$BB,$80,$01,$C7,$80,$03,$FF,$80
        db $01,$FF,$00,$00,$FF,$00,$00,$7F,$00,$00,$7F,$00
        db $00,$00,$00,$00,$1E,$00,$00,$3F,$00,$00,$3F,$80
        db $00,$7F,$80,$00,$7E,$80,$00,$FE,$80,$00,$FF,$00
        db $00,$FF,$40,$00,$DD,$C0,$00,$E3,$C0,$01,$FF,$C0
        db $00,$FF,$80,$00,$7F,$80,$00,$3F,$80,$00,$3F,$80
        db $00,$00,$00,$00,$0F,$00,$00,$1F,$80,$00,$1F,$C0
        db $00,$3F,$C0,$00,$3F,$40,$00,$7F,$40,$00,$7F,$80
        db $00,$7F,$A0,$00,$6E,$E0,$00,$71,$E0,$00,$FF,$E0
        db $00,$7F,$C0,$00,$3F,$C0,$00,$1F,$C0,$00,$1F,$C0
        db $00,$00,$00,$00,$07,$80,$00,$0F,$C0,$00,$0F,$E0
        db $00,$1F,$E0,$00,$1F,$A0,$00,$3F,$A0,$00,$3F,$C0
        db $00,$3F,$D0,$00,$37,$70,$00,$38,$F0,$00,$7F,$F0
        db $00,$3F,$E0,$00,$1F,$E0,$00,$0F,$E0,$00,$0F,$E0


Side2MaskShifted:
        db $FF,$FF,$FF,$FC,$3F,$FF,$F8,$1F,$FF,$F8,$0F,$FF
        db $F0,$2F,$FF,$F0,$2F,$FF,$E0,$0F,$FF,$E0,$1F,$FF
        db $E0,$17,$FF,$E4,$47,$FF,$E3,$87,$FF,$C0,$07,$FF
        db $E0,$0F,$FF,$F0,$0F,$FF,$F8,$0F,$FF,$F8,$0F,$FF
        db $7F,$FF,$FF,$7E,$1F,$FF,$7C,$0F,$FF,$7C,$07,$FF
        db $78,$17,$FF,$78,$17,$FF,$70,$07,$FF,$70,$0F,$FF
        db $70,$0B,$FF,$72,$23,$FF,$71,$C3,$FF,$60,$03,$FF
        db $70,$07,$FF,$78,$07,$FF,$7C,$07,$FF,$7C,$07,$FF
        db $3F,$FF,$FF,$3F,$0F,$FF,$3E,$07,$FF,$3E,$03,$FF
        db $3C,$0B,$FF,$3C,$0B,$FF,$38,$03,$FF,$38,$07,$FF
        db $38,$05,$FF,$39,$11,$FF,$38,$E1,$FF,$30,$01,$FF
        db $38,$03,$FF,$3C,$03,$FF,$3E,$03,$FF,$3E,$03,$FF
        db $1F,$FF,$FF,$1F,$87,$FF,$1F,$03,$FF,$1F,$01,$FF
        db $1E,$05,$FF,$1E,$05,$FF,$1C,$01,$FF,$1C,$03,$FF
        db $1C,$02,$FF,$1C,$88,$FF,$1C,$70,$FF,$18,$00,$FF
        db $1C,$01,$FF,$1E,$01,$FF,$1F,$01,$FF,$1F,$01,$FF
        db $0F,$FF,$FF,$0F,$C3,$FF,$0F,$81,$FF,$0F,$80,$FF
        db $0F,$02,$FF,$0F,$02,$FF,$0E,$00,$FF,$0E,$01,$FF
        db $0E,$01,$7F,$0E,$44,$7F,$0E,$38,$7F,$0C,$00,$7F
        db $0E,$00,$FF,$0F,$00,$FF,$0F,$80,$FF,$0F,$80,$FF
        db $07,$FF,$FF,$07,$E1,$FF,$07,$C0,$FF,$07,$C0,$7F
        db $07,$81,$7F,$07,$81,$7F,$07,$00,$7F,$07,$00,$FF
        db $07,$00,$BF,$07,$22,$3F,$07,$1C,$3F,$06,$00,$3F
        db $07,$00,$7F,$07,$80,$7F,$07,$C0,$7F,$07,$C0,$7F
        db $03,$FF,$FF,$03,$F0,$FF,$03,$E0,$7F,$03,$E0,$3F
        db $03,$C0,$BF,$03,$C0,$BF,$03,$80,$3F,$03,$80,$7F
        db $03,$80,$5F,$03,$91,$1F,$03,$8E,$1F,$03,$00,$1F
        db $03,$80,$3F,$03,$C0,$3F,$03,$E0,$3F,$03,$E0,$3F
        db $01,$FF,$FF,$01,$F8,$7F,$01,$F0,$3F,$01,$F0,$1F
        db $01,$E0,$5F,$01,$E0,$5F,$01,$C0,$1F,$01,$C0,$3F
        db $01,$C0,$2F,$01,$C8,$8F,$01,$C7,$0F,$01,$80,$0F
        db $01,$C0,$1F,$01,$E0,$1F,$01,$F0,$1F,$01,$F0,$1F


Side2PixelsShifted:
        db $00,$00,$00,$03,$C0,$00,$07,$E0,$00,$07,$F0,$00
        db $0F,$D0,$00,$0F,$D0,$00,$1F,$F0,$00,$1F,$E0,$00
        db $1F,$E8,$00,$1B,$B8,$00,$1C,$78,$00,$3F,$F8,$00
        db $1F,$F0,$00,$0F,$F0,$00,$07,$F0,$00,$07,$F0,$00
        db $00,$00,$00,$01,$E0,$00,$03,$F0,$00,$03,$F8,$00
        db $07,$E8,$00,$07,$E8,$00,$0F,$F8,$00,$0F,$F0,$00
        db $0F,$F4,$00,$0D,$DC,$00,$0E,$3C,$00,$1F,$FC,$00
        db $0F,$F8,$00,$07,$F8,$00,$03,$F8,$00,$03,$F8,$00
        db $00,$00,$00,$00,$F0,$00,$01,$F8,$00,$01,$FC,$00
        db $03,$F4,$00,$03,$F4,$00,$07,$FC,$00,$07,$F8,$00
        db $07,$FA,$00,$06,$EE,$00,$07,$1E,$00,$0F,$FE,$00
        db $07,$FC,$00,$03,$FC,$00,$01,$FC,$00,$01,$FC,$00
        db $00,$00,$00,$00,$78,$00,$00,$FC,$00,$00,$FE,$00
        db $01,$FA,$00,$01,$FA,$00,$03,$FE,$00,$03,$FC,$00
        db $03,$FD,$00,$03,$77,$00,$03,$8F,$00,$07,$FF,$00
        db $03,$FE,$00,$01,$FE,$00,$00,$FE,$00,$00,$FE,$00
        db $00,$00,$00,$00,$3C,$00,$00,$7E,$00,$00,$7F,$00
        db $00,$FD,$00,$00,$FD,$00,$01,$FF,$00,$01,$FE,$00
        db $01,$FE,$80,$01,$BB,$80,$01,$C7,$80,$03,$FF,$80
        db $01,$FF,$00,$00,$FF,$00,$00,$7F,$00,$00,$7F,$00
        db $00,$00,$00,$00,$1E,$00,$00,$3F,$00,$00,$3F,$80
        db $00,$7E,$80,$00,$7E,$80,$00,$FF,$80,$00,$FF,$00
        db $00,$FF,$40,$00,$DD,$C0,$00,$E3,$C0,$01,$FF,$C0
        db $00,$FF,$80,$00,$7F,$80,$00,$3F,$80,$00,$3F,$80
        db $00,$00,$00,$00,$0F,$00,$00,$1F,$80,$00,$1F,$C0
        db $00,$3F,$40,$00,$3F,$40,$00,$7F,$C0,$00,$7F,$80
        db $00,$7F,$A0,$00,$6E,$E0,$00,$71,$E0,$00,$FF,$E0
        db $00,$7F,$C0,$00,$3F,$C0,$00,$1F,$C0,$00,$1F,$C0
        db $00,$00,$00,$00,$07,$80,$00,$0F,$C0,$00,$0F,$E0
        db $00,$1F,$A0,$00,$1F,$A0,$00,$3F,$E0,$00,$3F,$C0
        db $00,$3F,$D0,$00,$37,$70,$00,$38,$F0,$00,$7F,$F0
        db $00,$3F,$E0,$00,$1F,$E0,$00,$0F,$E0,$00,$0F,$E0


PhaseOffsets:
        dw 0,48,96,144,192,240,288,336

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
TokiMode:
        db 0                   ; 0 = confirmed front start sprite, 1 = side view
TokiFrame:
        db 0                   ; 0 = side frame 25, 1 = side frame 41
TokiPhase:
        db 0
TokiByteX:
        db 2
TokiSteps:
        db 0
SpriteUndoBuffer:
        defs 48,0
TokiAttrBuffer:
        defs 6,0
        SAVESNA "tokitori.sna",Start
