; Field presentation. These callers use the shared party rules; no stat writes.
.macro UiAt
	rep #$20
	.accu 16
	lda #(ui_text & $ffff)+\1*32+\2
	sta line_c
	sep #$20
	.accu 8
	lda #$7f
	sta line_c+2
.endm
.macro UiText
	UiAt \1, \2
	rep #$20
	.accu 16
	lda #\3
	sta src_c
	sep #$20
	.accu 8
	lda #:\3
	sta src_c+2
	jsr UiWrite
.endm
.macro UiByte
	UiAt \1, \2
	lda.l \3
	rep #$20
	.accu 16
	and #$00ff
	jsr UiNumber
.endm
.macro UiWord
	UiAt \1, \2
	rep #$20
	.accu 16
	lda.l \3
	jsr UiNumber
.endm

.macro UiByteX
	UiAt \1, \2
	lda.l \3,x
	rep #$20
	.accu 16
	and #$00ff
	jsr UiNumber
.endm
.macro UiWordX
	UiAt \1, \2
	rep #$20
	.accu 16
	lda.l \3,x
	jsr UiNumber
.endm

DirectorRestParty:
	jsr CoreRest
	rtl

; Carry set consumes this frame's field input.
FieldControls:
	sep #$30
	.accu 8
	.index 8
	jsl DirectorUpdate
	bcc FieldNormal
	rtl
FieldNormal:
	lda.l rest_phase
	beq FieldNotResting
	jsr RestInput
	rtl
FieldNotResting:
	lda.l field_ui
	beq FieldTryOpen
	cmp #TOWN_UI
	beq FieldTownInput
	jsr FieldMenuInput
	sec
	rtl
FieldTownInput:
	jsl TownInput
	sec
	rtl
FieldTryOpen:
	lda sign_open
	beq FieldCheckObject
	cmp #SPEECH_OPEN
	bcc FieldBoardCheck
	jsl SceneInput
	sec
	rtl
FieldBoardCheck:
	cmp #JOB_BOARD_OPEN
	bne FieldControlsFree
	jsl TownBoardInput
	rtl
FieldCheckObject:
	jsr PressedA
	bcc FieldTryQuick
	jsl FrontTile
	jsl TownInteract
	bcs FieldControlsUsed
FieldTryQuick:
	lda edge+1
	and #$10
	beq FieldControlsFree
	lda #0
	sta.l ui_dirty
	lda toast_time
	sta.l ui_toast
	lda #1
	sta.l field_ui
	lda #0
	sta.l ui_row
	sta.l ui_ally
	sta.l ui_reason
	jsl FieldMenuCompose
FieldControlsUsed:
	sec
	rtl
FieldControlsFree:
	clc
	rtl

; 1 quick menu, 5 party, 6 character commands, 4 status, 2 items, 3 target.
; B backs up one level. Start closes from the quick menu.
; Inventory, Config, and Skills stay visible and do not confirm.
FieldMenuInput:
	lda.l field_ui
	cmp #MAP_UI
	bne UiStandardInput
	jsl ChartInput
	rts
UiStandardInput:
	lda edge
	ora edge+1
	bne UiInputActive
	rts
UiInputActive:
	jsr PressedB
	bcc FarBranchfieldmenu0
	jmp UiBack
FarBranchfieldmenu0:
	lda.l field_ui
	cmp #1
	bne UiSubmenu
	lda edge+1
	and #$10
	beq FarBranchfieldmenu1
	jmp UiClose
FarBranchfieldmenu1:
UiSubmenu:
	lda.l field_ui
	cmp #4
	bne UiVertical
	lda edge+1
	and #3
	beq UiConfirm
	lda edge+1
	and #2
	beq UiStatusRight
	lda.l ui_ally
	bne UiStatusPrev
	lda.l party_count
UiStatusPrev:
	dec a
	bra UiStatusStore
UiStatusRight:
	lda.l ui_ally
	inc a
	cmp.l party_count
	bcc UiStatusStore
	lda #0
UiStatusStore:
	sta.l ui_ally
	bra UiConfirm
UiVertical:
	lda edge+1
	and #$0c
	beq UiConfirm
	lda #0
	sta.l ui_reason
	lda.l field_ui
	tax
	cpx #3
	beq UiPartyCount
	cpx #5
	bne UiFixedCount
UiPartyCount:
	lda.l party_count
	bra UiCountReady
UiFixedCount:
	lda.l UiRowCount,x
	beq UiConfirm
UiCountReady:
	sta $98
	lda edge+1
	and #8
	beq UiMoveDown
	lda.l ui_row
	bne UiMoveUpOne
	lda $98
UiMoveUpOne:
	dec a
	bra UiMoveStore
UiMoveDown:
	lda.l ui_row
	inc a
	cmp $98
	bcc UiMoveStore
	lda #0
UiMoveStore:
	sta.l ui_row
UiConfirm:
	jsr PressedA
	bcs FarBranchfieldmenu2
	jmp UiRepaint
FarBranchfieldmenu2:
	lda.l field_ui
	cmp #1
	bne UiConfirmNotQuick
	jmp UiQuickConfirm
UiConfirmNotQuick:
	cmp #5
	bne UiConfirmNotParty
	jmp UiPartyConfirm
UiConfirmNotParty:
	cmp #6
	bne UiConfirmNotCommand
	jmp UiCommandConfirm
UiConfirmNotCommand:
	cmp #2
	bne UiConfirmNotItem
	jmp UiItemConfirm
UiConfirmNotItem:
	cmp #3
	bne UiConfirmIdle
	jmp UiTargetConfirm
UiConfirmIdle:
	jmp UiRepaint
UiQuickConfirm:
	lda.l ui_row
	beq UiOpenPartyScreen
	cmp #2
	bne UiQuickOther
	jsl ChartOpen
	rts
UiQuickOther:
	cmp #3
	beq UiOpenJournal
	cmp #5
	beq UiOpenSave
	jmp UiRepaint
UiOpenJournal:
	jsl FestivalJournal
	rts
UiOpenSave:
	jsl TownOpenSave
	rts
UiOpenPartyScreen:
	lda #5
	sta.l field_ui
	lda #0
	sta.l ui_row
	sta.l ui_ally
	jsl OpenFieldScreen
	rts
