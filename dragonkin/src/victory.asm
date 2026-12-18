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
	lda.l core_grant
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
	lda.l core_grant
	sta $98
	lda #VictoryExpSuffix
	sta $a1
	sep #$20
	.accu 8
	lda #:VictoryExpSuffix
	sta $a3
	lda #18
	sta $a0
	bra VictoryEarnedBanner
VictoryCrownsBanner:
	rep #$20
	.accu 16
	lda.l core_crowns
	sta $98
	lda #VictoryCrownsSuffix
	sta $a1
	sep #$20
	.accu 8
	lda #:VictoryCrownsSuffix
	sta $a3
	lda #15
	sta $a0
VictoryEarnedBanner:
	ldx #0
	ldy #0
	stz $9e ; nonzero digit seen
VictoryExpDigit:
	rep #$20
	.accu 16
	stz $9c ; current digit (0..9)
	lda $98
VictoryExpSub:
	cmp.l VictoryDivisors,x
	bcc VictoryExpHave
	sec
	sbc.l VictoryDivisors,x
	inc $9c
	bra VictoryExpSub
VictoryExpHave:
	sta $98
	sep #$20
	.accu 8
	lda $9c
	bne VictoryExpEmit
	lda $9e
	bne VictoryExpZero
	cpx #8
	bne VictoryExpNext
VictoryExpEmit:
	lda #1
	sta $9e
VictoryExpZero:
	lda $9c
	clc
	adc #$30
	phx
	tyx
	sta $a6,x
	plx
	iny
VictoryExpNext:
	inx
	inx
	cpx #10
	bne VictoryExpDigit
	; Y is digit count (1..5). Center "Earned " + digits + suffix in 30 columns.
	sty $9f
	lda $a0
	sec
	sbc $9f
	lsr a
	sta $96
	rep #$20
	.accu 16
	lda #VictoryExpPrefix
	sta src_c
	sep #$20
	.accu 8
	lda #:VictoryExpPrefix
	sta src_c+2
	jsr BannerPut
	lda $96
	clc
	adc #7
	sta $9d
	ldx #0
VictoryExpCopy:
	lda $a6,x
	phx
	ldx $9d
	sta.l btl_scratch,x
	inc $9d
	plx
	inx
	cpx $9f
	bne VictoryExpCopy
	lda $9d
	sta $96
	rep #$20
	.accu 16
	lda $a1
	sta src_c
	sep #$20
	.accu 8
	lda $a3
	sta src_c+2
	jmp BannerPut
VictoryDivisors: .dw 10000, 1000, 100, 10, 1
VictoryExpPrefix: .db "Earned ", 0
VictoryExpSuffix: .db " EXP!", 0
VictoryCrownsSuffix: .db " crowns!", 0
