; Battle transition and the placeholder screen. Included from the story bank.

BattleAttack: .db "ATTACK", 0
BattleMagic: .db "MAGIC", 0
BattleItem: .db "ITEM", 0
BattleDefend: .db "DEFEND", 0
BattleName: .db "HERO", 0
BattleHp: .db "HP 20", 0
BattleMp: .db "MP 08", 0
BattleAsk: .db "QUIT?", 0
BattleQuitWord: .db "QUIT", 0
BattleStay: .db "STAY", 0
BattleMark: .db "-", 0

; One encounter swirl. Each row is M7A, M7B. M7C is -M7B and M7D is M7A.
; Scale swings in and out while a few degrees of rotation drift across it.
; battle_time counts frames. Each row is held for two frames.
SwirlM7:
	.dw $0100, $0000
	.dw $0113, $0004
	.dw $0124, $0009
	.dw $0130, $000D
	.dw $0132, $0010
	.dw $012A, $0010
	.dw $0119, $000E
	.dw $0100, $0009
	.dw $00E5, $0004
	.dw $00CC, $FFFF
	.dw $00BD, $FFFA
	.dw $00BA, $FFF6
	.dw $00C5, $FFF2
	.dw $00DE, $FFEE
	.dw $00FF, $FFEC
	.dw $0123, $FFEC
	.dw $0142, $FFF1
	.dw $0156, $FFFA
	.dw $0159, $0006
	.dw $0149, $0011
	.dw $0129, $0018
	.dw $00FF, $001A
	.dw $00D2, $0017
	.dw $00AD, $0012
	.dw $0097, $000D
	.dw $0094, $0008
	.dw $00A7, $0002
	.dw $00CE, $FFF9
	.dw $00FF, $FFED
	.dw $0133, $FFDE
	.dw $015E, $FFD2
	.dw $0178, $FFCC
	.dw $017C, $FFD1
	.dw $0166, $FFDE
	.dw $013A, $FFF0
	.dw $0100, $0000
SwirlBright:
	.db $0F, $0F, $0E, $0E, $0D, $0D, $0C, $0C, $0C, $0B, $0B, $0A
	.db $0A, $09, $09, $09, $08, $08, $07, $07, $06, $06, $06, $05
	.db $05, $04, $04, $03, $03, $03, $02, $02, $01, $01, $00, $00

BattleVBlank:
	php
	sep #$20
	.accu 8
	lda battle
	cmp #2
	beq VSwirl
	cmp #5
	beq VOut
	cmp #6
	beq VIn
	jsr BattleOam
	.accu 8
	lda #$0f
	plp
	rtl
VOut:
	jsr BattleOam
	.accu 8
	jsr FadeDown
	.accu 8
	plp
	rtl
VIn:
	jsr BattleOam
	.accu 8
	jsr FadeUp
	.accu 8
	plp
	rtl
VSwirl:
	jsr SwirlNow
	.accu 8
	jsr FadeSwirl
	.accu 8
	plp
	rtl

BattleBright:
	php
	sep #$20
	.accu 8
	jsr FadeUp
	.accu 8
	plp
	rtl

FadeUp:
	.accu 8
	lda battle_time
	cmp #15
	bcc FadeUpHave
	lda #15
FadeUpHave:
	rts

FadeDown:
	.accu 8
	lda battle_time
	cmp #15
	bcc FadeSub
	lda #$00
	rts
FadeSub:
	sta $000e
	lda #15
	sec
	sbc $000e
	rts

FadeSwirl:
	rep #$30
	.accu 16
	.index 16
	lda battle_time
	and #$00ff
	lsr a
	cmp #SWIRL_STEPS
	bcc FadeSwirlIx
	lda #35
FadeSwirlIx:
	tax
	sep #$20
	.accu 8
	lda.l SwirlBright,x
	rts

; M7A through M7D are write-twice ports. A 16-bit store splits the high
; byte onto the next address, and M7A shares its latch with M7B.
SwirlNow:
	php
	rep #$30
	.accu 16
	.index 16
	lda battle_time
	and #$00ff
	lsr a
	cmp #SWIRL_STEPS
	bcc SwirlIndex
	lda #35
SwirlIndex:
	asl a
	asl a
	tax
	lda.l SwirlM7,x
	sta m7_a
	lda.l SwirlM7+2,x
	sta m7_b
	sep #$20
	.accu 8
	lda m7_a
	sta $211b
	lda m7_a+1
	sta $211b
	lda m7_b
	sta $211c
	lda m7_b+1
	sta $211c
	rep #$20
	.accu 16
	lda m7_b
	eor #$ffff
	inc a
	sta m7_b
	sep #$20
	.accu 8
	lda m7_b
	sta $211d
	lda m7_b+1
	sta $211d
	lda m7_a
	sta $211e
	lda m7_a+1
	sta $211e
	plp
	rts