UiPartyConfirm:
	lda.l ui_row
	sta.l ui_ally
	lda #6
	sta.l field_ui
	lda #0
	sta.l ui_row
	jmp UiRepaint
UiCommandConfirm:
	lda.l ui_row
	beq UiOpenStatus
	cmp #1
	bne UiOtherCommand
	jsl GearOpen
	rts
UiOtherCommand:
	cmp #3
	beq UiOpenItems
	cmp #4
	bne UiCommandInactive
	jsl FormationOpen
	rts
UiCommandInactive:
	jmp UiRepaint
UiOpenItems:
	lda #2
	sta.l field_ui
	lda #0
	sta.l ui_row
	jmp UiRepaint
UiOpenStatus:
	lda #4
	sta.l field_ui
	jmp UiRepaint
; Use Item is opened from a character command, so ui_ally is already the target.
UiItemConfirm:
	lda.l ui_row
	sta.l ui_item
	sta.l btl_arg
	tax
	lda.l btl_pot,x
	beq UiNoneLeft
	lda.l ui_ally
	sta.l btl_victim
	jsr CoreItem
	lda.l core_result
	bne UiItemReason
	lda #7
	bra UiItemReason
UiNoneLeft:
	lda #1
UiItemReason:
	sta.l ui_reason
	bra UiRepaint
UiTargetConfirm:
	lda.l ui_row
	sta.l btl_victim
	lda.l ui_item
	sta.l btl_arg
	jsr CoreItem
	lda.l core_result
	bne UiItemReason
	lda #7
	bra UiItemReason
UiRepaint:
	jsl FieldMenuCompose
	rts
UiBack:
	lda.l field_ui
	cmp #1
	bne UiBackNotClose
	jmp UiClose
UiBackNotClose:
	cmp #5
	beq UiBackQuick
	cmp #3
	beq UiBackItems
	cmp #2
	beq UiBackCommands
	cmp #4
	beq UiBackCommands
	cmp #6
	beq UiBackParty
	bra UiBackQuick
UiBackParty:
	lda #5
	sta.l field_ui
	lda.l ui_ally
	sta.l ui_row
	lda #0
	sta.l ui_reason
	jmp UiRepaint
UiBackItems:
	lda #2
	sta.l field_ui
	lda #0
	sta.l ui_row
	sta.l ui_reason
	jmp UiRepaint
UiBackCommands:
	lda.l field_ui
	cmp #2
	beq UiBackFromItems
	lda #6
	sta.l field_ui
	lda #0
	sta.l ui_row
	bra UiBackReason
UiBackFromItems:
	lda #6
	sta.l field_ui
	lda #3
	sta.l ui_row
UiBackReason:
	lda #0
	sta.l ui_reason
	jmp UiRepaint
UiBackQuick:
	lda #1
	sta.l field_ui
	lda #0
	sta.l ui_row
	sta.l ui_reason
	jsl CloseFieldScreen
	jsl FieldMenuCompose
	rts
UiClose:
	; The quick menu only uses sprites. The next VBlank removes them
	; without blanking the screen or reloading the field graphics.
	lda #0
	sta.l field_ui
	rts

FieldMenuCompose:
	php
	sep #$30
	.accu 8
	.index 8
	lda #0
	sta.l ui_dirty
	rep #$10
	.index 16
	ldx #0
	lda #$20
UiClearText:
	sta.l ui_text,x
	inx
	cpx #896
	bne UiClearText
	sep #$10
	.index 8
	lda.l field_ui
	cmp #1
	bne UiComposeFull
	jsr UiComposeQuick
	plp
	rtl
UiComposeFull:
	cmp #TOWN_UI
	bne UiComposeStandard
	jsl TownCompose
	jmp UiComposeFinish
UiComposeStandard:
	cmp #4
	bne UiComposeOther
	jsr UiStatus
	jmp UiComposeFinish
UiComposeOther:
	cmp #5
	beq UiComposeParty
	cmp #6
	beq UiComposeParty
	jmp UiComposeItems
UiComposeParty:
	jsr UiComposeRoster
	jmp UiComposeFinish
UiComposeItems:
	UiText 3, 3, CmdItem
	lda.l field_ui
	cmp #3
	bne FarBranchfieldmenu5
	jmp UiComposeTargets
FarBranchfieldmenu5:
	UiText 3, 21, UiCountWord
	UiText 6, 5, NamePotion
	UiByte 6, 21, btl_pot
	UiText 9, 5, NameHerb
	UiByte 9, 21, btl_herb
	UiText 12, 5, NameEther
	UiByte 12, 21, btl_ether
	lda.l ui_row
	jsr UiListLine
	jsr UiCursor
	UiText 24, 3, UiItemHelp
	jmp UiComposeReason
UiComposeTargets:
	UiAt 3, 9
	lda.l ui_item
	asl a
	tax
	rep #$20
	.accu 16
	lda.l ItemNameTable,x
	sta src_c
	sep #$20
	.accu 8
	lda #:ItemNameTable
	sta src_c+2
	jsr UiWrite
	lda.l ui_item
	cmp #2
	beq UiTargetMpTitle
	UiText 3, 25, UiHpWord
	bra UiTargetTitleDone
UiTargetMpTitle:
	UiText 3, 25, UiMpWord
UiTargetTitleDone:
	ldx #0
UiTargetLine:
	phx
	txa
	jsr UiListLine
	txa
	jsr UiCharacterName
	plx
	phx
	jsr UiTargetValue
	plx
	inx
	txa
	cmp.l party_count
	bne UiTargetLine
	lda.l ui_row
	jsr UiListLine
	jsr UiCursor
	UiText 24, 3, UiTargetHelp
UiComposeReason:
	jsr UiReason
UiComposeFinish:
	jsl CampaignPanel
	jsr UiExpand
	jsr DiaryNoticePopup
	lda #1
	sta.l ui_dirty
	plp
	rtl

; A row index into the Item or ally list. Leaves line_c at column 3.
UiListLine:
	sta $98
	asl a
	clc
	adc $98
	clc
	adc #6
	rep #$20
	.accu 16
	and #$00ff
	asl a
	asl a
	asl a
	asl a
	asl a
	clc
	adc #(ui_text & $ffff)+3
	sta line_c
	sep #$20
	.accu 8
	lda #$7f
	sta line_c+2
	rts
UiCursor:
	ldy #0
	lda #$3e
	sta [line_c],y
	rts

