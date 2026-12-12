; Copy the visible field, plus a margin for the zoom, into Mode 7 VRAM.
; NMI is already off. The field stays on screen while the bytes are built.
; Forced blank covers only the VRAM clear and the upload.
;
; Mode 7 keeps the tile number in the low byte of each word and the pixel in
; the high byte. Tile 0 stays black, so the area outside the picture is empty.
; A captured tile uses entries 1..255. The picture is 53 by 49 tiles, with the
; current screen inset by 10 tiles so the scale can open up without a border.

.define CAP_MARGIN 10
.define CAP_COLS 53
.define CAP_ROWS 49
.define CAP_WORDS 6272

Mode7Zero:
	.dw $0000

CaptureField:
	php
	rep #$30
	.accu 16
	.index 16
	lda camera_x
	and #$0007
	sta cap_finex
	lda camera_y
	and #$0007
	sta cap_finey
	stz cap_n
	lda map_id
	and #$00ff
	asl a
	asl a
	asl a
	asl a
	asl a
	tax
	lda.l StoryHeads+12,x
	sta cap_map
	sep #$20
	.accu 8
	lda.l StoryHeads+14,x
	sta cap_map+2
	rep #$30
	.accu 16
	.index 16
	phb
	sep #$20
	.accu 8
	lda #$7e
	pha
	plb
	rep #$20
	.accu 16
	ldx #$0000
	lda #$ffff
CapWipe:
	sta $2000.w,x
	inx
	inx
	cpx #$0400
	bne CapWipe
	ldx #$0000
	lda #$0000
CapClear0:
	sta $3000.w,x
	inx
	inx
	cpx #$0080
	bne CapClear0
	stz cap_row
	ldy #$0000
CapRow:
	stz cap_col
	jsr CapRowPtr
	.accu 16
	.index 16
CapCol:
	rep #$30
	.accu 16
	.index 16
	lda [$0004]
	and #$03ff
	tax
	inc cap_tx
	lda cap_tx
	and #$003f
	sta cap_tx
	beq CapAdvanceWrap
	inc $0004
	inc $0004
	bra CapFetch
CapAdvanceWrap:
	jsr CapWrap
	.accu 16
CapFetch:
	sep #$20
	.accu 8
	lda $2000.w,x
	cmp #$ff
	bne CapStore
	rep #$20
	.accu 16
	lda cap_n
	cmp #255
	bcs CapReuse
	inc a
	sta cap_n
	sep #$20
	.accu 8
	sta $2000.w,x
	phy
	rep #$20
	.accu 16
	lda cap_n
	jsr CopyTile
	.accu 16
	.index 16
	ply
	sep #$20
	.accu 8
	lda cap_n
	bra CapStore
CapReuse:
	sep #$20
	.accu 8
	lda #$01
CapStore:
	sta $2400.w,y
	iny
	rep #$20
	.accu 16
	inc cap_col
	lda cap_col
	cmp #CAP_COLS
	bcs CapNextRow
	jmp CapCol
CapNextRow:
	inc cap_row
	lda cap_row
	cmp #CAP_ROWS
	bcs CapPatch
	jmp CapRow

CapPatch:
	rep #$30
	.accu 16
	.index 16
	ldy #$0000
	stz cap_row
CapPatchRow:
	stz cap_col
CapPatchCol:
	lda cap_row
	xba
	sta cap_tx
	lda cap_col
	asl a
	ora cap_tx
	tax
	sep #$20
	.accu 8
	lda $2400.w,y
	sta $3000.w,x
	iny
	rep #$20
	.accu 16
	inc cap_col
	lda cap_col
	cmp #CAP_COLS
	bcc CapPatchCol
	inc cap_row
	lda cap_row
	cmp #CAP_ROWS
	bcc CapPatchRow

	lda cap_n
	inc a
	asl a
	asl a
	asl a
	asl a
	asl a
	asl a
	sta cap_last
	lda #CAP_WORDS
	cmp cap_last
	bcc CapUpload
	asl a
	sta cap_src
	lda cap_last
	asl a
	tax
	lda #$0000
