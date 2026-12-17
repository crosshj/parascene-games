; Three 2 KiB records in 8 KiB of LoROM SRAM. Version 1 serializes only
; persistent rules state and town data. The signature is committed last.
.define DIARY_SRAM $700000
.define diary_version $700002
.define diary_crc $700004
.define diary_payload $700006
.define DIARY_MAGIC $d16a
.define DIARY_VERSION 1
.define DIARY_LEVEL_OFFSET 19
.define DIARY_DAY_OFFSET 55
.define DIARY_SIZE DIARY_DAY_OFFSET+TOWN_STATE_BYTES

; The title has initialized a fresh field. Offer only validated saves.
; Cancel keeps the new game and never writes SRAM.
DiaryContinue:
	.accu 8
	.index 8
	lda #0
	sta.l diary_continue
	sta.l diary_notice
	sta.l diary_slot
DiaryContinueCheck:
	lda.l diary_slot
	jsr DiaryOffset
	jsr DiaryValidate
	sep #$30
	.accu 8
	.index 8
	bcs DiaryContinueOffer
	lda.l diary_slot
	inc a
	sta.l diary_slot
	cmp #3
	bcc DiaryContinueCheck
	rtl
DiaryContinueOffer:
	lda #1
	sta.l diary_action
	sta.l diary_continue
	lda.l diary_slot
	tay
	lda #TOWN_DIARY_SLOTS
	jmp TownOpenDialog

DiaryInput:
	.accu 8
	.index 8
	lda edge+1
	bpl DiaryDirection
	jmp DiaryBack
DiaryDirection:
	and #$0f
	beq DiaryAccept
	ldy #4
	lda.l town_dialog
	cmp #TOWN_DIARY_CONFIRM
	bne DiaryMove
	ldy #2
DiaryMove:
	lda edge+1
	and #$0a
	beq DiaryMoveNext
	lda.l ui_row
	bne DiaryPrevious
	tya
DiaryPrevious:
	dec a
	bra DiaryMoved
DiaryMoveNext:
	sty $90
	lda.l ui_row
	inc a
	cmp $90
	bcc DiaryMoved
	lda #0
DiaryMoved:
	sta.l ui_row
DiaryRepaint:
	jsl FieldMenuCompose
	rtl
DiaryAccept:
	lda edge
	bmi DiaryPressed
	rtl
DiaryPressed:
	lda.l town_dialog
	cmp #TOWN_DIARY_CONFIRM
	beq DiaryConfirm
	lda.l ui_row
	cmp #3
	beq DiaryBack
	ldx #0
	txa
	sta.l diary_notice
	lda.l town_dialog
	cmp #TOWN_DIARY_SLOTS
	beq DiaryChooseSlot
	lda.l ui_row
	sta.l diary_action
	lda #TOWN_DIARY_SLOTS
	bra DiaryShow
DiaryChooseSlot:
	lda.l ui_row
	sta.l diary_slot
	lda.l diary_action
	beq DiaryAsk
	lda.l diary_slot
	jsr DiaryOffset
	jsr DiaryValidate
	sep #$30
	.accu 8
	.index 8
	bcs DiaryAsk
	lda #1
	sta.l diary_notice
	bra DiaryRepaint
DiaryAsk:
	ldx #1
	lda #TOWN_DIARY_CONFIRM
	bra DiaryShow
DiaryConfirm:
	lda.l ui_row
	bne DiaryBack
	jsr DiaryApply
	sep #$30
	.accu 8
	.index 8
	beq DiaryBack
	sta.l diary_notice
	lda.l diary_continue
	bne DiaryClose
	ldx #0
	lda #TOWN_DIARY
	bra DiaryShow
DiaryBack:
	ldx #0
	lda.l town_dialog
	cmp #TOWN_DIARY
	beq DiaryClose
	cmp #TOWN_DIARY_CONFIRM
	bne DiaryBackToMain
	lda.l diary_slot
	tax
	lda #TOWN_DIARY_SLOTS
	bra DiaryShow
DiaryBackToMain:
	lda.l diary_continue
	bne DiaryClose
	lda.l diary_action
	tax
	lda #TOWN_DIARY
DiaryShow:
	sta.l town_dialog
	txa
	sta.l ui_row
	jmp DiaryRepaint
DiaryClose:
	lda #0
	sta.l diary_continue
	jsr TownClose
	rtl

