; Short field choreography. No input, warps, encounter rolls or persistent
; coordinates for the subject. Its normal cell remains the interaction target.
.section "Field staging" superfree
.define STAGE_INSPECT 1
.define STAGE_CHALLENGE 2
.define STAGE_JOIN 3

StageBegin:
	.accu 8
	.index 8
	sta.l stage_kind
	lda facing
	and #3
	sta.l stage_face
	asl a
	tax
	rep #$20
	.accu 16
	lda.l subject_x
	and #$ff
	asl a
	asl a
	asl a
	asl a
	sta.l stage_x
	clc
	adc.l StageOffsetX,x
	sta.l walk_goal_x
	lda.l subject_y
	and #$ff
	asl a
	asl a
	asl a
	asl a
	sta.l stage_y
	clc
	adc.l StageOffsetY,x
	sta.l walk_goal_y
	sep #$20
	.accu 8
	lda #0
	sta.l stage_lift
	sta.l director_timer
	stz walk_frame
	stz walk_time
	lda #4
	sta.l director_wait
	rtl

; Face down, up, right or left. Leave a four-pixel gap between sprites.
StageOffsetX: .dw 0,0,-20,20
StageOffsetY: .dw -20,20,0,0
StageNod:     .db 0,0,0,0,0,0,0,0,1,2,2,1,0,0,0,0
StageLift:    .db 0,1,2,3,4,5,6,6,6,6,5,4,3,2,1,0
StageStride:  .db 0,0,1,1,2,2,1,0
StageLunge:   .db 0,0,0,0,1,2,3,4,4,4,3,2,1,0,0,0

; Carry set resumes the script on this frame.
StageTick:
	.accu 8
	.index 8
	lda.l director_timer
	tax
	inc a
	sta.l director_timer
	lda.l stage_kind
	cmp #STAGE_JOIN
	beq StageJoining
	cpx #16
	bcs StageDone
	cmp #STAGE_CHALLENGE
	beq StageThreat
	cmp #STAGE_INSPECT
	beq StageDiscovery
	lda.l StageNod,x
	bra StageAlign
StageDiscovery:
	lda.l StageLift,x
StageAlign:
	sta.l stage_lift
	jsr StageStep
	clc
	rtl
StageThreat:
	jsr StageLungeTick
	clc
	rtl
StageJoining:
	cpx #32
	bcs StageDone
	txa
	and #7
	tax
	lda.l StageStride,x
	sta.l stage_lift
	jsr StageMerge
	bcc StageMoving
StageDone:
	lda.l stage_face
	sta facing
	stz walk_frame
	stz walk_time
	sec
	rtl
StageMoving:
	clc
	rtl

; Try one pixel on each axis independently. Roll back only the blocked
; component, so a wall cannot move the player through a corner.
StageStep:
	rep #$20
	.accu 16
	lda player_x+1
	cmp.l walk_goal_x
	beq StageTryY
	pha
	bcc StageRight
	dec player_x+1
	ldx #3
	bra StageCheckX
StageRight:
	inc player_x+1
	ldx #2
StageCheckX:
	phx
	jsl StageFeetBlocked
	.accu 8
	.index 8
	plx
	rep #$20
	.accu 16
	pla
	bcc StageMoved
	sta player_x+1
StageTryY:
	lda player_y+1
	cmp.l walk_goal_y
	beq StageStand
	pha
	bcc StageDown
	dec player_y+1
	ldx #1
	bra StageCheckY
StageDown:
	inc player_y+1
	ldx #0
StageCheckY:
	phx
	jsl StageFeetBlocked
	.accu 8
	.index 8
	plx
	rep #$20
	.accu 16
	pla
	bcc StageMoved
	sta player_y+1
StageStand:
	sep #$20
	.accu 8
	lda.l stage_face
	sta facing
	stz walk_frame
	rts
StageMoved:
	sep #$20
	.accu 8
	stx facing
	inc walk_time
	lda walk_time
	and #4
	lsr a
	lsr a
	sta walk_frame
	jsl SceneRecenter
	.accu 8
	.index 8
	rts

; Move the resident toward the walker, one pixel per axis per frame.
StageMerge:
	rep #$20
	.accu 16
	lda.l stage_x
	cmp player_x+1
	beq StageMergeY
	bcc StageMergeRight
	dec a
	bra StageMergeXStore
StageMergeRight:
	inc a
StageMergeXStore:
	sta.l stage_x
StageMergeY:
	lda.l stage_y
	cmp player_y+1
	beq StageMergeCheck
	bcc StageMergeDown
	dec a
	bra StageMergeYStore
StageMergeDown:
	inc a
StageMergeYStore:
	sta.l stage_y
StageMergeCheck:
	lda.l stage_x
	cmp player_x+1
	bne StageMergeWait
	lda.l stage_y
	cmp player_y+1
	bne StageMergeWait
	sep #$20
	.accu 8
	sec
	rts
StageMergeWait:
	sep #$20
	.accu 8
	clc
	rts

; The pre-fight lunge returns home before the Mode 7 snapshot.
StageLungeTick:
	.accu 8
	.index 8
	lda.l StageLunge,x
	rep #$20
	.accu 16
	and #$ff
	sta $82
	sep #$20
	.accu 8
	lda.l stage_face
	lsr a
	bcs StagePositive
	rep #$20
	.accu 16
	lda #0
	sec
	sbc $82
	sta $82
StagePositive:
	sep #$20
	.accu 8
	lda.l stage_face
	cmp #2
	rep #$20
	.accu 16
	bcs StageHorizontal
	lda.l subject_y
	and #$ff
	asl a
	asl a
	asl a
	asl a
	clc
	adc $82
	sta.l stage_y
	bra StageLungeDone
StageHorizontal:
	lda.l subject_x
	and #$ff
	asl a
	asl a
	asl a
	asl a
	clc
	adc $82
	sta.l stage_x
StageLungeDone:
	sep #$20
	.accu 8
	rts
.ends
