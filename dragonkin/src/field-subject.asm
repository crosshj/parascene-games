; One transient subject shares OBJ 66 with map-local residents.
; Projection supplies map, cell, CHR address (zero for terrain), solidity.
; Input A8, X/Y16. Return carry set when present.
.define SUBJECT_TILE 66
SubjectHere:
	.accu 8
	.index 16
	lda.l subject_map
	cmp map_id
	bne SubjectAbsent
	lda.l subject_chr
	ora.l subject_chr+1
	beq SubjectAbsent
	sec
	rts
SubjectAbsent:
	clc
	rts

DrawSubject:
	.accu 8
	.index 16
	jsr SubjectHere
	bcc SubjectDrawDone
	jsr UpdateSubjectCollision
	lda.l subject_x
	sta $82
	lda.l subject_y
	sta $83
	lda #SUBJECT_TILE
	sta $84
	lda #$3c
	sta $85
	lda.l director_wait
	cmp #4
	bne SubjectAtHome
	lda.l director_active
	beq SubjectAtHome
	rep #$20
	.accu 16
	lda.l stage_x
	sec
	sbc camera_x
	sta $86
	lda.l stage_lift
	and #$ff
	sta $88
	lda.l stage_y
	sec
	sbc camera_y
	sec
	sbc $88
	sta $88
	jsr EmitProjectedActor
	rts
SubjectAtHome:
	.accu 8
	jsr EmitFieldActor
SubjectDrawDone:
	rts

; A new resident can arrive on the player's cell. Test the settled feet
; here, never the proposed movement in FeetBlocked. Let the walker step out.
UpdateSubjectCollision:
	.accu 8
	.index 16
	lda.l subject_solid
	beq SubjectSetBlocking
	rep #$20
	.accu 16
	lda.l subject_x
	and #$ff
	asl a
	asl a
	asl a
	asl a
	sta $82
	lda player_x+1
	clc
	adc #FEET_X+FEET_W-1
	sec
	sbc $82
	cmp #16+FEET_W-1
	bcs SubjectClearOfPlayer
	lda.l subject_y
	and #$ff
	asl a
	asl a
	asl a
	asl a
	sta $82
	lda player_y+1
	clc
	adc #FEET_Y+FEET_H-1
	sec
	sbc $82
	cmp #16+FEET_H-1
	bcs SubjectClearOfPlayer
	sep #$20
	.accu 8
	lda #0
	bra SubjectSetBlocking
SubjectClearOfPlayer:
	sep #$20
	.accu 8
	lda #1
SubjectSetBlocking:
	sta.l subject_blocking
	rts

SubjectSolid:
	.accu 8
	.index 16
	jsr SubjectHere
	bcc SubjectPass
	lda.l subject_blocking
	beq SubjectPass
	lda.l subject_x
	cmp tile_x
	bne SubjectPass
	lda.l subject_y
	cmp tile_y
	bne SubjectPass
	sec
	rts
SubjectPass:
	clc
	rts

; VBlank only. Two contiguous source strips, one OBJ row apart in VRAM.
FlushFieldSubject:
	.accu 8
	.index 16
	jsr SubjectHere
	bcc SubjectFlushed
	rep #$20
	.accu 16
	lda.l subject_chr
	cmp.l subject_loaded
	beq SubjectFlushed
	sta.l subject_loaded
	sta $4302
	sep #$20
	.accu 8
	lda #:FieldSubjectArt
	sta $4304
	lda #$80
	sta $2115
	lda #1
	sta $4300
	lda #$18
	sta $4301
	ldx #$6000+SUBJECT_TILE*16
	stx $2116
	ldx #64
	stx $4305
	lda #1
	sta $420b
	ldx #$6000+(SUBJECT_TILE+16)*16
	stx $2116
	ldx #64
	stx $4305
	sta $420b
SubjectFlushed:
	sep #$20
	.accu 8
	rtl
