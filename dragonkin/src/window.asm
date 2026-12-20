; Menu windows. A sign is the first caller. Battle menus can use the same box.
;
; The frame and the letters are sprites, because the field is one scrolling
; 8bpp background and a window on it would scroll away. Each cell is one 8x8
; sprite. Letter tiles carry the same scanline fill as the frame, so the
; text and the panel are the same sprites and a scanline stays under the limit.
; Palettes 2 through 5 are the same metal and the same white ink. Each one
; holds eight fill colors, so a row steps down a few pixels at a time.
;
; text_x and text_y are the top left, in pixels. text_ptr is the string.
; A byte of 1 starts the second line. The box is 28 cells wide and 4 tall:
; metal, line, line, metal. Each line holds 26 characters.
;
; sign_fade of 0 draws the solid tiles. The countdown visits 8, 7, 6, 5, 4, 2,
; so the two light stipples last two frames and the two sparse ones last one.
; The holes are color 0, so the field shows through. menu_tone picks the blue
; block or the gold signboard block.

.define MenuLine $7F0000
.define MenuTile $7F00F0
.define MenuAttr $7F00F2
.define MenuHold $7F00F3
.define MenuFadeCur $7F00F5

DrawWindow:
	php
	sep #$20
	rep #$10
	.accu 8
	.index 16
	jsr MenuLines
	.accu 8
	.index 16
	jsr MenuFadeSetup
	.accu 8
	.index 16
	lda text_y
	sta.l MenuHold+1
	ldy #$0000
WindowRow:
	lda text_x
	sta.l MenuHold
	ldx #$0000
WindowCol:
	jsr MenuSprite
	.accu 8
	.index 16
	inx
	cpx #28
	bcc WindowCol
	lda.l MenuHold+1
	clc
	adc #8
	sta.l MenuHold+1
	iny
	cpy #4
	bcc WindowRow
	plp
	rts

; Fill both lines with the panel color, then copy the string across them.
MenuLines:
	.accu 8
	.index 16
	lda #$00
	sta.l MenuHold
	sta.l MenuHold+1
	ldx #$0000
	lda #MENU_FILL
MenuClear:
	sta.l MenuLine,x
	inx
	cpx #52
	bcc MenuClear
	ldy #$0000
	ldx #$0000
MenuLine1:
	lda [text_ptr],y
	beq MenuLined
	cmp #$01
	beq MenuBreak
	cpx #26
	bcs MenuLine1Next
	jsr MenuStore
	.accu 8
	.index 16
	inx
MenuLine1Next:
	iny
	bra MenuLine1
MenuBreak:
	iny
	ldx #26
MenuLine2:
	lda [text_ptr],y
	beq MenuLined
	cmp #$01
	beq MenuLined
	cpx #52
	bcs MenuLine2Next
	jsr MenuStore
	.accu 8
	.index 16
	inx
MenuLine2Next:
	iny
	bra MenuLine2
MenuLined:
	rts

; 2 left corners + 2*(14 paired bars + 2 singles) + 60 text cells.
; With walker and guest this leaves 32 slots free for field objects.
DrawSpeech:
	php
	sep #$20
	rep #$10
	.accu 8
	.index 16
	jsr MenuLines
	.accu 8
	.index 16
	; Sprite 2: cols 0..1, rows 0..1 (pal 2).
	jsr OamZero
	lda text_y
	jsr OamByte
	lda #74
	jsr OamByte
	lda #$34
	jsr OamByte
	; Sprite 3: cols 0..1, rows 2..3 (pal 5).
	jsr OamZero
	lda text_y
	clc
	adc #16
	jsr OamByte
	lda #76
	jsr OamByte
	lda #$3a
	jsr OamByte
	; First four slots are large. The top strip starts eight pixels above the box.
	lda #4
	sta oam_n
	lda text_y
	sta.l MenuHold
	lda #$34
	sta.l MenuAttr
	lda #70
	sta.l MenuTile
	lda #MENU_TR
	sta.l MenuTile+1
	jsr SpeechBar
	; Row 1: first text line (pal 3).
	lda text_y
	clc
	adc #8
	sta.l MenuHold
	lda #$36
	sta.l MenuAttr
	sta.l MenuTile+1
	lda #MENU_FILL
	sta.l MenuTile
	ldx #$0000
	jsr SpeechRow
	; Row 2: second text line (pal 4) plus down arrow at col 30 if more pages.
	lda text_y
	clc
	adc #16
	sta.l MenuHold
	lda #$38
	sta.l MenuAttr
	sta.l MenuTile+1
	lda #MENU_FILL
	sta.l MenuTile
	lda sign_open
	cmp #SPEECH_MORE
	bne SpeechRow2Go
	lda #((MENU_DIALOGUE+3) & $ff)
	sta.l MenuTile
	lda #$39
	sta.l MenuTile+1
