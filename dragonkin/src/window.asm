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

DrawWindow:
	php
	sep #$20
	rep #$10
	.accu 8
	.index 16
	jsr MenuLines
	.accu 8
	.index 16
	ldy #$0000
WindowRow:
	ldx #$0000
WindowCol:
	jsr MenuSprite
	.accu 8
	.index 16
	inx
	cpx #28
	bcc WindowCol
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
	php
	sep #$20
	rep #$10
	.accu 8
	.index 16
	lda oam_n
	cmp #120
	bcs MenuSkip
	jsr MenuPick
	.accu 8
	.index 16
	rep #$20
	.accu 16
	lda text_x
	and #$00ff
	sta.l MenuHold
	txa
	asl a
	asl a
	asl a
	clc
	adc.l MenuHold
	sep #$20
	.accu 8
	sta $2104
	rep #$20
	.accu 16
	lda text_y
	and #$00ff
	sta.l MenuHold
	tya
	asl a
	asl a
	asl a
	clc
	adc.l MenuHold
	sep #$20
	.accu 8
	sta $2104
	jsr MenuDissolve
	.accu 8
	.index 16
	lda.l MenuTile
	sta $2104
	lda.l MenuAttr
	sta $2104
	inc oam_n
MenuSkip:
	plp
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

; sign_fade counts down while the box dissolves. 8 and 7 share the lightest
; copy, 6 and 5 the next, then 4 and 2 are the two sparsest copies.
MenuDissolve:
	php
	sep #$20
	rep #$10
	.accu 8
	.index 16
	phx
	lda sign_fade
	beq MenuStep0
	dec a
	lsr a
	eor #$03
	inc a
MenuStep0:
	asl a
	rep #$20
	.accu 16
	and #$00ff
	tax
	lda.l MenuFadeOff,x
	clc
	adc.l MenuTile
	sta.l MenuTile
	sep #$20
	.accu 8
	lda.l MenuTile+1
	and #$01
	ora.l MenuAttr
	sta.l MenuAttr
	plx
	plp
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
	xba
	clc
	adc #WindowPal
	sta $4302
	lda #128
	sta $4305
	sep #$20
	.accu 8
	lda #:WindowPal
	sta $4304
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