UiCharacterName:
	; Caller supplies character index in A and a line starting at column 3.
	inc line_c
	inc line_c
	tax
	lda.l active_ids,x
	asl a
	tax
	rep #$20
	.accu 16
	lda.l CharacterNameTable,x
	sta src_c
	sep #$20
	.accu 8
	lda #:CharacterNameTable
	sta src_c+2
	jmp UiWrite

UiTargetValue:
	; The chosen resource is visible beside every target's name.
	lda.l ui_item
	cmp #2
	beq UiTargetMp
	txa
	asl a
	tax
	rep #$20
	.accu 16
	lda.l btl_hp,x
	sta $a0
	lda.l btl_maxhp,x
	sta $a2
	bra UiTargetNumbers
UiTargetMp:
	lda.l btl_mp,x
	sta $a0
	stz $a1
	lda.l btl_maxmp,x
	sta $a2
	stz $a3
	rep #$20
	.accu 16
UiTargetNumbers:
	lda line_c
	clc
	adc #12
	sta line_c
UiFraction:
	lda $a0
	jsr UiNumber
	rep #$20
	.accu 16
	lda line_c
	clc
	adc #5
	sta line_c
	sep #$20
	.accu 8
	lda #$2f
	ldy #0
	sta [line_c],y
	inc line_c
	rep #$20
	.accu 16
	lda $a2
	jmp UiCompactNumber

UiStatus:
	lda.l ui_ally
	sta.l btl_actor
	jsr CoreStatus
	UiAt 2, 6
	lda.l ui_ally
	jsr UiCharacterName
	UiText 2, 16, UiLevelWord
	lda.l ui_ally
	tax
	UiByteX 2, 19, btl_level
	UiText 2, 29, UiCursorMark
	UiText 7, 3, UiHpWord
	UiAt 7, 14
	lda.l ui_ally
	asl a
	tax
	rep #$20
	.accu 16
	lda.l btl_hp,x
	sta $a0
	lda.l btl_maxhp,x
	sta $a2
	jsr UiFraction
	UiText 9, 3, UiMpWord
	UiAt 9, 14
	lda.l ui_ally
	tax
	rep #$20
	.accu 16
	lda.l btl_mp,x
	and #$ff
	sta $a0
	lda.l btl_maxmp,x
	and #$ff
	sta $a2
	jsr UiFraction
	UiText 11, 3, UiAttackWord
	UiWord 11, 14, core_attack
	UiText 13, 3, UiDefenseWord
	UiWord 13, 14, core_defense
	UiText 15, 3, UiExpWord
	UiAt 15, 14
	lda.l ui_ally
	asl a
	tax
	rep #$20
	.accu 16
	lda.l btl_exp,x
	sta $a0
	lda.l core_needed
	sta $a2
	jsr UiFraction
	UiText 18, 3, UiWeaponWord
	UiAt 18, 11
	lda.l ui_ally
	tax
	lda.l btl_weapon,x
	jsr UiEquipmentName
	UiText 20, 3, UiArmorWord
	UiAt 20, 11
	lda.l ui_ally
	tax
	lda.l btl_armor,x
	jsr UiEquipmentName
	rts

; Six labels. The cursor sits on ui_row. The world stays up behind the sprite window.
UiComposeQuick:
	ldx #0
UiQuickLine:
	phx
	txa
	jsr UiListLine
	lda.l ui_row
	sta $98
	plx
	phx
	txa
	cmp $98
	bne UiQuickLabel
	jsr UiCursor
UiQuickLabel:
	inc line_c
	inc line_c
	txa
	asl a
	tax
	rep #$20
	.accu 16
	lda.l QuickNames,x
	sta src_c
	sep #$20
	.accu 8
	lda #:UiQuickParty
	sta src_c+2
	jsr UiWrite
	plx
	inx
	cpx #6
	bne UiQuickLine
	rts

; Column titles, four rows, and the crowns total. Commands cover the right side when open.
UiComposeRoster:
	UiText 2, 6, UiPartyTitle
	UiText 2, 16, UiLevelWord
	UiText 2, 24, UiHpWord
	ldx #0
UiRosterLine:
	phx
	txa
	sta $9a
	asl a
	clc
	adc $9a
	clc
	adc #5
	sta $98
	lda #1
	sta $99
	stz $9c
	lda.l field_ui
	cmp #5
	bne UiRosterMark
	lda.l ui_row
	cmp $9a
	bne UiRosterMark
	lda #$3e
	sta $9c
UiRosterMark:
	lda $9c
	jsr UiPoke
	lda #4
	sta $99
	jsr UiAtCell
	lda $9a
	jsr UiCharacterName
	; Command popup covers Lv/HP for the selected ally and the next row.
	lda.l field_ui
	cmp #6
	bne UiRosterStats
	lda.l ui_ally
	cmp $9a
	beq UiRosterSkipStats
	inc a
	cmp $9a
	beq UiRosterSkipStats
UiRosterStats:
	lda #16
	sta $99
	jsr UiAtCell
	ldx $9a
	lda.l btl_level,x
	rep #$20
	.accu 16
	and #$00ff
	jsr UiCompactNumber
	sep #$20
	.accu 8
	lda $9a
	asl a
	clc
	adc $9a
	clc
	adc #5
	sta $98
	lda #22
	sta $99
	jsr UiAtCell
	lda $9a
	asl a
	tax
	rep #$20
	.accu 16
	lda.l btl_hp,x
	sta $a0
	lda.l btl_maxhp,x
	sta $a2
	jsr UiCompactFraction
	sep #$20
	.accu 8
UiRosterSkipStats:
	plx
	inx
	txa
	cmp.l party_count
	beq UiRosterGold
	jmp UiRosterLine
UiRosterGold:
	UiAt 24, 22
	rep #$20
	.accu 16
	lda.l btl_gold
	jsr UiNumber
	sep #$20
	.accu 8
	UiText 24, 27, UiGoldMark
	lda.l field_ui
	cmp #6
	bne UiRosterDone
	jsr UiComposeCommands
UiRosterDone:
	rts

UiComposeCommands:
	; Clear a panel so expand turns it into solid fill, then draw the labels.
	lda.l ui_ally
	sta $9b
	asl a
	clc
	adc $9b
	clc
	adc #3
	sta $9a
	lda #0
	sta $9c