SpeechRow2Go:
	ldx #26
	jsr SpeechRow
	; Synchronize the size-bit cursor after both variable text rows.
	rep #$20
	.accu 16
	lda oam_pos
	lsr a
	lsr a
	sep #$20
	.accu 8
	sta oam_n
	; Row 3: bottom border (pal 5).
	lda text_y
	clc
	adc #24
	sta.l MenuHold
	lda #$3a
	sta.l MenuAttr
	lda #72
	sta.l MenuTile
	lda #MENU_BR
	sta.l MenuTile+1
	jsr SpeechBar
	plp
	rts

SpeechBar:
	.accu 8
	.index 16
	lda #16
	ldy #14
SpeechBarLoop:
	pha
	jsr MarkOamLarge
	pla
	jsr OamByte
	clc
	adc #16
	pha
	lda.l MenuTile
	cmp #70
	bne SpeechBarBottom
	lda.l MenuHold
	sec
	sbc #8
	bra SpeechBarY
SpeechBarBottom:
	lda.l MenuHold
SpeechBarY:
	jsr OamByte
	lda.l MenuTile
	jsr OamByte
	lda.l MenuAttr
	jsr OamByte
	inc oam_n
	pla
	dey
	bne SpeechBarLoop
	jsr OamByte
	lda.l MenuHold
	jsr OamByte
	lda.l MenuTile
	cmp #72
	lda #MENU_T
	bcc SpeechBarSingle
	lda #MENU_B
SpeechBarSingle:
	jsr OamByte
	lda.l MenuAttr
	jsr OamByte
	lda #248
	jsr OamByte
	lda.l MenuHold
	jsr OamByte
	lda.l MenuTile+1
	jsr OamByte
	lda.l MenuAttr
	jsr OamByte
	inc oam_n
	inc oam_n
	rts

SpeechRow:
	.accu 8
	.index 16
	lda #16
	sta.l MenuHold+1
	ldy #26
SpeechChar:
	lda.l MenuHold+1
	jsr OamByte
	clc
	adc #8
	sta.l MenuHold+1
	lda.l MenuHold
	jsr OamByte
	lda.l MenuLine,x
	cmp #6
	bcs SpeechOrd
	clc
	adc #((MENU_DIALOGUE-2) & $ff)
	jsr OamByte
	lda.l MenuAttr
	ora #1
	jsr OamByte
	bra SpeechCharNext
SpeechOrd:
	jsr OamByte
	lda.l MenuAttr
	jsr OamByte
SpeechCharNext:
	inx
	dey
	bne SpeechChar
	; Cols 28 and 29: right-side padding fill.
	ldy #2
SpeechPad:
	lda.l MenuHold+1
	jsr OamByte
	clc
	adc #8
	sta.l MenuHold+1
	lda.l MenuHold
	jsr OamByte
	lda #MENU_FILL
	jsr OamByte
	lda.l MenuAttr
	jsr OamByte
	dey
	bne SpeechPad
	; Col 30: padding fill or continuation arrow.
	lda #240
	jsr OamByte
	lda.l MenuHold
	jsr OamByte
	lda.l MenuTile
	jsr OamByte
	lda.l MenuTile+1
	jsr OamByte
	; Col 31: right border.
	lda #248
	jsr OamByte
	lda.l MenuHold
	jsr OamByte
	lda #MENU_R
	jsr OamByte
	lda.l MenuAttr
	jsr OamByte
	rts

; A is the character. X is the cell in MenuLine. Both survive.
MenuStore:
	.accu 8
	.index 16
	sta.l MenuHold
	phx
	phy
	rep #$20
	.accu 16
	lda.l MenuHold
	and #$00ff
	tax
	sep #$20
	.accu 8
	lda.l MenuGlyph,x
	bne MenuHave
	lda #MENU_FILL
MenuHave:
	ply
	plx
	sta.l MenuLine,x
	rts

; X is the column and Y is the row. One sprite, then back to the loops.
MenuSprite:
	.accu 8
	.index 16
	lda oam_n
	cmp #120
	bcs MenuSkip
	jsr MenuPick
	.accu 8
	.index 16
	lda sign_fade
	beq MenuNoFade
	; High-bank dialogue punctuation (>= 256) has no dissolve copies; fall
	; back to panel fill so adding MenuFadeCur can never wrap past tile 511.
	lda.l MenuTile+1
	beq MenuFadeAdd
	lda #MENU_FILL
	sta.l MenuTile
	lda #$00
	sta.l MenuTile+1
