; Copy the visible field, plus a margin for the zoom, into Mode 7 VRAM.
; NMI is already off. The field stays on screen while the bytes are built.
; Forced blank covers only the VRAM clear and the upload.
;
; Mode 7 keeps the tile number in the low byte of each word and the pixel in
; the high byte. Tile 0 stays black, so the area outside the picture is empty.
; A captured tile uses entries 1..255. The picture is 53 by 49 tiles, with the
; current screen inset by 10 tiles so the scale can open up without a border.
; Story maps are packed into a 64 by 64 character field. Cells past the map
; stay character 0, which is grass, so the margin has to treat those cells as
; empty instead of copying them.

; Direct-page scratch is released before CaptureFieldActors uses it.
.define cap_atlas $90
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
	lda shown_x
	and #$0007
	sta cap_finex
	lda shown_y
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
	; StoryHeads has 32 bytes/map, StoryGfx has 16. A zero atlas bank
	; selects the original terrain renderer, including animated water.
	rep #$20
	.accu 16
	txa
	lsr a
	tax
	lda.l StoryGfx+10,x
	sta cap_atlas
	sep #$20
	.accu 8
	lda.l StoryGfx+12,x
	sta cap_atlas+2
	lda.l StoryGfx+15,x
	beq CapMapReady
	lda.l festival_flags
	and #FEST_MENDED
	beq CapMapReady
	lda.l StoryGfx+15,x
	sta cap_map+2
	rep #$20
	.accu 16
	lda.l StoryGfx+13,x
	sta cap_map
CapMapReady:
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
	lda #$0000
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
	; Towns have more unique characters than a Mode 7 screen holds.
	; Keep the same projection, but only two extra tiles around the
	; 33x29 visible area. The packer checks every such window.
	lda cap_atlas
	beq CapBounds
	lda cap_row
	cmp #8
	bcc CapOutside
	cmp #41
	bcs CapOutside
	lda cap_col
	cmp #8
	bcc CapOutside
	cmp #45
	bcs CapOutside
CapBounds:
	; Unwrapped coordinates past the packed map are grass character 0.
	lda map_h
	asl a
	cmp cap_uy
	bcc CapOutside
	beq CapOutside
	lda map_w
	asl a
	cmp cap_ux
	bcc CapOutside
	beq CapOutside
	lda [$0004]
	and #$03ff
	tax
	jsr CapStep
	.accu 16
	bra CapFetch
CapOutside:
	jsr CapStep
	.accu 16
	sep #$20
	.accu 8
	lda #0
	bra CapStore
CapStep:
	rep #$30
	.accu 16
	.index 16
	inc cap_ux
	inc cap_tx
	lda cap_tx
	and #$003f
	sta cap_tx
	and #$001f
	beq CapAdvanceWrap
	inc $0004
	inc $0004
	rts
CapAdvanceWrap:
	jmp CapWrap
CapFetch:
	sep #$20
	.accu 8
	lda $2000.w,x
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
	jsl CaptureFieldActors
	rep #$30
	.accu 16
	.index 16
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
	bcc CapPatchStart
	asl a
	sta cap_src
	lda cap_last
	asl a
	tax
	lda #$0000
CapTail:
	cpx cap_src
	bcs CapTailDone
	; Zero the unused words before patching their map bytes.
	sta $3000.w,x
	inx
	inx
	bra CapTail
CapTailDone:
	lda #CAP_WORDS
	sta cap_last
CapPatchStart:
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

CapUpload:
	plb
	sep #$20
	.accu 8
	; Begin on a fresh blank. Clear only the unused VRAM suffix so the
	; clear plus the upload always total 32 KiB and fit in one refresh.
CapWaitDisplay:
	lda $4212
	bmi CapWaitDisplay
CapWaitBlank:
	lda $4212
	bpl CapWaitBlank
	lda #$80
	sta $2100
	ldx cap_last
	cpx #$4000
	beq CapSend
	stx $2116
	rep #$20
	.accu 16
	lda #$4000
	sec
	sbc cap_last
	asl a
	sta $4305
	sep #$20
	.accu 8
	lda #$09
	sta $4300
	lda #$18
	sta $4301
	ldx #Mode7Zero
	stx $4302
	lda #:Mode7Zero
	sta $4304
	lda #$80
	sta $2115
	lda #$01
	sta $420b
CapSend:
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
	dec a ; match the field scroll register, which starts on scanline one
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
	; OBJ is disabled for the zoom. Battle setup clears OAM in forced blank.
	plp
	rtl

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
	; Packed LoROM addresses are nonzero. Preserve A as the tile offset.
	ldx cap_atlas
	beq CopyTerrain
	tyx
	tay
	lda #64
	sta cap_dest
CopyAtlasByte:
	sep #$20
	.accu 8
	lda [cap_atlas],y
	rep #$20
	.accu 16
	and #$ff
	xba
	sta $3000.w,x
	inx
	inx
	iny
	dec cap_dest
	bne CopyAtlasByte
	plp
	rts
CopyTerrain:
	.accu 16
	cmp #STORY_ANIM_OFFSET
	bcc CopyStatic
	; Tiles past the river block are ordinary field art. The well, the
	; lantern crates, and anything stamped after the water live there.
	cmp #STORY_ANIM_END
	bcs CopyStatic
	pha
	sep #$20
	.accu 8
	lda shown_anim
	rep #$20
	.accu 16
	and #$00ff
	beq CopyFrameZero
	dec a
	asl a
	tax
	pla
	sec
	sbc #STORY_ANIM_OFFSET
	clc
	adc.l StoryAnimPixOff,x
	tax
	lda #64
	sta cap_dest
CopyAnimByte:
	sep #$20
	.accu 8
	lda.l StoryAnimPix,x
	rep #$20
	.accu 16
	and #$00ff
	xba
	sta $3000.w,y
	inx
	iny
	iny
	dec cap_dest
	bne CopyAnimByte
	plp
	rts
CopyFrameZero:
	pla
CopyStatic:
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
	lda shown_y
	lsr a
	lsr a
	lsr a
	clc
	adc cap_row
	sec
	sbc #CAP_MARGIN
	sta cap_uy
	; BG1SC selects four 32x32 screens, each $800 bytes. Map Y bit 5
	; selects the bottom pair and X bit 5 selects the right screen.
	and #$003f
	cmp #32
	bcc CapTop
	clc
	adc #32 ; rows 32..63 become 64..95
CapTop:
	asl a
	asl a
	asl a
	asl a
	asl a
	asl a
	clc
	adc cap_map
	sta cap_src
	lda shown_x
	lsr a
	lsr a
	lsr a
	sec
	sbc #CAP_MARGIN
	sta cap_ux
	and #$003f
	sta cap_tx
CapWrap:
	.accu 16
	lda cap_tx
	and #$001f
	asl a
	clc
	adc cap_src
	sta $0004
	lda cap_tx
	and #32
	beq CapLeft
	lda $0004
	clc
	adc #$0800
	sta $0004
CapLeft:
	; All four screens are packed in one LoROM bank.
	sep #$20
	.accu 8
	lda cap_map+2
	sta $0006
	rep #$20
	.accu 16
	rts