UiCommandClearRow:
	lda $9a
	clc
	adc $9c
	sta $98
	lda #15
	sta $99
	jsr UiAtCell
	ldy #0
	lda #$20
UiCommandClearCol:
	sta [line_c],y
	iny
	cpy #15
	bne UiCommandClearCol
	inc $9c
	lda $9c
	cmp #7
	bne UiCommandClearRow
	lda.l ui_ally
	sta $9b
	asl a
	clc
	adc $9b
	clc
	adc #4
	sta $9b
	ldx #0
UiCommandLine:
	phx
	txa
	clc
	adc $9b
	sta $98
	lda #17
	sta $99
	jsr UiAtCell
	lda.l ui_row
	sta $9c
	plx
	phx
	txa
	cmp $9c
	bne UiCommandLabel
	ldy #0
	lda #$3e
	sta [line_c],y
UiCommandLabel:
	inc line_c
	txa
	asl a
	tax
	rep #$20
	.accu 16
	lda.l CommandNames,x
	sta src_c
	sep #$20
	.accu 8
	lda #:UiStatusWord
	sta src_c+2
	jsr UiWrite
	plx
	phx
	cpx #2
	beq UiCommandDim
	cpx #4
	bne UiCommandNext
	lda.l ui_ally
	beq UiCommandDim
	lda.l roster_mask
	and #(1 << HERO_BRAM)
	bne UiCommandNext
UiCommandDim:
	jsr UiDim
UiCommandNext:
	plx
	inx
	cpx #5
	bne UiCommandLine
UiCommandDone:
	rts

; $98 is the row and $99 is the column. A is the character, or zero to leave the cell blank.
UiPoke:
	beq UiPokeSkip
	jsr UiAtCell
	ldy #0
	sta [line_c],y
	rts
UiPokeSkip:
	jsr UiAtCell
	rts

; Move line_c to row $98, column $99.
UiAtCell:
	pha
	lda $98
	rep #$20
	.accu 16
	and #$00ff
	asl a
	asl a
	asl a
	asl a
	asl a
	sta line_c
	lda $99
	and #$00ff
	clc
	adc line_c
	clc
	adc #ui_text & $ffff
	sta line_c
	sep #$20
	.accu 8
	lda #$7f
	sta line_c+2
	pla
	rts

; OR bit 7 across the label just written at line_c. Y is its length.
UiDim:
	cpy #0
	beq UiDimDone
	dey
	lda [line_c],y
	ora #$80
	sta [line_c],y
	cpy #0
	bne UiDim
UiDimDone:
	rts

; Current and max from $a0 and $a2, written as 32/64 rather than padded columns.
UiCompactFraction:
	.accu 16
	lda $a0
	jsr UiCompactNumber
	.accu 8
	lda #$2f
	sta [line_c],y
	iny
	rep #$20
	.accu 16
	tya
	and #$00ff
	clc
	adc line_c
	sta line_c
	lda $a2
	jmp UiCompactNumber

GearApplyFar:
	jsr CoreEquip
	rtl
GearNameFar:
	jsr UiEquipmentName
	rtl
UiEquipmentName:
	asl a
	tax
	rep #$20
	.accu 16
	lda.l EquipmentNameTable,x
	sta src_c
	sep #$20
	.accu 8
	lda #:EquipmentNameTable
	sta src_c+2
	jmp UiWrite

UiReason:
	lda.l ui_reason
	bne FarBranchfieldmenu6
	jmp UiReasonDone
FarBranchfieldmenu6:
	cmp #1
	bne UiReasonNotEmpty
	UiText 21, 3, MsgNone
	rts
UiReasonNotEmpty:
	cmp #2
	bne UiReasonNotFull
	UiText 21, 3, MsgFull
	rts
UiReasonNotFull:
	cmp #3
	bne UiReasonRecovered
	UiText 21, 3, UiFallen
	rts
UiReasonRecovered:
	UiText 21, 3, UiRecovered
UiReasonDone:
	rts

UiWrite:
	ldy #0
UiWriteChar:
	lda [src_c],y
	beq UiWriteDone
	sta [line_c],y
	iny
	cpy #28
	bne UiWriteChar
UiWriteDone:
	rts

; Five columns, a full 16-bit number, leading spaces and at least one digit.
TownDiaryNumber:
	jsr UiNumber
	rtl

UiNumber:
	.accu 16
	stz $a4
	bra UiNumberStart
UiCompactNumber:
	ldx #1
	stx $a4
UiNumberStart:
	sta $98
	stz $9e
	sep #$20
	.accu 8
	ldx #0
	ldy #0
UiDigit:
	rep #$20
	.accu 16
	stz $9c
UiDigitSubtract:
	lda $98
	cmp.l UiDivisors,x
	bcc UiDigitHave
	sec
	sbc.l UiDivisors,x
	sta $98
	inc $9c
	bra UiDigitSubtract
UiDigitHave:
	sep #$20
	.accu 8
	lda $9c
	bne UiDigitVisible
	lda $9e
	bne UiDigitZero
	cpx #8
	beq UiDigitZero
	lda $a4
	bne UiDigitNext
	lda #$20
	bra UiDigitStore
UiDigitVisible:
	lda #1
	sta $9e
UiDigitZero:
	lda $9c
	clc
	adc #$30
UiDigitStore:
	sta [line_c],y
	iny
UiDigitNext:
	inx
	inx
	cpx #10
	bne UiDigit
	rts
UiDivisors:
	.dw 10000, 1000, 100, 10, 1

UiExpand:
	rep #$30
	.accu 16
	.index 16
	ldx #0
	lda #MENU_FILL | $2c00
UiMapClear:
	sta.l ui_map,x
	inx
	inx
	cpx #2048
	bne UiMapClear
	lda #ui_map & $ffff
	sta $84
	sep #$20
	.accu 8
	lda #$7f
	sta $86
	rep #$20
	.accu 16
	ldx #0
UiExpandChar:
	lda.l ui_text,x
	and #$0080
	beq UiExpandInk
	lda #$3400
	bra UiExpandTone
UiExpandInk:
	lda #$2c00
UiExpandTone:
	sta $9e
	lda.l ui_text,x
	and #$007f
	phx
	tax
	sep #$20
	.accu 8
	lda.l MenuGlyph,x
	bne UiExpandGlyph
	lda #MENU_FILL