MenuFadeAdd:
	rep #$20
	.accu 16
	lda.l MenuTile
	clc
	adc.l MenuFadeCur
	sta.l MenuTile
	sep #$20
	.accu 8
MenuNoFade:
	lda.l MenuTile+1
	and #$01
	ora.l MenuAttr
	sta.l MenuAttr
MenuEmit4:
	phx
	ldx oam_pos
	lda.l MenuHold
	sta.l field_oam,x
	clc
	adc #8
	sta.l MenuHold
	lda.l MenuHold+1
	sta.l field_oam+1,x
	lda.l MenuTile
	sta.l field_oam+2,x
	lda.l MenuAttr
	sta.l field_oam+3,x
	inx
	inx
	inx
	inx
	stx oam_pos
	plx
	inc oam_n
MenuSkip:
	rts

; The metal is the outside cells. Everything inside is a character cell.
MenuPick:
	.accu 8
	.index 16
	tya
	clc
	adc #2
	asl a
	ora #$30
	sta.l MenuAttr
	cpy #$0000
	beq MenuTop
	cpy #$0003
	beq MenuBottom
	cpx #$0000
	beq MenuLeft
	cpx #27
	beq MenuRight
	phx
	rep #$20
	.accu 16
	txa
	dec a
	cpy #$0001
	beq MenuTextAt
	clc
	adc #26
MenuTextAt:
	tax
	sep #$20
	.accu 8
	lda.l MenuLine,x
	cmp #6
	bcs MenuOrdinary
	; Codes 2..5 are field-only punctuation above tile 255.
	clc
	adc #((MENU_DIALOGUE-2) & $ff)
	sta.l MenuTile
	lda #1
	sta.l MenuTile+1
	plx
	rts
MenuOrdinary:
	sta.l MenuTile
	lda #$00
	sta.l MenuTile+1
	plx
	rts
MenuTop:
	cpx #$0000
	beq MenuTopLeft
	cpx #27
	beq MenuTopRight
	lda #MENU_T
	bra MenuChosen
MenuTopLeft:
	lda #MENU_TL
	bra MenuChosen
MenuTopRight:
	lda #MENU_TR
	bra MenuChosen
MenuBottom:
	cpx #$0000
	beq MenuBottomLeft
	cpx #27
	beq MenuBottomRight
	lda #MENU_B
	bra MenuChosen
MenuBottomLeft:
	lda #MENU_BL
	bra MenuChosen
MenuBottomRight:
	lda #MENU_BR
	bra MenuChosen
MenuLeft:
	lda #MENU_L
	bra MenuChosen
MenuRight:
	lda #MENU_R
MenuChosen:
	sta.l MenuTile
	lda #$00
	sta.l MenuTile+1
	rts

; Compute the 16-bit dissolve tile offset once per DrawWindow call.
; sign_fade of 0 selects solid tiles; 8..1 map to steps 1..4; values >= 9 clamp
; to 8 so MenuFadeOff can never be indexed out of bounds.
MenuFadeSetup:
	.accu 8
	.index 16
	lda sign_fade
	beq MenuFadeStore0
	cmp #9
	bcc MenuFadeInRange
	lda #8
MenuFadeInRange:
	dec a
	lsr a
	eor #$03
	inc a
	asl a
	rep #$20
	.accu 16
	and #$00ff
	tax
	lda.l MenuFadeOff,x
	sta.l MenuFadeCur
	sep #$20
	.accu 8
	rts
MenuFadeStore0:
	.accu 8
	.index 16
	rep #$20
	.accu 16
	lda #$0000
	sta.l MenuFadeCur
	sep #$20
	.accu 8
	rts

MenuFadeOff:
	.dw 0
	.dw MENU_SET
	.dw MENU_SET*2
	.dw MENU_SET*3
	.dw MENU_SET*4

; OBJ palettes 2-5. Tone 0 is the top of the blue battle block. Tone 1 is
; the gold sign block, 256 bytes later.
MenuColors:
	php
	rep #$20
	.accu 16
	lda.l menu_tone
	and #$00ff
	cmp #MENU_TONE_SPEECH
	bne MenuStandardTone
	lda #SpeechPal
	sta $4302
	sep #$20
	.accu 8
	lda #:SpeechPal
	bra MenuColorSource
MenuStandardTone:
	.accu 16
	xba
	clc
	adc #WindowPal
	sta $4302
	sep #$20
	.accu 8
	lda #:WindowPal
MenuColorSource:
	sta $4304
	lda #128
	sta $4305
	stz $4306
	lda #$00
	sta $4300
	lda #$22
	sta $4301
	lda #$a0
	sta $2121
	lda #$01
	sta $420b
	plp
	rts
