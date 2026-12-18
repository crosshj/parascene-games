; Rewards are already stored by CoreWin. These bytes only present that result.
; Field menu leaves the assembler in 16-bit index; keep these immediates 8-bit.
.accu 8
.index 8
VictoryStart:
	sep #$30
	.accu 8
	.index 8
	; Only the scripted guard awards the frame. Forest practice is independent.
	lda.l scripted_encounter
	cmp #ENCOUNTER_LANTERN_GUARD
	bne VictoryOtherMap
	lda.l festival_flags
	ora #FEST_WOLF_WON+FEST_FRAME
	sta.l festival_flags
VictoryOtherMap:
	lda #0
	sta.l victory_step
	sta.l victory_pending
	lda #45
	sta.l victory_tick
	ldx #0
VictoryStartEach:
	lda.l core_oldlevel,x
	sta.l victory_level,x
	txa
	asl a
	tay
	phx
	tyx
	rep #$20
	.accu 16
	lda.l core_oldexp,x
	sta.l victory_exp,x
	sep #$20
	.accu 8
	txa
	lsr a
	cmp.l party_count
	rep #$20
	.accu 16
	lda #0
	bcs VictoryStoreLeft
	lda #RULE_VICTORY_EXPERIENCE
VictoryStoreLeft:
	sta.l victory_left,x
VictoryEmpty:
	sep #$20
	.accu 8
	plx
	inx
	cpx #4
	bne VictoryStartEach
	rts

; Return to the field only after the crowns hold expires.
VictoryWait:
	; Preserve PartyResultPose's twelve-tick beat throughout the presentation.
	lda.l btl_fan
	dec a
	cmp #FANFARE_TICKS-12
	bcs VictoryBeatStore
	lda #FANFARE_TICKS-1
VictoryBeatStore:
	sta.l btl_fan
	lda.l victory_step
	cmp #1
	beq VictoryAdvance
	lda.l victory_tick
	beq VictoryTimerDone
	dec a
	sta.l victory_tick
	sec
	rts
VictoryTimerDone:
	lda.l victory_step
	beq VictoryBeginGauges
	cmp #3
	beq VictoryComplete
	; Wrap everyone who reached their own threshold on this tick together.
	ldx #0
VictoryWrapEach:
	lda.l VictoryBits,x
	and.l victory_pending
	beq VictoryWrapNext
	lda.l victory_level,x
	inc a
	sta.l victory_level,x
	phx
	txa
	asl a
	tax
	lda #0
	sta.l victory_exp,x
	sta.l victory_exp+1,x
	plx
VictoryWrapNext:
	inx
	cpx #4
	bne VictoryWrapEach
	lda #0
	sta.l victory_pending
VictoryBeginGauges:
	lda #1
	sta.l victory_step
	sec
	rts
VictoryComplete:
	clc
	rts
VictoryAdvance:
	lda #0
	sta $b8 ; any experience still advancing
	sta.l victory_pending
	ldx #0
VictoryAdvanceEach:
	phx
	txa
	asl a
	tax
	rep #$20
	.accu 16
	lda.l victory_left,x
	beq VictoryAdvanceIdle
	dec a
	sta.l victory_left,x
	lda.l victory_exp,x
	inc a
	sta.l victory_exp,x
	sep #$20
	.accu 8
	lda #1
	sta $b8
	jsr VictoryThreshold
	rep #$20
	.accu 16
	lda.l victory_exp,x
	cmp $9a
	bcc VictoryAdvanceIdle
	sep #$20
	.accu 8
	txa
	lsr a
	tax
	lda.l VictoryBits,x
	ora.l victory_pending
	sta.l victory_pending
	bra VictoryAdvanceNext
VictoryAdvanceIdle:
	sep #$20
	.accu 8
VictoryAdvanceNext:
	plx
	inx
	cpx #4
	bne VictoryAdvanceEach
	lda.l victory_pending
	beq VictoryNoLevels
	lda #2
	sta.l victory_step
	lda #30
	sta.l victory_tick
	sec
	rts
VictoryNoLevels:
	lda $b8
	bne VictoryKeep
	lda #3
	sta.l victory_step
	lda #60
	sta.l victory_tick
VictoryKeep:
	sec
	rts

VictoryBits:
	.db 1, 2, 4, 8

; X is the character's word offset. Needed XP follows the displayed level and GrowthStep.
VictoryThreshold:
	phx
	txa
	lsr a
	tax
	lda.l active_ids,x
	phx
	tax
	lda.l GrowthStep,x
	tay
	plx
	lda.l victory_level,x
	rep #$20
	.accu 16
	and #$00ff
	sta $9a
	lda #0
VictoryThresholdAdd:
	clc
	adc $9a
	dey
	bne VictoryThresholdAdd
	sta $9a
	sep #$20
	.accu 8
	plx
	rts

; Return the displayed experience fraction in $98, using the existing gauge.
VictoryGauge:
	jsr VictoryThreshold
	rep #$20
	.accu 16
	lda.l victory_exp,x
	cmp $9a
	bcc VictoryGaugeFraction
	lda #$ffff
	sta $98
	sep #$20
	.accu 8
	rts
VictoryGaugeFraction:
	sta $98
	stz $9c
	ldy #16
VictoryGaugeBit:
	lda $98
	asl a
	cmp $9a
	bcc VictoryGaugeZero
	sec
	sbc $9a
	sta $98
	sec
	bra VictoryGaugeRoll
VictoryGaugeZero:
	sta $98
	clc
VictoryGaugeRoll:
	rol $9c
	dey
	bne VictoryGaugeBit
	lda $9c
	sta $98
	sep #$20
	.accu 8
	rts

VictoryBanner:
	lda.l victory_step
	cmp #3
	beq VictoryCrownsBanner
	rep #$20
	.accu 16
	lda #VictoryExpMessage
	sta src_c
	sep #$20
	.accu 8
	lda #:VictoryExpMessage
	sta src_c+2
	lda #7
	sta $96
	jmp BannerPut
VictoryCrownsBanner:
	rep #$20
	.accu 16
	lda #VictoryCrownsMessage
	sta src_c
	sep #$20
	.accu 8
	lda #:VictoryCrownsMessage
	sta src_c+2
	lda #6
	sta $96
	jmp BannerPut
VictoryExpMessage: .db "Earned 32 EXP!", 0
VictoryCrownsMessage: .db "Earned 45 crowns!", 0