UiExpandGlyph:
	rep #$20
	.accu 16
	and #$00ff
	ora $9e
	sta $98
	plx
	txa
	asl a
	tay
	lda $98
	sta [$84],y
	inx
	cpx #896
	bne UiExpandChar
	ldx #0
UiFrameHorizontal:
	lda #MENU_T | $2c00
	sta.l ui_map,x
	lda #MENU_B | $2c00
	sta.l ui_map+27*64,x
	inx
	inx
	cpx #64
	bne UiFrameHorizontal
	ldx #64
UiFrameVertical:
	lda #MENU_L | $2c00
	sta.l ui_map,x
	lda #MENU_R | $2c00
	sta.l ui_map+62,x
	txa
	clc
	adc #64
	tax
	cpx #27*64
	bne UiFrameVertical
	lda #MENU_TL | $2c00
	sta.l ui_map
	lda #MENU_TR | $2c00
	sta.l ui_map+62
	lda #MENU_BL | $2c00
	sta.l ui_map+27*64
	lda #MENU_BR | $2c00
	sta.l ui_map+27*64+62
	; Separate header, content and controls with the window's silver rule.
	; Status keeps a clean panel: no header/footer rules.
	lda.l field_ui
	and #$00ff
	cmp #5
	beq UiPartyRules
	cmp #6
	beq UiPartyRules
	cmp #4
	beq UiDetailFrame
	ldy #5*64
	jsr UiRule
	ldy #22*64
	jsr UiRule
	bra UiDetailFrame
UiPartyRules:
	lda.l field_ui
	and #$00ff
	cmp #6
	beq UiPartyRulePopup
	ldy #3*64
	jsr UiRule
	bra UiPartyRuleFoot
UiPartyRulePopup:
	; Stop before the command box so the silver rule does not cut the popup.
	ldy #3*64
	jsr UiRuleLeft
UiPartyRuleFoot:
	ldy #22*64
	jsr UiRule
UiDetailFrame:
	lda.l field_ui
	and #$00ff
	cmp #5
	beq UiPartyFrames
	cmp #6
	bne UiTargetFrames
UiPartyFrames:
	jsr UiPartyBars
	lda.l field_ui
	and #$00ff
	cmp #6
	bne UiPartyPortraits
	jsr UiCommandBox
UiPartyPortraits:
	ldy #4*64+3*2
	lda.l party_count
	and #$ff
	tax
	lda #256
UiRosterPortrait:
	jsr UiPortrait
	clc
	adc #4
	pha
	tya
	clc
	adc #3*64
	tay
	pla
	dex
	bne UiRosterPortrait
	bra UiFrameDone
UiTargetFrames:
	cmp #3
	bne UiStatusFrame
	ldy #6*64+2
	lda.l party_count
	and #$ff
	tax
	lda #256
	bra UiRosterPortrait
UiStatusFrame:
	cmp #4
	bne UiFrameDone
	lda.l ui_ally
	and #$00ff
	asl a
	asl a
	clc
	adc #256
	ldy #2*64+5*2
	jsr UiPortrait
	jsr UiStatusChevron
UiFrameDone:
	sep #$30
	.accu 8
	.index 8
	rts

; Centered diary notice over the save screen. Scratch: $90 string, $92 width,
; $94 left, $96 top, $97 row, $98 column. Dialogs 32 and 33 are the diary lists.
DiaryNoticePopup:
	php
	sep #$30
	.accu 8
	.index 8
	lda.l field_ui
	cmp #TOWN_UI
	bne DiaryNoticeDone
	lda.l town_dialog
	cmp #32
	bcc DiaryNoticeDone
	cmp #34
	bcs DiaryNoticeDone
	lda.l diary_notice
	beq DiaryNoticeDone
	rep #$30
	.accu 16
	.index 16
	and #$00ff
	dec a
	asl a
	tax
	lda.l DiaryMessages,x
	sta $90
	tax
	ldy #0
DiaryNoticeLen:
	lda.l TownTextStart,x
	and #$00ff
	beq DiaryNoticeSized
	inx
	iny
	cpy #26
	bcc DiaryNoticeLen
DiaryNoticeSized:
	tya
	clc
	adc #4
	sta $92
	lda #32
	sec
	sbc $92
	lsr a
	sta $94
	lda #11
	sta $96
	sep #$30
	.accu 8
	.index 8
	lda #0
	sta $97
DiaryNoticeRow:
	lda #0
	sta $98
DiaryNoticeCol:
	jsr DiaryNoticeCell
	inc $98
	lda $98
	cmp $92
	bcc DiaryNoticeCol
	inc $97
	lda $97
	cmp #5
	bcc DiaryNoticeRow
DiaryNoticeDone:
	plp
	rts

DiaryNoticeCell:
	php
	sep #$20
	.accu 8
	lda $97
	bne DiaryNoticeNotTop
	lda $98
	bne DiaryNoticeTopInner
	lda #MENU_TL
	bra DiaryNoticeTile
DiaryNoticeTopInner:
	lda $92
	dec a
	cmp $98
	bne DiaryNoticeTopMid
	lda #MENU_TR
	bra DiaryNoticeTile
DiaryNoticeTopMid:
	lda #MENU_T
	bra DiaryNoticeTile
DiaryNoticeNotTop:
	cmp #4
	bne DiaryNoticeMid
	lda $98
	bne DiaryNoticeBotInner
	lda #MENU_BL
	bra DiaryNoticeTile
DiaryNoticeBotInner:
	lda $92
	dec a
	cmp $98
	bne DiaryNoticeBotMid
	lda #MENU_BR
	bra DiaryNoticeTile
DiaryNoticeBotMid:
	lda #MENU_B
	bra DiaryNoticeTile
DiaryNoticeMid:
	lda $98
	bne DiaryNoticeNotLeft
	lda #MENU_L
	bra DiaryNoticeTile
DiaryNoticeNotLeft:
	lda $92
	dec a
	cmp $98
	bne DiaryNoticeInterior
	lda #MENU_R
	bra DiaryNoticeTile
