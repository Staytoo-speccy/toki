
; ============================================================
; TOKI TORI - FOREST FALLS LEVEL 1
; ZX SPECTRUM 48K / 128K / +2
; Assembler: SjASMPlus
;
; Q = scroll hore o 1 tile (8 pixelov)
; A = scroll dole o 1 tile (8 pixelov)
;
; Mapa:     32 x 32 tiles
; Obrazovka: 32 x 24 tiles
; ORG:      $8000
; ============================================================

        DEVICE ZXSPECTRUM48
        ORG $8000

Start:

; ------------------------------------------------------------
; Inicializacia obrazovky
; ------------------------------------------------------------

        ; Border black
        xor a
        out ($FE),a

        ; Vymazanie pixelovej casti obrazovky
        ld hl,$4000
        ld de,$4001
        ld bc,$17FF
        ld (hl),0
        ldir

        ; Zaciatocna pozicia mapy = riadok 0
        xor a
        ld (ScrollRow),a

        call DrawMap

; ------------------------------------------------------------
; Hlavna slucka
; ------------------------------------------------------------

MainLoop:

        ; Q = riadok QWERT, bit 0
        ld bc,$FBFE
        in a,(c)
        bit 0,a
        jr z,ScrollUp

        ; A = riadok ASDFG, bit 0
        ld bc,$FDFE
        in a,(c)
        bit 0,a
        jr z,ScrollDown

        jr MainLoop

; ------------------------------------------------------------
; Q - scroll hore o jeden tile
; ------------------------------------------------------------

ScrollUp:

        ld a,(ScrollRow)

        ; Sme uz na hornom okraji?
        or a
        jr z,WaitRelease

        dec a
        ld (ScrollRow),a

        call DrawMap
        jr WaitRelease

; ------------------------------------------------------------
; A - scroll dole o jeden tile
; ------------------------------------------------------------

ScrollDown:

        ld a,(ScrollRow)

        ; Maximalna pozicia je 8
        cp 8
        jr nc,WaitRelease

        inc a
        ld (ScrollRow),a

        call DrawMap
        jr WaitRelease

; ------------------------------------------------------------
; Cakanie na uvolnenie oboch klavesov
; Zabranime opakovaniu pri drzani klavesu.
; ------------------------------------------------------------

WaitRelease:

        ; Q uvolnene?
        ld bc,$FBFE
        in a,(c)
        bit 0,a
        jr z,WaitRelease

        ; A uvolnene?
        ld bc,$FDFE
        in a,(c)
        bit 0,a
        jr z,WaitRelease

        jr MainLoop

; ------------------------------------------------------------
; DrawMap
;
; Vykresli 32 x 24 farebnych atributov.
;
; Jeden bajt mapy = jeden tile = 8x8 pixelov.
; Mapa obsahuje ASCII znaky '0' az '7'.
;
; PAPER = cislo farby
; INK   = 0 (black)
;
; Atributovy bajt = PAPER * 8
; ------------------------------------------------------------

DrawMap:

        ; HL = adresa prveho tile v aktualnom riadku mapy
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

        ; Atributova obrazovka zacina na $5800
        ld de,$5800
        ld b,24

DrawMapRow:
        push bc
        ld c,32

DrawMapColumn:
        ld a,(hl)
        inc hl
        sub '0'             ; ASCII cislo -> PAPER index
        rlca
        rlca
        rlca                ; PAPER * 8, INK = black
        ld (de),a
        inc de
        dec c
        jr nz,DrawMapColumn

        pop bc
        djnz DrawMapRow
        ret

; ------------------------------------------------------------
; DATA MAPY - 32 x 32 tiles, 8 x 8 pixelov
; ------------------------------------------------------------

Map:
        db "42222222222222222222222222222222"
        db "22222222222222222222222222222011"
        db "22222222222222222222222222201011"
        db "22222222101110111011101110111511"
        db "22222000011110000111100001111555"
        db "22011111110111111101111111011222"
        db "22101141111011111144555511101112"
        db "22111555124411111044222255111111"
        db "22555555552211001144222222551100"
        db "22222222220110114444222222221011"
        db "22222222222222225555222222221011"
        db "22112222222222222222222222221011"
        db "22111002222222222222222221111000"
        db "22011111112222222222221111011141"
        db "22101111112222221110111111104455"
        db "22111111102222221111114110115555"
        db "22411110012222224401115005552222"
        db "22511445552222225555555552222222"
        db "22501552222222222222222222222222"
        db "22211222222222222222222222222222"
        db "22211002222222222222222222211000"
        db "22211111222222221101111114011111"
        db "22201111222222224410111115101144"
        db "22211111102222225552222255554455"
        db "22255100012222222221110022224422"
        db "22222111112222221101101111014411"
        db "22222441112222221110422424104411"
        db "22222551402222221111222222114412"
        db "22222220512222224455555551444422"
        db "22222225552222225522222225555555"
        db "22222222222222222222222222222222"
        db "22222222222222222222222222222222"


MapEnd:

        ; Kontrola rozmerov mapy
        ASSERT MapEnd-Map = 1024

; Premenna pre vertikalne scrollovanie (0 az 8)
ScrollRow:
        db 0

; ------------------------------------------------------------
; Vytvorenie spustitelneho snapshotu
; ------------------------------------------------------------

        SAVESNA "tokitori.sna",Start
