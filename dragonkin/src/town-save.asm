; Three 2 KiB records in 8 KiB of LoROM SRAM. v5 appends map, facing and
; both 24-bit field coordinates. v6 adds the campaign state. Commit magic last.
.define DIARY_SRAM $700000
.define diary_version $700002
.define diary_crc $700004
.define diary_payload $700006
.define DIARY_MAGIC $d16a
.define DIARY_VERSION 6
.define DIARY_V4_SIZE 154
.define DIARY_V3_SIZE 139
.define DIARY_V2_SIZE 126
.define DIARY_V1_SIZE 107
.define DIARY_LEVEL_OFFSET 19
.define DIARY_DAY_OFFSET 55
.define DIARY_LOCATION diary_record+DIARY_V4_SIZE
.define DIARY_V5_SIZE DIARY_V4_SIZE+8
.define DIARY_V6_SIZE DIARY_V5_SIZE+8
; Unused tail of the 8 KiB SRAM, after the three 2 KiB diary records.
.define DIARY_LAST_SLOT $701800
.define DIARY_LAST_MARK $701801
.define DIARY_LAST_MAGIC $a5

; Scan all three diary slots before leaving the title (or starting dev mode)
; so the caller knows up front whether CONTINUE or a fresh start comes next.
TitleCheckSaves:
	php
	sep #$30
	.accu 8
	.index 8
	lda #0
	sta.l title_has_save
	sta.l diary_slot
TitleCheckLoop:
	lda.l diary_slot
	jsr DiaryOffset
	jsr DiaryValidate
	sep #$30
	.accu 8
	.index 8
	bcs TitleFoundSave
	lda.l diary_slot
	inc a
	sta.l diary_slot
	cmp #3
	bcc TitleCheckLoop
	plp
	rtl
TitleFoundSave:
	lda #1
	sta.l title_has_save
	plp
	rtl

; The title has initialized a fresh field. Offer only validated saves.
; Cancel keeps the new game and never writes SRAM.
DiaryContinue:
	.accu 8
	.index 8
	lda #0
	sta.l diary_continue
	sta.l diary_notice
	lda.l title_has_save
	beq DiaryContinueFresh
	jsr DiaryRecallSlot
	sta.l diary_slot
	jsr DiaryOffset
	jsr DiaryValidate
	sep #$30
	.accu 8
	.index 8
	bcs DiaryContinueOffer
	lda #0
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
DiaryContinueFresh:
	jsl Cards_Prologue
	jmp MorningScene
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
	jsr DiaryRecallSlot
	tax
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
	; Default YES for Save and Load; keep NO only for Delete (destructive).
	ldx #0
	lda.l diary_action
	cmp #2
	bne DiaryAskShow
	ldx #1
DiaryAskShow:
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
	cmp #3
	beq DiaryReveal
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
	sta.l diary_notice
	lda.l diary_continue
	beq DiaryExit
	lda #0
	sta.l diary_continue
	sta.l town_dialog
	jsl FadeToBlack
	jmp DiaryContinueFresh
DiaryExit:
	lda #0
	sta.l diary_continue
	sta.l diary_notice
	jsr TownClose
	rtl

DiaryReveal:
	jsl FadeToBlack
	lda #0
	sta.l diary_continue
	sta.l field_ui
	sta.l town_dialog
	jsl RevealLoadedField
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
	cmp #1
	beq DiaryKnownVersion
	cmp #2
	beq DiaryKnownVersion
	cmp #3
	beq DiaryKnownVersion
	cmp #4
	beq DiaryKnownVersion
	cmp #5
	beq DiaryKnownVersion
	cmp #DIARY_VERSION
	bne DiaryInvalid
DiaryKnownVersion:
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
	ldy #DIARY_V6_SIZE
	lda.l diary_version,x
	cmp #5
	bne DiaryCheckFourth
	ldy #DIARY_V5_SIZE
	bra DiaryHashStart