DiaryNoticeInterior:
	lda $97
	cmp #2
	bne DiaryNoticeFill
	lda $98
	cmp #2
	bcc DiaryNoticeFill
	lda $92
	sec
	sbc #2
	cmp $98
	beq DiaryNoticeFill
	bcc DiaryNoticeFill
	lda $98
	sec
	sbc #2
	rep #$30
	.accu 16
	.index 16
	and #$00ff
	clc
	adc $90
	tax
	sep #$20
	.accu 8
	lda.l TownTextStart,x
	rep #$20
	.accu 16
	and #$00ff
	tax
	sep #$20
	.accu 8
	lda.l MenuGlyph,x
	bne DiaryNoticeTile
DiaryNoticeFill:
	lda #MENU_FILL
DiaryNoticeTile:
	sta $99
	lda $96
	clc
	adc $97
	rep #$30
	.accu 16
	.index 16
	and #$00ff
	asl a
	asl a
	asl a
	asl a
	asl a
	sta $9c
	lda $94
	clc
	adc $98
	and #$00ff
	clc
	adc $9c
	asl a
	tax
	lda $99
	and #$00ff
	ora #$2c00
	sta.l ui_map,x
	plp
	rts

; Y is a tilemap byte offset. Keep the sides of the outer frame intact.
UiRule:
	.accu 16
	.index 16
	iny
	iny
	ldx #30
	lda #MENU_B | $2c00
UiRuleTile:
	sta [$84],y
	iny
	iny
	dex
	bne UiRuleTile
	rts

; Same silver rule, but only the left half (through column 14).
UiRuleLeft:
	.accu 16
	.index 16
	iny
	iny
	ldx #13
	lda #MENU_B | $2c00
	bra UiRuleTile

UiPortrait:
	pha
	phy
	ora #$3000
	sta [$84],y
	iny
	iny
	inc a
	sta [$84],y
	pha
	tya
	clc
	adc #62
	tay
	pla
	inc a
	sta [$84],y
	iny
	iny
	inc a
	sta [$84],y
	ply
	pla
	rts

; Eight thin cells under each HP value. Fill uses BG palettes 0-2:
; green above 50%, yellow from 21-50%, red at 20% or below. Empty stays panel indigo.
UiPartyBars:
	php
	rep #$30
	.accu 16
	.index 16
	ldx #0
UiBarSlot:
	phx
	jsr UiOneBar
	plx
	inx
	sep #$20
	.accu 8
	txa
	cmp.l party_count
	rep #$20
	.accu 16
	bne UiBarSlot
	plp
	rts

UiOneBar:
	.accu 16
	.index 16
	txa
	sta $94
	asl a
	tax
	lda.l btl_hp,x
	sta $a0
	lda.l btl_maxhp,x
	sta $a2
	lda.l field_ui
	and #$00ff
	cmp #6
	bne UiBarMeasure
	; Command popup covers the HP column; skip bars for the selected ally and the next.
	lda.l ui_ally
	and #$00ff
	sta $96
	lda $94
	cmp $96
	beq UiBarHidden
	lda $96
	inc a
	cmp $94
	beq UiBarHidden
	bra UiBarMeasure
UiBarHidden:
	rts
UiBarMeasure:
	lda $a0
	cmp $a2
	bcc UiBarPartial
	lda #8
	bra UiBarCount
UiBarPartial:
	stz $98
	stz $9c
	ldy #8
UiBarStep:
	lda $9c
	clc
	adc $a0
	cmp $a2
	bcc UiBarKeep
	sec
	sbc $a2
	inc $98
UiBarKeep:
	sta $9c
	dey
	bne UiBarStep
	lda $98
UiBarCount:
	sta $98
	; Tone from current / max: green >50%, yellow 21-50%, red <=20%.
	lda #$2000
	sta $9e
	lda $a0
	asl a
	cmp $a2
	beq UiBarToneYellow
	bcc UiBarToneLow
	bra UiBarToneHave
UiBarToneLow:
	lda $a0
	asl a
	asl a
	clc
	adc $a0
	cmp $a2
	beq UiBarToneRed
	bcc UiBarToneRed
UiBarToneYellow:
	lda #$2400
	bra UiBarToneStore
UiBarToneRed:
	lda #$2800
UiBarToneStore:
	sta $9e
UiBarToneHave:
	lda $94
	asl a
	clc
	adc $94
	clc
	adc #6
	asl a
	asl a
	asl a
	asl a
	asl a
	asl a
	clc
	adc #44
	tax
	ldy #0
UiBarWrite:
	lda #MENU_FILL | $2c00
	cpy $98
	bcs UiBarStore
	lda #MENU_HPBAR
	ora $9e
UiBarStore:
	sta.l ui_map,x
	inx
	inx
	iny
	cpy #8
	bne UiBarWrite
	rts

; Border for the character command popup. Interior fill comes from cleared ui_text.
; Scratch is byte-wide: $90 left, $91 top, $92 width, $93 height, $96 bottom, $97 right.
UiCommandBox:
	php
	sep #$30
	.accu 8
	.index 8
	lda.l ui_ally
	sta $94
	asl a
	clc
	adc $94
	clc
	adc #3
	sta $91
	lda #15
	sta $90
	sta $92
	lda #7
	sta $93
	lda #6
	sta $96
	lda #14
	sta $97
	rep #$10
	.index 16
	ldy #$0000
UiBoxRow:
	ldx #$0000
UiBoxCol:
	phx
	phy
	jsr UiBoxCell
	ply
	plx
	inx
	txa
	sep #$20
	.accu 8
	cmp $92
	rep #$20
	.accu 16
	bcc UiBoxCol
	iny
	tya
	sep #$20
	.accu 8
	cmp $93
	rep #$20
	.accu 16
	bcc UiBoxRow
	plp
	rts

UiBoxCell:
	php
	sep #$20
	rep #$10
	.accu 8
	.index 16
	txa
	bne UiBoxCheckRight
	tya
	bne UiBoxLeftLower
	lda #MENU_TL
	bra UiBoxHave
UiBoxLeftLower:
	cmp $96
	bne UiBoxLeftSide
	lda #MENU_BL
	bra UiBoxHave
UiBoxLeftSide:
	lda #MENU_L
	bra UiBoxHave
UiBoxCheckRight:
	txa
	cmp $97
	bne UiBoxCheckEdge
	tya
	bne UiBoxRightLower
	lda #MENU_TR
	bra UiBoxHave
UiBoxRightLower:
	cmp $96
	bne UiBoxRightSide
	lda #MENU_BR
	bra UiBoxHave
