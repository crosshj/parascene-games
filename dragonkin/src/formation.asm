; The fifth playable hero starts outside the four battle slots. The roster
; bit controls availability. Called on new game and pre-v3 diary migration.
ReserveInit:
	.accu 8
	.index 16
	lda #HERO_BRAM
	sta.l reserve_id
	lda.l Initial_mp+HERO_BRAM
	sta.l reserve_mp
	lda.l Initial_max_mp+HERO_BRAM
	sta.l reserve_maxmp
	lda.l Initial_level+HERO_BRAM
	sta.l reserve_level
	lda.l Initial_attack+HERO_BRAM
	sta.l reserve_attack
	lda.l Initial_weapon+HERO_BRAM
	sta.l reserve_weapon
	lda.l Initial_armor+HERO_BRAM
	sta.l reserve_armor
	rep #$20
	.accu 16
	lda.l Initial_hp+HERO_BRAM*2
	sta.l reserve_hp
	lda.l Initial_max_hp+HERO_BRAM*2
	sta.l reserve_maxhp
	lda.l Initial_experience+HERO_BRAM*2
	sta.l reserve_exp
	sep #$20
	.accu 8
	rts

; X is slot*4 + half*2 for both portrait and battle DMA. A16, X8 or X16.
FormationStrip:
	.accu 16
	phx
	txa
	and #2
	sta $90
	txa
	lsr a
	lsr a
	tax
	lda.l active_ids,x
	and #$ff
	cmp #$ff
	bne StripOccupied
	lda #0 ; DMA a valid strip even when the destination stays hidden
StripOccupied:
	asl a
	asl a
	ora $90
	tax
	lda.l PartyOff,x
	clc
	adc #PartyChr
	plx
	rtl

FormationOpen:
	.accu 8
	.index 8
	lda.l roster_mask
	and #(1 << HERO_BRAM)
	beq FormationUnavailable
	lda.l ui_ally
	beq FormationUnavailable
	lda #TOWN_SWITCH
	sta.l town_dialog
	lda #TOWN_UI
	sta.l field_ui
	jsl FieldMenuCompose
FormationUnavailable:
	rtl

; An exchange cannot leave the party with no conscious fighter.
FormationAllowed:
	.accu 8
	.index 8
	lda.l reserve_hp
	ora.l reserve_hp+1
	bne FormationYes
	lda.l ui_ally
	asl a
	sta $90
	ldx #6
FormationCheck:
	cpx $90
	beq FormationNext
	lda.l btl_hp,x
	ora.l btl_hp+1,x
	bne FormationYes
FormationNext:
	dex
	dex
	bpl FormationCheck
	clc
	rts
FormationYes:
	sec
	rts

.macro ExchangeField args active, reserve
	lda.l active,x
	pha
	lda.l reserve
	sta.l active,x
	pla
	sta.l reserve
.endm

FormationInput:
	.accu 8
	.index 8
	lda edge+1
	bpl FormationTry
	jmp FormationCancel
FormationTry:
	lda edge
	bmi FormationConfirm
	rtl
FormationConfirm:
	jsr FormationAllowed
	bcs FormationExchange
	rtl
FormationExchange:
	lda.l ui_ally
	tax
	ExchangeField active_ids, reserve_id
	ExchangeField btl_mp, reserve_mp
	ExchangeField btl_maxmp, reserve_maxmp
	ExchangeField btl_level, reserve_level
	ExchangeField btl_attack, reserve_attack
	ExchangeField btl_weapon, reserve_weapon
	ExchangeField btl_armor, reserve_armor
	txa
	asl a
	tax
	rep #$20
	.accu 16
	ExchangeField btl_hp, reserve_hp
	ExchangeField btl_maxhp, reserve_maxhp
	ExchangeField btl_exp, reserve_exp
	sep #$20
	.accu 8
	jsr FormationReturn
	; Rebuild portrait VRAM under forced blank before revealing the roster.
	jsl OpenFieldScreen
FormationIdle:
	rtl
FormationCancel:
	jsr FormationReturn
	jsl FieldMenuCompose
	rtl
FormationReturn:
	lda #0
	sta.l town_dialog
	lda #5
	sta.l field_ui
	lda.l ui_ally
	sta.l ui_row
	rts

FormationCompose:
	php
	TownText 4, 5, FormationTitle
	TownText 8, 4, FormationOut
	TownText 11, 4, FormationIn
	lda.l ui_ally
	and #3
	rep #$20
	.accu 16
	and #$ff
	tax
	sep #$20
	.accu 8
	lda.l active_ids,x
	ldx #8*32+16
	jsr FormationName
	lda.l reserve_id
	ldx #11*32+16
	jsr FormationName
	TownText 15, 4, FormationLevel
	sep #$10
	.index 8
	UiAt 15, 7
	rep #$20
	.accu 16
	lda.l reserve_level
	and #$ff
	jsl TownDiaryNumber
	UiAt 15, 17
	rep #$20
	.accu 16
	lda.l reserve_hp
	jsl TownDiaryNumber
	sep #$30
	.accu 8
	.index 8
	jsr FormationAllowed
	bcc FormationBlocked
	TownText 20, 4, FormationPrompt
	plp
	rtl
FormationBlocked:
	TownText 19, 4, FormationWarning
	TownText 21, 4, FormationBack
	plp
	rtl

; A8 hero ID, X16 destination. Use the same packed names as Status.
FormationName:
	.accu 8
	.index 16
	phx
	rep #$20
	.accu 16
	and #$ff
	asl a
	tax
	lda.l CharacterNameTable,x
	sta src_c
	sep #$20
	.accu 8
	lda #:CharacterNameTable
	sta src_c+2
	plx
	ldy #0
FormationLetter:
	lda [src_c],y
	beq FormationNameDone
	sta.l ui_text,x
	inx
	iny
	bra FormationLetter
FormationNameDone:
	rts
FormationTitle: .db "Switch party members", 0
FormationOut: .db "To reserve", 0
FormationIn: .db "Joining", 0
FormationLevel: .db "Lv        HP", 0
FormationPrompt: .db "A Switch      B Cancel", 0
FormationWarning: .db "Keep one hero standing.", 0
FormationBack: .db "B Back", 0
