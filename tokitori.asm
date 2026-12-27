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
        inc a
        ld (ScrollRow),a
        call DrawMap
        call DrawToki
        jr MainLoop

CheckP:
        ; P = walk right. One key press advances one 8-pixel character cell.
        ld bc,$DFFE             ; keyboard row P O I U Y
        in a,(c)
        bit 0,a
        jr nz,MainLoop
        call WaitPRelease
        ld a,(TokiX)
        cp 30                  ; keep the complete 16-pixel sprite on-screen
        jr nc,MainLoop
        call ClearToki
        call DrawMap            ; restore terrain attributes under old Toki
        ld a,(TokiX)
        inc a
        ld (TokiX),a
        ld a,(TokiMode)
        or a
        jr nz,.ToggleFrame
        ld a,1
        ld (TokiMode),a
        xor a                  ; first step uses side frame 1
        jr .StoreFrame
.ToggleFrame:
        ld a,(TokiFrame)
        xor 1
.StoreFrame:
        ld (TokiFrame),a
        call DrawToki
        jr MainLoop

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
        ; Attribute cells follow the current horizontal byte position.
        ld a,(TokiX)
        ld e,a
        ld d,0
        ld hl,$5800+6*32
        add hl,de
        ld b,2
.TopAttr:
        ld a,$47               ; black PAPER, BRIGHT WHITE INK
        ld (hl),a
        inc hl
        djnz .TopAttr

        ld a,(TokiX)
        ld e,a
        ld d,0
        ld hl,$5800+7*32
        add hl,de
        ld b,2
.BottomAttr:
        ld a,$47               ; black PAPER, BRIGHT WHITE INK
        ld (hl),a
        inc hl
        djnz .BottomAttr

        ; Select front-facing start frame or one of the two exact side frames.
        ld a,(TokiMode)
        or a
        jr z,.Front
        ld a,(TokiFrame)
        or a
        jr nz,.Side2
        ld hl,Side1Mask
        ld de,Side1Pixels
        jr .Draw
.Side2:
        ld hl,Side2Mask
        ld de,Side2Pixels
        jr .Draw
.Front:
        ld hl,TokiMask
        ld de,TokiPixels
.Draw:
        ld b,48                 ; screen pixel Y
        ld a,(TokiX)
        ld c,a                  ; screen byte X
        ld iy,16
.Line:
        push bc
        call GetScreenAddress
        ld a,(ix+0)
        and (hl)
        ld c,a
        ld a,(de)
        or c
        ld (ix+0),a
        inc hl
        inc de
        ld a,(ix+1)
        and (hl)
        ld c,a
        ld a,(de)
        or c
        ld (ix+1),a
        inc hl
        inc de
        pop bc
        inc b
        dec iy
        ld a,iyl
        or a
        jr nz,.Line
        ret

; Clear the previous 16x16 player rectangle. The current level bitmap is
; empty apart from Toki, so clearing both bytes per row restores its background.
ClearToki:
        ld b,48
        ld a,(TokiX)
        ld c,a
        ld iy,16
.Line:
        push bc
        call GetScreenAddress
        xor a
        ld (ix+0),a
        ld (ix+1),a
        pop bc
        inc b
        dec iy
        ld a,iyl
        or a
        jr nz,.Line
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

; Exact side-facing walking frames extracted from the original 16x16 PNGs.
; Dark outline/detail pixels are transparent cut-outs against the black bitmap.
; Exact monochrome conversions of sprites/25_side_right_1.png and
; sprites/41_side_right_2.png. Opaque light pixels become white; the dark
; brown pixels inside the body become black PAPER pixels, so the wing detail
; visibly changes between these two frames. Transparent pixels preserve map.
Side1Mask:
        db $FF,$FF
        db $FC,$3F
        db $F8,$1F
        db $F8,$0F
        db $F0,$0F
        db $F0,$0F
        db $E0,$07
        db $E0,$03
        db $E0,$07
        db $E0,$07
        db $E0,$07
        db $C0,$07
        db $E0,$0F
        db $F0,$0F
        db $F8,$0F
        db $F8,$0F
Side1Pixels:
        db $00,$00
        db $03,$C0
        db $07,$E0
        db $07,$F0
        db $0F,$F0
        db $0F,$D0
        db $1F,$D0
        db $1F,$E0
        db $1F,$E8
        db $1B,$B8
        db $1C,$78
        db $3F,$F8
        db $1F,$F0
        db $0F,$F0
        db $07,$F0
        db $07,$F0

Side2Mask:
        db $FF,$FF
        db $FC,$3F
        db $F8,$1F
        db $F8,$0F
        db $F0,$0F
        db $F0,$0F
        db $E0,$07
        db $E0,$03
        db $E0,$07
        db $E0,$07
        db $E0,$07
        db $C0,$07
        db $E0,$0F
        db $F0,$0F
        db $F8,$0F
        db $F8,$0F
Side2Pixels:
        db $00,$00
        db $03,$C0
        db $07,$E0
        db $07,$F0
        db $0F,$D0
        db $0F,$D0
        db $1F,$F0
        db $1F,$E0
        db $1F,$E8
        db $1B,$B8
        db $1C,$78
        db $3F,$F8
        db $1F,$F0
        db $0F,$F0
        db $07,$F0
        db $07,$F0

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
        db 2                   ; horizontal byte column (pixel X = TokiX*8)
TokiMode:
        db 0                   ; 0 = confirmed front start sprite, 1 = side view
TokiFrame:
        db 0                   ; 0 = side frame 25, 1 = side frame 41

        SAVESNA "tokitori.sna",Start