; A is the slot index. A and X are 16-bit on return.
DiaryOffset:
	rep #$30
	.accu 16
	.index 16
	and #$00ff
	xba
	asl a
	asl a
	asl a
	tax
	rts

DiaryValidate:
	lda.l DIARY_SRAM,x
	cmp #DIARY_MAGIC
	bne DiaryInvalid
	lda.l diary_version,x
	cmp #DIARY_VERSION
	bne DiaryInvalid
	jsr DiaryChecksum
	cmp.l diary_crc,x
	bne DiaryInvalid
	sec
	rts
DiaryInvalid:
	clc
	rts

DiaryChecksum:
	phx
	ldy #DIARY_SIZE
	lda #$ffff
	sta $96
DiaryHashByte:
	lda.l diary_payload,x
	and #$00ff
	xba
	eor $96
	pha
	lda #8
	sta $9a
	pla
DiaryHashBit:
	asl a
	bcc DiaryHashNextBit
	eor #$1021
DiaryHashNextBit:
	dec $9a
	bne DiaryHashBit
	sta $96
	inx
	dey
	bne DiaryHashByte
	plx
	rts

; The staged ranges are all in WRAM bank $7f. MVN changes DB, so the caller
; saves and restores it around each group of copies.
.macro DiaryCopy args source, target, count
	ldx #(source & $ffff)
	ldy #(target & $ffff)
	lda #count-1
	mvn $7f,$7f
.endm

DiaryApply:
	lda.l diary_slot
	jsr DiaryOffset
	lda.l diary_action
	and #$00ff
	beq DiaryWrite
	cmp #1
	bne DiaryErase
	jmp DiaryRead
DiaryErase:
	lda #0
	sta.l DIARY_SRAM,x
	lda #4
	rts
DiaryWrite:
	phx
	phb
	DiaryCopy btl_hp, diary_record, 15
	DiaryCopy btl_gold, diary_record+15, 2
	DiaryCopy btl_gone, diary_record+17, 2
	DiaryCopy btl_level, diary_record+DIARY_LEVEL_OFFSET, 36
	DiaryCopy town_day, diary_record+DIARY_DAY_OFFSET, TOWN_STATE_BYTES
	plb
	plx
	lda #0
	sta.l DIARY_SRAM,x
	phx
	ldy #0
	sep #$20
	.accu 8
DiarySaveByte:
	phx
	tyx
	lda.l diary_record,x
	plx
	sta.l diary_payload,x
	inx
	iny
	cpy #DIARY_SIZE
	bcc DiarySaveByte
	rep #$20
	.accu 16
	plx
	lda #DIARY_VERSION
	sta.l diary_version,x
	jsr DiaryChecksum
	sta.l diary_crc,x
	lda #DIARY_MAGIC
	sta.l DIARY_SRAM,x
	lda #2
	rts
DiaryRead:
	jsr DiaryValidate
	bcc DiaryReadFailed
	ldy #0
	sep #$20
	.accu 8
DiaryReadByte:
	lda.l diary_payload,x
	phx
	tyx
	sta.l diary_record,x
	plx
	inx
	iny
	cpy #DIARY_SIZE
	bcc DiaryReadByte
	rep #$20
	.accu 16
	phb
	DiaryCopy diary_record, btl_hp, 15
	DiaryCopy diary_record+15, btl_gold, 2
	DiaryCopy diary_record+17, btl_gone, 2
	DiaryCopy diary_record+DIARY_LEVEL_OFFSET, btl_level, 36
	DiaryCopy diary_record+DIARY_DAY_OFFSET, town_day, TOWN_STATE_BYTES
	plb
	sep #$20
	.accu 8
	stz facing
	rep #$20
	.accu 16
	lda #3
	rts
DiaryReadFailed:
	lda #1
	rts

.macro DiarySlotLine args row, slot, text
	TownText row, 5, text
	sep #$10
	.index 8
	lda #slot
	jsr DiaryOffset
	jsr DiaryValidate
	bcs @valid\@
	TownText row, 14, DiaryEmpty
	bra @done\@