DiaryCheckFourth:
	cmp #4
	bne DiaryCheckThird
	ldy #DIARY_V4_SIZE
	bra DiaryHashStart
DiaryCheckThird:
	cmp #3
	bne DiaryEarlier
	ldy #DIARY_V3_SIZE
	bra DiaryHashStart
DiaryEarlier:
	cmp #2
	bne DiaryCheckFirst
	ldy #DIARY_V2_SIZE
	bra DiaryHashStart
DiaryCheckFirst:
	cmp #1
	bne DiaryHashStart
	ldy #DIARY_V1_SIZE
DiaryHashStart:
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
	sep #$20
	.accu 8
	lda map_id
	sta.l DIARY_LOCATION
	lda facing
	sta.l DIARY_LOCATION+1
	ldx #5
DiarySavePosition:
	lda player_x,x
	sta.l DIARY_LOCATION+2,x
	dex
	bpl DiarySavePosition
	rep #$20
	.accu 16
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
	cpy #DIARY_V6_SIZE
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
	sep #$20
	.accu 8
	jsr DiaryRememberSlot
	rep #$20
	.accu 16
	lda #2
	rts
DiaryRead:
	jsr DiaryValidate
	bcs DiaryLoadValid
	jmp DiaryReadFailed
DiaryLoadValid:
	lda.l diary_version,x
	pha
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
	cpy #DIARY_V6_SIZE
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
	pla
	cmp #DIARY_VERSION
	beq DiaryRestoreV6
	cmp #5
	beq DiaryRestoreV5
	cmp #4
	beq DiaryRestored
	pha
	sep #$20
	.accu 8
	ldx #GEAR_COUNT-1
	lda #0
DiaryClearGear:
	sta.l gear_stock,x
	dex
	bpl DiaryClearGear
	rep #$20
	.accu 16
	pla
	cmp #2
	bne DiaryCheckOld
	sep #$20
	.accu 8
	jsr ReserveInit
	bra DiaryRestored
DiaryCheckOld:
	.accu 16
	cmp #1
	bne DiaryRestored
	; Ignore all unchecksummed bytes beyond the old v1 payload.
	sep #$20
	.accu 8
	jsr LegacyCampaignInit
DiaryRestored:
	jsl CampaignMigrateLegacy
	sep #$20
	.accu 8
	stz facing
	bra DiaryFinishRead
DiaryRestoreV6:
	jsr CampaignRestore
	bra DiaryRestorePosition
DiaryRestoreV5:
	; Deprecated compatibility for version 5 diaries.
	jsl CampaignMigrateLegacy
DiaryRestorePosition:
	sep #$20
	.accu 8
	lda.l DIARY_LOCATION
	sta map_id
	lda.l DIARY_LOCATION+1
	sta facing
	ldx #5
DiaryLoadPosition:
	lda.l DIARY_LOCATION+2,x
	sta player_x,x
	dex
	bpl DiaryLoadPosition
DiaryFinishRead:
	jsr CountParty
	sep #$20
	.accu 8
	jsr DiaryRememberSlot
	rep #$20
	.accu 16
	lda #3
	rts

; Last successful load or save. A missing mark leaves slot 1 selected.
DiaryRecallSlot:
	.accu 8
	.index 8
	lda.l DIARY_LAST_MARK
	cmp #DIARY_LAST_MAGIC
	bne DiaryRecallNone
	lda.l DIARY_LAST_SLOT
	cmp #3
	bcc DiaryRecallDone
DiaryRecallNone:
	lda #0
DiaryRecallDone:
	rts

DiaryRememberSlot:
	.accu 8
	lda.l diary_slot
	sta.l DIARY_LAST_SLOT
	lda #DIARY_LAST_MAGIC
	sta.l DIARY_LAST_MARK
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
	beq DiaryAfterTitle
	TownText 4, 5, DiaryContinueTitle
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
DiaryComposeDone:
	plp
	rtl
DiaryComposeConfirm:
	lda.l diary_action
	rep #$30
	.accu 16
	.index 16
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
