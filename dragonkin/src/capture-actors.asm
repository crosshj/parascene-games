; CaptureField has finished building the terrain. DB=$7e, A/X/Y16.
; $3000-$afff holds Mode 7 words. Read the live field OBJ tiles 0-95
; immediately after it, including map uploads and the current walk pose.
; The field remains visible during compositing. No palette transfer is
; needed: Mode 7 pixels address the same CGRAM as the original sprites.
.define snap_slot $82
.define snap_attr $84
.define snap_chr $86
.define snap_x $88
.define snap_y $8a
.define snap_color $8c
.define snap_row $8e
.define snap_cell $90
.define snap_cols $92
.define snap_rows $94
.define snap_line $96
.define snap_bits $98
.define snap_left $9c
.define SNAP_TILES 96
.define SNAP_PIXELS $2e30

CaptureFieldActors:
	php
	phb
	sep #$20
	.accu 8
	.index 16
	lda #0
	pha
	plb
	lda #$80
	sta $2115
	lda #$81
	sta $4300
	lda #$39
	sta $4301
	ldx #$b000
	stx $4302
	lda #$7e
	sta $4304
	ldx #SNAP_TILES*32
	stx $4305
	; Reverse DMA must start in a fresh VBlank. Discard the prefetched
	; word before reading alternating $2139/$213a.
SnapWaitVisible:
	lda $4212
	bmi SnapWaitVisible
SnapWaitBlank:
	lda $4212
	bpl SnapWaitBlank
	ldx #$6000
	stx $2116
	lda $2139
	lda $213a
	lda #1
	sta $420b
	plb

	; Back to front, just like low-index OBJ priority. Skip guest,
	; overlay and marker slots. The walker in slot zero is foremost.
	lda resident_end
SnapResident:
	cmp overlay_end
	bcc SnapWalker
	beq SnapWalker
	dec a
	pha
	jsr SnapActor
	.accu 8
	pla
	bra SnapResident
SnapWalker:
	lda #0
	jsr SnapActor
	plp
	rtl

SnapActor:
	.accu 8
	.index 16
	rep #$20
	.accu 16
	and #$ff
	sta snap_slot
	asl a
	asl a
	tax
	lda.l field_oam+2,x
	sta snap_attr
	and #$01ff
	cmp #SNAP_TILES-17 ; last companion is name + 17
	bcs SnapSkip
	asl a
	asl a
	asl a
	asl a
	asl a
	sta snap_chr
	lda snap_attr
	xba
	and #$0e
	asl a
	asl a
	asl a
	ora #$80
	sta snap_color

	; Convert signed OBJ coordinates into the padded snapshot. The
	; Mode 7 scroll has the same -1 line compensation as the field.
	lda.l field_oam,x
	and #$ff
	clc
	adc cap_finex
	adc #CAP_MARGIN*8
	sta snap_x
	lda.l field_oam,x
	xba
	and #$ff
	cmp #240
	bcc SnapY
	ora #$ff00
SnapY:
	clc
	adc #CAP_MARGIN*8
	clc
	adc cap_finey
	sta snap_y
	lda snap_slot
	lsr a
	lsr a
	tax
	lda.l field_oam_hi,x
	pha
	lda snap_slot
	and #3
	asl a
	tax
	pla
	and.l SnapXBits,x
	beq SnapPosition
	lda snap_x
	sec
	sbc #256
	sta snap_x
	bra SnapPosition
SnapSkip:
	sep #$20
	.accu 8
	rts
SnapXBits:
	.dw 1,4,16,64
SnapPosition:
	.accu 16
	; A 16x16 actor touches 2 or 3 cells per axis. Reserve the entire
	; rectangle before modifying any shared terrain.
	lda snap_x
	and #7
	cmp #1
	lda #2
	adc #0
	sta snap_cols
	lda snap_y
	and #7
	cmp #1
	lda #2
	adc #0
	sta snap_rows
	lda snap_cols
	asl a
	ldx snap_rows
	cpx #3
	bcc SnapBudget
	clc
	adc snap_cols