@valid\@:
	.accu 16
	.index 16
	lda.l diary_payload+DIARY_DAY_OFFSET,x
	pha
	lda.l diary_payload+DIARY_LEVEL_OFFSET,x
	and #$00ff
	pha
	TownText row, 14, DiaryMetadata
	sep #$10
	.index 8
	UiAt row, 16
	rep #$20
	.accu 16
	pla
	jsl TownDiaryNumber
	UiAt row, 24
	rep #$20
	.accu 16
	pla
	jsl TownDiaryNumber
@done\@:
	sep #$30
	.accu 8
	.index 8
.endm

DiaryCompose:
	php
	lda.l diary_continue
	beq DiaryNormalTitle
	TownText 4, 5, DiaryContinueTitle
	bra DiaryAfterTitle
DiaryNormalTitle:
	TownText 4, 5, DiaryTitle
DiaryAfterTitle:
	lda.l town_dialog
	cmp #TOWN_DIARY_CONFIRM
	bne DiaryComposeLists
	jmp DiaryComposeConfirm
DiaryComposeLists:
	cmp #TOWN_DIARY
	bne DiaryComposeSlots
	TownText 9, 5, DiarySave
	TownText 12, 5, DiaryLoad
	TownText 15, 5, DiaryDelete
	jmp DiaryComposeCancel
DiaryComposeSlots:
	DiarySlotLine 9, 0, DiarySlotOne
	DiarySlotLine 12, 1, DiarySlotTwo
	DiarySlotLine 15, 2, DiarySlotThree
DiaryComposeCancel:
	lda.l diary_continue
	beq DiaryNormalCancel
	TownText 18, 5, DiaryNewGame
	bra DiaryAfterCancel
DiaryNormalCancel:
	TownText 18, 5, DiaryCancel
DiaryAfterCancel:
	lda.l ui_row
	and #3
	rep #$20
	.accu 16
	and #$00ff
	asl a
	tax
	lda.l DiaryCursorCells,x
	tax
	sep #$20
	.accu 8
	lda #$3e
	sta.l ui_text,x
	lda.l diary_notice
	beq DiaryComposeDone
	rep #$20
	.accu 16
	and #$00ff
	asl a
	tax
	lda.l DiaryMessages-2,x
	tay
	ldx #22*32+5
	sep #$20
	.accu 8
	jsr TownCopyText
DiaryComposeDone:
	plp
	rtl
DiaryComposeConfirm:
	lda.l diary_action
	rep #$20
	.accu 16
	and #$00ff
	asl a
	tax
	lda.l DiaryQuestions,x
	tay
	ldx #8*32+5
	sep #$20
	.accu 8
	jsr TownCopyText
	TownText 14, 7, TownYes
	TownText 14, 19, TownNo
	ldx #14*32+5
	lda.l ui_row
	beq DiaryComposeMark
	ldx #14*32+17
DiaryComposeMark:
	lda #$3e
	sta.l ui_text,x
	bra DiaryComposeDone

DiaryContinueTitle: .db "CONTINUE", 0
DiaryNewGame: .db "NEW GAME", 0
DiaryTitle: .db "KAEL'S DIARY", 0
DiarySave: .db "SAVE GAME", 0
DiaryLoad: .db "LOAD GAME", 0
DiaryDelete: .db "DELETE SAVE", 0
DiaryCancel: .db "CANCEL", 0
DiarySlotOne: .db "SLOT 1", 0
DiarySlotTwo: .db "SLOT 2", 0
DiarySlotThree: .db "SLOT 3", 0
DiaryEmpty: .db "EMPTY", 0
DiaryMetadata: .db "LV       DAY", 0
DiaryAskSave: .db "WRITE TO THIS SAVE SLOT?", 0
DiaryAskLoad: .db "LOAD THIS SAVE?", 0
DiaryAskDelete: .db "DELETE THIS SAVE?", 0
DiaryUnavailable: .db "EMPTY OR INVALID SLOT", 0
DiarySaved: .db "GAME SAVED", 0
DiaryLoaded: .db "GAME LOADED", 0
DiaryDeleted: .db "SAVE DELETED", 0

DiaryCursorCells: .dw 9*32+3, 12*32+3, 15*32+3, 18*32+3
DiaryQuestions:
	.dw DiaryAskSave-TownTextStart, DiaryAskLoad-TownTextStart, DiaryAskDelete-TownTextStart
DiaryMessages:
	.dw DiaryUnavailable-TownTextStart, DiarySaved-TownTextStart
	.dw DiaryLoaded-TownTextStart, DiaryDeleted-TownTextStart