; One enemy on the left, four party members on the right. The same
; walker stands in for each party member until they have their own sprites.
; X, Y, tile, attribute. Feet stay above the menu at y=160.
BattleActors:
	.db 48, 112, 64, $3c
	.db 152, 88, 12, $3e
	.db 168, 104, 12, $3e
	.db 184, 120, 12, $3e
	.db 200, 136, 12, $3e

; Ground 0-4 all use picture 0, the forest, until the others are drawn.
BattlePicFor:
	.db 0, 0, 0, 0, 0

BattleOam:
	.accu 8
	rep #$10
	.index 16
	stz $2102
	stz $2103
	stz oam_n
	ldx #$0000
BattleActor:
	lda.l BattleActors,x
	sta $2104
	inx
	lda.l BattleActors,x
	sta $2104
	inx
	lda.l BattleActors,x
	sta $2104
	inx
	lda.l BattleActors,x
	sta $2104
	inx
	inc oam_n
	cpx #20
	bcc BattleActor
BattlePad:
	lda oam_n
	cmp #128
	bcs BattleHigh
	stz $2104
	lda #$f0
	sta $2104
	stz $2104
	stz $2104
	inc oam_n
	bra BattlePad
BattleHigh:
	stz $2102
	lda #$01
	sta $2103
	; Sprites 0-4 are the 16x16 actors. The rest stay small and off screen.
	lda #$aa
	sta $2104
	lda #$02
	sta $2104
	ldy #$000e
BattleZero:
	stz $2104
	dey
	bne BattleZero
	rts

; Two empty windows across the whole bottom 64 pixels. The command list
; is the left 12 columns. The party list is the other 20. They meet, so
; nothing of the picture shows between them or at the sides. Letters come
; later. BG2 sits in front of the picture. Each row has its own palette,
; and the fill inside a row steps down every few pixels.
BattleWindows:
	php
	sep #$20
	rep #$10
	.accu 8
	.index 16
	lda #$80
	sta $2115
	ldx #$7ff0
	stx $2116
	ldy #$0010
	lda #$00
BattleBlank:
	sta $2118
	sta $2119
	dey
	bne BattleBlank
	ldx #$5800
	stx $2116
	ldy #$0400
BattleBg2Clear:
	lda #$ff
	sta $2118
	lda #$01
	sta $2119
	dey
	bne BattleBg2Clear
	sep #$10
	.index 8
	ldx #$00
	ldy #20
	lda #12
	sta $5a
	lda #8
	sta $5b
	jsr BattleFrame
	.accu 8
	.index 8
	ldx #12
	ldy #20
	lda #20
	sta $5a
	lda #8
	sta $5b
	jsr BattleFrame
	.accu 8
	plp
	rtl

BattleFrame:
	php
	sep #$30
	.accu 8
	.index 8
	stx $5c
	sty $5d
	sty $5e
	lda $5b
	sta $5f
	lda $5c
	clc
	adc $5a
	dec a
	sta $61
FrameRow:
	jsr FrameAddr
	.accu 8
	.index 8
	lda $5a
	sta $60
	ldy $5c
FrameCell:
	jsr FrameTile
	.accu 8
	sta $2118
	jsr FrameAttr
	.accu 8
	iny
	dec $60
	bne FrameCell
	inc $5e
	dec $5f
	bne FrameRow
	plp
	rts

FrameTile:
	.accu 8
	.index 8
	lda $5e
	cmp $5d
	beq FrameTop
	lda $5d
	clc
	adc $5b
	dec a
	cmp $5e
	beq FrameBottom
	cpy $5c
	beq FrameLeft
	cpy $61
	beq FrameRight
	lda #MENU_FILL
	rts
FrameTop:
	cpy $5c
	beq FrameTL
	cpy $61
	beq FrameTR
	lda #MENU_T
	rts
FrameTL:
	lda #MENU_TL
	rts
FrameTR:
	lda #MENU_TR
	rts
FrameBottom:
	cpy $5c
	beq FrameBL
	cpy $61
	beq FrameBR
	lda #MENU_B
	rts
FrameBL:
	lda #MENU_BL
	rts
FrameBR:
	lda #MENU_BR
	rts
FrameLeft:
	lda #MENU_L
	rts
FrameRight:
	lda #MENU_R
	rts

FrameAttr:
	.accu 8
	; Palette is the row within the window, 0 through 7. Bit 5 is priority.
	lda $5e
	sec
	sbc $5d
	asl a
	asl a
	ora #$20
	sta $2119
	rts

FrameAddr:
	rep #$20
	.accu 16
	lda $5e
	and #$00ff
	asl a
	asl a
	asl a
	asl a
	asl a
	sta $64
	lda $5c
	and #$00ff
	clc
	adc $64
	clc
	adc #$5800
	sta $2116
	sep #$20
	.accu 8
	lda #$80
	sta $2115
	rts

; A is the left edge. X points at the string. text_y is already set.
PutLine:
	.accu 8
	.index 16
	sta text_x
	stx text_ptr
	lda #:BattleAsk
	sta text_ptr+2
	jsr DrawText
	.accu 8
	rts

.include "bitexpand.asm"
