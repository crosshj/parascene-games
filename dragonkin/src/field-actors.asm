; Carry set when a field sprite can be written. X is its OAM byte offset.
ClaimFieldOam:
	.accu 8
	.index 16
	lda oam_n
	cmp #128
	bcs ClaimFieldNone
	ldx oam_pos
	cpx #512
	bcs ClaimFieldNone
	sec
	rtl
ClaimFieldNone:
	clc
	rtl

FinishFieldOam:
	.accu 8
	.index 16
	rep #$20
	.accu 16
	txa
	clc
	adc #4
	sta oam_pos
	sep #$20
	.accu 8
	inc oam_n
	rtl

; Input: tile coordinates, OBJ name and attributes. A8, X/Y16.
; The caller owns story predicates. This path owns projection, culling,
; clipping at negative coordinates, sprite size and the append cursor.
.macro FieldActor
	lda #\1
	sta $0082
	lda #\2
	sta $0083
	lda #\3
	sta $0084
	lda #\4
	sta $0085
	jsr EmitFieldActor
.endm

EmitFieldActor:
	.accu 8
	.index 16
	lda $0082
	rep #$20
	.accu 16
	and #$00ff
	asl a
	asl a
	asl a
	asl a
	sec
	sbc camera_x
	sta $0086
	lda $0083
	and #$00ff
	asl a
	asl a
	asl a
	asl a
	sec
	sbc camera_y
	sta $0088
EmitProjectedActor:
	.accu 16
	.index 16
	lda $0086
	; Keep a 16x16 sprite while any of it is still on screen.
	; Negative coordinates are on the left or top edge, so test those
	; before treating a wrapped unsigned value as past the far edge.
	clc
	adc #15
	bmi EmitFieldActorSkip
	lda $0086
	bmi EmitFieldActorXOn
	cmp #256
	bcs EmitFieldActorSkip
EmitFieldActorXOn:
	lda $0088
	clc
	adc #15
	bmi EmitFieldActorSkip
	lda $0088
	bmi EmitFieldActorYOn
	cmp #224
	bcs EmitFieldActorSkip
EmitFieldActorYOn:
	sep #$20
	.accu 8
	jsl ClaimFieldOam
	bcc EmitFieldActorSkip
	lda $0086
	sta.l field_oam,x
	lda $0088
	sta.l field_oam+1,x
	lda $0084
	sta.l field_oam+2,x
	lda $0085
	sta.l field_oam+3,x
	jsl FinishFieldOam
	; Two bits per slot. Set size and signed X together, preserving neighbors.
	lda oam_n
	dec a
	rep #$20
	.accu 16
	and #$00ff
	pha
	lsr a
	lsr a
	tay
	pla
	and #3
	tax
	sep #$20
	.accu 8
	lda.l OamLargeBit,x
	ldx $0086
	bpl FieldActorMask
	; X is negative, so set the bit immediately below the size bit.
	sta $008a
	lsr a
	ora $008a
FieldActorMask:
	tyx
	ora.l field_oam_hi,x
	sta.l field_oam_hi,x
EmitFieldActorSkip:
	sep #$20
	.accu 8
	rts
