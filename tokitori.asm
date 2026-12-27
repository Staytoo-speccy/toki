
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

        ; HL = zaciatok mapy
        ld hl,Map

        ; Offset = ScrollRow * 32 bajtov
        ; Jeden riadok mapy ma 32 tiles.

        ld a,(ScrollRow)
        or a
        jr z,DrawStart

        ld b,a
        ld de,32

AddOffset:
        add hl,de
        djnz AddOffset

DrawStart:

        ; Zaciatok atributovej pamate
        ld de,$5800

        ; 24 riadkov obrazovky
        ld b,24

DrawRow:

        ; 32 stlpcov
        ld c,32

DrawColumn:

        ; Nacitaj cislo farby
        ld a,(hl)
        inc hl

        ; ASCII '0'-'7' na hodnotu 0-7
        sub '0'

        ; PAPER = farba * 8
        add a,a
        add a,a
        add a,a

        ; Zapis atribut
        ld (de),a
        inc de

        dec c
        jr nz,DrawColumn

        djnz DrawRow

        ret

; ------------------------------------------------------------
; Premenna scrollovania
;
; 0 = riadky 0-23
; 1 = riadky 1-24
; ...
; 8 = riadky 8-31
; ------------------------------------------------------------

ScrollRow:
        db 0

; ------------------------------------------------------------
; FOREST FALLS - LEVEL 1
; 32 x 32 tiles
;
; 0 = BLACK
; 1 = BLUE
; 2 = RED
; 4 = GREEN
; 5 = CYAN
; 6 = YELLOW
; 7 = WHITE
; ------------------------------------------------------------

Map:

        db "22222222222222222222222222222222"
        db "22222222222222222222222222224002"
        db "22222222222222222222222222004002"
        db "22222220000000000000000000004002"
        db "22220040040000400000004004004442"
        db "20044040000440400004404000042222"
        db "20040000000400000254444000040022"
        db "20004440222000000252222440000002"
        db "24444444422000007252222224400002"
        db "22222222204040000252222222204002"
        db "22222222211111144452222222204002"
        db "20022222211111122222222222200002"
        db "20000022211111122222222204000042"
        db "20044040011111122222204000027602"
        db "20040000011111100004000000000442"
        db "20000000011111100000000000044442"
        db "20007000011111100000040444422222"
        db "24000044411111144444444422222222"
        db "24004422211111122222222222222222"
        db "22002222211111122222222222222222"
        db "22000022211111122222222222000042"
        db "22044042211111100004404020044202"
        db "22040002211111100004000070040002"
        db "22000000011111144422222444405442"
        db "22440000011111122200000222205222"
        db "22227200011111100000400000005002"
        db "22220000011111100002222220005002"
        db "22224400011111100002222220005022"
        db "22222244011111170044444407025222"
        db "22222244411111144222222244444442"
        db "22222222211111122222222222222222"
        db "22222222211111122222222222222222"

MapEnd:

        ; Kontrola rozmerov mapy
        ASSERT MapEnd-Map = 1024

; ------------------------------------------------------------
; Vytvorenie spustitelneho snapshotu
; ------------------------------------------------------------

        SAVESNA "tokitori.sna",Start