CapTail:
	cpx cap_src
	bcs CapTailDone
	sta $3000.w,x
	inx
	inx
	bra CapTail
CapTailDone:
	lda #CAP_WORDS
	sta cap_last
CapUpload:
	plb
	sep #$20
	.accu 8
	lda #$80
	sta $2100
	lda #$09
	sta $4300
	lda #$18
	sta $4301
	ldx #Mode7Zero
	stx $4302
	lda #:Mode7Zero
	sta $4304
	ldx #$8000
	stx $4305
	ldx #$0000
	stx $2116
	lda #$80
	sta $2115
	lda #$01
	sta $420b
	rep #$20
	.accu 16
	lda cap_last
	asl a
	sta $4305
	lda #$3000
	sta $4302
	ldx #$0000
	stx $2116
	sep #$20
	.accu 8
	lda #$7e
	sta $4304
	lda #$01
	sta $4300
	lda #$18
	sta $4301
	lda #$80
	sta $2115
	lda #$01
	sta $420b

	stz $211a
	lda #$c0
	sta $211a
	stz $2106
	stz $212d
	stz $2130
	stz $2131
	stz $2133
	lda #$07
	sta $2105
	lda #$01
	sta $212c
	rep #$20
	.accu 16
	lda cap_finex
	clc
	adc #CAP_MARGIN*8
	sta cap_tx
	clc
	adc #128
	sta cap_src
	lda cap_finey
	clc
	adc #CAP_MARGIN*8
	sta cap_dest
	clc
	adc #112
	sta cap_col
	sep #$20
	.accu 8
	lda cap_tx
	sta $210d
	lda cap_tx+1
	sta $210d
	lda cap_dest
	sta $210e
	lda cap_dest+1
	sta $210e
	lda cap_src
	sta $211f
	lda cap_src+1
	sta $211f
	lda cap_col
	sta $2120
	lda cap_col+1
	sta $2120
	lda #$00
	sta $211b
	lda #$01
	sta $211b
	stz $211c
	stz $211c
	stz $211d
	stz $211d
	lda #$00
	sta $211e
	lda #$01
	sta $211e
	jsr ClearOam
	.accu 8
	plp
	rts

; 16-bit A is the Mode 7 index. X is the field character. DB is $7E.
CopyTile:
	php
	rep #$30
	.accu 16
	.index 16
	phx
	and #$00ff
	asl a
	asl a
	asl a
	asl a
	asl a
	asl a
	asl a
	tay
	pla
	asl a
	asl a
	asl a
	asl a
	asl a
	asl a
	tax
	lda #64
	sta cap_dest
CopyByte:
	sep #$20
	.accu 8
	lda.l StoryPix,x
	rep #$20
	.accu 16
	and #$00ff
	xba
	sta $3000.w,y
	inx
	iny
	iny
	dec cap_dest
	bne CopyByte
	plp
	rts

; Map word for the first column of cap_row. Saves the row base in cap_src.
CapRowPtr:
	rep #$30
	.accu 16
	.index 16
	lda camera_y
	lsr a
	lsr a
	lsr a
	clc
	adc cap_row
	sec
	sbc #CAP_MARGIN
	and #$003f
	asl a
	asl a
	asl a
	asl a
	asl a
	asl a
	asl a
	sta cap_src
	lda camera_x
	lsr a
	lsr a
	lsr a
	sec
	sbc #CAP_MARGIN
	and #$003f
	sta cap_tx
	asl a
	clc
	adc cap_src
	clc
	adc cap_map
	sta $0004
	sep #$20
	.accu 8
	lda cap_map+2
	adc #$00
	sta $0006
	rep #$20
	.accu 16
	rts

CapWrap:
	rep #$20
	.accu 16
	lda cap_src
	clc
	adc cap_map
	sta $0004
	sep #$20
	.accu 8
	lda cap_map+2
	adc #$00
	sta $0006
	rep #$20
	.accu 16
	rts