SnapBudget:
	clc
	adc cap_n
	cmp #256
	bcs SnapSkip
	; Cell index = (y / 8) * 53 + x / 8.
	lda snap_x
	lsr a
	lsr a
	lsr a
	sta snap_cell
	lda snap_y
	lsr a
	lsr a
	lsr a
	tax
	lda snap_cell
SnapMapRow:
	clc
	adc #CAP_COLS
	dex
	bne SnapMapRow
	sta snap_cell
	sta cap_src
SnapCloneRow:
	lda snap_cols
	sta cap_col
SnapClone:
	ldx cap_src
	lda $2400.w,x
	and #$ff
	inc cap_n
	sep #$20
	.accu 8
	pha
	lda cap_n
	sta $2400.w,x
	pla
	rep #$20
	.accu 16
	jsr SnapTileOffset
	tax
	lda cap_n
	jsr SnapTileOffset
	tay
	lda #63
	sta cap_dest
SnapCopy:
	lda $3000.w,x
	sta $3000.w,y
	inx
	inx
	iny
	iny
	dec cap_dest
	bpl SnapCopy
	inc cap_src
	dec cap_col
	bne SnapClone
	lda cap_src
	sec
	sbc snap_cols
	clc
	adc #CAP_COLS
	sta cap_src
	dec snap_rows
	bne SnapCloneRow

	stz snap_row
SnapDrawRow:
	; Convert source Y to a pair of 4bpp tile rows.
	lda snap_row
	ldx snap_attr
	bpl SnapNormalY
	eor #15
SnapNormalY:
	cmp #8
	bcc SnapUpper
	clc
	adc #248
SnapUpper:
	asl a
	clc
	adc snap_chr
	tax
	ldy #0
	bit snap_attr
	bvc SnapForward
	ldy #15
SnapForward:
	jsr SnapDecode
	txa
	clc
	adc #32
	tax
	jsr SnapDecode

	lda snap_y
	and #7
	asl a
	asl a
	asl a
	asl a
	sta snap_line
	lda snap_cell
	sta cap_src
	lda snap_x
	and #7
	asl a
	ldy #0
SnapNextCell:
	sta cap_col
	ldx cap_src
	lda $2400.w,x
	and #$ff
	jsr SnapTileOffset
	clc
	adc snap_line
	adc cap_col
	tax
SnapPixel:
	sep #$20
	.accu 8
	lda SNAP_PIXELS.w,y
	beq SnapTransparent
	ora snap_color
	sta $3001.w,x
SnapTransparent:
	iny
	inx
	inx
	rep #$20
	.accu 16
	cpy #16
	beq SnapRowDone
	txa
	and #15
	bne SnapPixel
	inc cap_src
	bra SnapNextCell
SnapRowDone:
	inc snap_y
	lda snap_y
	and #7
	bne SnapSameRow
	lda snap_cell
	clc
	adc #CAP_COLS
	sta snap_cell
SnapSameRow:
	inc snap_row
	lda snap_row
	cmp #16
	beq SnapDone
	jmp SnapDrawRow
SnapDone:
	sep #$20
	.accu 8
	rts

SnapTileOffset:
	.accu 16
	asl a
	asl a
	asl a
	asl a
	asl a
	asl a
	asl a
	rts

; Decode eight pixels in order into the spare gap after the 53x49 map.
SnapDecode:
	.accu 16
	lda $b000.w,x
	sta snap_bits
	lda $b010.w,x
	sta snap_bits+2
	sep #$20
	.accu 8
	lda #8
	sta snap_left
SnapUnpack:
	lda #0
	asl snap_bits+3
	rol a
	asl snap_bits+2
	rol a
	asl snap_bits+1
	rol a
	asl snap_bits
	rol a
	sta SNAP_PIXELS.w,y
	bit snap_attr+1
	bvc SnapIncrement
	dey
	bra SnapStep
SnapIncrement:
	iny
SnapStep:
	dec snap_left
	bne SnapUnpack
	rep #$20
	.accu 16
	rts