UiBoxRightSide:
	lda #MENU_R
	bra UiBoxHave
UiBoxCheckEdge:
	tya
	bne UiBoxCheckBottom
	lda #MENU_T
	bra UiBoxHave
UiBoxCheckBottom:
	cmp $96
	bne UiBoxSkip
	lda #MENU_B
UiBoxHave:
	sta $98
	lda $91
	sta $9e
	stz $9f
	lda $90
	sta $9c
	stz $9d
	rep #$20
	.accu 16
	tya
	and #$00ff
	clc
	adc $9e
	asl a
	asl a
	asl a
	asl a
	asl a
	asl a
	sta $9a
	txa
	and #$00ff
	clc
	adc $9c
	asl a
	clc
	adc $9a
	tax
	lda $98
	and #$00ff
	ora #$2c00
	sta.l ui_map,x
UiBoxSkip:
	plp
	rts

; The left status chevron is the right-arrow glyph turned around. The font has no left arrow.
UiStatusChevron:
	.accu 16
	.index 16
	sep #$20
	.accu 8
	lda.l MenuGlyph+$3e
	rep #$20
	.accu 16
	and #$00ff
	ora #$6c00
	sta.l ui_map+(2*64)+(2*2)
	rts

; Indices 1-8 are the window tile's eight scanlines.
FieldWindowPal:
	.dw $2862,$2862,$2862,$2862,$2862,$2862,$2862,$2862,$2862
	.dw $2084,$49ad,$6ad6,$0000,$1441,$239f,$7fff

; BG palettes 0-2 for party HP bars. Thin strip uses ink color 15.
; $1be7 green, $03ff yellow, $151f red (Pokémon-style thresholds).
HpBarPalColor:
	.dw $1be7, $03ff, $151f

; Upload indigo window copies into palettes 0-2, then set color 15 to the tone.
FieldUploadHpBarPals:
	php
	sep #$30
	.accu 8
	.index 8
	stz $4300
	lda #$22
	sta $4301
	lda #:FieldWindowPal
	sta $4304
	ldx #0
HpBarPalSlot:
	txa
	asl a
	asl a
	asl a
	asl a
	sta $2121
	rep #$20
	.accu 16
	lda #32
	sta $4305
	lda #FieldWindowPal
	sta $4302
	sep #$20
	.accu 8
	lda #1
	sta $420b
	txa
	asl a
	asl a
	asl a
	asl a
	clc
	adc #15
	sta $2121
	phx
	txa
	asl a
	tax
	lda.l HpBarPalColor,x
	sta $2122
	lda.l HpBarPalColor+1,x
	sta $2122
	plx
	inx
	cpx #3
	bne HpBarPalSlot
	plp
	rtl

FieldMenuPaint:
	php
	sep #$30
	.accu 8
	.index 8
	lda.l ui_dirty
	beq UiPaintDone
	rep #$20
	.accu 16
	lda #$5800
	sta $2116
	lda #ui_map & $ffff
	sta $4302
	lda #2048
	sta $4305
	sep #$20
	.accu 8
	lda #$7f
	sta $4304
	lda #$01
	sta $4300
	lda #$18
	sta $4301
	lda #$80
	sta $2115
	lda #1
	sta $420b
	lda #0
	sta.l ui_dirty
UiPaintDone:
	plp
	rtl

RestInput:
	lda.l rest_phase
	cmp #3
	beq RestMessageInput
	lda.l rest_tick
	inc a
	sta.l rest_tick
	cmp #16
	bcc RestInputDone
	lda #0
	sta.l rest_tick
	lda.l rest_phase
	cmp #1
	bne RestShowMessage
	jsr CoreRest
	lda #2
	sta.l rest_phase
	bra RestInputDone
RestShowMessage:
	lda #3
	sta.l rest_phase
	rep #$20
	.accu 16
	lda #RestMessage
	sta text_ptr
	sep #$20
	.accu 8
	lda #:RestMessage
	sta text_ptr+2
	lda #1
	sta sign_open
	stz sign_fade
	bra RestInputDone
RestMessageInput:
	; Let the normal sign fade handle the very first movement frame.
	lda held+1
	and #$0f
	beq RestCheckButtons
	lda #0
	sta.l rest_phase
	clc
	rts
RestCheckButtons:
	jsr PressedA
	bcs RestDismiss
	jsr PressedB
	bcc RestInputDone
RestDismiss:
	stz sign_open
	lda #0
	sta.l rest_phase
RestInputDone:
	sec
	rts
RestBrightness:
	php
	sep #$20
	.accu 8
	lda.l rest_phase
	beq RestBrightFull
	cmp #1
	beq RestBrightOut
	cmp #2
	bne RestBrightFull
	lda.l rest_tick
	bra RestBrightDone
RestBrightOut:
	lda #15
	sec
	sbc.l rest_tick
	bra RestBrightDone
RestBrightFull:
	lda #15
RestBrightDone:
	plp
	rtl

UiPartyTitle: .db "Party", 0
UiStatusWord: .db "Status", 0
UiRootHelp: .db "A Confirm  B/Start Close", 0
UiItemHelp: .db "A Choose item   B Back", 0
UiTargetHelp: .db "A Use item      B Back", 0
UiStatusHelp: .db "B Back", 0
UiLevelWord: .db "Lv", 0
UiCountWord: .db "Count", 0
UiHpWord: .db "HP", 0
UiMpWord: .db "MP", 0
UiAttackWord: .db "Attack", 0
UiDefenseWord: .db "Defense", 0
UiExpWord: .db "EXP", 0
UiWeaponWord: .db "Weapon", 0
UiArmorWord: .db "Armor", 0
UiCrownsWord: .db "Crowns", 0
UiFallen: .db "Cannot heal a fallen ally", 0
UiRecovered: .db "Recovered.", 0
RestMessage: .db "The party is rested.", 1, "HP and MP fully restored.", 0
UiGoldMark: .db " G", 0
UiCursorMark: .db ">", 0
UiQuickParty: .db "Party", 0
UiQuickInventory: .db "Inventory", 0
UiQuickMap: .db "Map", 0
UiQuickJournal: .db "Journal", 0
UiQuickConfig: .db "Config", 0
UiQuickSave: .db "Save", 0
UiCmdEquip: .db "Equip", 0
UiCmdSkills: .db "Skills", 0
UiCmdUse: .db "Use Item", 0
UiCmdSwitch: .db "Switch", 0
QuickNames:
	.dw UiQuickParty, UiQuickInventory, UiQuickMap, UiQuickJournal, UiQuickConfig, UiQuickSave
