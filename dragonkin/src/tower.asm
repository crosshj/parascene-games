; Called on successful movement before the random encounter roll. The
; approach spans the passage, so walking up either edge still meets the boss.
CampaignApproach:
	sep #$10
	.index 8
	.accu 8
	lda move_dy
	bpl ApproachMiss
	ldx #0
ApproachScan:
	lda.l CampaignApproaches,x
	cmp #$ff
	beq ApproachMiss
	cmp map_id
	bne ApproachNext
	lda.l CampaignApproaches+1,x
	cmp tile_y
	bcc ApproachNext
	phx
	lda.l CampaignApproaches+2,x
	tax
	jsr BossRuleCheck
	plx
	bcc ApproachNext
	rep #$20
	.accu 16
	lda.l CampaignApproaches+3,x
	jmp DirectorStart
ApproachNext:
	.accu 8
	txa
	clc
	adc #5
	tax
	bra ApproachScan
ApproachMiss:
	clc
	rtl

; Short, authored paths across clear ground. Align horizontally first,
; then walk north to the object. Update both the camera and the walker.
.define walk_goal_x $7F09C0
.define walk_goal_y $7F09C2
DirectorWalk:
	jsr DirectorCoordinate
	.accu 16
	sta.l walk_goal_x
	sep #$20
	.accu 8
	jsr DirectorCoordinate
	.accu 16
	sta.l walk_goal_y
	sep #$20
	.accu 8
	lda #3
	sta.l director_wait
	stz player_x
	stz player_y
	stz walk_time
	rts

DirectorWalkTick:
	rep #$20
	.accu 16
	lda.l walk_goal_x
	sec
	sbc player_x+1
	beq WalkVertical
	ldx #2
	cmp #$8000
	bcc WalkRight
	inx
	lda #$ffff
	bra WalkAcross
WalkRight:
	lda #1
WalkAcross:
	clc
	adc player_x+1
	sta player_x+1
	bra WalkStep
WalkVertical:
	lda.l walk_goal_y
	sec
	sbc player_y+1
	beq WalkArrived
	bmi WalkNorth
	ldx #0
	inc player_y+1
	bra WalkStep
WalkNorth:
	ldx #1
	dec player_y+1
WalkStep:
	sep #$20
	.accu 8
	stx facing
	inc walk_time
	lda walk_time
	and #8
	lsr a
	lsr a
	lsr a
	sta walk_frame
	jsl SceneRecenter
	sec
	rtl
WalkArrived:
	sep #$20
	.accu 8
	lda #1
	sta facing
	stz walk_frame
	stz walk_time
	jmp DirectorTimerDone

; A in the approach area targets the pedestal even from slightly off center.
TowerFocus:
	lda map_id
	cmp #1
	bne FocusDone
	rep #$20
	.accu 16
	lda player_x+1
	sec
	sbc #8*16
	cmp #33
	bcs FocusDone
	lda player_y+1
	sec
	sbc #5*16-8
	cmp #33
	bcs FocusDone
	lda #9
	sta tile_x
	lda #4
	sta tile_y
FocusDone:
	sep #$20
	.accu 8
	rts

; The tower borrows the forest residents' OBJ names. These enter the
; regular resident pass so Mode 7 captures the armor and star too.
DrawTowerActors:
	.accu 8
	.index 16
	cmp #1
	beq TowerVisible
	rts
TowerVisible:
	rep #$20
	.accu 16
	lda.l campaign_position
	cmp #MILESTONE_TOWER
	bcc TowerDrawDone
	cmp #MILESTONE_SUMMIT
	bcs TowerPedestal
	sep #$20
	.accu 8
	lda anim_frame
	and #2
	clc
	adc #64
	sta $84
	lda #8
	sta $82
	lda #10
	sta $83
	lda #$30
	sta $85
	jsr EmitFieldActor
TowerPedestal:
	sep #$20
	.accu 8
	FieldActor 9, 4, 68, $30
	rep #$20
	.accu 16
	lda.l campaign_position
	cmp #MILESTONE_SUMMIT
	bcc TowerDrawDone
	cmp #MILESTONE_WELL
	sep #$20
	.accu 8
	bcs TowerEmber
	lda anim_frame
	and #1
	asl a
	clc
	adc #70
	bra TowerStar
TowerEmber:
	lda.l director_wait
	cmp #2
	beq TowerFlash
	lda #76
	bra TowerStar
TowerFlash:
	lda #74
TowerStar:
	; Don't stream offscreen frames during the post-battle speech DMA.
	ldx camera_y
	cpx #64
	bcs TowerDrawDone
	; Armor has gone. Stream the selected star to its old slot. Names
	; 70..77 and 86..93 must stay available to the speech window.
	sta.l tower_frame
	lda #64
	sta $84
	lda #9
	sta $82
	lda #3
	sta $83
	lda #$30
	sta $85
	jsr EmitFieldActor
TowerDrawDone:
	sep #$20
	.accu 8
	rts

UploadTowerActors:
	.index 8
	cmp #1
	beq TowerUpload
	rts
TowerUpload:
	lda #0
	sta.l tower_frame
	sta.l tower_loaded
	lda #$80
	sta $2115
	sta $2121
	lda #:TowerArt
	sta $4304
	lda #1
	sta $4300
	lda #$18
	sta $4301
	rep #$20
	.accu 16
	lda #TowerArt
	sta $4302
	lda #$6400
	sta $2116
	lda #192
	sta $4305
	sep #$20
	.accu 8
	lda #1
	sta $420b
	rep #$20
	.accu 16
	lda #TowerArt+448
	sta $4302
	lda #$6500
	sta $2116
	lda #192
	sta $4305
	sep #$20
	.accu 8
	lda #1
	sta $420b
	rep #$20
	.accu 16
	lda #TowerArt+896
	sta $4302
	sep #$20
	.accu 8
	stz $4300
	lda #$22
	sta $4301
	lda #32
	sta $4305
	stz $4306
	lda #1
	sta $420b
	rts
; Called during VBlank with A8, X16, once the matching OAM buffer is ready.
.define tower_frame $7F09C4
.define tower_loaded $7F09C5
FlushTowerFrame:
	.accu 8
	.index 16
	lda map_id
	cmp #1
	bne TowerNoChange
	lda.l tower_frame
	cmp.l tower_loaded
	beq TowerNoChange
	sta.l tower_loaded
	rep #$20
	.accu 16
	and #$ff
	sec
	sbc #64
	asl a
	asl a
	asl a
	asl a
	asl a
	clc
	adc #TowerArt
	sta $4302
	lda #$6400
	sta $2116
	lda #64
	sta $4305
	sep #$20
	.accu 8
	lda #$80
	sta $2115
	lda #:TowerArt
	sta $4304
	lda #$18
	sta $4301
	lda #1
	sta $4300
	sta $420b
	rep #$20
	.accu 16
	lda $4302
	clc
	adc #448-64
	sta $4302
	lda #$6500
	sta $2116
	lda #64
	sta $4305
	sep #$20
	.accu 8
	lda #1
	sta $420b
TowerNoChange:
	rtl
TowerArt:
	.incbin "tower-objects.bin"
