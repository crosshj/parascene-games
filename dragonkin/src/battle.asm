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

BattleOam:
	.accu 8
	rep #$10
	.index 16
	stz $2102
	stz $2103
	stz oam_n
	lda battle
	cmp #4
	beq BattleMenuText
	lda #162
	sta text_y
	lda #16
	ldx #BattleAttack
	jsr PutLine
	.accu 8
	lda #172
	sta text_y
	lda #16
	ldx #BattleMagic
	jsr PutLine
	.accu 8
	lda #182
	sta text_y
	lda #16
	ldx #BattleItem
	jsr PutLine
	.accu 8
	lda #192
	sta text_y
	lda #16
	ldx #BattleDefend
	jsr PutLine
	.accu 8
	bra BattleStatus
BattleMenuText:
	lda #8
	sta text_y
	lda #16
	ldx #BattleAsk
	jsr PutLine
	.accu 8
	lda #162
	sta text_y
	lda #28
	ldx #BattleQuitWord
	jsr PutLine
	.accu 8
	lda #176
	sta text_y
	lda #28
	ldx #BattleStay
	jsr PutLine
	.accu 8
	lda battle_pick
	bne BattleStayRow
	lda #162
	bra BattleMarkRow
BattleStayRow:
	lda #176
BattleMarkRow:
	sta text_y
	lda #16
	ldx #BattleMark
	jsr PutLine
	.accu 8
BattleStatus:
	lda #162
	sta text_y
	lda #136
	ldx #BattleName
	jsr PutLine
	.accu 8
	lda #174
	sta text_y
	lda #136
	ldx #BattleHp
	jsr PutLine
	.accu 8
	lda #186
	sta text_y
	lda #136
	ldx #BattleMp
	jsr PutLine
	.accu 8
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
	ldy #$0010
BattleZero:
	stz $2104
	dey
	bne BattleZero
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