CommandNames:
	.dw UiStatusWord, UiCmdEquip, UiCmdSkills, UiCmdUse, UiCmdSwitch
UiRowCount:
	.db 0, 6, 3, 4, 0, 4, 5
QuickGrid:
	.db "Party     "
	.db "Inventory "
	.db "Map       "
	.db "Journal   "
	.db "Config    "
	.db "Save      "

; Start menu. Fourteen by eight sprites on the right, so the field stays visible.
; Party, Map, Journal, and Save confirm. Other labels use gray ink in OBJ palette 5.
QuickMenuColors:
	php
	sep #$20
	rep #$10
	.accu 8
	.index 16
	lda.l menu_tone
	pha
	lda #MENU_TONE_BLUE
	sta.l menu_tone
	jsr MenuColors
	.accu 8
	.index 16
	; Same solid indigo as the party screen. Window tiles shade by scanline;
	; force those fills flat so the quick menu is not baby-blue stripes.
	jsr QuickSolidBlue
	.accu 8
	.index 16
	lda #$df
	sta $2121
	lda #$52
	sta $2122
	lda #$4a
	sta $2122
	pla
	sta.l menu_tone
	plp
	rts

DrawQuickMenu:
	php
	sep #$20
	rep #$10
	.accu 8
	.index 16
	ldy #$0000
QuickRow:
	ldx #$0000
QuickCol:
	jsr QuickCell
	.accu 8
	.index 16
	inx
	cpx #QUICK_COLS
	bne QuickCol
	iny
	cpy #QUICK_ROWS
	bne QuickRow
	plp
	rts

QuickCell:
	php
	phx
	phy
	sep #$20
	rep #$10
	.accu 8
	.index 16
	lda oam_n
	cmp #120
	bcs QuickSkip
	rep #$20
	.accu 16
	txa
	and #$00ff
	asl a
	asl a
	asl a
	clc
	adc #QUICK_LEFT
	sep #$20
	.accu 8
	jsr OamByte
	rep #$20
	.accu 16
	tya
	and #$00ff
	asl a
	asl a
	asl a
	clc
	adc #QUICK_TOP
	sep #$20
	.accu 8
	jsr OamByte
	jsr QuickLook
	.accu 8
	.index 16
	lda.l MenuTile
	jsr OamByte
	lda.l MenuAttr
	jsr OamByte
	inc oam_n
QuickSkip:
	ply
	plx
	plp
	rts

; X column, Y row. MenuTile and MenuAttr receive the cell.
; Attr $34 is OBJ palette 2 (window blue) at priority 3. $3A is palette 5 (gray ink).
; $35 would set the name-table bit and pull the wrong CHR bank.
QuickLook:
	.accu 8
	.index 16
	lda #$34
	sta.l MenuAttr
	cpy #$0000
	beq QuickTop
	cpy #$0007
	beq QuickBottom
	cpx #$0000
	beq QuickSideL
	cpx #$000d
	beq QuickSideR
	lda #MENU_FILL
	sta.l MenuTile
	cpx #$0001
	beq QuickCursor
	cpx #$0003
	bcc QuickLookDone
	jsr QuickLetter
	.accu 8
	.index 16
	bra QuickMute
QuickCursor:
	tya
	dec a
	cmp.l ui_row
	bne QuickLookDone
	lda #$3e
	jsr QuickGlyph
	.accu 8
	.index 16
	bra QuickLookDone
QuickTop:
	lda #MENU_T
	cpx #$0000
	bne QuickTopRight
	lda #MENU_TL
QuickTopRight:
	cpx #$000d
	bne QuickStore
	lda #MENU_TR
	bra QuickStore
QuickBottom:
	lda #MENU_B
	cpx #$0000
	bne QuickBottomRight
	lda #MENU_BL
QuickBottomRight:
	cpx #$000d
	bne QuickStore
	lda #MENU_BR
	bra QuickStore
QuickSideL:
	lda #MENU_L
	bra QuickStore
QuickSideR:
	lda #MENU_R
QuickStore:
	sta.l MenuTile
QuickLookDone:
	rts

QuickMute:
	.accu 8
	.index 16
	tya
	dec a
	beq QuickLookDone
	cmp #2
	beq QuickLookDone
	cmp #3
	beq QuickLookDone
	cmp #5
	beq QuickLookDone
	lda.l MenuTile
	cmp #MENU_FILL
	beq QuickLookDone
	lda #$3a
	sta.l MenuAttr
	rts

; Column is at least 3. The letter comes from the ten-wide grid.
QuickLetter:
	.accu 8
	.index 16
	rep #$20
	.accu 16
	tya
	dec a
	and #$00ff
	sta.l MenuHold
	asl a
	sta.l MenuHold
	asl a
	asl a
	clc
	adc.l MenuHold
	sta.l MenuHold
	txa
	sec
	sbc #3
	clc
	adc.l MenuHold
	tax
	sep #$20
	.accu 8
	lda.l QuickGrid,x
	beq QuickLetterDone
	jsr QuickGlyph
	.accu 8
	.index 16
QuickLetterDone:
	rts

QuickGlyph:
	.accu 8
	.index 16
	rep #$20
	.accu 16
	and #$00ff
	tax
	sep #$20
	.accu 8
	lda.l MenuGlyph,x
	bne QuickGlyphHave
	lda #MENU_FILL
QuickGlyphHave:
	sta.l MenuTile
	rts

; OBJ palettes 2-5 live at CGRAM $A0. Colors 1-8 are the panel fill.
QuickSolidBlue:
	.accu 8
	.index 16
	lda #$a0
	jsr QuickSolidBlock
	lda #$b0
	jsr QuickSolidBlock
	lda #$c0
	jsr QuickSolidBlock
	lda #$d0
	jmp QuickSolidBlock

QuickSolidBlock:
	.accu 8
	.index 16
	sta $2121
	ldx #$0000
QuickSolidByte:
	lda.l FieldWindowPal,x
	sta $2122
	inx
	cpx #32
	bcc QuickSolidByte
	rts

; Victory and battle callers expect 8-bit index immediates after this file.
.accu 8
.index 8
